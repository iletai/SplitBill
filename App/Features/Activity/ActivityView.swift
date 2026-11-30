import BaseNavigationStack
import SplitBillCore
import SwiftData
import SwiftUI

/// All expenses and payments across groups, searchable and filterable.
struct ActivityView: View {
    enum Filter: CaseIterable { case all, mine, payments
        var title: LocalizedStringKey {
            switch self {
            case .all: "act.filter.all"
            case .mine: "act.filter.mine"
            case .payments: "act.filter.settlements"
            }
        }
    }

    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @Query(sort: \Payment.date, order: .reverse) private var payments: [Payment]
    @Environment(AppRouter.self) private var router
    @State private var search = ""
    @State private var filter = Filter.all

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.md) {
                Picker("act.filter.all", selection: $filter) {
                    ForEach(Filter.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                content
            }
            .padding(Spacing.lg)
        }
        .canvasBackground()
        .navigationTitle("act.title")
        .searchable(text: $search, prompt: "act.search")
    }

    private var rows: [ActivityRow] {
        var result: [ActivityRow] = []
        if filter != .payments {
            result += expenses.filter { filter == .all || involvesMe($0) }.map(ActivityRow.expense)
        }
        if filter != .mine { result += payments.map(ActivityRow.payment) }
        let query = search.trimmingCharacters(in: .whitespaces)
        if !query.isEmpty { result = result.filter { $0.title.localizedStandardContains(query) } }
        return result.sorted { $0.date > $1.date }
    }

    @ViewBuilder
    private var content: some View {
        if rows.isEmpty {
            if search.isEmpty {
                VStack(spacing: Spacing.md) {
                    Image(.emptyActivity).resizable().scaledToFit().frame(maxHeight: 200).accessibilityHidden(true)
                    Text("act.empty.title").displayFont(.title2)
                    Text("act.empty.body").multilineTextAlignment(.center).foregroundStyle(Color(.inkSecondary))
                }
                .padding(.top, Spacing.huge)
            } else {
                ContentUnavailableView.search(text: search)
            }
        } else {
            ForEach(rows) { row in rowView(row) }
        }
    }

    @ViewBuilder
    private func rowView(_ row: ActivityRow) -> some View {
        switch row {
        case .expense(let expense):
            if let group = expense.group {
                Button { _ = router.push(.expense(expense.id)) } label: { ExpenseRow(expense: expense, group: group) }
                    .buttonStyle(.plain)
            }
        case .payment(let payment):
            if let group = payment.group { PaymentRow(payment: payment, group: group) }
        }
    }

    private func involvesMe(_ expense: Expense) -> Bool {
        guard let me = expense.group?.me?.id else { return false }
        let payload = expense.payload
        return payload.paid[me] != nil || (payload.shares[me] ?? 0) > 0
    }
}

enum ActivityRow: Identifiable {
    case expense(Expense)
    case payment(Payment)

    var id: UUID {
        switch self {
        case .expense(let value): value.id
        case .payment(let value): value.id
        }
    }

    var date: Date {
        switch self {
        case .expense(let value): value.date
        case .payment(let value): value.date
        }
    }

    var title: String {
        switch self {
        case .expense(let value): value.title + " " + (value.group?.name ?? "")
        case .payment(let value): (value.group?.member(value.fromID)?.name ?? "") + " " + (value.group?.member(value.toID)?.name ?? "")
        }
    }
}

struct PaymentRow: View {
    let payment: Payment
    let group: SplitGroup

    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: "checkmark.seal.fill").foregroundStyle(Color(.owed))
                .frame(width: 44, height: 44).background(Color(.fill1), in: .circle).accessibilityHidden(true)
            VStack(alignment: .leading) {
                Text("bal.pays \(group.member(payment.fromID)?.name ?? "?") \(group.member(payment.toID)?.name ?? "?")")
                    .font(.body.weight(.semibold))
                Text(group.name).font(.footnote).foregroundStyle(Color(.inkSecondary))
            }
            Spacer()
            MoneyText(amount: payment.amount, currency: group.currency, style: .body)
        }
        .card(padding: Spacing.md)
        .accessibilityElement(children: .combine)
    }
}
