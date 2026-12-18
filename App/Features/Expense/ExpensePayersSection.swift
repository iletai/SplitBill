import SplitBillCore
import SwiftUI

/// Who paid: one person, or several with their own amounts.
struct ExpensePayersSection: View {
    @Bindable var draft: ExpenseDraft

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            if draft.multiPayer {
                Text("ex.paidBy").font(.headline)
                ForEach(draft.people) { person in
                    HStack {
                        PersonAvatar(name: person.name, hue: person.hue)
                        Text(person.name)
                        Spacer()
                        TextField("0", value: paidBinding(person.id), format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 140, minHeight: 44)
                            .amountFont(.body, weight: .semibold)
                    }
                }
                if draft.paidRemaining != 0 {
                    Label {
                        Text("ex.remaining \(Money.string(draft.paidRemaining, draft.currency))")
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color(.owe))
                }
            } else {
                Picker("ex.paidBy", selection: $draft.payerID) {
                    ForEach(draft.people) { Text($0.name).tag($0.id) }
                }
                .frame(minHeight: 44)
                .accessibilityIdentifier("expense.payer")
            }
            Toggle("ex.multiPayer", isOn: $draft.multiPayer.animation())
                .frame(minHeight: 44)
        }
        .card()
    }

    private func paidBinding(_ id: UUID) -> Binding<Decimal> {
        Binding(get: { draft.paidAmounts[id] ?? 0 }, set: { draft.set(\.paidAmounts, id, to: $0) })
    }
}
