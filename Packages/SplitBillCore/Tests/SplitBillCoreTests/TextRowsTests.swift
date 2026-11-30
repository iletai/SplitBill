import CoreGraphics
import Testing
@testable import SplitBillCore

struct TextRowsTests {
    @Test func joinsNameAndPriceOnTheSameRowTopToBottom() {
        let boxes = [
            TextBox(text: "289.000", rect: CGRect(x: 0.7, y: 0.80, width: 0.2, height: 0.03)),
            TextBox(text: "Lẩu Thái", rect: CGRect(x: 0.1, y: 0.801, width: 0.3, height: 0.03)),
            TextBox(text: "Rau thập cẩm 65.000", rect: CGRect(x: 0.1, y: 0.70, width: 0.8, height: 0.03)),
            TextBox(text: "QUÁN LẨU", rect: CGRect(x: 0.3, y: 0.95, width: 0.4, height: 0.04))
        ]
        #expect(TextRows.group(boxes) == ["QUÁN LẨU", "Lẩu Thái 289.000", "Rau thập cẩm 65.000"])
    }

    @Test func emptyInput() {
        #expect(TextRows.group([]).isEmpty)
    }
}
