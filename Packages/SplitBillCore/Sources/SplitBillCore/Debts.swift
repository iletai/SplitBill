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
    /// Greedy settle-up: biggest debtor pays biggest creditor. Never more than n-1 transfers, nets preserved.
    /// shortcut: not guaranteed globally minimal (that is NP-hard), fine for friend-group sizes.
    public static func simplify(balances: [PersonID: Decimal]) -> [Transfer] {
        var creditors = balances.filter { $0.value > 0 }.map { ($0.key, $0.value) }
        var debtors = balances.filter { $0.value < 0 }.map { ($0.key, -$0.value) }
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
