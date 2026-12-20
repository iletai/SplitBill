import Foundation

/// A long bill photographed in several overlapping parts: the rows the parts share are kept once.
public enum LongBill {
    /// Joins pages top to bottom. Where the end of one page repeats at the start of the next (same rows after folding
    /// case, marks and spaces), the repeat is dropped; at most `maxOverlap` rows are compared.
    public static func merge(_ pages: [[String]], maxOverlap: Int = 12) -> [String] {
        var merged: [String] = []
        for page in pages {
            let overlap = sharedRows(tail: merged, head: page, maxOverlap: maxOverlap)
            merged += page.dropFirst(overlap)
        }
        return merged
    }

    private static func key(_ line: String) -> String {
        TextFold.fold(line).filter { $0.isLetter || $0.isNumber }
    }

    private static func sharedRows(tail: [String], head: [String], maxOverlap: Int) -> Int {
        let limit = min(maxOverlap, tail.count, head.count)
        guard limit > 0 else { return 0 }
        let tailKeys = tail.suffix(limit).map(key)
        let headKeys = head.prefix(limit).map(key)
        for size in stride(from: limit, through: 1, by: -1) where Array(tailKeys.suffix(size)) == Array(headKeys.prefix(size)) {
            // A single shared row only counts when it is not trivially common ("------", "Tổng").
            if size == 1, (tailKeys.last?.count ?? 0) < 6 { continue }
            return size
        }
        return 0
    }
}
