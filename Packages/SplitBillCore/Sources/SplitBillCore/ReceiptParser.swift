import Foundation

public struct ParsedItem: Hashable, Sendable {
    public var name: String
    public var quantity: Decimal
    /// Line total (quantity already included), as printed in the last column.
    public var price: Decimal
}

public struct ParsedReceipt: Sendable {
    public var items: [ParsedItem] = []
    public var charges: [Charge] = []
    public var subtotal: Decimal?
    public var printedTotal: Decimal?
}

/// Turns OCR text lines (Vision output) into items, charges and totals. Pure and locale-tolerant (vi + en, with or
/// without diacritics). Handles `name | qty | unit | total` columns, wrapped names and header/metadata noise.
public enum ReceiptParser {
    // Immutable compiled regexes; Regex is not Sendable yet, but is never mutated after init.
    private nonisolated(unsafe) static let percentPattern = /(\d+(?:[.,]\d+)?)\s*%/
    private nonisolated(unsafe) static let leadingQty = /^(\d{1,3})\s*[xX×]?\s+(?<rest>\D.*)$/
    private nonisolated(unsafe) static let trailingQty = /^(?<rest>.*?\S)\s*[xX×]\s*(\d{1,3})$/
    /// A printed amount: grouped thousands ("289.000"), decimals ("4.50") or a plain run of 4+ digits ("45000").
    private nonisolated(unsafe) static let moneyShape = /\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{1,2})?|\d+[.,]\d{1,2}|\d{4,}/
    private nonisolated(unsafe) static let numericToken = /[\d.,]+/
    private nonisolated(unsafe) static let smallInteger = /\d{1,3}/

    private enum LineKind { case total, subtotal, charge(ChargeKind), item }

    private static let currencyWords: Set<String> = ["đ", "₫", "d", "vnd", "đồng", "vnđ"]
    /// Folded (no diacritics) words that mark a line as document metadata, never an item.
    private static let noiseWords = ["mst", "ma so thue", "sdt", "hotline", "tel", "dt", "dien thoai", "so hd", "hoa don so",
                                     "ngay", "date", "gio", "time", "ban", "table", "thu ngan", "cashier", "wifi", "password",
                                     "stt", "ten mon", "ten hang", "mat hang", "don gia", "so luong", "sl"]

    public static func parse(lines: [String]) -> ParsedReceipt {
        var receipt = ParsedReceipt()
        for raw in joinWrappedNames(lines) {
            guard let row = split(raw), let price = money(row.numbers.last) else { continue }
            switch kind(of: row.head) {
            case .total: receipt.printedTotal = price
            case .subtotal: receipt.subtotal = price
            case .charge(let kind): receipt.charges.append(charge(kind, head: row.head, amount: price))
            case .item:
                guard let name = itemName(row.head) else { continue }
                receipt.items.append(item(name: name, numbers: row.numbers, total: price))
            }
        }
        return receipt
    }

    /// "1.250.000đ" -> 1250000; "12.50" -> 12.5; nil when there are no digits.
    public static func amount(_ text: String) -> Decimal? {
        let cleaned = text.filter { $0.isNumber || $0 == "." || $0 == "," }
        guard cleaned.contains(where: \.isNumber) else { return nil }
        if cleaned.wholeMatch(of: /\d{1,3}([.,]\d{3})+/) != nil {
            return Decimal(string: cleaned.filter(\.isNumber))
        }
        return Decimal(string: cleaned.replacingOccurrences(of: ",", with: "."))
    }

    // MARK: Row splitting

    private struct Row { var head: String; var numbers: [String] }

    /// Splits a line into its text head and up to three trailing numeric columns; nil when there is no numeric tail.
    private static func split(_ line: String) -> Row? {
        var tokens = line.split(whereSeparator: \.isWhitespace).map(String.init)
        while let last = tokens.last, currencyWords.contains(last.lowercased()) { tokens.removeLast() }
        if let last = tokens.last, let stripped = stripCurrencySuffix(last) { tokens[tokens.count - 1] = stripped }
        var numbers: [String] = []
        while numbers.count < 3, let last = tokens.last, last.wholeMatch(of: numericToken) != nil {
            numbers.insert(tokens.removeLast(), at: 0)
        }
        guard !numbers.isEmpty else { return nil }
        return Row(head: tokens.joined(separator: " "), numbers: numbers)
    }

    private static func stripCurrencySuffix(_ token: String) -> String? {
        for suffix in ["đ", "₫", "Đ", "d", "D"] where token.hasSuffix(suffix) && token.dropLast(suffix.count).wholeMatch(of: numericToken) != nil {
            return String(token.dropLast(suffix.count))
        }
        return nil
    }

    /// A name-only line followed by a number-only line is one wrapped row ("Lẩu hải sản…" / "1 489.000").
    private static func joinWrappedNames(_ lines: [String]) -> [String] {
        var result: [String] = []
        var index = 0
        while index < lines.count {
            let line = lines[index].trimmingCharacters(in: .whitespaces)
            if index + 1 < lines.count, split(line) == nil, line.contains(where: \.isLetter),
               let next = split(lines[index + 1].trimmingCharacters(in: .whitespaces)), next.head.isEmpty {
                result.append(line + " " + lines[index + 1].trimmingCharacters(in: .whitespaces))
                index += 2
            } else {
                result.append(line)
                index += 1
            }
        }
        return result
    }

    // MARK: Amounts

    /// Plausible money only: rejects table numbers, house numbers and similar small plain integers.
    private static func money(_ text: String?) -> Decimal? {
        guard let text, text.wholeMatch(of: moneyShape) != nil else { return nil }
        return amount(text)
    }

    private static func isSmallInteger(_ text: String) -> Bool { text.wholeMatch(of: smallInteger) != nil }

    // MARK: Classification

    private static func folded(_ text: String) -> String {
        text.lowercased().replacingOccurrences(of: "đ", with: "d")
            .folding(options: .diacriticInsensitive, locale: Locale(identifier: "vi"))
    }

    private static func words(_ text: String) -> [String] {
        folded(text).split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }

    private static func kind(of head: String) -> LineKind {
        let tokens = words(head)
        let padded = " " + tokens.joined(separator: " ") + " "
        func has(_ phrases: [String]) -> Bool { phrases.contains { padded.contains(" \($0) ") } }
        func starts(_ phrases: [String]) -> Bool { phrases.contains { (tokens.joined(separator: " ") + " ").hasPrefix($0 + " ") } }

        if has(["tam tinh", "subtotal", "sub total", "cong tien hang"]) { return .subtotal }
        if starts(["tong cong", "tong tien", "tong thanh toan", "total", "grand total", "thanh tien"]), tokens.count <= 4 { return .total }
        if tokens == ["tong"] { return .total }
        if has(["vat", "thue", "tax", "gtgt"]) { return .charge(.tax) }
        if has(["phi dich vu", "phu thu", "service", "service charge"]) { return .charge(.service) }
        if has(["tip", "boa"]) { return .charge(.tip) }
        if has(["giam gia", "khuyen mai", "discount", "chiet khau"]) { return .charge(.discount) }
        return .item
    }

    private static func charge(_ kind: ChargeKind, head: String, amount: Decimal) -> Charge {
        if let percent = head.firstMatch(of: percentPattern), let value = Decimal(string: String(percent.1).replacingOccurrences(of: ",", with: ".")) {
            return Charge(kind: kind, value: .percent(value))
        }
        return Charge(kind: kind, value: .fixed(amount))
    }

    // MARK: Items

    /// Clean item name, or nil when the head is empty, numeric-only or document noise (header, table, phone, date…).
    private static func itemName(_ head: String) -> String? {
        let name = head.trimmingCharacters(in: CharacterSet(charactersIn: " -:.*"))
        guard !name.isEmpty, name.contains(where: \.isLetter) else { return nil }
        let tokens = words(name)
        let joined = tokens.joined(separator: " ") + " "
        guard !tokens.isEmpty, !noiseWords.contains(where: { joined.hasPrefix($0 + " ") }) else { return nil }
        return name
    }

    private static func item(name head: String, numbers: [String], total: Decimal) -> ParsedItem {
        var name = head
        var quantity: Decimal = 1
        // Columns: [qty, unit, total] or [qty|unit, total]; the printed total always wins.
        let leading = Array(numbers.dropLast())
        if let first = leading.first, isSmallInteger(first), money(first) == nil, let qty = Decimal(string: first), qty > 0 {
            quantity = qty
        } else if let unitText = leading.last, let unit = money(unitText), unit > 0 {
            let ratio = total / unit
            if ratio >= 1, ratio == ratio.rounded { quantity = ratio }
        }
        if quantity == 1 {
            if let match = name.wholeMatch(of: trailingQty), let qty = Decimal(string: String(match.2)) {
                quantity = qty
                name = String(match.rest)
            } else if let match = name.wholeMatch(of: leadingQty), let qty = Decimal(string: String(match.1)) {
                quantity = qty
                name = String(match.rest)
            }
        }
        return ParsedItem(name: name.trimmingCharacters(in: .whitespaces), quantity: quantity, price: total)
    }
}

private extension Decimal {
    var rounded: Decimal {
        var value = self
        var result = Decimal()
        NSDecimalRound(&result, &value, 0, .plain)
        return result
    }
}
