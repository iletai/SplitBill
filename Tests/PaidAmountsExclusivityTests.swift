import Foundation
import SplitBillCore
import Testing
@testable import SplitBill

/// `ExpenseDraft.set` writes a whole dictionary (see its comment); the multi-payer and exact-amount fields go through it.
@MainActor
struct PaidAmountsExclusivityTests {
    @Test func setWritesOneEntryAndKeepsTheOthers() {
        let people = [ExpenseDraft.Person(id: UUID(), name: "A", hue: 0, weight: 1), ExpenseDraft.Person(id: UUID(), name: "B", hue: 1, weight: 1)]
        let draft = ExpenseDraft(people: people, currency: .vnd, payerID: people[0].id)
        draft.set(\.paidAmounts, people[0].id, to: 5)
        draft.set(\.paidAmounts, people[1].id, to: 7)
        draft.set(\.values, people[1].id, to: 40)
        #expect(draft.paidAmounts == [people[0].id: 5, people[1].id: 7])
        #expect(draft.values == [people[1].id: 40])
    }
}
