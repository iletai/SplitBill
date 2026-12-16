import Foundation
import SplitBillCore
import SwiftData
import Testing
@testable import SplitBill

@MainActor
struct GroupLogicTests {
    private func container() throws -> ModelContainer {
        try ModelContainer(for: AppContainer.schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    private func makeGroup(in context: ModelContext) -> (SplitGroup, [Member]) {
        let group = SplitGroup(name: "Trip")
        context.insert(group)
        let members = ["An", "Bình", "Chi"].enumerated().map { index, name -> Member in
            let member = Member(name: name, hueIndex: index, isMe: index == 0)
            member.group = group
            return member
        }
        return (group, members)
    }

    private func addExpense(_ group: SplitGroup, paidBy payer: Member, sharedWith people: [Member], in context: ModelContext) {
        let draft = ExpenseDraft(people: ExpenseDraft.people(of: group), currency: .vnd, payerID: payer.id)
        draft.title = "Dinner"
        draft.amount = 300_000
        draft.included = Set(people.map(\.id))
        let expense = Expense(title: "", total: 0)
        context.insert(expense)
        expense.group = group
        draft.apply(to: expense)
    }

    @Test func memberWithExpensesCannotBeRemoved() throws {
        let container = try container()   // the context does not keep its container alive
        let context = container.mainContext
        let (group, members) = makeGroup(in: context)
        addExpense(group, paidBy: members[0], sharedWith: [members[0], members[1]], in: context)
        #expect(!group.canRemove(members[0]))   // me
        #expect(!group.canRemove(members[1]))   // owes a share
        #expect(group.canRemove(members[2]))    // not part of any expense
    }

    @Test func payerOnlyAndPaymentPartiesCannotBeRemoved() throws {
        let container = try container()   // the context does not keep its container alive
        let context = container.mainContext
        let (group, members) = makeGroup(in: context)
        context.insert(Payment(from: members[2].id, to: members[0].id, amount: 10_000))
        let payment = try #require(try context.fetch(FetchDescriptor<Payment>()).first)
        payment.group = group
        #expect(!group.canRemove(members[2]))
        #expect(group.canRemove(members[1]))
    }

    @Test func memberNamesAreUniqueIgnoringCaseAndDiacritics() throws {
        let container = try container()   // the context does not keep its container alive
        let context = container.mainContext
        let (group, _) = makeGroup(in: context)
        #expect(group.hasMember(named: " binh "))
        #expect(group.hasMember(named: "CHI"))
        #expect(!group.hasMember(named: "Dũng"))
    }

    @Test func currencyIsLockedOnceExpensesExist() throws {
        let container = try container()   // the context does not keep its container alive
        let context = container.mainContext
        let (group, members) = makeGroup(in: context)
        #expect(!group.isCurrencyLocked)
        addExpense(group, paidBy: members[0], sharedWith: members, in: context)
        #expect(group.isCurrencyLocked)
    }

    @Test func editingAnExpenseKeepsTheWeightsItWasSavedWith() throws {
        let container = try container()   // the context does not keep its container alive
        let context = container.mainContext
        let (group, members) = makeGroup(in: context)
        members[1].weight = 2
        addExpense(group, paidBy: members[0], sharedWith: members, in: context)
        let expense = try #require(group.expenseList.first)
        let before = expense.payload.shares
        members[1].weight = 1   // household changed later; the old bill must not be re-split
        let draft = ExpenseDraft(editing: expense, people: ExpenseDraft.people(of: group), currency: .vnd)
        #expect(draft.result.shares == before)
    }

    @Test func syncAppliesRenamesWeightsAndHouseholdsOfExistingMembers() throws {
        let container = try container()   // the context does not keep its container alive
        let context = container.mainContext
        let (group, members) = makeGroup(in: context)
        var remote = SyncMapper.snapshot(of: group)
        let household = HouseholdDTO(id: UUID(), name: "An & Bình")
        remote.group.households = [household]
        remote.group.members = remote.group.members.map { dto in
            var dto = dto
            if dto.id == members[1].id { dto.name = "Bình Nguyễn"; dto.weight = 2; dto.householdID = household.id }
            return dto
        }
        remote.group.emoji = "🍲"
        SyncMapper.apply(remote, to: group, in: context)
        #expect(members[1].name == "Bình Nguyễn")
        #expect(members[1].weight == 2)
        #expect(members[1].household?.name == "An & Bình")
        #expect(group.emoji == "🍲")
        #expect(group.memberList.count == 3)
    }

    @Test func syncSurvivesDuplicateRecordsInTheRemoteDocument() throws {
        let container = try container()   // the context does not keep its container alive
        let context = container.mainContext
        let (group, _) = makeGroup(in: context)
        var remote = SyncMapper.snapshot(of: group)
        let household = HouseholdDTO(id: UUID(), name: "H")
        remote.group.households = [household, household]
        remote.group.members += remote.group.members
        SyncMapper.apply(remote, to: group, in: context)
        SyncMapper.apply(remote, to: group, in: context)
        #expect(group.memberList.count == 3)
        #expect((group.households ?? []).count == 1)
    }
}
