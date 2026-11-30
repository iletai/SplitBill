import Testing
@testable import SplitBillCore

struct ReceiptParserTests {
    @Test func parsesVietnameseAmounts() {
        #expect(ReceiptParser.amount("289.000") == dec("289000"))
        #expect(ReceiptParser.amount("1.250.000đ") == dec("1250000"))
        #expect(ReceiptParser.amount("120,000 ₫") == dec("120000"))
        #expect(ReceiptParser.amount("12.50") == dec("12.50"))
        #expect(ReceiptParser.amount("abc") == nil)
    }

    @Test func parsesDemoReceipt() {
        let lines = [
            "NHÀ HÀNG LẨU", "Lẩu Thái 289.000", "Bò nhúng giấm 185.000", "Rau thập cẩm 65.000",
            "Bia Sài Gòn x6 120.000", "Trà đá x4 20.000",
            "Tạm tính 679.000", "VAT 8% 54.320", "Phí dịch vụ 5% 33.950", "Tổng cộng 767.270"
        ]
        let parsed = ReceiptParser.parse(lines: lines)
        #expect(parsed.items.count == 5)
        #expect(parsed.items[3].name == "Bia Sài Gòn")
        #expect(parsed.items[3].quantity == 6)
        #expect(parsed.items[3].price == dec("120000"))
        #expect(parsed.printedTotal == dec("767270"))
        #expect(parsed.subtotal == dec("679000"))
        #expect(parsed.charges.contains(Charge(kind: .tax, value: .percent(8))))
        #expect(parsed.charges.contains(Charge(kind: .service, value: .percent(5))))
    }

    @Test func fixedChargesAndDiscount() {
        let parsed = ReceiptParser.parse(lines: ["Coffee 45.000", "Giảm giá 5.000", "Tip 10.000", "Total 50.000"])
        #expect(parsed.items.count == 1)
        #expect(parsed.charges.contains(Charge(kind: .discount, value: .fixed(5000))))
        #expect(parsed.charges.contains(Charge(kind: .tip, value: .fixed(10000))))
        #expect(parsed.printedTotal == dec("50000"))
    }

    @Test func ignoresLinesWithoutPrice() {
        #expect(ReceiptParser.parse(lines: ["Welcome", "Thank you"]).items.isEmpty)
    }

    @Test func leadingQuantity() {
        let parsed = ReceiptParser.parse(lines: ["2 x Cà phê sữa 70.000"])
        #expect(parsed.items.first?.quantity == 2)
        #expect(parsed.items.first?.name == "Cà phê sữa")
    }
}
