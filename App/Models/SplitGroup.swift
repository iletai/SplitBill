import Foundation
import SplitBillCore
import SwiftData

// CloudKit-compatible shape: every property optional or defaulted, no .unique, optional relationships,
// no .deny delete rules. Complex config lives in `Data?` JSON so the schema stays flat.

@Model
final class SplitGroup {
    var id = UUID()
    var name = ""
    var emoji = ""
    var coverIndex = 0
    var currencyCode = "VND"
    var createdAt = Date()
    var simplifyDebts = true
    /// Set once the group is shared through a sync backend.
    var isShared = false
    var inviteCode = ""
    @Relationship(deleteRule: .cascade, inverse: \Member.group) var members: [Member]?
    @Relationship(deleteRule: .cascade, inverse: \Household.group) var households: [Household]?
    @Relationship(deleteRule: .cascade, inverse: \Expense.group) var expenses: [Expense]?
    @Relationship(deleteRule: .cascade, inverse: \Payment.group) var payments: [Payment]?

    init(name: String, emoji: String = "", coverIndex: Int = 0, currencyCode: String = "VND") {
        self.name = name
        self.emoji = emoji
        self.coverIndex = coverIndex
        self.currencyCode = currencyCode
    }
}

@Model
final class Member {
    var id = UUID()
    var name = ""
    var hueIndex = 0
    /// Household weight: 1 = one adult share, 2 = a couple counted as two, 0.5 = child.
    var weight: Decimal = 1
    var isMe = false
    /// "Remove, keep history": hidden from the roster and pickers, but expenses and balances still resolve the name.
    var isArchived = false
    var bankBIN = ""
    var bankAccount = ""
    var bankHolder = ""
    var group: SplitGroup?
    var household: Household?

    init(name: String, hueIndex: Int = 0, weight: Decimal = 1, isMe: Bool = false) {
        self.name = name
        self.hueIndex = hueIndex
        self.weight = weight
        self.isMe = isMe
    }
}

@Model
final class Household {
    var id = UUID()
    var name = ""
    var group: SplitGroup?
    @Relationship(deleteRule: .nullify, inverse: \Member.household) var members: [Member]?

    init(name: String) {
        self.name = name
    }
}

@Model
final class Payment {
    var id = UUID()
    /// Member ids (the payer and payee persons; households are resolved at display time).
    var fromID = UUID()
    var toID = UUID()
    var amount: Decimal = 0
    var date = Date()
    var group: SplitGroup?

    init(from: UUID, to: UUID, amount: Decimal, date: Date = Date()) {
        self.fromID = from
        self.toID = to
        self.amount = amount
        self.date = date
    }
}

@Model
final class Expense {
    var id = UUID()
    var title = ""
    var total: Decimal = 0
    var date = Date()
    var categoryRaw: String = ExpenseCategory.food.rawValue
    var note = ""
    var modeRaw = SplitMode.equal.rawValue
    /// JSON of `ExpensePayload`.
    var payloadData: Data?
    var updatedAt = Date()
    @Attribute(.externalStorage) var receiptData: Data?
    var group: SplitGroup?

    init(title: String, total: Decimal, date: Date = Date()) {
        self.title = title
        self.total = total
        self.date = date
    }
}

enum ExpenseCategory: String, CaseIterable, Sendable {
    case food, drinks, transport, stay, shopping, other

    var titleKey: String { "ex.cat.\(rawValue)" }

    var symbol: String {
        switch self {
        case .food: "fork.knife"
        case .drinks: "cup.and.saucer.fill"
        case .transport: "car.fill"
        case .stay: "bed.double.fill"
        case .shopping: "bag.fill"
        case .other: "square.grid.2x2.fill"
        }
    }
}

/// Everything needed to rebuild an expense's split. Shares are snapshotted at save time.
struct ExpensePayload: Codable, Sendable {
    var paid: [UUID: Decimal] = [:]
    var shares: [UUID: Decimal] = [:]
    var values: [UUID: Decimal] = [:]
    var participants: [Participant] = []
    var items: [ReceiptLine] = []
    var charges: [Charge] = []
    /// Rounding step the bill was split with (nil = exact, also for bills saved before rounding existed).
    var roundingStep: Decimal?
}

extension ExpensePayload {
    var personIDs: Set<UUID> {
        var ids = Set(paid.keys).union(shares.keys).union(values.keys).union(participants.map(\.id))
        for line in items { ids.formUnion(line.assignees.keys) }
        return ids
    }

    /// Moves everything `source` has in this payload onto `target`; amounts add up when both were in it.
    func merging(_ source: UUID, into target: UUID) -> ExpensePayload {
        func fold(_ map: [UUID: Decimal]) -> [UUID: Decimal] {
            var result = map
            if let moved = result.removeValue(forKey: source) { result[target, default: 0] += moved }
            return result
        }
        var copy = self
        copy.paid = fold(paid)
        copy.shares = fold(shares)
        copy.values = fold(values)
        copy.items = items.map { line in
            var line = line
            line.assignees = fold(line.assignees)
            return line
        }
        var seen = Set<UUID>()
        copy.participants = participants.map { Participant(id: $0.id == source ? target : $0.id, weight: $0.weight) }
            .filter { seen.insert($0.id).inserted }
        return copy
    }
}

extension Expense {
    var payload: ExpensePayload {
        get { payloadData.flatMap { try? JSONDecoder().decode(ExpensePayload.self, from: $0) } ?? ExpensePayload() }
        set { payloadData = try? JSONEncoder().encode(newValue) }
    }

    var mode: SplitMode { SplitMode(rawValue: modeRaw) ?? .equal }
    var category: ExpenseCategory { ExpenseCategory(rawValue: categoryRaw) ?? .other }
}

extension SplitGroup {
    var currency: Currency { Currency.forCode(currencyCode) }
    var memberList: [Member] { (members ?? []).filter { !$0.isArchived }.sorted { ($0.isMe ? 0 : 1, $0.name) < ($1.isMe ? 0 : 1, $1.name) } }
    var expenseList: [Expense] { (expenses ?? []).sorted { $0.date > $1.date } }
    var me: Member? { members?.first { $0.isMe } }

    func member(_ id: UUID) -> Member? { members?.first { $0.id == id } }

    /// People that saved expenses or payments point at; removing one would leave a ghost id in the balances.
    var referencedMemberIDs: Set<UUID> {
        var ids = Set<UUID>()
        for expense in expenses ?? [] { ids.formUnion(expense.payload.personIDs) }
        for payment in payments ?? [] { ids.formUnion([payment.fromID, payment.toID]) }
        return ids
    }

    func isReferenced(_ member: Member) -> Bool { referencedMemberIDs.contains(member.id) }

    /// Case- and diacritic-insensitive ("Đạt" = "dat"); removed members do not block their name.
    func hasMember(named name: String) -> Bool {
        let key = Self.nameKey(name)
        return memberList.contains { Self.nameKey($0.name) == key }
    }

    /// Expenses are stored as plain amounts, so switching currency afterwards would silently reprice them.
    var isCurrencyLocked: Bool { !(expenses ?? []).isEmpty }

    private static func nameKey(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespaces).lowercased().replacingOccurrences(of: "đ", with: "d")
            .folding(options: .diacriticInsensitive, locale: nil)
    }
}
