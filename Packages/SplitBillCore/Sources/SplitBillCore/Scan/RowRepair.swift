import Foundation

/// A tilted photo can pair a row's name with the amount of the row above or below it ("Sườn nướng BBQ" next to
/// the price of the dish under it). When a bill does not add up, this tries re-pairing names and amounts with a
/// one-row shift over a stretch of rows; a pairing that makes the printed total come out is the bill as printed.
public enum RowRepair {
    struct Row { var head: String; var tail: String }
    private struct Window { var start: Int; var end: Int; var shift: Int }

    /// Splits a row into its text and its trailing amount columns ("Chả giò 1 60.000 60.000" -> "Chả giò" | "1 60.000 60.000").
    /// Percentages stay with the text ("VAT 10%:"), they label the row.
    static func split(_ line: String) -> Row {
        var tokens = line.split(whereSeparator: \.isWhitespace).map(String.init)
        var tail: [String] = []
        while let last = tokens.last, isAmountToken(last) {
            tail.insert(tokens.removeLast(), at: 0)
        }
        return Row(head: tokens.joined(separator: " "), tail: tail.joined(separator: " "))
    }

    private static func isAmountToken(_ token: String) -> Bool {
        let core = token.trimmingCharacters(in: CharacterSet(charactersIn: "-−–:()đ₫dD"))
        guard !core.isEmpty, !token.contains("%") else { return false }
        return core.allSatisfy { $0.isNumber || $0 == "." || $0 == "," } || ["x", "X", "×"].contains(token)
    }

    /// Re-paired versions of `lines`, the smallest changes first. Each shifts the amounts by one row (up or down) over a
    /// window that starts and ends where a row has text without an amount or an amount without text.
    public static func variants(_ lines: [String], limit: Int = 160) -> [[String]] {
        let rows = lines.map(split)
        let breaks = rows.indices.filter { rows[$0].head.isEmpty != rows[$0].tail.isEmpty }
        guard !breaks.isEmpty else { return [] }
        var windows: [Window] = []
        for start in breaks {
            for end in (breaks + [rows.count - 1]) where end > start {
                windows.append(Window(start: start, end: end, shift: 1))
                windows.append(Window(start: start, end: end, shift: -1))
            }
        }
        windows.sort { ($0.end - $0.start) < ($1.end - $1.start) }
        return windows.prefix(limit).map { shifted(rows, start: $0.start, end: $0.end, by: $0.shift) }
    }

    private static func shifted(_ rows: [Row], start: Int, end: Int, by shift: Int) -> [String] {
        rows.indices.compactMap { index in
            var row = rows[index]
            if (start...end).contains(index) {
                let source = index + shift
                row.tail = (start...end).contains(source) ? rows[source].tail : ""
            }
            let text = [row.head, row.tail].filter { !$0.isEmpty }.joined(separator: " ")
            return text.isEmpty ? nil : text
        }
    }
}
