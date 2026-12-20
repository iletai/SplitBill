import SplitBillCore
import Testing
import UIKit
@testable import SplitBill

/// Runs real Apple Vision on a rendered receipt: proves the OCR -> rows -> parser chain on the simulator.
@MainActor
struct OCRTests {
    private func receiptImage(_ lines: [String]) -> UIImage {
        let size = CGSize(width: 900, height: 120 + lines.count * 70)
        return UIGraphicsImageRenderer(size: size).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let attributes: [NSAttributedString.Key: Any] = [.font: UIFont.monospacedSystemFont(ofSize: 40, weight: .regular), .foregroundColor: UIColor.black]
            for (index, line) in lines.enumerated() {
                (line as NSString).draw(at: CGPoint(x: 40, y: 60 + index * 70), withAttributes: attributes)
            }
        }
    }

    @Test func recognizesAndParsesVietnameseReceipt() async throws {
        let lines = ["Lau Thai 289.000", "Bo nhung giam 185.000", "Rau thap cam 65.000", "Tam tinh 539.000", "Tong cong 539.000"]
        let recognized = try await ReceiptOCR.read([receiptImage(lines)], hint: .auto)
        let parsed = BillReader.read(lines: recognized.lines)
        #expect(parsed.items.count >= 2)
        #expect(parsed.items.contains { $0.price == 289_000 })
    }

    @Test func demoLinesFeedTheDraft() {
        let people = [ExpenseDraft.Person(id: UUID(), name: "A", hue: 0, weight: 1)]
        let model = ScanFlowModel(draft: ExpenseDraft(people: people, currency: .vnd, payerID: people[0].id))
        model.apply(lines: ScanFlowModel.demoLines)
        #expect(model.draft.items.count == 6)
        #expect(model.draft.printedTotal == 1_350_490)
        #expect(model.reading?.reconciles == true)
        #expect(model.path == [.review])
        model.apply(lines: ["nothing here"])
        #expect(model.phase == .failed)
    }
}
