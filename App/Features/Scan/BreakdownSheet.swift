import SplitBillCore
import SwiftUI

/// Each person's share split into their own items and their part of the charges, plus the rounding leftover
/// (shares are whole đồng; the largest fractions get the extra unit).
struct BreakdownSheet: View {
    let draft: ExpenseDraft
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let request = SplitRequest(currency: draft.currency, mode: .items,
                                   participants: draft.people.map { Participant(id: $0.id, weight: $0.weight) },
                                   items: draft.items, charges: draft.charges)
        let result = draft.result
        let breakdown = SplitEngine.breakdown(request)
        NavigationStack {
            List {
                Section {
                    ForEach(draft.people) { person in
                        row(person, share: result.shares[person.id] ?? 0, items: breakdown.items[person.id] ?? 0)
                    }
                }
                if breakdown.remainder > 0, draft.roundingStep == nil {
                    Section("adj.round.title") {
                        Text(roundingText(breakdown)).font(.footnote)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .canvasBackground()
            .navigationTitle("bd.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("common.done") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }

    private func row(_ person: ExpenseDraft.Person, share: Decimal, items: Decimal) -> some View {
        HStack(spacing: Spacing.md) {
            PersonAvatar(name: person.name, hue: person.hue)
            VStack(alignment: .leading, spacing: 2) {
                Text(person.name).font(.headline)
                Text(String(format: String(localized: "bd.line"), Money.string(items, draft.currency),
                            Money.string(share - items, draft.currency)))
                    .font(.footnote).foregroundStyle(Color(.inkSecondary))
            }
            Spacer(minLength: Spacing.sm)
            Text(Money.string(share, draft.currency)).amountFont(.subheadline, weight: .bold).fixedSize(horizontal: true, vertical: false)
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }

    private func roundingText(_ breakdown: SplitEngine.Breakdown) -> String {
        let names = breakdown.roundedUp.compactMap { id in draft.people.first { $0.id == id }?.name }.formatted(.list(type: .and))
        return String(format: String(localized: "adj.round.body"), Money.string(breakdown.remainder, draft.currency), names)
    }
}
