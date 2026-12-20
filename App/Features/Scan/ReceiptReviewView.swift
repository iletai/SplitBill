import SplitBillCore
import SwiftUI

/// Review: items on the Lantern Receipt paper, charges, and the total check against the printed total.
struct ReceiptReviewView: View {
    @Bindable var model: ScanFlowModel
    @State private var shown = false
    @State private var editing: EditTarget?
    @State private var showCharges = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var draft: ExpenseDraft { model.draft }

    private struct EditTarget: Identifiable {
        let id = UUID()
        let lineID: UUID?
    }

    private var receipt: some View {
        ReceiptSheet {
            Text("rv.items").font(.system(.caption, design: .monospaced)).textCase(.uppercase)
            ReceiptDivider()
            ForEach(Array(draft.items.enumerated()), id: \.element.id) { index, line in
                ReviewRow(line: line, currency: draft.currency, flagged: draft.flagged.contains(line.id),
                          onEdit: { editing = EditTarget(lineID: line.id) },
                          onDelete: { draft.items.removeAll { $0.id == line.id } })
                    .opacity(shown ? 1 : 0)
                    .offset(y: shown || reduceMotion ? 0 : 6)
                    .animation(reduceMotion ? .easeIn(duration: 0.2) : .snappy(duration: 0.18).delay(Double(index) * 0.04), value: shown)
            }
            addButton
            ReceiptDivider()
            totals
        }
    }

    private var addButton: some View {
        Button { editing = EditTarget(lineID: nil) } label: {
            Label("rv.addItem", systemImage: "plus").frame(minHeight: 44)
        }
        .accessibilityIdentifier("review.addItem")
    }

    private var emptyState: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "list.bullet.rectangle").font(.largeTitle).foregroundStyle(Color(.inkMeta)).accessibilityHidden(true)
            Text("rv.empty.title").font(.headline)
            Text("rv.empty.body").font(.subheadline).foregroundStyle(Color(.inkSecondary)).multilineTextAlignment(.center)
            Button("rv.addItem") { editing = EditTarget(lineID: nil) }.buttonStyle(.lantern).accessibilityIdentifier("review.addItem")
            Button("rv.retake") { model.retake() }.buttonStyle(.soft)
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                if let reading = model.reading { ScanResultBanner(reading: reading, flagged: draft.flagged.count) }
                if let lookup = model.lookupURL {
                    Link(destination: lookup) { Label("rv.einvoice.lookup", systemImage: "arrow.up.right.square").frame(minHeight: 44) }
                        .font(.subheadline.weight(.semibold))
                }
                if draft.items.isEmpty { emptyState } else { receipt }
                checkRow
                splitChoice
            }
            .padding(Spacing.lg)
        }
        .keyboardDismissible()
        .canvasBackground()
        .navigationTitle("rv.title")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { shown = true }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("rv.retake") { model.retake() }.accessibilityIdentifier("review.retake")
            }
        }
        .sheet(isPresented: $showCharges) { ChargesSheet(draft: draft) }
        .sheet(item: $editing) { ReviewItemEditSheet(draft: draft, lineID: $0.lineID) }
    }

    private var splitChoice: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("rv.how").font(.headline)
            SplitChoiceRow(icon: "equal.circle", title: "rv.how.equal", subtitle: "rv.how.equal.sub") { model.choose(.equal) }
                .disabled(draft.items.isEmpty || draft.itemsSubtotal <= 0 || draft.receiptTotal <= 0)
                .accessibilityIdentifier("review.splitEqual")
            SplitChoiceRow(icon: "checklist", title: "rv.how.items", subtitle: "rv.how.items.sub") { model.choose(.items) }
                .disabled(draft.items.isEmpty || draft.itemsSubtotal <= 0)
                .accessibilityIdentifier("review.splitItems")
        }
    }

    @ViewBuilder
    private var totals: some View {
        row("rv.subtotal", Money.string(draft.itemsSubtotal, draft.currency))
        ForEach(Array(draft.charges.enumerated()), id: \.offset) { _, charge in
            row(charge.kind.titleKey, Money.string(SplitEngine.chargesTotal([charge], subtotal: draft.itemsSubtotal, currency: draft.currency), draft.currency))
        }
        Button { showCharges = true } label: {
            Label("rv.addCharge", systemImage: "plus.circle").frame(minHeight: 44)
        }
        .accessibilityIdentifier("review.charges")
        ReceiptDivider()
        row("common.total", Money.string(draft.itemsTotal, draft.currency), bold: true)
    }

    private func row(_ title: LocalizedStringKey, _ value: String, bold: Bool = false) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value).monospacedDigit()
        }
        .fontWeight(bold ? .bold : .regular)
    }

    @ViewBuilder
    private var checkRow: some View {
        if let printed = draft.printedTotal {
            let diff = draft.itemsTotal - printed
            VStack(alignment: .leading, spacing: Spacing.sm) {
                if diff == 0 {
                    Label("rv.match", systemImage: "checkmark.seal.fill").foregroundStyle(Color(.owed))
                } else {
                    Label("rv.mismatch \(Money.string(abs(diff), draft.currency))", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(Color(.owe))
                    Text("rv.mismatch.body \(Money.string(printed, draft.currency))").font(.footnote).foregroundStyle(Color(.inkSecondary))
                    Button { model.addDifferenceLine() } label: { Label("rv.difference.add", systemImage: "plus.forwardslash.minus") }
                        .buttonStyle(.soft)
                        .accessibilityIdentifier("review.addDifference")
                }
            }
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .contain)
        }
    }
}

/// What the scan found: the bill type it read, whether the numbers add up, and how many rows need a look.
struct ScanResultBanner: View {
    let reading: BillReading
    let flagged: Int

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.md) {
            Image(systemName: reading.reconciles && flagged == 0 ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .font(.title3)
                .foregroundStyle(Color(reading.reconciles && flagged == 0 ? .owed : .warn))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Color(.ink))
                Text(detail).font(.footnote).foregroundStyle(Color(.inkSecondary))
            }
            Spacer(minLength: 0)
        }
        .padding(Spacing.md)
        .background(Color(reading.reconciles && flagged == 0 ? .surfaceWarm : .warnFill), in: .rect(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var kindName: String {
        if let platform = reading.platform { return platform.displayName }
        return String(localized: String.LocalizationValue(stringLiteral: "scan.kind.\(reading.kind == .vatInvoice ? "vat" : reading.kind == .eInvoice ? "einvoice" : reading.kind.rawValue)"))
    }

    private var title: String {
        reading.reconciles ? String(localized: "rv.banner.ok \(kindName)") : String(localized: "rv.banner.check \(kindName)")
    }

    private var detail: String {
        var parts: [String] = []
        if flagged > 0 { parts.append(String(localized: "ocr.lowconf.banner \(flagged)")) }
        if reading.warnings.contains(.thousandsShorthand) { parts.append(String(localized: "rv.banner.thousands")) }
        if reading.warnings.contains(.inclusiveTax) { parts.append(String(localized: "rv.banner.inclusive")) }
        if reading.warnings.contains(.noPrintedTotal) { parts.append(String(localized: "rv.banner.nototal")) }
        for case .paymentQRMismatch(let amount) in reading.warnings {
            parts.append(String(localized: "rv.banner.qr \(Money.string(amount, .vnd))"))
        }
        return parts.isEmpty ? String(localized: "rv.banner.ok.detail") : parts.joined(separator: " · ")
    }
}

/// One way to split the bill: a full-width button, 64 pt minimum, icon + title + subtitle + chevron.
private struct SplitChoiceRow: View {
    let icon: String
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let action: () -> Void
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.md) {
                Image(systemName: icon).font(.title2).foregroundStyle(Color(.lanternInk)).frame(width: 32).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline).foregroundStyle(Color(.ink))
                    Text(subtitle).font(.subheadline).foregroundStyle(Color(.inkSecondary))
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: Spacing.sm)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Color(.inkMeta)).accessibilityHidden(true)
            }
            .frame(minHeight: 64)
            .card()
            .opacity(isEnabled ? 1 : 0.5)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

extension ChargeKind {
    var titleKey: LocalizedStringKey {
        switch self {
        case .tax: "rv.vat"
        case .service: "rv.service"
        case .tip: "rv.tip"
        case .discount: "rv.discount"
        case .shipping: "rv.shipping"
        case .fee: "rv.fee"
        }
    }
}

/// One receipt line: tap to edit, long-press for Delete. Flagged rows get an amber bar and a "Check" badge.
private struct ReviewRow: View {
    let line: ReceiptLine
    let currency: Currency
    let flagged: Bool
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        Button(action: onEdit) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.sm) {
                Rectangle().fill(flagged ? Color(.lantern) : .clear).frame(width: 3).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(line.name.isEmpty ? " " : line.name).multilineTextAlignment(.leading)
                    if flagged {
                        Text("ocr.lowconf.badge").font(.caption.weight(.bold)).foregroundStyle(Color(.lanternInk))
                    }
                }
                Spacer(minLength: Spacing.sm)
                Text(verbatim: "×\(line.quantity.formatted())").monospacedDigit().frame(minWidth: 36, alignment: .trailing)
                    .foregroundStyle(Color(.receiptInk).opacity(0.7))
                    .padding(.trailing, Spacing.sm)
                    .accessibilityLabel("ocr.edit.qty")
                    .accessibilityValue(Text(line.quantity, format: .number))
                Text(Money.string(line.price, currency)).monospacedDigit().fixedSize(horizontal: true, vertical: false)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .contextMenu { Button("ocr.row.delete", systemImage: "trash", role: .destructive, action: onDelete) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("review.row")
    }
}
