import Foundation
import SplitBillCore
import SwiftUI

enum ExportRange: String, CaseIterable, Identifiable {
    case all, last30, last90
    var id: String { rawValue }

    var titleKey: LocalizedStringKey {
        switch self {
        case .all: "exp.range.all"
        case .last30: "exp.range.30"
        case .last90: "exp.range.90"
        }
    }

    func cutoff(now: Date, calendar: Calendar = .current) -> Date? {
        switch self {
        case .all: nil
        case .last30: calendar.date(byAdding: .day, value: -30, to: now)
        case .last90: calendar.date(byAdding: .day, value: -90, to: now)
        }
    }
}

/// Builds CSV text and PDF files from a group's expenses (Pro).
enum ExportBuilder {
    static func expenses(of group: SplitGroup, range: ExportRange, now: Date = Date()) -> [Expense] {
        guard let cutoff = range.cutoff(now: now) else { return group.expenseList }
        return group.expenseList.filter { $0.date >= cutoff }
    }

    /// One row per expense: date, title, category, total, currency, payers, then each member's share.
    static func csv(group: SplitGroup, range: ExportRange, now: Date = Date()) -> String {
        let members = group.memberList
        let header = ["Date", "Title", "Category", "Total", "Currency", "Paid by"] + members.map(\.name)
        let rows = expenses(of: group, range: range, now: now).map { expense -> [String] in
            let payload = expense.payload
            let payers = payload.paid.compactMap { group.member($0.key)?.name }.sorted().joined(separator: " + ")
            return [expense.date.formatted(.iso8601.year().month().day()), expense.title, expense.categoryRaw,
                    "\(expense.total)", group.currencyCode, payers]
                + members.map { "\(payload.shares[$0.id] ?? 0)" }
        }
        return CSV.encode(rows: [header] + rows)
    }

    static func writeCSV(group: SplitGroup, range: ExportRange) throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(fileName(group)).csv")
        try csv(group: group, range: range).write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    @MainActor
    static func writePDF(group: SplitGroup, range: ExportRange) -> URL? {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(fileName(group)).pdf")
        let renderer = ImageRenderer(content: ExportReport(group: group, expenses: expenses(of: group, range: range)).frame(width: 595))
        var written = false
        renderer.render { size, draw in
            var box = CGRect(origin: .zero, size: size)
            guard let context = CGContext(url as CFURL, mediaBox: &box, nil) else { return }
            context.beginPDFPage(nil)
            draw(context)
            context.endPDFPage()
            context.closePDF()
            written = true
        }
        return written ? url : nil
    }

    private static func fileName(_ group: SplitGroup) -> String {
        let safe = group.name.filter { $0.isLetter || $0.isNumber }
        return "SplitBill-\(safe.isEmpty ? "group" : safe)"
    }
}

/// Printable summary: totals, per-person balances and the expense list.
struct ExportReport: View {
    let group: SplitGroup
    let expenses: [Expense]

    var body: some View {
        let ledger = GroupLedger(group: group)
        VStack(alignment: .leading, spacing: 10) {
            Text(group.name).font(.title.bold())
            Text("exp.pdf.total \(Money.string(expenses.reduce(0) { $0 + $1.total }, group.currency))").font(.headline)
            Divider()
            ForEach(expenses) { expense in
                HStack {
                    Text(expense.date, format: .dateTime.day().month())
                    Text(expense.title)
                    Spacer()
                    Text(Money.string(expense.total, group.currency)).monospacedDigit()
                }
                .font(.callout)
            }
            Divider()
            Text("bal.title").font(.headline)
            ForEach(group.memberList) { member in
                HStack {
                    Text(member.name)
                    Spacer()
                    Text(Money.string(ledger.memberBalances[member.id] ?? 0, group.currency)).monospacedDigit()
                }
                .font(.callout)
            }
        }
        .foregroundStyle(.black)
        .padding(32)
        .background(.white)
        .environment(\.colorScheme, .light)
    }
}
