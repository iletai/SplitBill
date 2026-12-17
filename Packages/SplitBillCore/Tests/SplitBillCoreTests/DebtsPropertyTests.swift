import Foundation
import Testing
@testable import SplitBillCore

struct DebtsPropertyTests {
    /// Transfers needed at best: the non-zero balances split into the most zero-sum groups, (size - 1) transfers each.
    private func minimalTransferCount(_ values: [Decimal]) -> Int {
        let n = values.count
        guard n > 0 else { return 0 }
        var subsetSum = [Decimal](repeating: 0, count: 1 << n)
        for mask in 1..<(1 << n) { subsetSum[mask] = subsetSum[mask & (mask - 1)] + values[mask.trailingZeroBitCount] }
        var groups = [Int](repeating: 0, count: 1 << n)
        for mask in 1..<(1 << n) {
            var sub = mask
            while sub > 0 {
                if subsetSum[sub] == 0 { groups[mask] = max(groups[mask], groups[mask ^ sub] + 1) }
                sub = (sub - 1) & mask
            }
        }
        return n - groups[(1 << n) - 1]
    }

    private func randomBalances(_ rng: inout SeededRNG, count: Int) -> [PersonID: Decimal] {
        var values = (1..<count).map { _ in Decimal(Int.random(in: -6...6, using: &rng) * 1000) }
        values.append(-sum(values))
        return Dictionary(uniqueKeysWithValues: zip((1...count).map(person), values))
    }

    @Test func simplifyPreservesNetsAndUsesTheMinimumTransfers() {
        var rng = SeededRNG(seed: 11)
        for _ in 0..<400 {
            let balances = randomBalances(&rng, count: Int.random(in: 2...9, using: &rng))
            let transfers = Debts.simplify(balances: balances)
            var net = balances
            for transfer in transfers {
                #expect(transfer.amount > 0)
                #expect(transfer.from != transfer.to)
                net[transfer.from, default: 0] += transfer.amount
                net[transfer.to, default: 0] -= transfer.amount
            }
            #expect(net.values.allSatisfy { $0 == 0 })
            #expect(transfers.count == minimalTransferCount(balances.values.filter { $0 != 0 }))
        }
    }

    @Test func pairwiseTransfersClearEveryBalance() {
        var rng = SeededRNG(seed: 12)
        for _ in 0..<200 {
            let ids = (1...Int.random(in: 2...6, using: &rng)).map(person)
            let entries = (0..<Int.random(in: 1...6, using: &rng)).map { _ -> LedgerEntry in
                let total = Decimal(Int.random(in: 1...900, using: &rng) * 1000 + Int.random(in: 0...999, using: &rng))
                let payer = ids[Int.random(in: 0..<ids.count, using: &rng)]
                let weights = ids.map { _ in Decimal(Int.random(in: 0...3, using: &rng)) }
                let shares = Allocator.allocate(total, weights: weights, currency: .vnd)
                let owed = sum(shares) == 0 ? [payer: total] : Dictionary(uniqueKeysWithValues: zip(ids, shares))
                return LedgerEntry(paid: [payer: total], owed: owed)
            }
            let pairwise = Debts.pairwise(entries: entries)
            #expect(pairwise.allSatisfy { $0.amount > 0 && $0.from != $0.to })
            var net = Ledger.balances(entries: entries)
            for transfer in pairwise {
                net[transfer.from, default: 0] += transfer.amount
                net[transfer.to, default: 0] -= transfer.amount
            }
            #expect(net.values.allSatisfy { $0 == 0 })
        }
    }
}
