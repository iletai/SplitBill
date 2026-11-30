import Foundation
import SplitBillCore
import SwiftData
import Testing
@testable import SplitBill

@MainActor
struct ModelTests {
    private func container() throws -> ModelContainer {
        try ModelContainer(for: AppContainer.schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    @Test func demoSeedRoundTripsThroughSwiftData() throws {
        let container = try container()
        SampleData.seed(in: container.mainContext)
        let groups = try container.mainContext.fetch(FetchDescriptor<SplitGroup>())
        #expect(groups.count == 2)
        let demo = try #require(groups.first { $0.name == "Lẩu thứ Sáu" })
        #expect(demo.memberList.count == 5)
        #expect(demo.me?.name == "An")
        let expense = try #require(demo.expenseList.first)
        #expect(expense.total == 767_270)
        #expect(expense.payload.shares.values.reduce(0, +) == 767_270)
    }

    @Test func ledgerCollapsesHouseholdsAndSimplifies() throws {
        let container = try container()
        SampleData.seed(in: container.mainContext)
        let demo = try #require(try container.mainContext.fetch(FetchDescriptor<SplitGroup>()).first { $0.name == "Lẩu thứ Sáu" })
        let ledger = GroupLedger(group: demo)
        #expect(ledger.memberBalances.values.reduce(0, +) == 0)
        // An and Bình are one household unit: 4 units -> 3 debtors pay Chi.
        #expect(ledger.unitBalances.count == 4)
        let transfers = ledger.transfers
        #expect(transfers.count == 3)
        let chi = try #require(demo.memberList.first { $0.name == "Chi" })
        #expect(transfers.allSatisfy { $0.to == chi.id })
        #expect(ledger.name(ofUnit: try #require(demo.me?.household?.id)) == "An & Bình")
    }

    @Test func draftSavesSharesThatSumToTotalAndRebuilds() throws {
        let container = try container()
        let group = SplitGroup(name: "T")
        container.mainContext.insert(group)
        for (index, name) in ["A", "B", "C"].enumerated() {
            let member = Member(name: name, hueIndex: index, isMe: index == 0)
            member.group = group
        }
        let draft = ExpenseDraft(people: ExpenseDraft.people(of: group), currency: .vnd, payerID: try #require(group.me?.id))
        draft.title = "Cafe"
        draft.amount = 100_000
        #expect(draft.canSave)
        let expense = Expense(title: "", total: 0)
        container.mainContext.insert(expense)
        expense.group = group
        draft.apply(to: expense)
        #expect(expense.total == 100_000)
        #expect(expense.payload.shares.values.reduce(0, +) == 100_000)
        let reopened = ExpenseDraft(editing: expense, people: ExpenseDraft.people(of: group), currency: .vnd)
        #expect(reopened.amount == 100_000)
        #expect(reopened.canSave)
    }

    @Test func draftRejectsUnbalancedMultiPayer() {
        let people = (0..<2).map { ExpenseDraft.Person(id: UUID(), name: "P\($0)", hue: $0, weight: 1) }
        let draft = ExpenseDraft(people: people, currency: .vnd, payerID: people[0].id)
        draft.title = "x"
        draft.amount = 100
        draft.multiPayer = true
        draft.paidAmounts = [people[0].id: 60]
        #expect(!draft.canSave)
        draft.paidAmounts[people[1].id] = 40
        #expect(draft.canSave)
    }

    @Test func deepLinkParsesAddExpense() throws {
        let id = UUID()
        let url = try #require(URL(string: "splitbill://add?group=\(id.uuidString)"))
        #expect(DeepLinkCenter.action(for: url) == .addExpense(group: id))
        #expect(DeepLinkCenter.action(for: try #require(URL(string: "https://example.com"))) == nil)
    }
}
