import Foundation

/// A Vietnamese bank as used by VietQR (NAPAS BIN).
public struct VietnameseBank: Hashable, Sendable, Identifiable {
    public let bin: String
    public let name: String
    public var id: String { bin }

    public static let all: [VietnameseBank] = [
        ("970436", "Vietcombank"), ("970415", "VietinBank"), ("970418", "BIDV"), ("970405", "Agribank"),
        ("970407", "Techcombank"), ("970422", "MB Bank"), ("970416", "ACB"), ("970432", "VPBank"),
        ("970423", "TPBank"), ("970403", "Sacombank"), ("970437", "HDBank"), ("970441", "VIB"),
        ("970443", "SHB"), ("970448", "OCB"), ("970426", "MSB"), ("970440", "SeABank"), ("970431", "Eximbank")
    ].map { VietnameseBank(bin: $0.0, name: $0.1) }

    public static func named(_ bin: String) -> VietnameseBank? { all.first { $0.bin == bin } }
}

/// EMVCo merchant-presented QR payload for VietQR (NAPAS 247 transfer), generated locally.
public enum VietQR {
    private static let noteLimit = 25

    public static func payload(bankBIN: String, account: String, amount: Decimal?, note: String?) -> String? {
        guard bankBIN.count == 6, bankBIN.allSatisfy(\.isNumber), !account.isEmpty, account.count <= 19,
              account.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else { return nil }
        if let amount, amount <= 0 { return nil }

        let beneficiary = tlv("00", bankBIN) + tlv("01", account)
        let merchantInfo = tlv("00", "A000000727") + tlv("01", beneficiary) + tlv("02", "QRIBFTTA")
        var body = tlv("00", "01") + tlv("01", amount == nil ? "11" : "12") + tlv("38", merchantInfo) + tlv("53", "704")
        if let amount {
            var rounded = Decimal()
            var input = amount
            NSDecimalRound(&rounded, &input, 0, .plain)
            body += tlv("54", "\(rounded)")
        }
        body += tlv("58", "VN")
        if let note = note.map(asciiFold), !note.isEmpty {
            body += tlv("62", tlv("08", String(note.prefix(noteLimit))))
        }
        body += "6304"
        return body + String(format: "%04X", crc16(body))
    }

    /// Tag-length-value; length is the byte count of the (ASCII) value, two digits.
    static func tlv(_ tag: String, _ value: String) -> String {
        tag + String(format: "%02d", value.utf8.count) + value
    }

    /// CRC-16/CCITT-FALSE: poly 0x1021, init 0xFFFF, over the payload including the "6304" tag header.
    static func crc16(_ text: String) -> UInt16 {
        var crc: UInt16 = 0xFFFF
        for byte in text.utf8 {
            crc ^= UInt16(byte) << 8
            for _ in 0..<8 { crc = crc & 0x8000 != 0 ? (crc << 1) ^ 0x1021 : crc << 1 }
        }
        return crc
    }

    /// Banking apps want plain ASCII: strip diacritics, map đ/Đ by hand, drop anything else non-ASCII.
    static func asciiFold(_ text: String) -> String {
        let mapped = text.replacingOccurrences(of: "đ", with: "d").replacingOccurrences(of: "Đ", with: "D")
        let folded = mapped.folding(options: .diacriticInsensitive, locale: Locale(identifier: "en_US"))
        return String(folded.unicodeScalars.filter { $0.isASCII && $0.value >= 32 }.map(Character.init))
    }
}
