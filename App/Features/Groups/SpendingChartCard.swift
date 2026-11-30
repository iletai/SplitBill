import Charts
import BaseNavigationStack
import SplitBillCore
import SwiftUI

/// Pro: spending by category. Free users see a locked teaser that opens the paywall.
struct SpendingChartCard: View {
    let group: SplitGroup
    @Environment(\.isPro) private var isPro
    @Environment(AppRouter.self) private var router

    private var totals: [(category: ExpenseCategory, total: Double)] {
        Dictionary(grouping: group.expenseList, by: \.category)
            .map { ($0.key, $0.value.reduce(0) { $0 + NSDecimalNumber(decimal: $1.total).doubleValue }) }
            .sorted { $0.total > $1.total }
    }

    var body: some View {
        if !group.expenseList.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.md) {
                Label("gd.charts", systemImage: isPro ? "chart.pie.fill" : "crown.fill").font(.headline)
                if isPro {
                    Chart(totals, id: \.category) { entry in
                        BarMark(x: .value("amount", entry.total), y: .value("category", String(localized: String.LocalizationValue(entry.category.titleKey))))
                            .foregroundStyle(Color(.lantern))
                    }
                    .chartXAxis(.hidden)
                    .frame(height: CGFloat(max(totals.count, 1)) * 40)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("gd.charts"))
                    .accessibilityValue(Text(totals.map { "\(String(localized: String.LocalizationValue($0.category.titleKey))) \(Money.spoken(Decimal($0.total), group.currency))" }.joined(separator: ", ")))
                } else {
                    Button("pw.f4") { _ = router.present(cover: .paywall) }.frame(minHeight: 44)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }
}
