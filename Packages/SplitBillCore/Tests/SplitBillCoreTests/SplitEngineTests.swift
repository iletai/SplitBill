import Foundation
import Testing
@testable import SplitBillCore

/// Demo bill from docs/design/strings.md: 679.000 subtotal + 8 % VAT + 5 % service = 767.270.
struct SplitEngineTests {
    private let people = (1...5).map(person)

    private func demoLines(assign: [[Int]]) -> [ReceiptLine] {
        let prices = ["289000", "185000", "65000", "120000", "20000"]
        return prices.enumerated().map { index, price in
            ReceiptLine(name: "item\(index)", price: dec(price),
                        assignees: Dictionary(uniqueKeysWithValues: assign[index].map { (person($0), Decimal(1)) }))
        }
    }

    private let demoCharges = [
        Charge(kind: .tax, value: .percent(8)),
        Charge(kind: .service, value: .percent(5))
    ]

    @Test func equalSplitWithHouseholdWeights() {
        // Household "An & Binh" = weight 2, others 1 each -> 767.270 over 6 shares.
        let request = SplitRequest(
            total: dec("767270"), currency: .vnd, mode: .equal,
            participants: [Participant(id: person(1), weight: 2)] + people.dropFirst().map { Participant(id: $0) })
        let result = SplitEngine.compute(request)
        #expect(result.isValid)
        #expect(sum(result.shares.values) == dec("767270"))
        // Exact 255.756,67 / 127.878,33: the two leftover dong go to the largest remainders (An&Binh, then first tie).
        #expect(result.shares[person(1)] == dec("255757"))
        #expect(result.shares[person(2)] == dec("127879"))
        #expect(result.shares[person(3)] == dec("127878"))
    }

    @Test func equalSplitOfAReceiptTotalGivesTheLeftoverToTheFirstPeople() {
        let three = SplitEngine.compute(SplitRequest(
            total: dec("131560"), currency: .vnd, mode: .equal, participants: (1...3).map { Participant(id: person($0)) }))
        #expect([1, 2, 3].map { three.shares[person($0)] } == [dec("43854"), dec("43853"), dec("43853")])
        // A child counts half a share: 767.270 over 4.5 shares.
        let weights = [1, 1, 1, 1].map { _ in Decimal(1) } + [dec("0.5")]
        let household = SplitEngine.compute(SplitRequest(
            total: dec("767270"), currency: .vnd, mode: .equal,
            participants: zip(1...5, weights).map { Participant(id: person($0), weight: $1) }))
        #expect((1...5).map { household.shares[person($0)] } == [dec("170505"), dec("170505"), dec("170504"), dec("170504"), dec("85252")])
    }

    @Test func itemsModeDistributesTaxAndServiceProportionally() {
        let lines = demoLines(assign: [[1, 2, 3, 4], [1, 3, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5], [1, 2, 3, 4, 5]])
        let result = SplitEngine.compute(SplitRequest(
            currency: .vnd, mode: .items, participants: people.map { Participant(id: $0) },
            items: lines, charges: demoCharges))
        #expect(result.total == dec("767270"))
        #expect(sum(result.shares.values) == dec("767270"))
        #expect(result.remaining == 0)
        #expect(result.isValid)
        // A and C had the same items, so they pay the same (modulo the 1 dong leftover rule).
        #expect(abs((result.shares[person(1)] ?? 0) - (result.shares[person(3)] ?? 0)) <= 1)
        // E only ate shared 3 items + beer-less: strictly less than A.
        #expect((result.shares[person(5)] ?? 0) < (result.shares[person(1)] ?? 0))
    }

    @Test func itemsModeReportsUnassignedAndRemaining() {
        let lines = demoLines(assign: [[1, 2], [], [1], [1], [1]])
        let result = SplitEngine.compute(SplitRequest(
            currency: .vnd, mode: .items, participants: people.map { Participant(id: $0) },
            items: lines, charges: demoCharges))
        #expect(!result.isValid)
        #expect(result.issues.contains(.unassignedItems(count: 1)))
        #expect(result.remaining > 0)
        #expect(sum(result.shares.values) + result.remaining == result.total)
    }

    @Test func fixedTipAndDiscountAreIncluded() {
        let lines = [ReceiptLine(name: "a", price: dec("100000"), assignees: [person(1): 1]),
                     ReceiptLine(name: "b", price: dec("100000"), assignees: [person(2): 1])]
        let result = SplitEngine.compute(SplitRequest(
            currency: .vnd, mode: .items, participants: [Participant(id: person(1)), Participant(id: person(2))],
            items: lines,
            charges: [Charge(kind: .tip, value: .fixed(20000)), Charge(kind: .discount, value: .percent(10))]))
        // 200.000 + 20.000 - 20.000 = 200.000
        #expect(result.total == dec("200000"))
        #expect(result.shares[person(1)] == dec("100000"))
    }

    @Test func itemSplitAcrossPeopleByShares() {
        let line = ReceiptLine(name: "pizza", price: dec("100000"), assignees: [person(1): 2, person(2): 1])
        let result = SplitEngine.compute(SplitRequest(
            currency: .vnd, mode: .items, participants: [Participant(id: person(1)), Participant(id: person(2))],
            items: [line]))
        #expect(result.shares[person(1)] == dec("66667"))
        #expect(result.shares[person(2)] == dec("33333"))
    }

    @Test func percentMustTotalOneHundred() {
        let request = SplitRequest(total: dec("1000"), currency: .vnd, mode: .percent,
                                   participants: [Participant(id: person(1)), Participant(id: person(2))],
                                   values: [person(1): 60, person(2): 30])
        let result = SplitEngine.compute(request)
        #expect(!result.isValid)
        #expect(result.issues.contains(.percentTotal(dec("90"))))
        var fixed = request
        fixed.values[person(2)] = 40
        let ok = SplitEngine.compute(fixed)
        #expect(ok.isValid)
        #expect(ok.shares[person(1)] == dec("600"))
    }

    @Test func sharesModeUsesWeights() {
        let request = SplitRequest(total: dec("90000"), currency: .vnd, mode: .shares,
                                   participants: [Participant(id: person(1)), Participant(id: person(2))],
                                   values: [person(1): 2, person(2): 1])
        let result = SplitEngine.compute(request)
        #expect(result.shares[person(1)] == dec("60000"))
        #expect(result.shares[person(2)] == dec("30000"))
    }

    @Test func exactModeReportsRemaining() {
        let request = SplitRequest(total: dec("100000"), currency: .vnd, mode: .exact,
                                   participants: [Participant(id: person(1)), Participant(id: person(2))],
                                   values: [person(1): 40000, person(2): 50000])
        let result = SplitEngine.compute(request)
        #expect(!result.isValid)
        #expect(result.remaining == dec("10000"))
        #expect(result.issues.contains(.exactRemaining(dec("10000"))))
    }

    @Test func usdEqualSplitKeepsCents() {
        let request = SplitRequest(total: dec("10.01"), currency: .usd, mode: .equal,
                                   participants: (1...3).map { Participant(id: person($0)) })
        let result = SplitEngine.compute(request)
        #expect(sum(result.shares.values) == dec("10.01"))
        #expect(result.shares[person(1)] == dec("3.34"))
    }

    @Test func emptyParticipantsIsInvalid() {
        let result = SplitEngine.compute(SplitRequest(total: 100, currency: .vnd, mode: .equal, participants: []))
        #expect(!result.isValid)
    }
}
