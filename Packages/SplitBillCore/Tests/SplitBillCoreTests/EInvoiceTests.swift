import Foundation
import Testing
@testable import SplitBillCore

struct EInvoiceTests {
    private func fixture(_ name: String) throws -> Data {
        let url = try #require(Bundle.module.url(forResource: name, withExtension: "xml", subdirectory: "Fixtures/einvoice"))
        return try Data(contentsOf: url)
    }

    @Test func readsTheRestaurantInvoiceExactly() throws {
        let invoice = try #require(EInvoiceXML.parse(try fixture("hoa-don-nha-hang")))
        #expect(invoice.seller == "CÔNG TY TNHH NHÀ HÀNG PHAN")
        #expect(invoice.sellerTaxCode == "0312345678")
        #expect(invoice.number == "1205")
        // Goods and the free promo row; the discount row and the note row are not items.
        #expect(invoice.items.map(\.name) == ["Lẩu thái hải sản", "Bia Tiger bạc", "Khăn lạnh (khuyến mại)"])
        #expect(invoice.items.map(\.quantity) == [1, 24, 5])
        #expect(invoice.items.map(\.price) == [dec("329000"), dec("768000"), 0])
        #expect(invoice.discounts == dec("50000"))
        #expect(invoice.tax == dec("83760"))
        #expect(invoice.total == dec("1130760"))
    }

    @Test func invoiceReadingReconciles() throws {
        let reading = try #require(BillReader.read(eInvoiceXML: try fixture("hoa-don-nha-hang")))
        #expect(reading.kind == .eInvoice)
        #expect(reading.reconciles)
        #expect(reading.confidence == 1)
        #expect(reading.charges.contains(Charge(kind: .tax, value: .fixed(dec("83760")))))
        #expect(reading.charges.contains(Charge(kind: .discount, value: .fixed(dec("50000")))))
    }

    @Test func wrappedEnvelopeWithTwoTaxRates() throws {
        let reading = try #require(BillReader.read(eInvoiceXML: try fixture("hoa-don-hai-thue-suat")))
        #expect(reading.items.count == 2)
        #expect(reading.printedTotal == dec("108300"))
        #expect(reading.reconciles)
    }

    @Test func garbageIsNotAnInvoice() {
        #expect(EInvoiceXML.parse(Data("<html><body>hi</body></html>".utf8)) == nil)
        #expect(EInvoiceXML.parse(Data("not xml".utf8)) == nil)
    }

    @Test func paymentQRRoundTrip() throws {
        let payload = try #require(VietQR.payload(bankBIN: "970407", account: "19031234567", amount: 1_350_490, note: "Lau Phan"))
        let info = try #require(PaymentQR.parse(payload))
        #expect(info.amount == dec("1350490"))
        #expect(info.bankBIN == "970407")
        #expect(info.account == "19031234567")
        #expect(info.note == "Lau Phan")
    }

    @Test func paymentQRFillsAMissingTotalAndFlagsADifferentOne() throws {
        let payload = try #require(VietQR.payload(bankBIN: "970407", account: "123", amount: 150_000, note: nil))
        let noTotal = BillReader.read(lines: ["Phở bò 65.000", "Bún chả 55.000", "Trà đá 2 x 15.000 30.000"], paymentQR: payload)
        #expect(noTotal.printedTotal == dec("150000"))
        #expect(noTotal.reconciles)
        let wrong = BillReader.read(lines: ["Phở bò 65.000", "Tổng cộng 65.000"], paymentQR: payload)
        #expect(wrong.warnings.contains(.paymentQRMismatch(qrAmount: dec("150000"))))
    }

    @Test func cashRegisterQRLinkAndFields() throws {
        let link = try #require(EInvoiceQR.parse("https://hoadondientu.gdt.gov.vn/tra-cuu?mst=0312345678&tongtien=1130760"))
        #expect(link.lookupURL != nil)
        #expect(link.sellerTaxCode == "0312345678")
        #expect(link.total == dec("1130760"))
        let fields = try #require(EInvoiceQR.parse("0312345678;1C26MAA;0000123;20/12/2026;1130760"))
        #expect(fields.sellerTaxCode == "0312345678")
        #expect(fields.total == dec("1130760"))
        #expect(EInvoiceQR.parse("hello") == nil)
    }
}

struct LongBillTests {
    @Test func overlappingPhotosKeepSharedRowsOnce() {
        let first = ["LẨU PHAN", "Lẩu bò 459.000", "Bò Mỹ 2 x 129.000 258.000", "Rau nấm 69.000"]
        let second = ["Bo My 2 x 129.000 258.000", "Rau nam 69.000", "Bia Tiger 12 x 32.000 384.000", "Tổng cộng 1.170.000"]
        let merged = LongBill.merge([first, second])
        #expect(merged.count == 6)
        let reading = BillReader.read(lines: merged)
        #expect(reading.items.count == 4)
        #expect(reading.reconciles)
    }

    @Test func pagesWithoutOverlapAreJustJoined() {
        #expect(LongBill.merge([["a 10.000", "b 20.000"], ["c 30.000"]]) == ["a 10.000", "b 20.000", "c 30.000"])
    }

    @Test func aRepeatedSeparatorIsNotAnOverlap() {
        #expect(LongBill.merge([["Lẩu 100.000", "-----"], ["-----", "Bia 20.000"]]).count == 4)
    }
}

/// Rows Vision really produced from tilted photos in the scan lab, where names and amounts came out one row apart.
struct RowRepairTests {
    @Test func dishesShiftedOneRowDown() {
        let lines = ["BIA HƠI HÀ NỘI 68", "PHIẾU THANH TOÁN", "Tên món SL Đ. Gia T. Tiền", "2 159.000 318.000", "Sườn nướng BBQ 1 60.000 60.000",
                     "Chả giò 99.000 99.000", "Lòng bò nướng 1 95.000 95.000", "Nghêu hấp sả 23 35.000 805.000", "Bia Heineken", "1.377.000",
                     "Tạm tính: 137.700", "VAT 10%:", "TỔNG CỘNG: 1.514.700d", "Tiền khách đưa: 1.600.000", "85.300", "Tiền thối lại:"]
        let reading = BillReader.read(lines: lines)
        #expect(reading.reconciles)
        #expect(reading.items.map(\.price) == [318_000, 60_000, 99_000, 95_000, 805_000])
        #expect(reading.items.first?.name == "Sườn nướng BBQ")
    }

    @Test func totalsShiftedOneRowUp() {
        let lines = ["CO.OPMART", "8934673573112 Nước mắm Nam Ngư 500ml", "5 32.500 162.500", "8936017364110 Bánh Oreo socola 133g", "4 25.900 103.600",
                     "Tổng tiền hàng: 266.100", "266.100", "Tổng thanh toán: 300.000", "Tiền mặt: 33.900", "Tiền thừa:"]
        let reading = BillReader.read(lines: lines)
        #expect(reading.printedTotal == 266_100)
        #expect(reading.reconciles)
    }

    @Test func toppingPriceOnTheNextRow() {
        let lines = ["ShopeeFood", "Chi tiết đơn hàng", "Bún bò Huế đặc biệt x3 195.000đ", "+ Kem cheese", "45.000đ", "Phở bò tái nạm x3 180.000đ",
                     "Tạm tính (6 món) 420.000đ", "Phí vận chuyển 16.000đ", "Giảm giá phí vận chuyển -15.000đ", "Tổng cộng 421.000đ"]
        let reading = BillReader.read(lines: lines)
        #expect(reading.kind == .delivery)
        #expect(reading.items.map(\.price) == [240_000, 180_000])
        #expect(reading.reconciles)
    }

    @Test func aBillThatAddsUpIsLeftAlone() {
        #expect(BillReader.repaired(lines: ["Phở 65.000", "Tổng cộng 65.000"], kind: .restaurant)?.items.count ?? 1 == 1)
    }
}
