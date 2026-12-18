import Foundation
import SplitBillCore
import Testing
@testable import SplitBill

/// Scan flow: "split the total equally" (Review -> Equal -> Finish) on top of the equal mode of `ExpenseDraft`.
@MainActor
struct EqualSplitTests {
    private func draft(count: Int, weights: [Decimal] = []) -> ExpenseDraft {
        let people = (0..<count).map {
            ExpenseDraft.Person(id: UUID(), name: "P\($0)", hue: $0, weight: weights.indices.contains($0) ? weights[$0] : 1)
        }
        return ExpenseDraft(people: people, currency: .vnd, payerID: people[0].id)
    }

    private func amounts(_ draft: ExpenseDraft) -> [Decimal] { draft.people.map { draft.result.shares[$0.id] ?? 0 } }

    @Test func splitsTheReceiptTotalOverThreePeople() {
        let draft = draft(count: 3)
        draft.mode = .equal
        draft.amount = 131_560
        #expect(amounts(draft) == [43_854, 43_853, 43_853])
        #expect(draft.equalRounding.names == ["P0"])
        #expect(draft.equalRounding.remainder == 1)
    }

    @Test func childWeightHalfShare() {
        let draft = draft(count: 5, weights: [1, 1, 1, 1, 0.5])
        draft.mode = .equal
        draft.amount = 767_270
        #expect(amounts(draft) == [170_505, 170_505, 170_504, 170_504, 85_252])
        #expect(draft.equalRounding.names == ["P0", "P1"])
        #expect(draft.equalRounding.remainder == 2)
    }

    @Test func excludedPersonPaysNothingAndIsNotSaved() {
        let draft = draft(count: 5)
        draft.mode = .equal
        draft.amount = 767_270
        draft.included.remove(draft.people[4].id)
        #expect(amounts(draft).prefix(4) == [191_818, 191_818, 191_817, 191_817])
        #expect(draft.payload().participants.count == 4)
        draft.included = []
        #expect(!draft.canSave)
    }

    @Test func choosingEqualStartsFromThePrintedTotal() {
        let model = ScanFlowModel(draft: draft(count: 3))
        model.apply(lines: ScanFlowModel.demoLines)
        model.choose(.equal)
        #expect(model.draft.mode == .equal)
        #expect(model.draft.amount == 767_270)
        #expect(model.path == [.review, .equal])
        #expect(model.draft.total == 767_270)
        #expect(!model.draft.items.isEmpty)
    }

    @Test func totalFallsBackToTheComputedOneWithoutPrintedTotal() {
        let model = ScanFlowModel(draft: draft(count: 2))
        model.apply(lines: ScanFlowModel.demoLines)
        model.draft.printedTotal = nil
        #expect(model.draft.receiptTotal == 767_270)   // 679.000 + 8 % VAT + 5 % service
    }

    @Test func switchingBetweenEqualAndItemsReplacesTheStepAndKeepsAssignments() {
        let model = ScanFlowModel(draft: draft(count: 3))
        model.apply(lines: ScanFlowModel.demoLines)
        let person = model.draft.people[0].id
        model.draft.toggleAssign(item: model.draft.items[0].id, person: person)
        model.choose(.equal)
        model.draft.amount = 700_000   // the user edited the total
        model.choose(.items, replacing: true)
        #expect(model.path == [.review, .assign])
        #expect(model.draft.mode == .items)
        #expect(model.draft.items[0].assignees[person] == 1)
        model.choose(.equal, replacing: true)
        #expect(model.path == [.review, .equal])
        #expect(model.draft.amount == 700_000)   // an entered total survives the round trip
    }
}
