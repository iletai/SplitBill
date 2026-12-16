import Foundation
import Testing
@testable import SplitBillCore

/// Property-style checks over seeded random inputs: whatever the input, the money must add up exactly.
struct SplitPropertyTests {
    private func randomWeights(_ rng: inout SeededRNG, count: Int) -> [Decimal] {
        let pool: [Decimal] = [0, 0.5, 1, 1, 1.5, 2, 3, 7]
        return (0..<count).map { _ in pool[Int.random(in: 0..<pool.count, using: &rng)] }
    }

    @Test func allocatorAlwaysSumsToRoundedTotal() {
        var rng = SeededRNG(seed: 1)
        for _ in 0..<500 {
            let weights = randomWeights(&rng, count: Int.random(in: 1...9, using: &rng))
            let total = Decimal(Int.random(in: 0...5_000_000, using: &rng))
            let parts = Allocator.allocate(total, weights: weights, currency: .vnd)
            #expect(parts.count == weights.count)
            #expect(parts.allSatisfy { $0 >= 0 && $0 == Currency.vnd.round($0) })
            #expect(sum(parts) == (weights.contains { $0 > 0 } ? total : 0))
            for (part, weight) in zip(parts, weights) where weight == 0 { #expect(part == 0) }
        }
    }

    @Test func allocatorSumsExactlyForCents() {
        var rng = SeededRNG(seed: 2)
        for _ in 0..<300 {
            let weights = randomWeights(&rng, count: Int.random(in: 1...7, using: &rng)).map { $0 + 1 }
            let total = Decimal(Int.random(in: 1...900_000, using: &rng)) / 100
            #expect(sum(Allocator.allocate(total, weights: weights, currency: .usd)) == total)
        }
    }

    @Test func shareIsNeverFarFromTheExactProportion() {
        var rng = SeededRNG(seed: 3)
        for _ in 0..<300 {
            let weights = randomWeights(&rng, count: Int.random(in: 2...8, using: &rng)).map { $0 + 1 }
            let total = Decimal(Int.random(in: 1...3_000_000, using: &rng))
            let parts = Allocator.allocate(total, weights: weights, currency: .vnd)
            for (part, weight) in zip(parts, weights) {
                #expect(abs(part - total * weight / sum(weights)) < 1)
            }
        }
    }

    @Test func everyModeSplitsToTheTotal() {
        var rng = SeededRNG(seed: 4)
        for _ in 0..<300 {
            let count = Int.random(in: 1...8, using: &rng)
            let ids = (1...count).map(person)
            let participants = zip(ids, randomWeights(&rng, count: count)).map { Participant(id: $0, weight: $1 + 0.5) }
            let total = Decimal(Int.random(in: 1000...4_000_000, using: &rng))
            let weights = randomWeights(&rng, count: count).map { $0 + 1 }
            let values = Dictionary(uniqueKeysWithValues: zip(ids, weights))
            for mode in [SplitMode.equal, .shares] {
                let result = SplitEngine.compute(SplitRequest(total: total, currency: .vnd, mode: mode, participants: participants, values: values))
                #expect(sum(result.shares.values) == total)
                #expect(result.isValid)
            }
            let percentValues = Dictionary(uniqueKeysWithValues: zip(ids, Allocator.allocate(100, weights: weights, currency: .vnd)))
            let byPercent = SplitEngine.compute(SplitRequest(total: total, currency: .vnd, mode: .percent, participants: participants, values: percentValues))
            #expect(byPercent.isValid)
            #expect(sum(byPercent.shares.values) == total)
        }
    }

    @Test func itemsModeSumsToGrandTotalWithChargesAndSharedItems() {
        var rng = SeededRNG(seed: 5)
        for _ in 0..<300 {
            let count = Int.random(in: 1...6, using: &rng)
            let ids = (1...count).map(person)
            let items = (0..<Int.random(in: 1...8, using: &rng)).map { _ -> ReceiptLine in
                let sharers = ids.filter { _ in Bool.random(using: &rng) }
                let chosen = sharers.isEmpty ? [ids[0]] : sharers
                let price = Decimal(Int.random(in: 1...400, using: &rng) * 1000 + Int.random(in: 0...999, using: &rng))
                let assignees = Dictionary(uniqueKeysWithValues: chosen.map { ($0, Decimal(Int.random(in: 1...3, using: &rng))) })
                return ReceiptLine(name: "i", price: price, assignees: assignees)
            }
            let discount = Decimal(Int.random(in: 0...20, using: &rng) * 1000)
            let charges = [Charge(kind: .tax, value: .percent(8)), Charge(kind: .service, value: .percent(5)),
                           Charge(kind: .discount, value: .fixed(discount))]
            let result = SplitEngine.compute(SplitRequest(currency: .vnd, mode: .items, participants: ids.map { Participant(id: $0) },
                                                          items: items, charges: charges))
            #expect(result.isValid)
            #expect(result.remaining == 0)
            #expect(sum(result.shares.values) == result.total)
            #expect(result.shares.values.allSatisfy { $0 >= 0 })
        }
    }

    @Test func discountLargerThanSubtotalNeverCreatesNegativeShares() {
        let a = person(1)
        let b = person(2)
        let items = [ReceiptLine(name: "x", price: 50_000, assignees: [a: 1]), ReceiptLine(name: "y", price: 30_000, assignees: [b: 1])]
        let result = SplitEngine.compute(SplitRequest(currency: .vnd, mode: .items, participants: [Participant(id: a), Participant(id: b)],
                                                      items: items, charges: [Charge(kind: .discount, value: .fixed(500_000))]))
        #expect(result.total == 0)
        #expect(result.shares.values.allSatisfy { $0 == 0 })
        #expect(result.isValid)
    }

    @Test func discountPercentOver100IsCappedAtTheSubtotal() {
        let a = person(1)
        let result = SplitEngine.compute(SplitRequest(currency: .vnd, mode: .items, participants: [Participant(id: a)],
                                                      items: [ReceiptLine(name: "x", price: 80_000, assignees: [a: 1])],
                                                      charges: [Charge(kind: .discount, value: .percent(150))]))
        #expect(result.total == 0)
    }

    @Test func fixedChargeOnZeroPricedItemsIsStillSplitBetweenAssignees() {
        let a = person(1)
        let b = person(2)
        let result = SplitEngine.compute(SplitRequest(currency: .vnd, mode: .items, participants: [Participant(id: a), Participant(id: b)],
                                                      items: [ReceiptLine(name: "free", price: 0, assignees: [a: 1, b: 1])],
                                                      charges: [Charge(kind: .tip, value: .fixed(10_000))]))
        #expect(sum(result.shares.values) == 10_000)
        #expect(result.remaining == 0)
    }

    @Test func duplicateParticipantsDoNotCrashAndCountOnce() {
        let a = person(1)
        let b = person(2)
        for mode in SplitMode.allCases {
            let result = SplitEngine.compute(SplitRequest(total: 100_000, currency: .vnd, mode: mode,
                                                          participants: [Participant(id: a), Participant(id: b), Participant(id: a)],
                                                          values: [a: 1, b: 1], items: [ReceiptLine(name: "x", price: 100_000, assignees: [a: 1, b: 1])]))
            #expect(result.shares.count == 2)
        }
        let equal = SplitEngine.compute(SplitRequest(total: 100_000, currency: .vnd, mode: .equal,
                                                     participants: [Participant(id: a), Participant(id: b), Participant(id: a)]))
        #expect(equal.shares[a] == 50_000)
    }

    @Test func zeroTotalGivesZeroSharesAndNoIssues() {
        let result = SplitEngine.compute(SplitRequest(total: 0, currency: .vnd, mode: .equal, participants: [Participant(id: person(1)), Participant(id: person(2))]))
        #expect(result.isValid)
        #expect(sum(result.shares.values) == 0)
    }
}
