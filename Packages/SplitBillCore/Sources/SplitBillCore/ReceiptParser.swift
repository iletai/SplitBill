import Foundation

public struct ParsedItem: Hashable, Sendable {
    public var name: String
    public var quantity: Decimal
    /// Line total (quantity already included, VAT column included when the receipt prints it), as in the last column.
    public var price: Decimal
    /// True when the columns did not add up (qty x unit != total, odd unit price) or the name looks like OCR noise:
    /// the review screen highlights these rows.
    public var needsCheck = false
}

public struct ParsedReceipt: Sendable {
    public var items: [ParsedItem] = []
    public var charges: [Charge] = []
    public var subtotal: Decimal?
    public var printedTotal: Decimal?
    /// Amount printed next to each charge (parallel to `charges`), kept to correct a percent that does not match it.
    var printedChargeAmounts: [Decimal?] = []

    /// Items plus charges, the way the app totals them.
    public var computedTotal: Decimal {
        ReceiptParser.chargedTotal(base: items.reduce(0) { $0 + $1.price }, charges: charges)
    }

    /// True when the items and charges add up to the printed total (within rounding).
    public var reconciles: Bool { printedTotal.map { abs(computedTotal - $0) <= 1 } ?? false }

    /// Ranks two reads of the same receipt: matching the printed total beats everything, then more items with fewer doubts.
    public var quality: Int { (reconciles ? 1000 : 0) + items.count - 2 * items.filter(\.needsCheck).count }
}

/// Turns OCR text lines (Vision output) into items, charges and totals. Pure and locale-tolerant: vi + en, with or
/// without diacritics, "1.250.000", "1 250 000", "1,250.00" and "1.250,00" amounts, `name | qty | unit | vat% | total`
/// columns, wrapped names, payment lines and header/footer noise.
public enum ReceiptParser {
    // Immutable compiled regexes; Regex is not Sendable yet, but is never mutated after init.
    private nonisolated(unsafe) static let leadingQty = /^(\d{1,3})\s*[xX×]?\s+(?<rest>\D.*)$/
    private nonisolated(unsafe) static let trailingQty = /^(?<rest>.*?\S)\s*[xX×]\s*(\d{1,3})$/
    private nonisolated(unsafe) static let lonelyTimes = /^(?<rest>.*?[^\d\s])\s+[xX×]$/
    /// "2 x 45,000 =": quantity and unit price with the line total missing (the "=" ends the line).
    private nonisolated(unsafe) static let danglingProduct = /(?<qty>\d{1,3})\s*[xX×]\s*(?<unit>\d[\d.,]*)\s*=\s*$/
    /// "VND70,700", or the same as OCR misreads it ("UMD70,700"): three letters glued to a grouped amount.
    private nonisolated(unsafe) static let gluedCurrency = /[A-Za-z]{3}(?<amount>\d{1,3}(?:[.,]\d{3})+)/
    private nonisolated(unsafe) static let qtyThenTimes = /^(?<rest>.*?\S)\s+(\d{1,3})\s*[xX×]$/
    /// A printed amount: grouped thousands ("289.000"), decimals ("4.50") or a plain run of 4+ digits ("45000").
    private nonisolated(unsafe) static let moneyShape = /\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{1,2})?|\d+[.,]\d{1,2}|\d{4,8}/
    private nonisolated(unsafe) static let numericToken = /\(?-?[\d.,]+\)?/
    private nonisolated(unsafe) static let percentToken = /\d+(?:[.,]\d+)?%/
    private nonisolated(unsafe) static let threeDigits = /\d{3}/
    private nonisolated(unsafe) static let groupLead = /\d{1,3}/
    /// "45k" / "39K" / "1.5k" shorthand for thousands, only read when the line ends with one.
    private nonisolated(unsafe) static let kPrice = /(?<number>\d{1,4}(?:[.,]\d)?)[kK]/
    /// "3x20.000": quantity glued to the unit price.
    private nonisolated(unsafe) static let gluedQty = /(?<qty>\d{1,3})[xX×](?<price>\d[\d.,]*)/

    private enum LineKind { case total, thanhTien, subtotal, charge(ChargeKind), item, noise }

    private static let currencyWords: Set<String> = ["đ", "₫", "d", "vnd", "đồng", "vnđ", "usd", "eur", "gbp"]
    private static let currencySymbols = CharacterSet(charactersIn: "$€£¥")
    /// Folded (no diacritics) phrases that open a metadata/header/footer/payment line, never an item.
    private static let noisePhrases = ["mst", "ma so thue", "sdt", "hotline", "tel", "dt", "dien thoai", "phone", "so hd", "hoa don so",
                                       "invoice", "receipt", "order", "ngay", "date", "gio", "time", "ban", "table", "thu ngan",
                                       "cashier", "server", "phuc vu", "so khach", "sl khach", "guests", "wifi", "password", "stt",
                                       "ten mon", "ten hang", "mat hang", "don gia", "so luong", "sl", "qty", "item", "description",
                                       "khach dua", "tien khach dua", "tien khach tra", "khach tra", "tien tra lai", "tra lai", "tien tra khach", "tra khach", "tien thoi", "tien thua", "tien mat", "cash", "change", "card", "visa",
                                       "mastercard", "tendered", "diem", "points", "luu y", "cam on", "thank",
                                       "thanh toan", "chuyen khoan", "hinh thuc", "the atm", "the tin dung", "atm", "momo", "zalopay", "vnpay",
                                       "shopeepay", "lam tron", "rounding", "tong sl", "tong so luong", "tong qty", "dia chi", "address", "stk",
                                       "so tai khoan", "ngan hang", "fax", "email", "website", "taxable"]
    /// A heading or section subtotal ("Food = 120,000"), never an item.
    private static let sectionHeadings: Set<String> = ["food", "beverage", "beverages", "drink", "drinks", "appetizer", "appetizers", "starter", "starters",
                                                       "dessert", "desserts", "main course", "do uong", "thuc an", "do an", "mon an", "khai vi", "trang mieng"]
    /// Currency words that may precede the amount ("VND 65.000"); single letters are left alone ("Vitamin D").
    private static let leadingCurrencyWords: Set<String> = ["đ", "₫", "vnd", "vnđ", "đồng", "usd", "eur", "gbp"]

    public static func parse(lines: [String]) -> ParsedReceipt {
        var receipt = ParsedReceipt()
        var thanhTien: Decimal?
        for raw in joinWrappedNames(lines) {
            guard let row = split(raw) else { continue }
            apply(row, to: &receipt, thanhTien: &thanhTien)
        }
        // "Thành tiền" is the pre-discount subtotal when a grand-total line is printed, otherwise it is the total.
        if let thanhTien {
            if receipt.printedTotal == nil { receipt.printedTotal = thanhTien } else if receipt.subtotal == nil { receipt.subtotal = thanhTien }
        }
        if receipt.printedTotal == nil, receipt.charges.isEmpty { receipt.printedTotal = receipt.subtotal }
        trustPrintedChargeAmounts(&receipt)
        dropInclusiveTax(&receipt)
        return receipt
    }

    private static func apply(_ row: Row, to receipt: inout ParsedReceipt, thanhTien: inout Decimal?) {
        let value = trailingAmount(row.run)
        switch kind(of: row.head) {
        case .noise: break
        case .item: addItem(row, amount: value, to: &receipt)
        case .charge(let chargeKind):
            // "VAT 8%" with no amount still tells the percentage to apply.
            if let charge = charge(chargeKind, run: row.run, amount: value) {
                receipt.charges.append(charge)
                receipt.printedChargeAmounts.append(value)
            }
        case .total: receipt.printedTotal = value ?? receipt.printedTotal
        case .thanhTien: thanhTien = value ?? thanhTien
        case .subtotal: receipt.subtotal = value ?? receipt.subtotal
        }
    }

    private static func addItem(_ row: Row, amount: Decimal?, to receipt: inout ParsedReceipt) {
        if row.negative, let amount {
            receipt.charges.append(Charge(kind: .discount, value: .fixed(amount)))
            receipt.printedChargeAmounts.append(amount)
        } else if let item = item(head: row.head, run: row.run) {
            receipt.items.append(item)
        }
    }

    /// Many receipts print the VAT that is already inside the prices. When the printed total only reconciles without
    /// the tax charge, the tax is informational and must not be added a second time.
    private static func dropInclusiveTax(_ receipt: inout ParsedReceipt) {
        guard let printed = receipt.printedTotal, receipt.charges.contains(where: { $0.kind == .tax }) else { return }
        let base = receipt.subtotal ?? receipt.items.reduce(0) { $0 + $1.price }
        let withoutTax = receipt.charges.filter { $0.kind != .tax }
        if abs(chargedTotal(base: base, charges: receipt.charges) - printed) > 1, abs(chargedTotal(base: base, charges: withoutTax) - printed) <= 1 {
            receipt.charges = withoutTax
        }
    }

    static func chargedTotal(base: Decimal, charges: [Charge]) -> Decimal {
        charges.reduce(base) { sum, charge in
            let amount: Decimal
            switch charge.value {
            case .fixed(let value): amount = value
            case .percent(let percent): amount = base * percent / 100
            }
            return charge.kind == .discount ? sum - amount : sum + amount
        }
    }

    /// A "VAT 10% 25.620" line is a percent of the items only when that matches the printed amount; VAT is often charged
    /// on items + service, so otherwise the printed amount is the truth.
    private static func trustPrintedChargeAmounts(_ receipt: inout ParsedReceipt) {
        let base = receipt.items.reduce(0) { $0 + $1.price }
        guard !base.isZero, receipt.printedChargeAmounts.count == receipt.charges.count else { return }
        for index in receipt.charges.indices {
            guard case .percent(let percent) = receipt.charges[index].value, let printed = receipt.printedChargeAmounts[index],
                  abs(base * percent / 100 - printed) > 2 else { continue }
            receipt.charges[index].value = .fixed(printed)
        }
    }

    /// "1.250.000đ" -> 1250000; "12.50" -> 12.5; "1.234,56" -> 1234.56; nil when there are no digits.
    public static func amount(_ text: String) -> Decimal? {
        let cleaned = text.filter { $0.isNumber || $0 == "." || $0 == "," }
        guard cleaned.contains(where: \.isNumber) else { return nil }
        if cleaned.wholeMatch(of: /\d{1,3}([.,]\d{3})+/) != nil { return Decimal(string: cleaned.filter(\.isNumber)) }
        if let lastSeparator = cleaned.lastIndex(where: { $0 == "." || $0 == "," }) {
            // The last separator is the decimal point; any earlier ones are grouping.
            let whole = cleaned[..<lastSeparator].filter(\.isNumber)
            let fraction = cleaned[cleaned.index(after: lastSeparator)...]
            return Decimal(string: "\(whole.isEmpty ? "0" : String(whole)).\(fraction)")
        }
        return Decimal(string: cleaned)
    }

    // MARK: Row splitting

    private struct Row { var head: String; var run: [String]; var negative: Bool }

    /// Splits a line into its text head and the trailing run of numeric / percent tokens; nil when there is none.
    private static func split(_ raw: String) -> Row? {
        var line = raw
        if let match = line.firstMatch(of: danglingProduct), let unit = amount(String(match.unit)), let qty = Decimal(string: String(match.qty)) {
            line = "\(line[..<match.range.lowerBound])\(match.qty) x \(match.unit) \(qty * unit)"
        }
        var tokens = normalized(line.split(whereSeparator: \.isWhitespace).map { String($0).trimmingCharacters(in: currencySymbols) }.filter { !$0.isEmpty })
        while let last = tokens.last, currencyWords.contains(last.lowercased()) { tokens.removeLast() }
        if let last = tokens.last, let stripped = stripCurrencySuffix(last) { tokens[tokens.count - 1] = stripped }
        if let last = tokens.last, let glued = last.wholeMatch(of: gluedCurrency) { tokens[tokens.count - 1] = String(glued.amount) }
        if let last = tokens.last, last.wholeMatch(of: kPrice) != nil { tokens = tokens.map(thousands) }
        var run: [String] = []
        while run.count < 8, let last = tokens.last, last.wholeMatch(of: numericToken) != nil || last.wholeMatch(of: percentToken) != nil {
            run.insert(tokens.removeLast(), at: 0)
        }
        guard !run.isEmpty else { return nil }
        while let last = tokens.last, leadingCurrencyWords.contains(last.lowercased()) { tokens.removeLast() }
        let negative = run.last.map { $0.hasPrefix("-") || $0.hasPrefix("(") } ?? false
        run = run.map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "-()")) }
        return Row(head: tokens.joined(separator: " "), run: run, negative: negative)
    }

    /// Token clean-up before the numeric run is read: "=" dropped, "3x20.000" split, "4 x 5.000" loses its "x",
    /// "đ65.000" loses its leading mark.
    private static func normalized(_ raw: [String]) -> [String] {
        var tokens: [String] = []
        for token in raw where token != "=" {
            if let glued = token.wholeMatch(of: gluedQty) {
                tokens += [String(glued.qty), String(glued.price)]
            } else if let first = token.first, "đ₫".contains(first), token.dropFirst().wholeMatch(of: numericToken) != nil {
                tokens.append(String(token.dropFirst()))
            } else {
                tokens.append(token)
            }
        }
        tokens = tokens.map(repairDigits)
        // "1,0" / "2.00" printed as a quantity before the prices: a whole number.
        tokens = tokens.enumerated().map { index, token in
            guard index + 1 < tokens.count, let match = token.wholeMatch(of: /(?<whole>\d)[.,]0{1,2}/) else { return token }
            return String(match.whole)
        }
        func isNumber(_ token: String?) -> Bool { token.map { $0.wholeMatch(of: numericToken) != nil } ?? false }
        return tokens.indices.filter { index in
            !(["x", "X", "×"].contains(tokens[index]) && index > 0 && isNumber(tokens[index - 1]) && isNumber(tokens.indices.contains(index + 1) ? tokens[index + 1] : nil))
        }.map { tokens[$0] }
    }

    /// "65.OOO" -> "65.000", "l5.000" -> "15.000": O/o and l/I/| inside a token that is otherwise an amount. Needs a real digit
    /// and a separator or 4+ characters, so "1l" (one litre) stays as it is.
    private static func repairDigits(_ token: String) -> String {
        guard token.contains(where: \.isNumber), token.contains(where: { "OolI|".contains($0) }),
              token.allSatisfy({ $0.isNumber || ".,-()".contains($0) || "OolI|".contains($0) }),
              token.contains(where: { ".,".contains($0) }) || token.count >= 4 else { return token }
        return String(token.map { "Oo".contains($0) ? "0" : "lI|".contains($0) ? "1" : $0 })
    }

    /// "45k" -> "45000", "1.5k" -> "1500"; other tokens unchanged.
    private static func thousands(_ token: String) -> String {
        guard let match = token.wholeMatch(of: kPrice), let value = Decimal(string: match.number.replacingOccurrences(of: ",", with: ".")) else { return token }
        return "\(NSDecimalNumber(decimal: value * 1000).intValue)"
    }

    private static func stripCurrencySuffix(_ token: String) -> String? {
        for suffix in ["đ", "₫", "Đ", "d", "D"] where token.hasSuffix(suffix) && token.dropLast(suffix.count).wholeMatch(of: numericToken) != nil {
            return String(token.dropLast(suffix.count))
        }
        return nil
    }

    /// Name-only lines (one or two) followed by a number-only line are one wrapped row ("Lẩu hải sản…" / "1 489.000").
    private static func joinWrappedNames(_ lines: [String]) -> [String] {
        let trimmed = lines.map { $0.trimmingCharacters(in: .whitespaces) }
        func isName(_ line: String) -> Bool { split(line) == nil && line.contains(where: \.isLetter) && !isNoise(line) && !sectionHeadings.contains(words(line).joined(separator: " ")) }
        func isNoise(_ line: String) -> Bool { if case .noise = kind(of: line) { true } else { false } }
        func isContinuation(_ line: String) -> Bool {
            // "x 250,000 =": the quantity digit was lost, the times sign is all that is left of it.
            split(line).map { $0.head.isEmpty || $0.head.wholeMatch(of: /(\d{1,3}\s*)?[xX×]/) != nil } ?? false
        }
        var result: [String] = []
        var index = 0
        while index < trimmed.count {
            var end = index
            // A second name line joins the first unless an UPPERCASE heading would be glued onto a mixed-case name.
            if isName(trimmed[index]), index + 2 < trimmed.count, isName(trimmed[index + 1]), isContinuation(trimmed[index + 2]),
               trimmed[index] != trimmed[index].uppercased() || trimmed[index + 1] == trimmed[index + 1].uppercased() {
                end = index + 1
            }
            if isName(trimmed[end]), end + 1 < trimmed.count, isContinuation(trimmed[end + 1]) {
                result.append(trimmed[index...(end + 1)].joined(separator: " "))
                index = end + 2
            } else {
                result.append(trimmed[index])
                index += 1
            }
        }
        return result
    }

    // MARK: Amount columns

    /// One printed number: plain ("65.000", "4.50") or space-grouped thousands ("1 680 480"), with the tokens it used.
    private struct Amount { var text: String; var tokens: Int; var value: Decimal }

    private static func isMoney(_ text: String) -> Bool {
        text.wholeMatch(of: moneyShape) != nil && !(text.hasPrefix("0") && text.allSatisfy(\.isNumber))
    }

    private static func isMoneyAmount(_ amount: Amount) -> Bool {
        amount.tokens > 1 ? amount.value >= 1000 : isMoney(amount.text)
    }

    private static func isQuantity(_ amount: Amount) -> Bool {
        amount.tokens == 1 && amount.text.wholeMatch(of: groupLead) != nil && amount.value >= 1 && amount.value <= 99
    }

    /// Every way to read `tokens` as a sequence of amounts: single tokens or "lead + 3-digit groups".
    private static func partitions(_ tokens: ArraySlice<String>) -> [[Amount]] {
        guard let first = tokens.first else { return [[]] }
        var results: [[Amount]] = []
        func add(_ amount: Amount?, consumed: Int) {
            guard let amount else { return }
            for rest in partitions(tokens.dropFirst(consumed)) { results.append([amount] + rest) }
        }
        add(amount(first).map { Amount(text: first, tokens: 1, value: $0) }, consumed: 1)
        if first.wholeMatch(of: groupLead) != nil {
            var digits = first
            var count = 1
            for token in tokens.dropFirst() {
                guard token.wholeMatch(of: threeDigits) != nil else { break }
                digits += token
                count += 1
                add(Decimal(string: digits).map { Amount(text: digits, tokens: count, value: $0) }, consumed: count)
            }
        }
        return results
    }

    /// The amount at the end of the run read as one number ("1 735 480" -> 1735480): longest valid suffix after any %.
    private static func trailingAmount(_ run: [String]) -> Decimal? {
        let candidates = Array(run.reversed().prefix { $0.wholeMatch(of: percentToken) == nil }.reversed())
        for start in candidates.indices {
            if let whole = partitions(candidates[start...]).first(where: { $0.count == 1 }), isMoneyAmount(whole[0]) { return whole[0].value }
        }
        return nil
    }

    // MARK: Classification

    private static func folded(_ text: String) -> String {
        text.lowercased().replacingOccurrences(of: "đ", with: "d").folding(options: .diacriticInsensitive, locale: Locale(identifier: "vi"))
    }

    private static func words(_ text: String) -> [String] {
        folded(text).split { !$0.isLetter && !$0.isNumber }.map(String.init).map { word in
            // "T0NG C0NG": a zero or one between letters is OCR noise for o / l, for classification only.
            word.contains(where: \.isLetter) && word.contains(where: \.isNumber)
                ? word.replacingOccurrences(of: "0", with: "o").replacingOccurrences(of: "1", with: "l") : word
        }
    }

    /// Hints, "VAT included" notes and web addresses: printed on receipts but never part of what is owed.
    private static func isInformational(_ head: String, padded: String) -> Bool {
        let phrases = ["suggested", "gratuity guide", "tip guide", "included", "incl", "inclusive", "da bao gom", "da gom", "inkl", "inklusive", "compris"]
        return phrases.contains { padded.contains(" \($0) ") } || [("www."), (".vn"), (".com")].contains { head.contains($0) }
    }

    private static func chargeKind(padded: String, startsWithLuuY: Bool) -> ChargeKind? {
        func has(_ phrases: [String]) -> Bool { phrases.contains { padded.contains(" \($0) ") } }
        func startsWithAny(_ phrases: [String]) -> Bool { phrases.contains { padded.hasPrefix(" \($0) ") } }
        // "Thuế" alone is tax, but "Thuê xe", "Thuê phòng" (rent) fold to the same letters: only tax phrases count.
        if has(["vat", "tax", "gst", "pst", "hst", "gtgt", "mwst", "ust", "tva", "iva", "steuer", "tien thue", "thue gtgt", "thue vat", "thue suat"])
            || padded == " thue " || padded.hasPrefix(" thue ") && !has(["thue xe", "thue phong", "thue nha", "thue do", "thue san", "thue may"]) { return .tax }
        if has(["phi dich vu", "phi phuc vu", "phi dv", "phi pv", "phu thu", "service", "service charge", "svc", "bedienung", "servizio"]) { return .service }
        if has(["tip", "boa", "gratuity", "trinkgeld", "pourboire", "propina"]) { return .tip }
        if has(["giam gia", "khuyen mai", "discount", "chiet khau", "voucher", "promo", "coupon"]) || startsWithAny(["giam", "uu dai"]), !startsWithLuuY { return .discount }
        return nil
    }

    private static func kind(of head: String) -> LineKind {
        let tokens = words(head)
        let joined = tokens.joined(separator: " ")
        let padded = " " + joined + " "
        func has(_ phrases: [String]) -> Bool { phrases.contains { padded.contains(" \($0) ") } }
        func starts(_ phrases: [String]) -> Bool { phrases.contains { (joined + " ").hasPrefix($0 + " ") } }

        // "Final total in USD 45.18" is the same bill in another currency; "Food = 120,000" is a section.
        if has(["in usd", "in eur", "in gbp", "in vnd", "quy doi"]) || tokens.last == "in" || sectionHeadings.contains(joined) { return .noise }
        if joined.contains("subtotal") || has(["tam tinh", "subtotal", "sub total", "cong tien hang", "tong tien hang", "zwischensumme", "sous total", "sous-total"]) || starts(["tong hang"])
            || (starts(["cong tien"]) && tokens.count <= 3) { return .subtotal }
        if starts(["tong cong", "tong tien", "tien thanh toan", "tien phai tra", "phai thanh toan", "tong so tien", "tong gia tri", "tong bill", "tong thanh toan", "khach can tra", "can thanh toan", "phai tra", "so tien phai tra", "total", "grand total", "final total", "final amount", "purchase total",
                   "amount due", "balance due", "net total", "amount to pay", "to pay", "total due", "bill total", "payable", "gesamt", "gesamtbetrag", "summe", "betrag",
                   "montant"]), tokens.count <= 6 { return .total }
        if tokens == ["tong"] { return .total }
        if starts(["thanh tien"]), tokens.count <= 3 { return .thanhTien }
        if starts(["thanh toan"]), tokens.count <= 3 { return .total }
        // After the totals: "Tong cong (da gom VAT)" is a total, "Gia da bao gom VAT" is only a note.
        if isInformational(head, padded: padded) { return .noise }
        if let charge = chargeKind(padded: padded, startsWithLuuY: starts(["luu y"])) { return .charge(charge) }
        // Karaoke and billiards bill time: "Giờ hát phòng VIP", "Tiền giờ", "Giờ chơi bida" are items, not a timestamp.
        if starts(["gio hat", "tien gio", "gio choi", "tien phong", "gio thue"]) { return .item }
        if noisePhrases.contains(where: { joined.hasPrefix($0 + " ") || joined == $0 }) { return .noise }
        return .item
    }

    private static func charge(_ kind: ChargeKind, run: [String], amount: Decimal?) -> Charge? {
        if let percent = run.first(where: { $0.wholeMatch(of: percentToken) != nil }),
           let value = Decimal(string: percent.dropLast().replacingOccurrences(of: ",", with: ".")) {
            return Charge(kind: kind, value: .percent(value))
        }
        return amount.map { Charge(kind: kind, value: .fixed($0)) }
    }

    // MARK: Items

    private struct Reading { var score: Int; var start: Int; var qty: Decimal; var total: Decimal; var verified: Bool }

    /// Reads `qty | unit | vat% | total` from the run; a prefix of the run that does not fit goes back to the name.
    private static func item(head: String, run: [String]) -> ParsedItem? {
        var best: Reading?
        for start in run.indices {
            for reading in readings(run: run, start: start) {
                guard let current = best else { best = reading; continue }
                if reading.score > current.score || (reading.score == current.score && reading.start < current.start) { best = reading }
            }
        }
        guard let best else { return nil }
        let name = itemName(head: ([head] + run[..<best.start]).filter { !$0.isEmpty }.joined(separator: " "), quantity: best.qty)
        guard !name.text.isEmpty, name.text.contains(where: \.isLetter) else { return nil }
        let plausibleName = name.text.filter(\.isLetter).count >= 2
        return ParsedItem(name: name.text, quantity: name.quantity, price: best.total, needsCheck: !best.verified || !plausibleName)
    }

    /// Every valid column reading of `run[start...]` with its score (arithmetic match beats everything).
    private static func readings(run: [String], start: Int) -> [Reading] {
        let slice = run[start...]
        let percentIndexes = slice.indices.filter { run[$0].wholeMatch(of: percentToken) != nil }
        guard percentIndexes.count <= 1 else { return [] }
        var vat: Decimal = 0
        let combos: [[Amount]]
        if let percentIndex = percentIndexes.first {
            vat = Decimal(string: run[percentIndex].dropLast().replacingOccurrences(of: ",", with: ".")) ?? 0
            let leads = partitions(run[start..<percentIndex]).filter { $0.count <= 2 }
            let totals = partitions(run[(percentIndex + 1)...]).filter { $0.count == 1 }
            combos = leads.flatMap { lead in totals.map { lead + $0 } }
        } else {
            combos = partitions(slice)
        }
        return combos.compactMap { reading(amounts: $0, vat: vat, start: start) }
    }

    private static func reading(amounts: [Amount], vat: Decimal, start: Int) -> Reading? {
        guard (1...3).contains(amounts.count), let total = amounts.last, isMoneyAmount(total) else { return nil }
        let before = Array(amounts.dropLast())
        guard before.dropFirst().allSatisfy(isMoneyAmount), before.first.map({ isQuantity($0) || isMoneyAmount($0) }) ?? true else { return nil }
        var qty: Decimal = 1
        var verified = before.isEmpty
        var score = amounts.count * 2 - amounts.reduce(0) { $0 + $1.tokens - 1 }   // on ties prefer short groups (qty + amount)
        if before.count == 2, isQuantity(before[0]) {
            qty = before[0].value
            verified = abs(qty * before[1].value * (1 + vat / 100) - total.value) <= 1.5
            if verified { score += 100 }
        } else if let first = before.first, before.count == 1 {
            if isQuantity(first) {
                qty = first.value
                verified = true
                score += 5
            } else if first.value > 0, total.value / first.value >= 1, total.value / first.value == (total.value / first.value).whole {
                qty = total.value / first.value
                verified = true
                score += 20
            }
        }
        return Reading(score: score, start: start, qty: qty, total: total.value, verified: verified)
    }

    /// Cleans the name and moves a printed quantity ("2 x", "x6", "3 Fries") out of it when the columns gave none.
    private static func itemName(head: String, quantity: Decimal) -> (text: String, quantity: Decimal) {
        var name = head.trimmingCharacters(in: CharacterSet(charactersIn: " -:.*+"))
        var quantity = quantity
        if let match = name.wholeMatch(of: lonelyTimes) { name = String(match.rest) }
        if let match = name.wholeMatch(of: qtyThenTimes) {
            if quantity == 1, let qty = Decimal(string: String(match.2)) { quantity = qty }
            name = String(match.rest)
        }
        if quantity == 1 {
            if let match = name.wholeMatch(of: trailingQty), let qty = Decimal(string: String(match.2)) {
                quantity = qty
                name = String(match.rest)
            } else if let match = name.wholeMatch(of: leadingQty), let qty = Decimal(string: String(match.1)) {
                quantity = qty
                name = String(match.rest)
            }
        } else if let match = name.wholeMatch(of: leadingQty), Decimal(string: String(match.1)) == quantity {
            name = String(match.rest)
        }
        return (name.trimmingCharacters(in: .whitespaces), quantity)
    }
}

private extension Decimal {
    var whole: Decimal {
        var value = self
        var result = Decimal()
        NSDecimalRound(&result, &value, 0, .plain)
        return result
    }
}
