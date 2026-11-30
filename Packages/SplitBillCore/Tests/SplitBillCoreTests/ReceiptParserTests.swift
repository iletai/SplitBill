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

    // MARK: Real-world receipt shapes (columns, wrapped names, noise, OCR without diacritics)

    @Test func columnReceiptQtyUnitTotal() {
        let parsed = ReceiptParser.parse(lines: [
            "STT Tên món SL Đơn giá Thành tiền",
            "Cà phê sữa 2 35.000 70.000",
            "Bia Tiger 6 20.000 120.000",
            "Tổng cộng 190.000"
        ])
        #expect(parsed.items.count == 2)
        #expect(parsed.items[0].name == "Cà phê sữa")
        #expect(parsed.items[0].quantity == 2)
        #expect(parsed.items[0].price == dec("70000"))
        #expect(parsed.items[1].name == "Bia Tiger")
        #expect(parsed.items[1].quantity == 6)
        #expect(parsed.items[1].price == dec("120000"))
        #expect(parsed.printedTotal == dec("190000"))
    }

    @Test func qtyAndTotalOnly() {
        let parsed = ReceiptParser.parse(lines: ["Trà đá 4 20.000"])
        #expect(parsed.items.first?.name == "Trà đá")
        #expect(parsed.items.first?.quantity == 4)
        #expect(parsed.items.first?.price == dec("20000"))
    }

    @Test func wrappedItemNameJoinsNumberLine() {
        let parsed = ReceiptParser.parse(lines: ["Lẩu hải sản đặc biệt cho 4 người", "1 489.000", "Tổng cộng 489.000"])
        #expect(parsed.items.count == 1)
        #expect(parsed.items[0].name == "Lẩu hải sản đặc biệt cho 4 người")
        #expect(parsed.items[0].price == dec("489000"))
    }

    @Test func ignoresHeaderNoiseAndSmallNumbers() {
        let parsed = ReceiptParser.parse(lines: [
            "Bàn 12", "Hóa đơn số 004512", "Ngày 30.11.2026 20:15", "MST 0312345678", "ĐT 028 3822 1234",
            "Phở bò 65.000", "Tổng cộng 65.000"
        ])
        #expect(parsed.items.map(\.name) == ["Phở bò"])
    }

    @Test func keywordsMatchWholeWordsOnly() {
        let parsed = ReceiptParser.parse(lines: ["Tiptop Coffee 45.000", "Tổng hợp rau 30.000", "Taxi sữa 20.000", "Total 95.000"])
        #expect(parsed.items.count == 3)
        #expect(parsed.charges.isEmpty)
        #expect(parsed.printedTotal == dec("95000"))
    }

    @Test func columnHeaderThanhTienIsNotATotalWithoutAmount() {
        let parsed = ReceiptParser.parse(lines: ["Tên món Thành tiền", "Bún chả 55.000", "Thành tiền: 55.000"])
        #expect(parsed.items.count == 1)
        #expect(parsed.printedTotal == dec("55000"))
    }

    @Test func ocrWithoutDiacritics() {
        let parsed = ReceiptParser.parse(lines: ["Bun cha 55.000", "Tam tinh 55.000", "Phi dich vu 5% 2.750", "VAT 8% 4.400", "Tong cong 62.150"])
        #expect(parsed.items.count == 1)
        #expect(parsed.subtotal == dec("55000"))
        #expect(parsed.charges.contains(Charge(kind: .service, value: .percent(5))))
        #expect(parsed.printedTotal == dec("62150"))
    }

    @Test func englishDecimalReceipt() {
        let parsed = ReceiptParser.parse(lines: ["Latte 4.50", "Croissant 3.25", "Subtotal 7.75", "Tax 8% 0.62", "Total 8.37"])
        #expect(parsed.items.count == 2)
        #expect(parsed.items[0].price == dec("4.50"))
        #expect(parsed.printedTotal == dec("8.37"))
    }
}
