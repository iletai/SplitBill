import Foundation

/// Everything the review screen needs from one scanned bill.
public struct BillReading: Sendable {
    public var kind: BillKind
    public var platform: DeliveryPlatform?
    public var receipt: ParsedReceipt
    public var warnings: [BillWarning]
    /// 0...1: how much the user can trust the reading without checking every row.
    public var confidence: Double

    public var items: [ParsedItem] { receipt.items }
    public var charges: [Charge] { receipt.charges }
    public var printedTotal: Decimal? { receipt.printedTotal }
    public var computedTotal: Decimal { receipt.computedTotal }
    public var reconciles: Bool { receipt.reconciles }
}

/// Reads OCR lines (or an e-invoice) into a `BillReading`. Each layout reader runs, the one whose numbers add up to the
/// printed total wins; the user's pick on the scan screen is a strong hint, never a requirement.
public enum BillReader {
    private struct Candidate { var kind: BillKind; var receipt: ParsedReceipt; var score: Int }

    public static func read(lines: [String], hint: BillKind = .auto, paymentQR: String? = nil) -> BillReading {
        let guess = BillClassifier.classify(lines)
        var kinds: [BillKind] = []
        if hint != .auto { kinds.append(hint) }
        kinds += guess.ranking
        kinds += [.restaurant]
        var seen = Set<BillKind>()
        kinds = kinds.filter { $0 != .auto && $0 != .eInvoice && seen.insert($0).inserted }
        if hint == .eInvoice || guess.kind == .eInvoice { kinds.insert(.vatInvoice, at: 0) }

        var best: Candidate?
        for (rank, kind) in kinds.enumerated() {
            guard let receipt = receipt(for: kind, lines: lines) else { continue }
            // Reconciling beats everything, then having a printed total; among those the user's hint and the classifier's
            // order decide (a generic read that turns fees into "items" must not win on item count).
            let flagged = receipt.items.filter(\.needsCheck).count
            let score = (receipt.reconciles ? 1_000_000 : 0) + (receipt.printedTotal == nil ? 0 : 100_000) - rank * 1000
                + receipt.items.count * 10 - flagged * 20
            if score > best?.score ?? Int.min { best = Candidate(kind: kind, receipt: receipt, score: score) }
        }
        var chosen = best ?? Candidate(kind: .restaurant, receipt: ReceiptParser.parse(lines: lines), score: 0)
        if !chosen.receipt.reconciles, let repaired = repaired(lines: lines, kind: chosen.kind) {
            chosen = Candidate(kind: chosen.kind, receipt: repaired, score: chosen.score)
        }
        let kind = hint == .eInvoice || guess.kind == .eInvoice ? .eInvoice : chosen.kind
        return finish(chosen.receipt, kind: kind, platform: chosen.kind == .delivery ? guess.platform ?? BillClassifier.platform(TextFold.padded(lines.joined(separator: " "))) : nil,
                      lines: lines, paymentQR: paymentQR)
    }

    /// Names and amounts paired one row off (tilted photo): the first re-pairing that adds up, with the most items.
    static func repaired(lines: [String], kind: BillKind) -> ParsedReceipt? {
        var best: ParsedReceipt?
        for variant in RowRepair.variants(lines) {
            guard let receipt = receipt(for: kind, lines: variant), receipt.reconciles, receipt.printedTotal != nil else { continue }
            if receipt.items.count > best?.items.count ?? 0 { best = receipt }
        }
        return best
    }

    /// An e-invoice XML file: exact, no guessing.
    public static func read(eInvoiceXML data: Data) -> BillReading? {
        guard let invoice = EInvoiceXML.parse(data) else { return nil }
        var reading = finish(EInvoiceXML.receipt(invoice), kind: .eInvoice, platform: nil, lines: [], paymentQR: nil)
        reading.confidence = reading.reconciles ? 1 : reading.confidence
        return reading
    }

    static func receipt(for kind: BillKind, lines: [String]) -> ParsedReceipt? {
        let parsed: ParsedReceipt
        switch kind {
        case .delivery: return DeliveryParser.parse(lines: lines).map(withoutTitleItem)
        case .vatInvoice, .eInvoice: parsed = ReceiptParser.parse(lines: LayoutReaders.vatInvoice(lines))
        case .supermarket: parsed = ReceiptParser.parse(lines: LayoutReaders.supermarket(lines))
        case .cafe: parsed = ReceiptParser.parse(lines: LayoutReaders.cafe(lines))
        case .handwritten: parsed = ReceiptParser.parse(lines: LayoutReaders.handwritten(lines))
        case .restaurant, .auto: parsed = ReceiptParser.parse(lines: lines)
        }
        return parsed.items.isEmpty ? nil : withoutTitleItem(parsed)
    }

    /// A shop name with a number ("Lẩu dê 404", "BÁCH HÓA XANH - CN 1.248") reads as a first item. When dropping the first
    /// item is exactly what makes the bill add up, it was the title.
    static func withoutTitleItem(_ receipt: ParsedReceipt) -> ParsedReceipt {
        guard !receipt.reconciles, receipt.printedTotal != nil, receipt.items.count >= 2 else { return receipt }
        var trimmed = receipt
        trimmed.items.removeFirst()
        return trimmed.reconciles ? trimmed : receipt
    }

    static func finish(_ receipt: ParsedReceipt, kind: BillKind, platform: DeliveryPlatform?, lines: [String], paymentQR: String?) -> BillReading {
        var receipt = receipt
        var warnings: [BillWarning] = []
        if kind == .handwritten { receipt.items = receipt.items.map { var item = $0; item.needsCheck = true; return item } }
        let qr = paymentQR.flatMap(PaymentQR.parse)
        // No printed total but the payment QR carries one: use it as the total to check against.
        if receipt.printedTotal == nil, let amount = qr?.amount { receipt.printedTotal = amount }
        if let printed = receipt.printedTotal {
            let difference = printed - receipt.computedTotal
            if abs(difference) > 1 { warnings.append(.totalMismatch(difference: difference)) }
        } else {
            warnings.append(.noPrintedTotal)
        }
        if let amount = qr?.amount, let printed = receipt.printedTotal, abs(amount - printed) > 1 {
            warnings.append(.paymentQRMismatch(qrAmount: amount))
        }
        let flagged = receipt.items.filter(\.needsCheck).count
        if flagged > 0 { warnings.append(.uncertainRows(count: flagged)) }
        if kind == .handwritten { warnings.append(.thousandsShorthand) }
        if !lines.isEmpty, TextFold.contains(lines.joined(separator: " "), any: ["da bao gom vat", "da gom vat", "gia da bao gom thue", "vat included", "bao gom thue"]),
           !receipt.charges.contains(where: { $0.kind == .tax }) {
            warnings.append(.inclusiveTax)
        }
        return BillReading(kind: kind, platform: platform, receipt: receipt, warnings: warnings, confidence: confidence(receipt, kind: kind))
    }

    /// Reconciled and nothing flagged ≈ 0.95; every flagged row and a missing total cost trust.
    static func confidence(_ receipt: ParsedReceipt, kind: BillKind) -> Double {
        guard !receipt.items.isEmpty else { return 0 }
        var score = receipt.reconciles ? 0.95 : (receipt.printedTotal == nil ? 0.6 : 0.45)
        score -= 0.35 * Double(receipt.items.filter(\.needsCheck).count) / Double(receipt.items.count)
        if kind == .handwritten { score = min(score, 0.6) }
        return max(0.05, min(1, score))
    }
}
