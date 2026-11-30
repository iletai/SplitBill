import Foundation
import Testing
@testable import SplitBillCore

struct DebtsTests {
    private func entry(paid: [Int: Decimal], owed: [Int: Decimal]) -> LedgerEntry {
        LedgerEntry(paid: Dictionary(uniqueKeysWithValues: paid.map { (person($0.key), $0.value) }),
                    owed: Dictionary(uniqueKeysWithValues: owed.map { (person($0.key), $0.value) }))
    }

    @Test func balancesNetPaidMinusOwedAndSumToZero() {
        let entries = [entry(paid: [3: 767270], owed: [1: 153454, 2: 153454, 3: 153454, 4: 153454, 5: 153454])]
        let balances = Ledger.balances(entries: entries)
        #expect(balances[person(3)] == dec("613816"))
        #expect(balances[person(1)] == dec("-153454"))
        #expect(sum(balances.values) == 0)
    }

    @Test func settlementsReduceBalances() {
        let entries = [entry(paid: [3: 300], owed: [1: 150, 3: 150])]
        let settle = Transfer(from: person(1), to: person(3), amount: 150)
        let balances = Ledger.balances(entries: entries, settlements: [settle])
        #expect(balances.values.allSatisfy { $0 == 0 })
    }

    @Test func simplifyReducesTransfersAndKeepsNets() {
        // A owes B 10, B owes C 10: pairwise 2 transfers, simplified 1.
        let balances: [UUID: Decimal] = [person(1): -10, person(2): 0, person(3): 10]
        let transfers = Debts.simplify(balances: balances)
        #expect(transfers == [Transfer(from: person(1), to: person(3), amount: 10)])
    }

    @Test func simplifyInvariants() {
        let balances: [UUID: Decimal] = [person(1): 50, person(2): -20, person(3): -30, person(4): 70, person(5): -70]
        let transfers = Debts.simplify(balances: balances)
        #expect(transfers.count <= balances.count - 1)
        #expect(transfers.allSatisfy { $0.amount > 0 && $0.from != $0.to })
        var net = balances
        for transfer in transfers {
            net[transfer.from, default: 0] += transfer.amount
            net[transfer.to, default: 0] -= transfer.amount
        }
        #expect(net.values.allSatisfy { $0 == 0 })
    }

    @Test func simplifyOfAllZeroIsEmpty() {
        #expect(Debts.simplify(balances: [person(1): 0, person(2): 0]).isEmpty)
    }

    @Test func pairwiseKeepsDebtsBetweenPeopleWhoShared() {
        let entries = [entry(paid: [2: 20], owed: [1: 10, 2: 10]),   // A owes B 10
                       entry(paid: [3: 20], owed: [2: 10, 3: 10])]   // B owes C 10
        let pairs = Debts.pairwise(entries: entries)
        #expect(pairs.count == 2)
        #expect(pairs.contains(Transfer(from: person(1), to: person(2), amount: 10)))
        #expect(pairs.contains(Transfer(from: person(2), to: person(3), amount: 10)))
    }

    @Test func pairwiseNetsOpposingDebts() {
        let entries = [entry(paid: [2: 20], owed: [1: 15, 2: 5]),   // A owes B 15
                       entry(paid: [1: 10], owed: [1: 5, 2: 5])]    // B owes A 5
        let pairs = Debts.pairwise(entries: entries)
        #expect(pairs == [Transfer(from: person(1), to: person(2), amount: 10)])
    }

    @Test func pairwiseMultiPayerSplitsDebtProportionally() {
        // A and B paid 60/40 of 100, C consumed all: C owes A 60 and B 40.
        let entries = [entry(paid: [1: 60, 2: 40], owed: [3: 100])]
        let pairs = Debts.pairwise(entries: entries)
        #expect(pairs.contains(Transfer(from: person(3), to: person(1), amount: 60)))
        #expect(pairs.contains(Transfer(from: person(3), to: person(2), amount: 40)))
    }

    @Test func pairwiseSettlementReducesDebt() {
        let entries = [entry(paid: [2: 20], owed: [1: 20])]
        let after = Debts.pairwise(entries: entries,
                                   settlements: [Transfer(from: person(1), to: person(2), amount: 20)])
        #expect(after.isEmpty)
    }

    @Test func householdCollapsesBeforeSimplify() {
        // 1 and 2 are one household (unit = person(1)): their opposite balances cancel.
        let balances: [UUID: Decimal] = [person(1): -30, person(2): 30, person(3): -10, person(4): 10]
        let unit: (UUID) -> UUID = { $0 == person(2) ? person(1) : $0 }
        let transfers = Debts.simplify(balances: Households.collapse(balances, unitOf: unit))
        #expect(transfers == [Transfer(from: person(3), to: person(4), amount: 10)])
    }

    @Test func pairwiseCanCollapseHouseholds() {
        let entries = [entry(paid: [3: 90], owed: [1: 30, 2: 30, 3: 30])]
        let unit: (UUID) -> UUID = { $0 == person(2) ? person(1) : $0 }
        let pairs = Debts.pairwise(entries: entries, unitOf: unit)
        #expect(pairs == [Transfer(from: person(1), to: person(3), amount: 60)])
    }
}
