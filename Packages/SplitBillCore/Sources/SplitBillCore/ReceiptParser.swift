import Foundation

public struct ParsedItem: Hashable, Sendable {
    public var name: String
    public var quantity: Decimal
    public var price: Decimal
}

public struct ParsedReceipt: Sendable {
    public var items: [ParsedItem] = []
    public var charges: [Charge] = []
    public var subtotal: Decimal?
    public var printedTotal: Decimal?
}

/// Turns OCR text lines (Vision output) into items, charges and totals. Pure and locale-tolerant (vi + en).
public enum ReceiptParser {
    // Immutable compiled regexes; Regex is not Sendable yet, but is never mutated after init.
    private nonisolated(unsafe) static let priceTail = /^(?<head>.*?)\s*(?<price>\d{1,3}(?:[.,]\d{3})+|\d+(?:[.,]\d{1,2})?)\s*(?:đ|₫|d|vnd|VND|Đ)?\s*$/
    private nonisolated(unsafe) static let percentPattern = /(\d+(?:[.,]\d+)?)\s*%/
    private nonisolated(unsafe) static let leadingQty = /^(\d{1,3})\s*[xX×]?\s+(?<rest>\D.*)$/
    private nonisolated(unsafe) static let trailingQty = /^(?<rest>.*?\S)\s*[xX×]\s*(\d{1,3})$/

    private enum LineKind { case total, subtotal, charge(ChargeKind), item }

    public static func parse(lines: [String]) -> ParsedReceipt {
        var receipt = ParsedReceipt()
        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard let match = line.wholeMatch(of: priceTail), let price = amount(String(match.price)) else { continue }
            let head = String(match.head)
            switch kind(of: head) {
            case .total: receipt.printedTotal = price
            case .subtotal: receipt.subtotal = price
            case .charge(let kind): receipt.charges.append(charge(kind, head: head, amount: price))
            case .item:
                guard !head.isEmpty, head.contains(where: \.isLetter) else { continue }
                receipt.items.append(item(head: head, price: price))
            }
        }
        return receipt
    }

    /// "1.250.000đ" -> 1250000; "12.50" -> 12.5; nil when there are no digits.
    public static func amount(_ text: String) -> Decimal? {
        let cleaned = text.filter { $0.isNumber || $0 == "." || $0 == "," }
        guard cleaned.contains(where: \.isNumber) else { return nil }
        if cleaned.wholeMatch(of: /\d{1,3}([.,]\d{3})+/) != nil {
            return Decimal(string: cleaned.filter(\.isNumber))
        }
        return Decimal(string: cleaned.replacingOccurrences(of: ",", with: "."))
    }

    private static func kind(of head: String) -> LineKind {
        let text = head.lowercased()
        func has(_ words: [String]) -> Bool { words.contains { text.contains($0) } }
        if has(["tạm tính", "tam tinh", "subtotal", "cộng tiền hàng"]) { return .subtotal }
        if has(["tổng cộng", "tổng tiền", "tổng thanh toán", "total", "thành tiền", "tổng"]) { return .total }
        if has(["vat", "thuế", "tax", "gtgt"]) { return .charge(.tax) }
        if has(["phí dịch vụ", "phụ thu", "service"]) { return .charge(.service) }
        if has(["tip", "boa"]) { return .charge(.tip) }
        if has(["giảm giá", "khuyến mãi", "discount", "chiết khấu"]) { return .charge(.discount) }
        return .item
    }

    private static func charge(_ kind: ChargeKind, head: String, amount: Decimal) -> Charge {
        if let percent = head.firstMatch(of: percentPattern), let value = Decimal(string: String(percent.1).replacingOccurrences(of: ",", with: ".")) {
            return Charge(kind: kind, value: .percent(value))
        }
        return Charge(kind: kind, value: .fixed(amount))
    }

    private static func item(head: String, price: Decimal) -> ParsedItem {
        var name = head.trimmingCharacters(in: CharacterSet(charactersIn: " -:.*"))
        var quantity: Decimal = 1
        if let match = name.wholeMatch(of: trailingQty), let qty = Decimal(string: String(match.2)) {
            quantity = qty
            name = String(match.rest)
        } else if let match = name.wholeMatch(of: leadingQty), let qty = Decimal(string: String(match.1)) {
            quantity = qty
            name = String(match.rest)
        }
        return ParsedItem(name: name.trimmingCharacters(in: .whitespaces), quantity: quantity, price: price)
    }
}
