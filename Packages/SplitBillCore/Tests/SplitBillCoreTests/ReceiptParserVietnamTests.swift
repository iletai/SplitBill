import Testing
@testable import SplitBillCore

/// Vietnamese receipt shapes that used to be mis-read: "k" prices, service/payment/total wording, wrapped names.
struct ReceiptParserVietnamTests {
    @Test func kSuffixPrices() {
        let parsed = ReceiptParser.parse(lines: ["Cà phê sữa 45k", "Bạc xỉu 2 x 39K", "Tổng cộng 123k"])
        #expect(parsed.items.map(\.name) == ["Cà phê sữa", "Bạc xỉu"])
        #expect(parsed.items[0].price == dec("45000"))
        #expect(parsed.printedTotal == dec("123000"))
    }

    @Test func currencyMarkVariants() {
        let parsed = ReceiptParser.parse(lines: ["Phở bò 65.000đ", "Bún chả 55,000 ₫", "Trà đá 5.000 VND", "Cơm 45000đ", "Tổng cộng: 170.000 đ"])
        #expect(parsed.items.map(\.price) == [dec("65000"), dec("55000"), dec("5000"), dec("45000")])
        #expect(parsed.printedTotal == dec("170000"))
    }

    @Test func prefixedCurrencyMark() {
        let parsed = ReceiptParser.parse(lines: ["Phở bò đ65.000", "Bún chả ₫55,000", "Tổng cộng VND 120.000"])
        #expect(parsed.items.map(\.price) == [dec("65000"), dec("55000")])
        #expect(parsed.printedTotal == dec("120000"))
    }

    @Test func serviceFeeWordingIsACharge() {
        let parsed = ReceiptParser.parse(lines: ["Lẩu 500.000", "Phí phục vụ 10% 50.000", "Phụ thu 20.000", "Phí DV 5% 25.000", "Tổng cộng 595.000"])
        #expect(parsed.items.map(\.name) == ["Lẩu"])
        #expect(parsed.charges.filter { $0.kind == .service }.count == 3)
    }

    @Test func taxWordingIsACharge() {
        let parsed = ReceiptParser.parse(lines: ["Lẩu 500.000", "Thuế GTGT 8% 40.000", "Tổng cộng 540.000"])
        #expect(parsed.items.count == 1)
        #expect(parsed.charges == [Charge(kind: .tax, value: .percent(8))])
    }

    @Test func percentOnlyChargeKeepsThePercent() {
        let parsed = ReceiptParser.parse(lines: ["Lẩu 500.000", "VAT 8%", "Phí dịch vụ 5%", "Tổng cộng 565.000"])
        #expect(parsed.charges.contains(Charge(kind: .tax, value: .percent(8))))
        #expect(parsed.charges.contains(Charge(kind: .service, value: .percent(5))))
    }

    @Test func discountWordingIsADiscount() {
        let parsed = ReceiptParser.parse(lines: ["Lẩu 500.000", "Ưu đãi thành viên 10% 50.000", "Giảm 20.000", "Tổng cộng 430.000"])
        #expect(parsed.items.map(\.name) == ["Lẩu"])
        #expect(parsed.charges.filter { $0.kind == .discount }.count == 2)
    }

    @Test func totalWordingVariants() {
        for line in ["Tổng số tiền: 100.000", "Tổng giá trị: 100.000", "TỔNG BILL 100.000", "Thanh toán 100.000", "Tổng thanh toán 100.000"] {
            let parsed = ReceiptParser.parse(lines: ["Lẩu 100.000", line])
            #expect(parsed.items.count == 1, "\(line)")
            #expect(parsed.printedTotal == dec("100000"), "\(line)")
        }
    }

    @Test func paymentMethodLinesAreNotItems() {
        let parsed = ReceiptParser.parse(lines: ["Lẩu 100.000", "Tổng cộng 100.000", "Thanh toán bằng thẻ 100.000", "Chuyển khoản 100.000", "Thẻ ATM 100.000",
                                                 "Momo 100.000", "Hình thức TT: Tiền mặt 100.000"])
        #expect(parsed.items.map(\.name) == ["Lẩu"])
        #expect(parsed.printedTotal == dec("100000"))
    }

    @Test func roundingAndCountLinesAreNotItems() {
        let parsed = ReceiptParser.parse(lines: ["Lẩu 100.000", "Làm tròn 1.000", "Tổng SL: 2", "Tổng số lượng 1.200", "Địa chỉ 12 Lê Lợi 700000",
                                                 "STK 0123456789", "Tổng cộng 101.000"])
        #expect(parsed.items.map(\.name) == ["Lẩu"])
    }

    @Test func nameWrappedOverTwoLines() {
        let parsed = ReceiptParser.parse(lines: ["Lẩu hải sản đặc biệt", "cho 4 người", "1 489.000", "Phở bò 65.000"])
        #expect(parsed.items.map(\.name) == ["Lẩu hải sản đặc biệt cho 4 người", "Phở bò"])
        #expect(parsed.items.map(\.price) == [dec("489000"), dec("65000")])
    }

    @Test func headerLineBeforeWrappedItemStaysOutOfTheName() {
        let parsed = ReceiptParser.parse(lines: ["QUÁN NHẬU 79", "Lẩu hải sản đặc biệt", "1 489.000"])
        #expect(parsed.items.map(\.name) == ["Lẩu hải sản đặc biệt"])
    }

    @Test func quantityTimesUnitWithEqualsSign() {
        let parsed = ReceiptParser.parse(lines: ["Trà đá 4 x 5.000 = 20.000", "Bia 3x20.000 60.000"])
        #expect(parsed.items.map(\.price) == [dec("20000"), dec("60000")])
        #expect(parsed.items.map(\.quantity) == [4, 3])
    }

    @Test func grandTotalEqualToItemsIsKeptEvenWithInclusiveVATNote() {
        let parsed = ReceiptParser.parse(lines: ["Phở bò 65.000", "Bún chả 55.000", "Cộng tiền hàng 120.000", "VAT 8% 9.600", "Tổng thanh toán 129.600"])
        #expect(parsed.subtotal == dec("120000"))
        #expect(parsed.charges == [Charge(kind: .tax, value: .percent(8))])
        #expect(parsed.printedTotal == dec("129600"))
    }

    @Test func newKeywordsDoNotEatOrdinaryItems() {
        let parsed = ReceiptParser.parse(lines: ["Vitamin D 45.000", "The Burger 125.000", "Cà phê giảm đường 30.000", "Bank holiday set 99.000", "Tổng cộng 299.000"])
        #expect(parsed.items.map(\.name) == ["Vitamin D", "The Burger", "Cà phê giảm đường", "Bank holiday set"])
        #expect(parsed.charges.isEmpty)
    }

    @Test func millionSizedAmounts() {
        let parsed = ReceiptParser.parse(lines: ["Tiệc nướng 12.345.678", "Tổng cộng 12.345.678"])
        #expect(parsed.items.first?.price == dec("12345678"))
        #expect(ReceiptParser.amount("1.234.567") == dec("1234567"))
        #expect(ReceiptParser.amount("1,234,567đ") == dec("1234567"))
    }

    // MARK: Accuracy on photos without diacritics, English / mixed receipts

    @Test func totalWithVatNoteIsStillTheTotal() {
        let vi = ReceiptParser.parse(lines: ["Bia Saigon 2 20.000 40.000", "Tong cong ( da gom VAT ) 40.000"])
        #expect(vi.printedTotal == dec("40000"))
        let en = ReceiptParser.parse(lines: ["Fries 29,000", "Total (incl. VAT) 29,000"])
        #expect(en.printedTotal == dec("29000"))
        #expect(en.items.count == 1)
    }

    @Test func englishTotalWordings() {
        for label in ["Amount to pay", "Total due", "Bill total", "Payable", "Total Amount"] {
            let parsed = ReceiptParser.parse(lines: ["Grilled Salmon 189.000", "\(label) 189.000"])
            #expect(parsed.printedTotal == dec("189000"), "\(label)")
            #expect(parsed.items.count == 1, "\(label)")
        }
    }

    @Test func zeroForLetterOInLabelsStillClassifies() {
        let parsed = ReceiptParser.parse(lines: ["Bia Saigon 2 20.000 40.000", "T0NG C0NG 40.000"])
        #expect(parsed.items.map(\.name) == ["Bia Saigon"])
        #expect(parsed.printedTotal == dec("40000"))
    }

    @Test func letterForDigitInAmountsIsRepaired() {
        let parsed = ReceiptParser.parse(lines: ["Pho bo 65.OOO", "Tra da l5.000", "Tong cong 8O.000"])
        #expect(parsed.items.map(\.price) == [dec("65000"), dec("15000")])
        #expect(parsed.printedTotal == dec("80000"))
    }

    @Test func leadingQuantityMatchingTheColumnIsNotKeptInTheName() {
        let parsed = ReceiptParser.parse(lines: ["2 Pepsi (L) 2 x 15,000 30,000"])
        #expect(parsed.items.first?.name == "Pepsi (L)")
        #expect(parsed.items.first?.quantity == 2)
        #expect(parsed.items.first?.price == dec("30000"))
    }

    @Test func printedChargeAmountWinsWhenThePercentDoesNotMatchTheItems() {
        // VAT 10% is charged on items + service (281,820 total), so 10% of the items alone would be wrong.
        let parsed = ReceiptParser.parse(lines: ["Salmon 189.000", "Juice 45.000", "Water 10.000", "Service charge 5% 12.200", "VAT 10% 25.620", "Total Amount 281.820"])
        #expect(parsed.charges == [Charge(kind: .service, value: .percent(5)), Charge(kind: .tax, value: .fixed(dec("25620")))])
    }

    @Test func receiptReconcilesWithItsPrintedTotal() {
        let good = ReceiptParser.parse(lines: ["Lẩu 500.000", "Phí dịch vụ 10% 50.000", "Tổng cộng 550.000"])
        #expect(good.reconciles)
        let bad = ReceiptParser.parse(lines: ["Lẩu 500.000", "Phí dịch vụ 10% 50.000", "Tổng cộng 560.000"])
        #expect(!bad.reconciles)
        #expect(good.quality > bad.quality)
    }

    // MARK: Lines read by Vision from real photos (public bills)

    @Test func vietnamEnglishBillFromPhoto() {
        let parsed = ReceiptParser.parse(lines: ["Cashier: MAI", "Beverage", "Vn Coffee", "2 x 45,000 =", "Food = 120,000",
                                                 "Vietnamese Spring Roll Combo 1 x 115,000 = 115,000", "Thai Curry Prawns", "x 250,000 =",
                                                 "Final total : 1,030,000", "Final total in USD : 45.18", "Thank you and see you again!"])
        #expect(parsed.items.map(\.name) == ["Vn Coffee", "Vietnamese Spring Roll Combo", "Thai Curry Prawns"])
        #expect(parsed.items.map(\.price) == [dec("90000"), dec("115000"), dec("250000")])
        #expect(parsed.printedTotal == dec("1030000"))
    }

    @Test func canadianBillWithGluedSubtotalLabels() {
        let parsed = ReceiptParser.parse(lines: ["CARPACCIO 10.00", "SPARKLING DR. 6.00", "SABLE FISH 12.00", "CREME BRULEE 61.00",
                                                 "GST TAXSUBTOTAL 89.00", "GST TAX 6.23", "LIQUOR TAXSUBTOTAL 20.00", "LIQUOR TAX 2.00", "TOTAL 97.23"])
        #expect(parsed.items.count == 4)
        #expect(parsed.subtotal == dec("20.00"))
        #expect(parsed.charges.filter { $0.kind == .tax }.count == 2)
        #expect(parsed.printedTotal == dec("97.23"))
    }

    @Test func taxIdsAndTaxableBaseAreNotItems() {
        let parsed = ReceiptParser.parse(lines: ["PAN: 500004393", "KUKHURA KO MASHU 595.00", "Service Charge 10%: 59.50", "Taxable Amt : 654.50", "13% VAT: 85.09", "Total 739.59"])
        #expect(parsed.items.map(\.name) == ["KUKHURA KO MASHU"])
        #expect(parsed.printedTotal == dec("739.59"))
    }

    // MARK: Lines Vision read from public Vietnamese cafe / minimart bills (MC-OCR 2021 samples)

    @Test func cafeBillWithPayLines() {
        let parsed = ReceiptParser.parse(lines: ["FEEL COFFEE", "PHIẾU THANH TOÁN", "Số HĐ: 1662 Thu ngân: CA03 17.07.2018", "Giờ vào: 19 14 Giờ ra: 19.14", "SL Đ.Gia T.Tiền",
                                                 "TT Ten mon", "1 Yogurt Very Benry 1,0 22 000 22 000", "Tiền Thanh Toán : 22 000", "+ Tiền mặt VND 22 000",
                                                 "Tiên khách đưa: 22 000", "0", "*rả lại:", "Hotline: 0974 02 07 90"])
        #expect(parsed.items.map(\.name) == ["Yogurt Very Benry"])
        #expect(parsed.printedTotal == dec("22000"))
    }

    @Test func spaceGroupedBillWithDiscount() {
        let parsed = ReceiptParser.parse(lines: ["PHIẾU THANH TOÁN", "Tên món SL Đ.Giá T.Tiền", "1 Xôi Trắng 1 10 000 10 000", "thêm) + Xôi Trắng (Phần 1 3 000 3 000",
                                                 "2 Xôi Nấm 1 15 000 15 000", "Thành tiền: 28 000", "Tiền chiết khấu 10% 2 800", "Tiền Thanh Toán : 25 200",
                                                 "+ Tiền khách đưa: 100 000", "+ Tiền trả lại: 74 800"])
        #expect(parsed.items.count == 3)
        #expect(parsed.printedTotal == dec("25200"))
        #expect(parsed.charges == [Charge(kind: .discount, value: .percent(10))])
        #expect(parsed.reconciles)
    }

    @Test func minimartBillWithoutTotalLine() {
        let parsed = ReceiptParser.parse(lines: ["CỬA HÀNG NĂM OÁNH", "HOA ĐỘN BÁN HÀNG", "SL Đơn giá Thành tiền", "Sữa tươi Milo 180 ml", "8 6,500 52,000",
                                                 "Cộng tiên hàng 52,000", "Cám ơn quý khách. Hẹn gặp lại!"])
        #expect(parsed.items.map(\.name) == ["Sữa tươi Milo 180 ml"])
        #expect(parsed.items.first?.quantity == 8)
        #expect(parsed.printedTotal == dec("52000"))
    }

    @Test func misreadCurrencyPrefixOnTheTotal() {
        let parsed = ReceiptParser.parse(lines: ["TỔNG CỘNG : UMD70,700", "TỔNG CÔNG: UND510,760"])
        #expect(parsed.printedTotal == dec("510760"))
        #expect(parsed.items.isEmpty)
    }
}
