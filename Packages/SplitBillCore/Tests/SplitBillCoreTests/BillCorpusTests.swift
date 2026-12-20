import Foundation
import Testing
@testable import SplitBillCore

/// One bill of the scan-lab corpus (scripts/scan-lab/corpus.py): the lines as printed and the ground truth.
struct CorpusBill: Decodable, Sendable, CustomTestStringConvertible {
    struct Item: Decodable, Sendable { var name: String; var qty: Decimal; var price: Decimal }
    struct Expected: Decodable, Sendable { var items: [Item]; var total: Decimal; var charges: Decimal }

    var id: String
    var kind: String
    var style: String
    var lines: [String]
    var expected: Expected

    var testDescription: String { id }
    var billKind: BillKind { BillKind(rawValue: kind) ?? .auto }

    static let all: [CorpusBill] = {
        guard let folder = Bundle.module.url(forResource: "bills", withExtension: nil, subdirectory: "Fixtures"),
              let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil) else { return [] }
        return files.filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent < $1.lastPathComponent }.compactMap { url in
            (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(CorpusBill.self, from: $0) }
        }
    }()
}

/// Every corpus bill read from perfect OCR text: right kind, every row, the printed total, and the sum reconciles.
struct BillCorpusTests {
    @Test func corpusIsLoaded() {
        #expect(CorpusBill.all.count >= 40)
    }

    @Test(arguments: CorpusBill.all)
    func readsEveryBill(_ bill: CorpusBill) {
        let reading = BillReader.read(lines: bill.lines)
        #expect(reading.kind == bill.billKind, "kind")
        check(reading, against: bill)
    }

    /// The user's pick on the scan screen must never make a bill read worse.
    @Test(arguments: CorpusBill.all)
    func readsEveryBillWithItsHint(_ bill: CorpusBill) {
        check(BillReader.read(lines: bill.lines, hint: bill.billKind), against: bill)
    }

    /// A wrong pick (e.g. "Restaurant" on a Grab screenshot) still falls back to the reader that adds up.
    @Test(arguments: CorpusBill.all)
    func survivesAWrongHint(_ bill: CorpusBill) {
        let wrong: BillKind = bill.billKind == .restaurant ? .delivery : .restaurant
        let reading = BillReader.read(lines: bill.lines, hint: wrong)
        #expect(reading.printedTotal == bill.expected.total)
        #expect(reading.reconciles, "\(reading.items.map { "\($0.name)=\($0.price)" })")
    }

    /// Noise that Vision really produces: no diacritics, O for 0, glued columns, lowercase.
    @Test(arguments: CorpusBill.all.filter { $0.billKind != .handwritten })
    func readsNoisyOCR(_ bill: CorpusBill) {
        let noisy = bill.lines.enumerated().map { OCRNoise.apply($1, seed: $0) }
        let reading = BillReader.read(lines: noisy)
        #expect(reading.printedTotal == bill.expected.total)
        #expect(reading.items.count == bill.expected.items.count, "\(reading.items.map(\.name))")
        #expect(reading.reconciles)
    }

    private func check(_ reading: BillReading, against bill: CorpusBill, sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(reading.printedTotal == bill.expected.total, "total", sourceLocation: sourceLocation)
        #expect(reading.items.count == bill.expected.items.count, "\(reading.items.map { "\($0.name)=\($0.price)" })", sourceLocation: sourceLocation)
        #expect(reading.reconciles, "computed \(reading.computedTotal)", sourceLocation: sourceLocation)
        for (read, expected) in zip(reading.items, bill.expected.items) {
            #expect(read.price == expected.price, "\(expected.name)", sourceLocation: sourceLocation)
            #expect(read.quantity == expected.qty, "\(expected.name) qty", sourceLocation: sourceLocation)
            #expect(TextFold.fold(read.name).hasPrefix(TextFold.fold(expected.name)), "\(read.name) vs \(expected.name)", sourceLocation: sourceLocation)
        }
    }
}

/// Deterministic OCR-style damage for the noisy pass.
enum OCRNoise {
    static func apply(_ line: String, seed: Int) -> String {
        var text = line
        switch seed % 4 {
        case 0: text = text.replacingOccurrences(of: "đ", with: "d").folding(options: .diacriticInsensitive, locale: Locale(identifier: "vi"))
        case 1: text = text.lowercased()
        case 2:
            // "35.000" -> "35.OOO" on one amount: Vision reads thermal zeros as letters.
            if let range = text.range(of: #"\.000(?!\d)"#, options: .regularExpression) { text.replaceSubrange(range, with: ".OOO") }
        default:
            text = text.replacingOccurrences(of: "  ", with: " ")
        }
        return text
    }
}
