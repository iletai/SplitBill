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
