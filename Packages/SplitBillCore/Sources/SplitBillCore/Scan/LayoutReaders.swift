import Foundation

/// Line clean-ups for the bill layouts that the generic `ReceiptParser` does not know: they turn a layout into plain
/// "name qty unit total" rows, then the generic parser does the arithmetic.
enum LayoutReaders {
    // MARK: Paper VAT invoice (Hóa đơn GTGT)

    /// Units printed in the ĐVT column; dropped so they do not end up in the item name.
    static let units: Set<String> = ["cai", "chiec", "lon", "chai", "thung", "ket", "goi", "hop", "kg", "g", "gam", "lit", "l", "ml", "phan", "dia",
                                     "suat", "to", "bat", "ly", "coc", "bo", "doi", "cap", "met", "m", "m2", "m3", "tui", "bich", "vi", "bao",
                                     "cay", "qua", "trai", "con", "nguoi", "lan", "gio", "ngay", "dem", "phong", "ve", "combo", "set", "khay", "nieu",
                                     "noi", "xien", "mieng", "pcs", "pc", "ea", "unit", "box", "can", "bottle", "glass", "cup", "plate", "portion"]

    /// Keeps the table between its header row and "Số tiền viết bằng chữ", drops the STT column and the unit column, and
    /// reads "Thuế suất GTGT: 8%" only when no "Tiền thuế" amount is printed.
    static func vatInvoice(_ lines: [String]) -> [String] {
        let folded = lines.map(TextFold.padded)
        let header = folded.firstIndex { ($0.contains(" stt ") || $0.contains(" tt ")) && ($0.contains(" ten hang ") || $0.contains(" hang hoa ") || $0.contains(" dich vu ")) }
            ?? folded.firstIndex { $0.contains(" ten hang hoa ") || $0.contains(" don vi tinh ") }
        let start = header.map { $0 + 1 } ?? 0
        // The buyer block ("Họ tên người mua hàng") sits above the table: only a signature line after it ends the body.
        let footer = folded.indices.dropFirst(start).first { folded[$0].contains(" viet bang chu ") || folded[$0].contains(" nguoi mua hang ") || folded[$0].contains(" nguoi ban hang ") }
        let end = max(start, footer ?? lines.count)
        var body = Array(lines[start..<end])
        let hasTaxAmount = body.contains { TextFold.contains($0, any: ["tien thue", "tien thue gtgt", "thue gtgt", "vat amount"]) && TextFold.trailingAmount($0) != nil }
        body = body.compactMap { line in
            let padded = TextFold.padded(line)
            // Column numbering row "(1) (2) (3) (4) (5) (6)=(4)x(5)" and the "A B C 1 2 3" variant.
            if line.filter(\.isLetter).count <= 2, line.contains("(") || line.split(separator: " ").count >= 4, line.contains(where: \.isNumber),
               TextFold.trailingAmount(line) == nil { return nil }
            if hasTaxAmount, padded.contains(" thue suat "), !padded.contains(" tien thue ") { return nil }
            return stripTableRow(line)
        }
        // "Thuế suất GTGT: 8% Tiền thuế GTGT: 80.000" read as one row: keep it as a fixed tax.
        return body.map { line in
            let padded = TextFold.padded(line)
            guard padded.contains(" thue suat "), padded.contains(" tien thue "), let amount = TextFold.trailingAmount(line) else { return line }
            return "Thuế GTGT \(amount.value)"
        }
    }

    /// "1 Bia Tiger lon Lon 24 18.000 432.000" -> "Bia Tiger lon 24 18.000 432.000".
    static func stripTableRow(_ line: String) -> String {
        var tokens = line.split(separator: " ").map(String.init)
        if tokens.count >= 3, let first = tokens.first, first.count <= 3, first.allSatisfy(\.isNumber), tokens[1].contains(where: \.isLetter) {
            tokens.removeFirst()
        }
        // The unit sits right before the first number of the trailing run.
        if let firstNumber = tokens.firstIndex(where: { $0.first?.isNumber == true && $0.allSatisfy { $0.isNumber || ".,%".contains($0) } }),
           firstNumber >= 2, units.contains(TextFold.fold(tokens[firstNumber - 1])) {
            tokens.remove(at: firstNumber - 1)
        }
        return tokens.joined(separator: " ")
    }

    // MARK: Supermarket / convenience store

    /// Drops barcode / item-code columns, turns weighed lines ("0,452 kg x 129.000 58.308") into one priced row, and folds a
    /// line discount ("KM -7.180") into a discount the generic parser understands.
    static func supermarket(_ lines: [String]) -> [String] {
        lines.compactMap { raw in
            var line = raw.trimmingCharacters(in: .whitespaces)
            // Leading EAN-8/13 or SKU code: "8934588012112 Sữa tươi" or a code alone on its line.
            if let match = line.firstMatch(of: /^\d{6,14}\s*/) {
                line = String(line[match.range.upperBound...])
                if line.isEmpty { return nil }
            }
            if let weighed = line.wholeMatch(of: /(?<name>.*?)\s*(?<qty>\d+[.,]\d{1,3})\s*(?:kg|KG|Kg)\s*[xX×*]?\s*(?<unit>\d{1,3}(?:[.,]\d{3})+)\s+(?<total>\d{1,3}(?:[.,]\d{3})+)/) {
                let name = String(weighed.name).trimmingCharacters(in: .whitespaces)
                return "\(name.isEmpty ? "Hàng cân" : name) (\(weighed.qty) kg) \(weighed.total)"
            }
            if TextFold.starts(line, any: ["km", "giam", "chiet khau", "ck"]), let amount = TextFold.trailingAmount(line) {
                return "Giảm giá \(amount.value)"
            }
            return line
        }
    }

    // MARK: Café / milk tea

    /// Option lines under a drink ("- Ít đá", "Size L", "50% đường") are not items; a priced topping ("+ Trân châu 10.000")
    /// becomes its own item line so it is split with whoever had the drink.
    static func cafe(_ lines: [String]) -> [String] {
        lines.compactMap { raw in
            let line = raw.trimmingCharacters(in: .whitespaces)
            let isMarked = line.hasPrefix("-") || line.hasPrefix("+") || line.hasPrefix("*") || line.hasPrefix("•")
            let amount = TextFold.trailingAmount(line)
            if amount == nil, isMarked || DeliveryParser.isOption(line) { return nil }
            if isMarked, let amount, !amount.negative {
                let name = TextFold.head(line).trimmingCharacters(in: CharacterSet(charactersIn: "-+*• "))
                return "\(name) \(amount.value)"
            }
            return line
        }
    }

    // MARK: Hand-written

    /// "Bia 10 lon 150" / "Lẩu 350" -> prices in thousands. Only the last number of a row is a price; a row whose last
    /// number is already printed in full ("150.000", "150000") is left alone.
    static func handwritten(_ lines: [String]) -> [String] {
        lines.map { raw in
            let line = raw.trimmingCharacters(in: .whitespaces)
            // "Tổng 1.250" on a hand-written bill is 1.250.000.
            if let match = line.wholeMatch(of: /(?<head>.*\p{L}.*?)\s+(?<lead>\d{1,3})[.,](?<rest>\d{3})/), let value = Int("\(match.lead)\(match.rest)"), value < 10_000 {
                return "\(match.head) \(match.lead).\(match.rest).000"
            }
            guard let match = line.wholeMatch(of: /(?<head>.*\p{L}.*?)\s+(?<amount>\d{1,4})(?:\s*[kK])?/), let value = Int(match.amount), value >= 5 else { return line }
            return "\(match.head) \(value)k"
        }
    }
}
