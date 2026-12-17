import Foundation
import SplitBillCore
import SwiftData

/// SwiftData <-> wire DTOs. `apply` only writes when something differs, so applying remote data never re-triggers a push.
@MainActor
enum SyncMapper {
    static func snapshot(of group: SplitGroup) -> RemoteGroup {
        let dto = GroupDTO(
            id: group.id, name: group.name, emoji: group.emoji, coverIndex: group.coverIndex, currencyCode: group.currencyCode,
            simplifyDebts: group.simplifyDebts,
            members: (group.members ?? []).sorted { $0.name < $1.name }.map {
                MemberDTO(id: $0.id, name: $0.name, hueIndex: $0.hueIndex, weight: $0.weight, isMe: $0.isMe,
                          householdID: $0.household?.id, isArchived: $0.isArchived)
            },
            households: (group.households ?? []).map { HouseholdDTO(id: $0.id, name: $0.name) },
            updatedAt: Date())
        let expenses = (group.expenses ?? []).map {
            ExpenseDTO(id: $0.id, title: $0.title, total: $0.total, date: $0.date, categoryRaw: $0.categoryRaw, note: $0.note,
                       modeRaw: $0.modeRaw, payload: $0.payloadData ?? Data(), updatedAt: $0.updatedAt)
        }
        let payments = (group.payments ?? []).map { PaymentDTO(id: $0.id, fromID: $0.fromID, toID: $0.toID, amount: $0.amount, date: $0.date) }
        return RemoteGroup(group: dto, expenses: expenses, payments: payments, inviteCode: group.inviteCode)
    }

    /// Creates the group on a joining device. The joiner is added as a new member flagged "me" by the caller.
    static func makeGroup(from remote: RemoteGroup, in context: ModelContext) -> SplitGroup {
        let dto = remote.group
        let group = SplitGroup(name: dto.name, emoji: dto.emoji, coverIndex: dto.coverIndex, currencyCode: dto.currencyCode)
        group.id = dto.id
        group.isShared = true
        group.inviteCode = remote.inviteCode
        context.insert(group)
        apply(remote, to: group, in: context)
        return group
    }

    static func apply(_ remote: RemoteGroup, to group: SplitGroup, in context: ModelContext) {
        let dto = remote.group
        if group.name != dto.name { group.name = dto.name }
        if group.simplifyDebts != dto.simplifyDebts { group.simplifyDebts = dto.simplifyDebts }
        if group.emoji != dto.emoji { group.emoji = dto.emoji }
        if group.coverIndex != dto.coverIndex { group.coverIndex = dto.coverIndex }
        applyPeople(dto, to: group)
        let merged = SyncMerge.merge(local: snapshot(of: group).expenses, remote: remote.expenses)
        let localExpenses = Dictionary((group.expenses ?? []).map { ($0.id, $0) }) { first, _ in first }
        for item in merged {
            let expense = localExpenses[item.id] ?? { () -> Expense in
                let new = Expense(title: item.title, total: item.total)
                new.id = item.id
                context.insert(new)
                new.group = group
                return new
            }()
            guard expense.updatedAt < item.updatedAt || localExpenses[item.id] == nil else { continue }
            expense.title = item.title
            expense.total = item.total
            expense.date = item.date
            expense.categoryRaw = item.categoryRaw
            expense.note = item.note
            expense.modeRaw = item.modeRaw
            expense.payloadData = item.payload
            expense.updatedAt = item.updatedAt
        }
        let knownPayments = Set((group.payments ?? []).map(\.id))
        for item in remote.payments where !knownPayments.contains(item.id) {
            let payment = Payment(from: item.fromID, to: item.toID, amount: item.amount, date: item.date)
            payment.id = item.id
            context.insert(payment)
            payment.group = group
        }
    }

    /// Households and members of the remote document: new ones are created, existing ones follow the remote values.
    private static func applyPeople(_ dto: GroupDTO, to group: SplitGroup) {
        // Remote documents are untrusted: duplicate ids must not trap.
        var households = Dictionary((group.households ?? []).map { ($0.id, $0) }) { first, _ in first }
        for item in dto.households {
            if let household = households[item.id] {
                if household.name != item.name { household.name = item.name }
                continue
            }
            let household = Household(name: item.name)
            household.id = item.id
            household.group = group
            households[item.id] = household
        }
        var members = Dictionary((group.members ?? []).map { ($0.id, $0) }) { first, _ in first }
        for item in dto.members {
            let member = members[item.id] ?? { () -> Member in
                let new = Member(name: item.name, hueIndex: item.hueIndex, weight: item.weight)
                new.id = item.id
                new.group = group
                members[item.id] = new
                return new
            }()
            if member.name != item.name { member.name = item.name }
            if member.hueIndex != item.hueIndex { member.hueIndex = item.hueIndex }
            if member.isArchived != item.isArchived { member.isArchived = item.isArchived }
            if member.weight != item.weight { member.weight = item.weight }
            let household = item.householdID.flatMap { households[$0] }
            if member.household?.id != household?.id { member.household = household }
        }
    }
}
