import SplitBillCore
import SwiftUI

/// VAT, service, tip and discount of the receipt. Percent charges are a share of the item subtotal; Apply is blocked
/// while the discount is larger than the subtotal.
struct ChargesSheet: View {
    let draft: ExpenseDraft
    @Environment(\.dismiss) private var dismiss
    @State private var charges: [Charge] = []

    private var currency: Currency { draft.currency }
    private var subtotal: Decimal { draft.itemsSubtotal }

    private var discount: Decimal {
        // Summed here, not via chargesTotal: the engine clamps an oversized discount, the sheet must reject it.
        charges.filter { $0.kind == .discount }.reduce(0) { sum, charge in
            switch charge.value {
            case .percent(let percent): sum + currency.round(subtotal * percent / 100)
            case .fixed(let value): sum + currency.round(value)
            }
        }
    }

    private var discountTooBig: Bool { discount > subtotal }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach($charges.indices, id: \.self) { index in
                        ChargeRow(charge: $charges[index], currency: currency, subtotal: subtotal) { charges.remove(at: index) }
                    }
                    Menu {
                        ForEach(ChargeKind.allCases, id: \.self) { kind in
                            Button(kind.titleKey) {
                                let value: ChargeValue = [.tax, .service].contains(kind) ? .percent(kind == .tax ? 8 : 5) : .fixed(0)
                                charges.append(Charge(kind: kind, value: value))
                            }
                        }
                    } label: {
                        Label("rv.addCharge", systemImage: "plus.circle").frame(minHeight: 44)
                    }
                } footer: {
                    if discountTooBig {
                        Label("adj.error.discount", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(Color(.owe)).font(.footnote.weight(.semibold))
                    } else {
                        Text("adj.rule")
                    }
                }
                Section {
                    LabeledContent("rv.subtotal") { Text(Money.string(subtotal, currency)).monospacedDigit() }
                    LabeledContent("common.total") {
                        if discountTooBig {
                            Text("—")
                        } else {
                            Text(Money.string(total, currency)).monospacedDigit().fontWeight(.bold)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .canvasBackground()
            .navigationTitle("adj.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("common.cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("adj.apply") {
                        draft.charges = charges
                        dismiss()
                    }
                    .disabled(discountTooBig)
                    .accessibilityIdentifier("charges.apply")
                }
            }
        }
        .onAppear { charges = draft.charges }
    }

    private var total: Decimal { subtotal + SplitEngine.chargesTotal(charges, subtotal: subtotal, currency: currency) }
}

private struct ChargeRow: View {
    @Binding var charge: Charge
    let currency: Currency
    let subtotal: Decimal
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            valueRow
            // Who carries it: by what each person had (VAT, service) or the same for everyone (delivery, platform fee).
            Picker("adj.allocation", selection: allocationBinding) {
                Text("adj.allocation.proportional").tag(ChargeAllocation.proportional)
                Text("adj.allocation.equal").tag(ChargeAllocation.equal)
            }
            .pickerStyle(.segmented)
            .padding(.bottom, Spacing.sm)
        }
    }

    private var allocationBinding: Binding<ChargeAllocation> {
        Binding(get: { charge.effectiveAllocation }, set: { charge.allocation = $0 })
    }

    private var valueRow: some View {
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
