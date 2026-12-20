import Foundation

/// Guesses what kind of bill a set of OCR lines came from, by weighted cue words. Pure and cheap: the reader still tries
/// the runner-up when the guess does not reconcile.
public enum BillClassifier {
    public struct Guess: Sendable, Equatable {
        public var kind: BillKind
        public var platform: DeliveryPlatform?
        /// Scores per kind, highest first (for tests and the debug overlay).
        public var ranking: [BillKind]
    }

    private static let cues: [BillKind: [(String, Int)]] = [
        .vatInvoice: [("hoa don gia tri gia tang", 8), ("hoa don gtgt", 8), ("ky hieu", 3), ("mau so", 3), ("don vi tinh", 4), ("dvt", 3),
                      ("cong tien hang", 4), ("thue suat", 4), ("tien thue gtgt", 4), ("so tien viet bang chu", 6), ("nguoi mua hang", 4),
                      ("nguoi ban hang", 4), ("don vi ban hang", 4), ("ten hang hoa", 4), ("hinh thuc thanh toan", 2)],
        .eInvoice: [("hoa don dien tu", 8), ("ma tra cuu", 6), ("tra cuu hoa don", 6), ("ma cua co quan thue", 6), ("ma cqt", 6),
                    ("khoi tao tu may tinh tien", 8), ("ky boi", 4), ("signature valid", 4), ("ngay ky", 3)],
        .delivery: [("grabfood", 8), ("grab", 3), ("shopeefood", 8), ("shopee food", 8), ("now", 1), ("baemin", 8), ("befood", 8), ("be", 1),
                    ("gojek", 6), ("gofood", 8), ("phi giao hang", 6), ("phi van chuyen", 4), ("phi ap dung", 5), ("phi nen tang", 5),
                    ("tom tat don hang", 5), ("chi tiet don hang", 3), ("don hang da giao", 5), ("tai xe", 4), ("giao den", 3), ("phi dong goi", 3),
                    ("phi don hang nho", 5), ("giam phi giao hang", 4)],
        .supermarket: [("winmart", 8), ("vinmart", 8), ("bach hoa xanh", 8), ("co op", 6), ("coopmart", 8), ("co opmart", 8), ("lotte mart", 8),
                       ("big c", 8), ("go", 1), ("aeon", 8), ("emart", 8), ("mm mega", 8), ("circle k", 6), ("familymart", 6), ("ministop", 6),
                       ("gs25", 6), ("7 eleven", 6), ("ma hang", 3), ("ma vach", 3), ("tong so mat hang", 4), ("diem tich luy", 3), ("the thanh vien", 2)],
        .cafe: [("highlands", 8), ("phuc long", 8), ("katinat", 8), ("the coffee house", 8), ("starbucks", 8), ("cong caphe", 8), ("trung nguyen", 6),
                ("gong cha", 8), ("koi the", 8), ("tocotoco", 8), ("phe la", 8), ("size m", 3), ("size l", 3), ("it da", 3), ("it duong", 3),
                ("topping", 3), ("tran chau", 2), ("ca phe", 2), ("tra sua", 2), ("bac xiu", 2)],
        .restaurant: [("phi phuc vu", 3), ("phi dich vu", 2), ("ban so", 3), ("so ban", 3), ("so khach", 3), ("thu ngan", 2), ("nha hang", 4),
                      ("lau", 1), ("nuong", 1), ("bia", 1), ("khan lanh", 2), ("phieu tinh tien", 4), ("phieu thanh toan", 3), ("tam tinh", 2)]
    ]

    public static func classify(_ lines: [String]) -> Guess {
        let text = TextFold.padded(lines.joined(separator: " \n "))
        var scores: [BillKind: Int] = [:]
        for (kind, words) in cues {
            scores[kind] = words.reduce(0) { $0 + (text.contains(" \($1.0) ") ? $1.1 : 0) }
        }
        // Hand-written bills have no headers at all and short bare numbers ("Bia 10 150"): a weak cue on its own.
        scores[.handwritten] = handwrittenScore(lines)
        let ranking = scores.filter { $0.value > 0 }.sorted { $0.value != $1.value ? $0.value > $1.value : order($0.key) < order($1.key) }.map(\.key)
        let best = ranking.first.flatMap { (scores[$0] ?? 0) >= 4 ? $0 : nil } ?? .restaurant
        return Guess(kind: best, platform: best == .delivery ? platform(text) : nil, ranking: ranking.isEmpty ? [.restaurant] : ranking)
    }

    public static func platform(_ padded: String) -> DeliveryPlatform {
        if padded.contains(" grab") { return .grab }
        if padded.contains(" shopeefood ") || padded.contains(" shopee food ") || padded.contains(" shopee ") { return .shopeeFood }
        if padded.contains(" baemin ") { return .baemin }
        if padded.contains(" gojek ") || padded.contains(" gofood ") { return .gojek }
        if padded.contains(" befood ") || padded.contains(" be ") { return .be }
        return .other
    }

    /// Ties go to the kind whose reader is stricter, so a VAT invoice from a café still reads its table.
    private static func order(_ kind: BillKind) -> Int {
        [.eInvoice, .vatInvoice, .delivery, .supermarket, .cafe, .restaurant, .handwritten].firstIndex(of: kind) ?? 99
    }

    /// Counts rows that end in a bare 2-4 digit number (no thousands separator, no currency) next to letters,
    /// against rows with properly printed amounts.
    static func handwrittenScore(_ lines: [String]) -> Int {
        var bare = 0
        var printed = 0
        for line in lines where line.contains(where: \.isLetter) {
            if line.wholeMatch(of: /.*\p{L}.*\s(\d{2,4})\s*[kK]?$/) != nil { bare += 1 }
            if line.firstMatch(of: /\d{1,3}[.,]\d{3}/) != nil { printed += 1 }
        }
        guard bare >= 2, printed <= 1 else { return 0 }
        return bare * 2
    }
}
