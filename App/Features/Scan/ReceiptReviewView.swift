import SplitBillCore
import SwiftUI

/// Review: items on the Lantern Receipt paper, charges, and the total check against the printed total.
struct ReceiptReviewView: View {
    @Bindable var model: ScanFlowModel
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var draft: ExpenseDraft { model.draft }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                ReceiptSheet {
                    Text("rv.items").font(.system(.caption, design: .monospaced)).textCase(.uppercase)
                    ReceiptDivider()
                    ForEach(Array($model.draft.items.enumerated()), id: \.element.id) { index, $line in
                        ReviewItemRow(line: $line, onDelete: { draft.items.removeAll { $0.id == line.id } })
                            .opacity(shown ? 1 : 0)
                            .offset(y: shown || reduceMotion ? 0 : 6)
                            .animation(reduceMotion ? .easeIn(duration: 0.2) : .snappy(duration: 0.18).delay(Double(index) * 0.04), value: shown)
                    }
                    Button { draft.items.append(ReceiptLine(name: "", price: 0)) } label: {
                        Label("rv.addItem", systemImage: "plus").frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("review.addItem")
                    ReceiptDivider()
                    totals
                }
                checkRow
                Button("rv.next") { model.path.append(.assign) }
                    .buttonStyle(.lantern)
                    .disabled(draft.items.isEmpty || draft.itemsSubtotal <= 0)
                    .accessibilityIdentifier("review.next")
            }
            .padding(Spacing.lg)
        }
        .keyboardDismissible()
        .canvasBackground()
        .navigationTitle("rv.title")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { shown = true }
    }

    @ViewBuilder
    private var totals: some View {
        row("rv.subtotal", Money.string(draft.itemsSubtotal, draft.currency))
        ForEach($model.draft.charges.indices, id: \.self) { index in
            ChargeRow(charge: $model.draft.charges[index], currency: draft.currency, subtotal: draft.itemsSubtotal) {
                draft.charges.remove(at: index)
            }
        }
        Menu {
            ForEach([ChargeKind.tax, .service, .tip, .discount], id: \.self) { kind in
                Button(kind.titleKey) { draft.charges.append(Charge(kind: kind, value: .percent(kind == .tax ? 8 : 5))) }
            }
        } label: {
            Label("rv.addCharge", systemImage: "plus.circle").frame(minHeight: 44)
        }
        ReceiptDivider()
        row("common.total", Money.string(draft.result.total, draft.currency), bold: true)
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
            let diff = draft.result.total - printed
            HStack {
                if diff == 0 {
                    Label("rv.match", systemImage: "checkmark.seal.fill").foregroundStyle(Color(.owed))
                } else {
                    Label("rv.mismatch \(Money.string(abs(diff), draft.currency))", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(Color(.owe))
                }
                Spacer()
            }
            .font(.subheadline.weight(.semibold))
            .accessibilityElement(children: .combine)
        }
    }
}

extension ChargeKind {
    var titleKey: LocalizedStringKey {
        switch self {
        case .tax: "rv.vat"
        case .service: "rv.service"
        case .tip: "rv.tip"
        case .discount: "rv.discount"
        }
    }
}

private struct ReviewItemRow: View {
    @Binding var line: ReceiptLine
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: Spacing.sm) {
            TextField("rv.itemName", text: $line.name, prompt: Text("rv.itemName").foregroundStyle(Color(.inkMeta))).frame(minHeight: 44)
            TextField("0", value: $line.price, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 110, minHeight: 44)
            Button(action: onDelete) { Image(systemName: "minus.circle.fill").frame(minWidth: 44, minHeight: 44) }
                .accessibilityLabel("common.delete")
        }
    }
}

private struct ChargeRow: View {
    @Binding var charge: Charge
    let currency: Currency
    let subtotal: Decimal
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: Spacing.sm) {
            Text(charge.kind.titleKey)
            Spacer()
            TextField("0", value: valueBinding, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 90, minHeight: 44)
            Button(isPercent ? "%" : currency.code) { toggleUnit() }
                .frame(minWidth: 44, minHeight: 44)
            Button(action: onDelete) { Image(systemName: "minus.circle.fill").frame(minWidth: 44, minHeight: 44) }
                .accessibilityLabel("common.delete")
        }
    }

    private var isPercent: Bool {
        if case .percent = charge.value { true } else { false }
    }

    private var valueBinding: Binding<Decimal> {
        Binding(get: {
            switch charge.value {
            case .percent(let value), .fixed(let value): value
            }
        }, set: { newValue in
            charge.value = isPercent ? .percent(newValue) : .fixed(newValue)
        })
    }

    private func toggleUnit() {
        switch charge.value {
        case .percent(let value): charge.value = .fixed(currency.round(subtotal * value / 100))
        case .fixed(let value): charge.value = .percent(subtotal > 0 ? (value * 100 / subtotal).rounded(2) : 0)
        }
    }
}

private extension Decimal {
    func rounded(_ scale: Int) -> Decimal {
        var input = self
        var output = Decimal()
        NSDecimalRound(&output, &input, scale, .plain)
        return output
    }
}
