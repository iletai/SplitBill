import Foundation
import SplitBillCore
import SwiftData
import Testing
@testable import SplitBill

@MainActor
struct ExportAndSnapshotTests {
    private func demoGroup() throws -> (ModelContainer, SplitGroup) {
        let container = try ModelContainer(for: AppContainer.schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        SampleData.seed(in: container.mainContext)
        let group = try #require(try container.mainContext.fetch(FetchDescriptor<SplitGroup>()).first { $0.name == "Lẩu thứ Sáu" })
        return (container, group)
    }

    @Test func csvHasHeaderRowPerExpenseAndMemberShares() throws {
        let (container, group) = try demoGroup()
        _ = container
        let csv = ExportBuilder.csv(group: group, range: .all)
        let lines = csv.split(separator: "\r\n")
        #expect(lines.count == 2)
        #expect(lines[0].hasPrefix("Date,Title,Category,Total,Currency,Paid by,An,"))
        #expect(lines[1].contains("767270"))
        #expect(lines[1].contains("VND"))
        #expect(lines[1].contains("Chi"))
    }

    @Test func rangeFiltersOldExpenses() throws {
        let (container, group) = try demoGroup()
        _ = container
        let future = Date().addingTimeInterval(200 * 86_400)
        #expect(ExportBuilder.expenses(of: group, range: .last30, now: Date()).count == 1)
        #expect(ExportBuilder.expenses(of: group, range: .last90, now: future).isEmpty)
    }

    @Test func pdfIsWritten() throws {
        let (container, group) = try demoGroup()
        _ = container
        let url = try #require(ExportBuilder.writePDF(group: group, range: .all))
        let data = try Data(contentsOf: url)
        #expect(data.prefix(4) == Data("%PDF".utf8))
    }

    @Test func snapshotRoundTrips() throws {
        let info = WidgetSnapshot.GroupInfo(id: UUID(), name: "Lẩu", emoji: "🍲", coverIndex: 0, balance: -153_454,
                                            currencyCode: "VND", fractionDigits: 0)
        let snapshot = WidgetSnapshot(groups: [info])
        let data = try JSONEncoder().encode(snapshot)
        #expect(try JSONDecoder().decode(WidgetSnapshot.self, from: data) == snapshot)
    }

    @Test func snapshotWriterPublishesMyBalance() throws {
        let (container, group) = try demoGroup()
        SnapshotWriter.write(context: container.mainContext)
        let saved = SnapshotStore.load().groups.first { $0.id == group.id }
        // An (me) shares an equal part of the household with Binh: owes 2 of 5 shares of the bill.
        #expect(saved != nil)
        #expect((saved?.balance ?? 0) < 0)
    }
}
