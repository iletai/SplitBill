import Testing
@testable import SplitBillCore

struct VietQRTests {
    @Test func crc16CCITTFalseKnownVector() {
        #expect(VietQR.crc16("123456789") == 0x29B1)
    }

    @Test func payloadStructureAndChecksum() throws {
        let payload = try #require(VietQR.payload(bankBIN: "970436", account: "0123456789", amount: dec("177316"), note: "Lẩu thứ Sáu - Chi"))
        #expect(payload.hasPrefix("000201010212"))
        #expect(payload.contains("0010A000000727"))
        #expect(payload.contains("QRIBFTTA"))
        #expect(payload.contains("5303704"))
        #expect(payload.contains("5406177316"))
        #expect(payload.contains("5802VN"))
        // CRC is last 4 hex chars over everything before them, including "6304".
        let body = String(payload.dropLast(4))
        #expect(body.hasSuffix("6304"))
        #expect(payload.suffix(4) == String(format: "%04X", VietQR.crc16(body)))
    }

    @Test func noteIsFoldedToAscii() throws {
        let payload = try #require(VietQR.payload(bankBIN: "970436", account: "1", amount: 1000, note: "Đà Lạt ăn tối"))
        #expect(payload.contains("Da Lat an toi"))
    }

    @Test func tlvLengthsAreByteCountsOfFoldedText() {
        #expect(VietQR.tlv("08", "Da Lat") == "0806Da Lat")
    }

    @Test func rejectsBadInput() {
        #expect(VietQR.payload(bankBIN: "97043", account: "123", amount: 1000, note: nil) == nil)
        #expect(VietQR.payload(bankBIN: "970436", account: "", amount: 1000, note: nil) == nil)
        #expect(VietQR.payload(bankBIN: "970436", account: "123", amount: 0, note: nil) == nil)
    }

    @Test func longNoteIsCapped() throws {
        let payload = try #require(VietQR.payload(bankBIN: "970436", account: "1", amount: 1000, note: String(repeating: "a", count: 200)))
        #expect(payload.contains("0825" + String(repeating: "a", count: 25)))
    }
}
