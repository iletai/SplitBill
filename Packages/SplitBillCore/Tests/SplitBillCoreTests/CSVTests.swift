import Testing
@testable import SplitBillCore

struct CSVTests {
    @Test func quotesCommasQuotesAndNewlines() {
        let csv = CSV.encode(rows: [["a", "b,c", "d\"e", "f\ng"]])
        #expect(csv == "a,\"b,c\",\"d\"\"e\",\"f\ng\"\r\n")
    }

    @Test func guardsAgainstSpreadsheetFormulaInjection() {
        #expect(CSV.encode(rows: [["=SUM(A1)", "+1", "-1", "@x", "ok"]]) == "'=SUM(A1),'+1,'-1,'@x,ok\r\n")
    }
}
