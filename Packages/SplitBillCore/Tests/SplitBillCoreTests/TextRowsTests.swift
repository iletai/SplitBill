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

    @Test func deskewAlignsRowsOfATiltedPhoto() {
        // Baseline tilted by 0.1 rad through the image centre of a 1000x1000 photo: label left/lower, value right/higher.
        let label = TextBox(text: "Subtotal", rect: CGRect(x: 0.15, y: 0.4549, width: 0.1, height: 0.03))
        let value = TextBox(text: "£43.50", rect: CGRect(x: 0.75, y: 0.5151, width: 0.1, height: 0.03))
        #expect(TextRows.group([label, value]).count == 2)
        let straightened = TextRows.deskew([label, value], angle: 0.1, imageSize: CGSize(width: 1000, height: 1000))
        #expect(TextRows.group(straightened) == ["Subtotal £43.50"])
    }

    @Test func medianAngleIgnoresOutliers() {
        #expect(TextRows.medianAngle([0.1, 0.11, 0.9]) == 0.11)
        #expect(TextRows.medianAngle([]) == 0)
    }
}
