import Foundation
import Testing
@testable import SplitBillCore

/// The "uneven split" fixes: per-order fees shared equally, rounding to 1.000 đ with the leftover on the payer.
struct FairSplitTests {
    private let ids = (1...4).map(person)

    private func request(_ items: [ReceiptLine], _ charges: [Charge], step: Decimal? = nil, target: PersonID? = nil) -> SplitRequest {
        SplitRequest(currency: .vnd, mode: .items, participants: ids.map { Participant(id: $0) }, items: items, charges: charges,
                     roundingStep: step, roundingTarget: target)
    }

    @Test func deliveryFeeIsSharedEquallyNotByWhatYouAte() {
        // One person ordered a big meal, three ordered drinks; delivery 20.000 is per order, so 5.000 each.
        let items = [ReceiptLine(name: "Cơm", price: 200_000, assignees: [ids[0]: 1]),
                     ReceiptLine(name: "Trà", price: 20_000, assignees: [ids[1]: 1]),
                     ReceiptLine(name: "Trà", price: 20_000, assignees: [ids[2]: 1]),
                     ReceiptLine(name: "Trà", price: 20_000, assignees: [ids[3]: 1])]
        let result = SplitEngine.compute(request(items, [Charge(kind: .shipping, value: .fixed(20_000))]))
        #expect(result.shares[ids[0]] == dec("205000"))
        #expect(result.shares[ids[1]] == dec("25000"))
        #expect(sum(result.shares.values) == dec("280000"))
        #expect(result.isValid)
    }

    @Test func deliveryDiscountFollowsTheDeliveryAndFoodDiscountFollowsTheFood() {
        let items = [ReceiptLine(name: "A", price: 300_000, assignees: [ids[0]: 1]),
                     ReceiptLine(name: "B", price: 100_000, assignees: [ids[1]: 1])]
        let charges = [Charge(kind: .shipping, value: .fixed(20_000)), Charge(kind: .discount, value: .fixed(20_000), allocation: .equal),
                       Charge(kind: .discount, value: .fixed(40_000))]
        let two = SplitRequest(currency: .vnd, mode: .items, participants: ids.prefix(2).map { Participant(id: $0) }, items: items, charges: charges)
        let result = SplitEngine.compute(two)
        // Free delivery cancels out; the 40.000 food discount is 30.000 / 10.000.
        #expect(result.shares[ids[0]] == dec("270000"))
        #expect(result.shares[ids[1]] == dec("90000"))
    }

    @Test func vatOnServiceIsProportional() {
        let items = [ReceiptLine(name: "A", price: 600_000, assignees: [ids[0]: 1]),
                     ReceiptLine(name: "B", price: 400_000, assignees: [ids[1]: 1])]
        let charges = [Charge(kind: .service, value: .fixed(50_000)), Charge(kind: .tax, value: .fixed(84_000))]
        let two = SplitRequest(currency: .vnd, mode: .items, participants: ids.prefix(2).map { Participant(id: $0) }, items: items, charges: charges)
        let result = SplitEngine.compute(two)
        #expect(result.shares[ids[0]] == dec("680400"))
        #expect(result.shares[ids[1]] == dec("453600"))
    }

    @Test func roundsToThousandsAndThePayerTakesTheLeftover() {
        let items = [ReceiptLine(name: "Lẩu", price: 1_350_490, assignees: Dictionary(uniqueKeysWithValues: ids.map { ($0, Decimal(1)) }))]
        let result = SplitEngine.compute(request(items, [], step: 1000, target: ids[0]))
        #expect(result.shares[ids[1]] == dec("338000"))
        #expect(result.shares[ids[2]] == dec("338000"))
        #expect(result.shares[ids[3]] == dec("338000"))
        #expect(result.shares[ids[0]] == dec("336490"))
        #expect(sum(result.shares.values) == dec("1350490"))
    }

    @Test func roundingWithoutAPayerStillSumsExactly() {
        let equal = SplitRequest(total: 1_000_000, currency: .vnd, mode: .equal, participants: (1...3).map { Participant(id: person($0)) },
                                 roundingStep: 1000)
        let result = SplitEngine.compute(equal)
        #expect(sum(result.shares.values) == dec("1000000"))
        #expect(result.shares.values.filter { $0 == dec("333000") }.count == 2)
        #expect(result.shares.values.contains(dec("334000")))
    }

    @Test func roundingWorksForEveryMode() {
        var rng = SeededRNG(seed: 42)
        for _ in 0..<200 {
            let total = Decimal(Int.random(in: 10_000...5_000_000, using: &rng))
            let people = (1...Int.random(in: 2...8, using: &rng)).map { Participant(id: person($0)) }
            let target = people[Int.random(in: 0..<people.count, using: &rng)].id
            for mode in [SplitMode.equal, .shares] {
                let values = Dictionary(uniqueKeysWithValues: people.map { ($0.id, Decimal(Int.random(in: 1...3, using: &rng))) })
                let result = SplitEngine.compute(SplitRequest(total: total, currency: .vnd, mode: mode, participants: people, values: values,
                                                              roundingStep: 1000, roundingTarget: target))
                #expect(sum(result.shares.values) == total)
                for (id, share) in result.shares where id != target {
                    #expect(share / 1000 == (share / 1000).rounded0)
                }
            }
        }
    }

    @Test func oldSavedChargesKeepTheirSplit() throws {
        // A charge saved before `allocation` existed decodes with nil and keeps the kind's default.
        let json = Data(#"{"kind":"tax","value":{"percent":{"_0":8}}}"#.utf8)
        let charge = try JSONDecoder().decode(Charge.self, from: json)
        #expect(charge.allocation == nil)
        #expect(charge.effectiveAllocation == .proportional)
    }
}

private extension Decimal {
    var rounded0: Decimal {
        var value = self
        var result = Decimal()
        NSDecimalRound(&result, &value, 0, .plain)
        return result
    }
}
