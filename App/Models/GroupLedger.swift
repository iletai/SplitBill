import Foundation
import SplitBillCore

/// Balances and settle-up suggestions for one group, derived from its expenses and payments.
struct GroupLedger {
    let currency: Currency
    let entries: [LedgerEntry]
    let settlements: [Transfer]
    let unitOf: @Sendable (UUID) -> UUID
    let unitNames: [UUID: String]
    let simplify: Bool

    init(group: SplitGroup) {
        currency = group.currency
        entries = (group.expenses ?? []).map { LedgerEntry(paid: $0.payload.paid, owed: $0.payload.shares) }
        settlements = (group.payments ?? []).map { Transfer(from: $0.fromID, to: $0.toID, amount: $0.amount) }
        simplify = group.simplifyDebts
        var map: [UUID: UUID] = [:]
        var names: [UUID: String] = [:]
        for member in group.members ?? [] {
            let unit = member.household?.id ?? member.id
            map[member.id] = unit
            names[unit] = member.household?.name ?? member.name
        }
        let lookup = map
        unitOf = { lookup[$0] ?? $0 }
        unitNames = names
    }

    /// Net per member (positive = is owed).
    var memberBalances: [UUID: Decimal] { Ledger.balances(entries: entries, settlements: settlements) }

    /// Net per household unit (singles are their own unit).
    var unitBalances: [UUID: Decimal] { Households.collapse(memberBalances, unitOf: unitOf) }

    /// Who pays whom: simplified over units, or pairwise between people who actually shared expenses.
    var transfers: [Transfer] {
        simplify
            ? Debts.simplify(balances: unitBalances)
            : Debts.pairwise(entries: entries, settlements: settlements, currency: currency, unitOf: unitOf)
    }

    func name(ofUnit id: UUID) -> String { unitNames[id] ?? "?" }
}
