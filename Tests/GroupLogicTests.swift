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

    @Test func removingAMemberWithHistoryArchivesThemAndKeepsTheName() throws {
        let container = try container()
        let context = container.mainContext
        let (group, members) = makeGroup(in: context)
        addExpense(group, paidBy: members[0], sharedWith: [members[0], members[1]], in: context)
        group.remove(members[1], context: context)   // owes a share -> archived, not deleted
        group.remove(members[2], context: context)   // in no expense -> deleted
        group.remove(members[0], context: context)   // me can never be removed
        #expect(group.memberList.map(\.name) == ["An"])
        #expect(group.member(members[1].id)?.isArchived == true)
        #expect(group.member(members[2].id) == nil)
        let ledger = GroupLedger(group: group)
        #expect(ledger.name(ofUnit: members[1].id) == "Bình")
        #expect(ledger.memberBalances.values.reduce(0, +) == 0)
        #expect(!group.hasMember(named: "Bình"))   // the name is free again
    }

    @Test func archivedMemberStillResolvesWhenEditingTheOldExpense() throws {
        let container = try container()
        let context = container.mainContext
        let (group, members) = makeGroup(in: context)
        addExpense(group, paidBy: members[0], sharedWith: [members[0], members[1]], in: context)
        group.remove(members[1], context: context)
        let expense = try #require(group.expenseList.first)
        let people = ExpenseDraft.people(of: group, keeping: expense.payload.personIDs)
        #expect(Set(people.map(\.name)) == ["An", "Bình", "Chi"])   // Bình is archived but kept for this expense
        #expect(ExpenseDraft(editing: expense, people: people, currency: .vnd).result.shares == expense.payload.shares)
    }

    @Test func mergingTransfersEverythingAndKeepsBalancesConsistent() throws {
        let container = try container()
        let context = container.mainContext
        let (group, members) = makeGroup(in: context)
        let (an, binh, chi) = (members[0], members[1], members[2])
        addExpense(group, paidBy: an, sharedWith: members, in: context)
        addExpense(group, paidBy: binh, sharedWith: [an, binh], in: context)
        let payment = Payment(from: chi.id, to: an.id, amount: 20_000)
        context.insert(payment)
        payment.group = group
        let before = GroupLedger(group: group).memberBalances
        group.merge(chi, into: binh, context: context)   // Chi is the same person as Bình
        let after = GroupLedger(group: group).memberBalances
        #expect(group.member(chi.id) == nil)
        #expect(after[binh.id] == (before[binh.id] ?? 0) + (before[chi.id] ?? 0))
        #expect(after[an.id] == before[an.id])
        #expect(after.values.reduce(0, +) == 0)
        #expect(Set(group.referencedMemberIDs).isSubset(of: Set(group.memberList.map(\.id))))
    }

    @Test func mergingDropsPaymentsBetweenTheTwoMerged() throws {
        let container = try container()
        let context = container.mainContext
        let (group, members) = makeGroup(in: context)
        let payment = Payment(from: members[1].id, to: members[2].id, amount: 5_000)
        context.insert(payment)
        payment.group = group
        group.merge(members[2], into: members[1], context: context)
        #expect((group.payments ?? []).isEmpty)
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
