import Foundation

/// Wire format shared by every sync backend (one JSON document per record). Bank details are never synced.
public struct MemberDTO: Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var hueIndex: Int
    public var weight: Decimal
    /// Receiver-side flag is meaningless across devices; it is only used when creating a group locally.
    public var isMe: Bool
    public var householdID: UUID?
    /// Removed from the roster but kept so old expenses still show the name.
    public var isArchived: Bool

    public init(id: UUID, name: String, hueIndex: Int, weight: Decimal, isMe: Bool, householdID: UUID?, isArchived: Bool = false) {
        self.isArchived = isArchived
        self.id = id
        self.name = name
        self.hueIndex = hueIndex
        self.weight = weight
        self.isMe = isMe
        self.householdID = householdID
    }
}

extension MemberDTO {
    /// Documents written before `isArchived` existed have no such key.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        hueIndex = try container.decode(Int.self, forKey: .hueIndex)
        weight = try container.decode(Decimal.self, forKey: .weight)
        isMe = try container.decode(Bool.self, forKey: .isMe)
        householdID = try container.decodeIfPresent(UUID.self, forKey: .householdID)
        isArchived = try container.decodeIfPresent(Bool.self, forKey: .isArchived) ?? false
    }
}

public struct HouseholdDTO: Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String

    public init(id: UUID, name: String) {
        self.id = id
        self.name = name
    }
}

public struct ExpenseDTO: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var title: String
    public var total: Decimal
    public var date: Date
    public var categoryRaw: String
    public var note: String
    public var modeRaw: String
    /// JSON of the app's `ExpensePayload` (items, payers, shares).
    public var payload: Data
    public var updatedAt: Date

    public init(id: UUID, title: String, total: Decimal, date: Date, categoryRaw: String, note: String,
                modeRaw: String, payload: Data, updatedAt: Date) {
        self.id = id
        self.title = title
        self.total = total
        self.date = date
        self.categoryRaw = categoryRaw
        self.note = note
        self.modeRaw = modeRaw
        self.payload = payload
        self.updatedAt = updatedAt
    }
}

public struct PaymentDTO: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var fromID: UUID
    public var toID: UUID
    public var amount: Decimal
    public var date: Date

    public init(id: UUID, fromID: UUID, toID: UUID, amount: Decimal, date: Date) {
        self.id = id
        self.fromID = fromID
        self.toID = toID
        self.amount = amount
        self.date = date
    }
}

public struct GroupDTO: Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var emoji: String
    public var coverIndex: Int
    public var currencyCode: String
    public var simplifyDebts: Bool
    public var members: [MemberDTO]
    public var households: [HouseholdDTO]
    public var updatedAt: Date

    public init(id: UUID, name: String, emoji: String, coverIndex: Int, currencyCode: String, simplifyDebts: Bool,
                members: [MemberDTO], households: [HouseholdDTO], updatedAt: Date) {
        self.id = id
        self.name = name
        self.emoji = emoji
        self.coverIndex = coverIndex
        self.currencyCode = currencyCode
        self.simplifyDebts = simplifyDebts
        self.members = members
        self.households = households
        self.updatedAt = updatedAt
    }
}

public enum SyncMerge {
    /// Last-write-wins union by id. On equal timestamps the local copy wins.
    /// shortcut: deletions do not propagate (no tombstones); add them when delete-sync is needed.
    public static func merge(local: [ExpenseDTO], remote: [ExpenseDTO]) -> [ExpenseDTO] {
        var byID = Dictionary(local.map { ($0.id, $0) }) { first, _ in first }
        for item in remote where (byID[item.id]?.updatedAt ?? .distantPast) < item.updatedAt { byID[item.id] = item }
        return byID.values.sorted { $0.date > $1.date }
    }
}
