import Foundation
import Testing
@testable import SplitBillCore

/// Numbers drawn in docs/design (split-breakdown, balances-explain, review-lowconf) must be what the engine computes.
struct DesignFixtureTests {
    @Test func breakdownShowsTheRoundingLeftover() {
        let names = ["An", "Bình", "Chi", "Dũng", "Em"]
        let ids = (1...5).map(person)
        let prices: [Decimal] = [180_000, 150_000, 143_000, 120_000, 86_000]
        let items = zip(ids, prices).map { ReceiptLine(name: "x", price: $1, assignees: [$0: 1]) }
        let request = SplitRequest(currency: .vnd, mode: .items, participants: ids.map { Participant(id: $0) }, items: items,
                                   charges: [Charge(kind: .tax, value: .percent(8)), Charge(kind: .service, value: .percent(5)),
                                             Charge(kind: .discount, value: .fixed(20_000))])
        let result = SplitEngine.compute(request)
        #expect(result.total == dec("747270"))
        #expect(ids.map { result.shares[$0] ?? 0 } == [dec("198098"), dec("165082"), dec("157378"), dec("132065"), dec("94647")])
        let breakdown = SplitEngine.breakdown(request)
        #expect(breakdown.items[ids[1]] == dec("150000"))
        #expect(breakdown.remainder == 3)
        #expect(breakdown.roundedUp.map { names[ids.firstIndex(of: $0) ?? 0] } == ["Bình", "Chi", "Em"])
    }

    @Test func breakdownHasNoRemainderWhenSharesAreWhole() {
        let ids = [person(1), person(2)]
        let items = ids.map { ReceiptLine(name: "x", price: 100_000, assignees: [$0: 1]) }
        let breakdown = SplitEngine.breakdown(SplitRequest(currency: .vnd, mode: .items, participants: ids.map { Participant(id: $0) }, items: items))
        #expect(breakdown.remainder == 0)
        #expect(breakdown.roundedUp.isEmpty)
    }

    @Test func simplifyExplanationExampleMatchesTheEngine() {
        // Đà Lạt 3N2Đ: hotel 900.000 (An), fuel 300.000 (Chi), dinner 600.000 (Dũng), each split equally by 3.
        let (an, chi, dung) = (person(1), person(2), person(3))
        func entry(_ payer: PersonID, _ total: Decimal) -> LedgerEntry {
            LedgerEntry(paid: [payer: total], owed: [an: total / 3, chi: total / 3, dung: total / 3])
        }
        let entries = [entry(an, 900_000), entry(chi, 300_000), entry(dung, 600_000)]
        #expect(Debts.pairwise(entries: entries).count == 3)
        let simple = Debts.simplify(balances: Ledger.balances(entries: entries))
        #expect(simple.count == 1)
        #expect(simple.first?.amount == 300_000)
    }

    @Test func parserFlagsRowsWhoseColumnsDoNotAddUp() {
        let parsed = ReceiptParser.parse(lines: ["Phở bò 65.000", "Cà phê sữa 2 35.000 70.000", "Bia Tiger 6 20.000 130.000", "x 45.000"])
        #expect(parsed.items.map(\.needsCheck) == [false, false, true, true])
    }
}
