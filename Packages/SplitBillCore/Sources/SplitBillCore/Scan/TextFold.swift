import Foundation

/// Text helpers shared by the bill readers: diacritic folding and word matching that tolerate OCR noise.
enum TextFold {
    /// "Tổng Cộng" -> "tong cong"; đ -> d.
    static func fold(_ text: String) -> String {
        text.lowercased().replacingOccurrences(of: "đ", with: "d")
            .folding(options: .diacriticInsensitive, locale: Locale(identifier: "vi"))
    }

    /// Folded words, punctuation dropped; " tong cong " shape so phrase lookups match whole words.
    static func padded(_ text: String) -> String {
        " " + fold(text).split { !$0.isLetter && !$0.isNumber }.joined(separator: " ") + " "
    }

    static func contains(_ text: String, any phrases: [String]) -> Bool {
        let padded = padded(text)
        return phrases.contains { padded.contains(" \($0) ") }
    }

    static func starts(_ text: String, any phrases: [String]) -> Bool {
        let padded = padded(text)
        return phrases.contains { padded.hasPrefix(" \($0) ") }
    }

    /// The last amount printed on a line ("Phí giao hàng 16.000₫" -> 16000, "-20.000đ" -> 20000), sign separate.
    static func trailingAmount(_ line: String) -> (value: Decimal, negative: Bool)? {
        let line = repairZeros(line)
        // The amount starts a token: "59X1-12345" (a licence plate) is not "minus 12.345".
        let pattern = /(?:^|[\s:])(?<sign>[-−–]\s*)?(?<amount>\d{1,3}(?:[.,]\d{3})+|\d{4,9})\s*(?:đ|₫|d|vnd|vnđ|VND|VNĐ|Đ|D)?\s*$/
        guard let match = line.firstMatch(of: pattern),
              let value = Decimal(string: String(match.amount).filter(\.isNumber)) else { return nil }
        return (value, match.sign != nil)
    }

    /// The line without its trailing amount.
    static func head(_ line: String) -> String {
        let line = repairZeros(line)
        let pattern = /(?:^|[\s:])[-−–]?\s*(?:\d{1,3}(?:[.,]\d{3})+|\d{4,9})\s*(?:đ|₫|d|vnd|vnđ|VND|VNĐ|Đ|D)?\s*$/
        guard let match = line.firstMatch(of: pattern) else { return line.trimmingCharacters(in: .whitespaces) }
        return String(line[..<match.range.lowerBound]).trimmingCharacters(in: CharacterSet(charactersIn: " :.-\t"))
    }

    /// "35.OOO" -> "35.000": thermal zeros read as the letter O after a thousands separator.
    static func repairZeros(_ line: String) -> String {
        line.replacing(/(?<lead>\d[.,])[Oo]{3}/) { "\($0.lead)000" }
    }
}
