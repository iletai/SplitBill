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

    // MARK: Real bill: GYU SACHI (iPOS), photographed 2026-11-30. Lines are the exact Vision output.

    static let gyuSachi = [
        "GYU SACHI", "404 Nguyễn Tri Phương, Đà Năng", "Tel:096 46 96465", "Bàn: PHIẾU TẠM TINH",
        "KHU B - B0З SL khách: 6", "Ngày: 19/11/2026 T.Ngân: Thu Ngân 1", "Số HĐ: Phục vụ: THẢO MY-PV",
        "Giờ vào: 19:24 Giờ ra: 19/11/2026 21:18", "Tên món SL Đ. Giá • VAT T. Tiền",
        "BUFFET 389K 4 389 000 8% 1 680 480", "Cocacola 2 25 000 10% 55 000",
        "Thành tiên: 1 735 480", "Chiết khấu tiền mặt : 420 120", "Tổng Tiền Thanh Toán : 1 315 360",
        "Lưu ý : Hóa đơn chỉ xuất trong ngày!!", "Xin quý khách vui lòng cung cấp Voucher trước", "khi thanh toán",
        "Xin cám ơn và hẹn gặp lại !", "Phần mềm iPOS www.iPOSDaNang.vn Tel: 07 0708 0708"
    ]

    @Test func gyuSachiBill() {
        let parsed = ReceiptParser.parse(lines: Self.gyuSachi)
        #expect(parsed.items.map(\.name) == ["BUFFET 389K", "Cocacola"])
        #expect(parsed.items.map(\.quantity) == [4, 2])
        #expect(parsed.items.map(\.price) == [dec("1680480"), dec("55000")])
        #expect(parsed.subtotal == dec("1735480"))
        #expect(parsed.charges == [Charge(kind: .discount, value: .fixed(420120))])
        #expect(parsed.printedTotal == dec("1315360"))
    }

    @Test func spaceGroupedThousands() {
        #expect(ReceiptParser.parse(lines: ["Phở bò 2 65 000 130 000", "Tổng cộng 130 000"]).items.first?.price == dec("130000"))
        #expect(ReceiptParser.parse(lines: ["Lẩu 1 489 000"]).items.first?.price == dec("489000"))
    }

    @Test func europeanAndNegativeAmounts() {
        #expect(ReceiptParser.amount("1.234,56") == dec("1234.56"))
        #expect(ReceiptParser.amount("1,234.56") == dec("1234.56"))
        let parsed = ReceiptParser.parse(lines: ["Pasta 12,50", "Promo -2,00", "Total 10,50"])
        #expect(parsed.items.count == 1)
        #expect(parsed.charges == [Charge(kind: .discount, value: .fixed(2))])
        #expect(parsed.printedTotal == dec("10.50"))
    }

    @Test func currencySymbolsAndSuggestedTipAreHandled() {
        let parsed = ReceiptParser.parse(lines: [
            "Burger $14.00", "2 Fries $7.00", "Subtotal $21.00", "Tax 8.25% $1.73", "Tip 18% $3.78",
            "Suggested tip 18% $3.78 20% $4.20 22% $4.62", "Total $26.51"
        ])
        #expect(parsed.items.map(\.name) == ["Burger", "Fries"])
        #expect(parsed.items[1].quantity == 2)
        #expect(parsed.charges.count == 2)
        #expect(parsed.printedTotal == dec("26.51"))
    }

    @Test func paymentLinesAreNotItems() {
        let parsed = ReceiptParser.parse(lines: ["Sữa tươi 18 000", "Tổng tiền 18 000", "Tiền khách đưa 20 000", "Tiền thừa 2 000", "Cash 20.00", "Change 2.00"])
        #expect(parsed.items.map(\.name) == ["Sữa tươi"])
        #expect(parsed.printedTotal == dec("18000"))
    }

    // MARK: Layouts found with rendered receipts (Vision OCR of rotated, noisy images)

    @Test func vatIncludedNoteIsInformationOnly() {
        let parsed = ReceiptParser.parse(lines: ["2 x Fish & Chips £26.00", "Subtotal £26.00", "Service charge 12.5% £3.25", "Total £29.25", "VAT 20% included £4.88"])
        #expect(parsed.charges == [Charge(kind: .service, value: .percent(12.5))])
        #expect(parsed.printedTotal == dec("29.25"))
    }

    @Test func amountPayableIsTheTotalAndMerchandiseTotalIsTheSubtotal() {
        let parsed = ReceiptParser.parse(lines: ["Cơm tấm 2 45,000 90,000", "Trà đá 4 5,000 20,000", "Tổng tiền hàng: 110,000", "Giảm giá: 10,000", "Khách cần trả: 100,000", "Tiền khách đưa: 150,000"])
        #expect(parsed.items.count == 2)
        #expect(parsed.subtotal == dec("110000"))
        #expect(parsed.charges == [Charge(kind: .discount, value: .fixed(10000))])
        #expect(parsed.printedTotal == dec("100000"))
    }

    @Test func twoLineSupermarketItems() {
        let parsed = ReceiptParser.parse(lines: ["Sữa tươi TH 1L", "2 x 32.500 65.000", "Bánh mì sandwich", "1 x 18.000 18.000", "TỔNG TIỀN: 83.000"])
        #expect(parsed.items.map(\.name) == ["Sữa tươi TH 1L", "Bánh mì sandwich"])
        #expect(parsed.items.map(\.quantity) == [2, 1])
        #expect(parsed.items.map(\.price) == [dec("65000"), dec("18000")])
    }

    @Test func germanAndFrenchKeywords() {
        let de = ReceiptParser.parse(lines: ["2 Cappuccino 7,60 EUR", "Zwischensumme 7,60 EUR", "MwSt 19% 1,44 EUR", "Gesamt 9,04 EUR"])
        #expect(de.items.count == 1)
        #expect(de.subtotal == dec("7.60"))
        #expect(de.charges == [Charge(kind: .tax, value: .percent(19))])
        #expect(de.printedTotal == dec("9.04"))
        let fr = ReceiptParser.parse(lines: ["1 Café 2,50", "Sous-total 2,50", "TVA 10% 0,25", "Pourboire 0,50", "Total TTC 2,75"])
        #expect(fr.items.count == 1)
        #expect(fr.charges.count == 2)
        #expect(fr.printedTotal == dec("2.75"))
    }

    @Test func toppingPlusSignIsDropped() {
        #expect(ReceiptParser.parse(lines: ["+ Thạch Cà Phê 10,000"]).items.first?.name == "Thạch Cà Phê")
    }

    @Test func inclusiveTaxIsNotAddedTwice() {
        let de = ReceiptParser.parse(lines: ["2 Cappuccino 7,60 EUR", "1 Apfelstrudel 4,90 EUR", "Zwischensumme 12,50 EUR", "MwSt 19% 2,00 EUR", "Total 12,50 EUR"])
        #expect(de.charges.isEmpty)
        let us = ReceiptParser.parse(lines: ["Burger $10.00", "Subtotal $10.00", "Tax 10% $1.00", "Total $11.00"])
        #expect(us.charges == [Charge(kind: .tax, value: .percent(10))])
    }

    /// Exact Vision rows of rendered, tilted receipts before deskew: labels and values on separate rows, values above labels.
    @Test func splitRowsFromTiltedPhotos() {
        let uk = ReceiptParser.parse(lines: ["2 x Fish & Chips £26.00", "1 x Sticky Toffee Pudding £6.50", "Subtotal", "£43.50", "Service charge 12.5% £5.44", "Total", "£48.94", "VAT 20% included", "£8.16", "Card ending 4242"])
        #expect(uk.items.count == 2)
        #expect(uk.subtotal == dec("43.50"))
        #expect(uk.charges == [Charge(kind: .service, value: .percent(12.5))])
        #expect(uk.printedTotal == dec("48.94"))
        let vn = ReceiptParser.parse(lines: ["Sữa tươi TH 1L", "2 x 32.500 65.000", "Nước suôi Aquafina", "3 x 6.000 18.000", "TỔNG TIỀN : 83.000", "200.000", "Tiền mặt :", "99.000", "Tiền thừa:", "Điểm tích lũy: 101"])
        #expect(vn.items.map(\.price) == [dec("65000"), dec("18000")])
        #expect(vn.printedTotal == dec("83000"))
    }
}
