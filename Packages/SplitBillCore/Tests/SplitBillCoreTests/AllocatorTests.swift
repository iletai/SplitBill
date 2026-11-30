import Testing
@testable import SplitBillCore

struct AllocatorTests {
    @Test func equalSplitOfVNDGivesLargestRemainderToEarliest() {
        let shares = Allocator.allocate(dec("100"), weights: [1, 1, 1], currency: .vnd)
        #expect(shares == [dec("34"), dec("33"), dec("33")])
    }

    @Test func sharesAlwaysSumToTotal() {
        let total = dec("767270")
        let shares = Allocator.allocate(total, weights: [dec("2"), dec("1"), dec("1.5"), dec("1"), dec("0.5")], currency: .vnd)
        #expect(sum(shares) == total)
        #expect(shares.allSatisfy { $0 >= 0 })
    }

    @Test func usdUsesTwoDecimals() {
        let shares = Allocator.allocate(dec("10.00"), weights: [1, 1, 1], currency: .usd)
        #expect(shares == [dec("3.34"), dec("3.33"), dec("3.33")])
        #expect(sum(shares) == dec("10.00"))
    }

    @Test func zeroWeightNeverReceivesLeftover() {
        let shares = Allocator.allocate(dec("10"), weights: [1, 0, 1, 1], currency: .vnd)
        #expect(shares[1] == 0)
        #expect(sum(shares) == dec("10"))
    }

    @Test func allZeroWeightsGiveZeros() {
        #expect(Allocator.allocate(dec("10"), weights: [0, 0], currency: .vnd) == [0, 0])
        #expect(Allocator.allocate(dec("10"), weights: [], currency: .vnd).isEmpty)
    }

    @Test func negativeTotalMirrorsPositive() {
        let shares = Allocator.allocate(dec("-100"), weights: [1, 1, 1], currency: .vnd)
        #expect(shares == [dec("-34"), dec("-33"), dec("-33")])
    }

    @Test func fractionalVNDTotalIsRoundedToWholeDong() {
        #expect(Currency.vnd.round(dec("1234.5")) == dec("1235"))
        #expect(Currency.vnd.fractionDigits == 0)
    }

    @Test func tieBreakIsStableByIndex() {
        let shares = Allocator.allocate(dec("2"), weights: [1, 1, 1, 1], currency: .vnd)
        #expect(shares == [1, 1, 0, 0])
    }
}
