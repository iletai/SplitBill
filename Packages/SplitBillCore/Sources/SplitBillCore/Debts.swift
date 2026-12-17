import Foundation

/// `from` pays `to` this amount.
public struct Transfer: Hashable, Sendable, Codable {
    public var from: PersonID
    public var to: PersonID
    public var amount: Decimal

    public init(from: PersonID, to: PersonID, amount: Decimal) {
        self.from = from
        self.to = to
        self.amount = amount
    }
}

/// What each person paid and owes for one expense (multi-payer supported).
public struct LedgerEntry: Sendable, Codable {
    public var paid: [PersonID: Decimal]
    public var owed: [PersonID: Decimal]

    public init(paid: [PersonID: Decimal], owed: [PersonID: Decimal]) {
        self.paid = paid
        self.owed = owed
    }
}

public enum Ledger {
    /// Positive = is owed money, negative = owes. A settlement moves `from` up and `to` down.
    public static func balances(entries: [LedgerEntry], settlements: [Transfer] = []) -> [PersonID: Decimal] {
        var result: [PersonID: Decimal] = [:]
        for entry in entries {
            for (id, amount) in entry.paid { result[id, default: 0] += amount }
            for (id, amount) in entry.owed { result[id, default: 0] -= amount }
        }
        for transfer in settlements {
            result[transfer.from, default: 0] += transfer.amount
            result[transfer.to, default: 0] -= transfer.amount
        }
        return result
    }
}

public enum Households {
    /// Merges members into their household unit (`unitOf` returns the unit id; identity for singles).
    public static func collapse(_ balances: [PersonID: Decimal], unitOf: (PersonID) -> PersonID) -> [PersonID: Decimal] {
        var result: [PersonID: Decimal] = [:]
        for (id, amount) in balances { result[unitOf(id), default: 0] += amount }
        return result
    }
}

public enum Debts {
    /// Settle-up with the fewest transfers: the balances are split into the most zero-sum groups (each group settles
    /// itself in size-1 transfers), found exactly for up to `exactLimit` non-zero balances.
    /// shortcut: above the limit the whole set is one group settled greedily (still at most n-1 transfers).
    public static func simplify(balances: [PersonID: Decimal]) -> [Transfer] {
        let people = balances.filter { $0.value != 0 }.sorted { $0.key.uuidString < $1.key.uuidString }
        guard !people.isEmpty else { return [] }
        let groups = people.count <= exactLimit ? zeroSumGroups(people.map(\.value)) : [Array(people.indices)]
        return groups.flatMap { settle(group: $0.map { people[$0] }) }
    }

    private static let exactLimit = 12

    /// Partitions indices into the maximum number of groups whose balances sum to zero (the whole set sums to zero).
    private static func zeroSumGroups(_ values: [Decimal]) -> [[Int]] {
        let full = (1 << values.count) - 1
        var sums = [Decimal](repeating: 0, count: full + 1)
        for mask in 1...full { sums[mask] = sums[mask & (mask - 1)] + values[mask.trailingZeroBitCount] }
        guard sums[full] == 0 else { return [Array(values.indices)] }
        var best = [Int](repeating: 0, count: full + 1)
        var pick = [Int](repeating: 0, count: full + 1)
        for mask in 1...full where sums[mask] == 0 {
            let low = mask & -mask
            var sub = mask
            while sub > 0 {
                if sub & low != 0, sums[sub] == 0, best[mask ^ sub] + 1 > best[mask] { best[mask] = best[mask ^ sub] + 1; pick[mask] = sub }
                sub = (sub - 1) & mask
            }
        }
        var groups: [[Int]] = []
        var rest = full
        while rest > 0 {
            let sub = pick[rest]
            groups.append(values.indices.filter { sub & (1 << $0) != 0 })
            rest ^= sub
        }
        return groups
    }

    /// Greedy inside one zero-sum group: biggest debtor pays biggest creditor.
    private static func settle(group: [(key: PersonID, value: Decimal)]) -> [Transfer] {
        var creditors = group.filter { $0.value > 0 }.map { ($0.key, $0.value) }
        var debtors = group.filter { $0.value < 0 }.map { ($0.key, -$0.value) }
        let order: ((PersonID, Decimal), (PersonID, Decimal)) -> Bool = {
            $0.1 != $1.1 ? $0.1 > $1.1 : $0.0.uuidString < $1.0.uuidString
        }
        var transfers: [Transfer] = []
        while !creditors.isEmpty, !debtors.isEmpty {
            creditors.sort(by: order)
            debtors.sort(by: order)
            let amount = min(creditors[0].1, debtors[0].1)
            transfers.append(Transfer(from: debtors[0].0, to: creditors[0].0, amount: amount))
            creditors[0].1 -= amount
            debtors[0].1 -= amount
            if creditors[0].1 == 0 { creditors.removeFirst() }
            if debtors[0].1 == 0 { debtors.removeFirst() }
        }
        return transfers
    }

    /// Debts kept between the people who actually shared expenses, opposing debts netted per pair.
    /// Per expense each net debtor owes the net creditors in proportion to what they are owed.
    public static func pairwise(entries: [LedgerEntry], settlements: [Transfer] = [],
                                currency: Currency = .vnd, unitOf: (PersonID) -> PersonID = { $0 }) -> [Transfer] {
        var owes: [Pair: Decimal] = [:]
        for entry in entries {
            let net = Households.collapse(Ledger.balances(entries: [entry]), unitOf: unitOf)
            let creditors = net.filter { $0.value > 0 }.sorted { $0.key.uuidString < $1.key.uuidString }
            let debtors = net.filter { $0.value < 0 }.sorted { $0.key.uuidString < $1.key.uuidString }
            for debtor in debtors {
                let parts = Allocator.allocate(-debtor.value, weights: creditors.map(\.value), currency: currency)
                for (creditor, part) in zip(creditors, parts) where part > 0 {
                    owes[Pair(from: debtor.key, to: creditor.key), default: 0] += part
                }
            }
        }
        for settlement in settlements {
            owes[Pair(from: unitOf(settlement.from), to: unitOf(settlement.to)), default: 0] -= settlement.amount
        }
        var result: [Transfer] = []
        for (pair, amount) in owes {
            let opposite = owes[Pair(from: pair.to, to: pair.from)] ?? 0
            let net = amount - opposite
            if net > 0 { result.append(Transfer(from: pair.from, to: pair.to, amount: net)) }
        }
        return result.sorted { ($0.from.uuidString, $0.to.uuidString) < ($1.from.uuidString, $1.to.uuidString) }
    }

    private struct Pair: Hashable {
        let from: PersonID
        let to: PersonID
    }
}
