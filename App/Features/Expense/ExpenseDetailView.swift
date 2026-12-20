import BaseNavigationStack
import SplitBillCore
import SwiftData
import SwiftUI

struct ExpenseDetailLoader: View {
    @Query private var expenses: [Expense]

    init(id: UUID) {
        _expenses = Query(filter: #Predicate { $0.id == id })
    }

    var body: some View {
        if let expense = expenses.first, let group = expense.group {
            ExpenseDetailView(expense: expense, group: group)
        } else {
            ContentUnavailableView("common.error.title", systemImage: "questionmark.folder")
        }
    }
}

struct ExpenseEditLoader: View {
    @Query private var expenses: [Expense]

    init(id: UUID) {
        _expenses = Query(filter: #Predicate { $0.id == id })
    }

    var body: some View {
        if let expense = expenses.first, let group = expense.group {
            ExpenseEditorView(group: group, expense: expense)
        }
    }
}

/// Read-only expense: total, payers, per-person shares, items and receipt photo.
struct ExpenseDetailView: View {
    let expense: Expense
    let group: SplitGroup
    @Environment(AppRouter.self) private var router

    var body: some View {
        let payload = expense.payload
        ScrollView {
            VStack(spacing: Spacing.lg) {
                VStack(spacing: Spacing.xs) {
                    Label(LocalizedStringKey(expense.category.titleKey), systemImage: expense.category.symbol)
                        .font(.footnote).foregroundStyle(Color(.inkMeta))
                    MoneyText(amount: expense.total, currency: group.currency, style: .largeTitle, weight: .bold)
                        .foregroundStyle(Color(.ink))
                    Text(expense.date, format: .dateTime.day().month().year()).font(.subheadline).foregroundStyle(Color(.inkSecondary))
                }
                .frame(maxWidth: .infinity)
                if !payload.items.isEmpty {
                    VStack(spacing: Spacing.xs) {
                        receiptSheet(payload)
                        // An equal split keeps the scanned lines for reference; nobody is assigned to them.
                        if expense.mode != .items {
                            Text("ex.items.reference").font(.footnote).foregroundStyle(Color(.inkSecondary))
                        }
                    }
                }
                paidCard(payload)
                sharesCard(payload)
                if !expense.note.isEmpty { Text(expense.note).card().frame(maxWidth: .infinity, alignment: .leading) }
                if let data = expense.receiptData, let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFit().clipShape(.rect(cornerRadius: Radius.card))
                        .accessibilityLabel("ex.receipt")
                }
            }
            .padding(Spacing.lg)
        }
        .canvasBackground()
        .navigationTitle(expense.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("common.edit") { _ = router.present(sheet: .expenseEdit(expense.id)) }
                    .accessibilityIdentifier("expense.edit")
            }
        }
    }

    private func receiptSheet(_ payload: ExpensePayload) -> some View {
        ReceiptSheet {
            ForEach(payload.items) { line in
                HStack {
                    Text(line.name)
                    Spacer()
                    Text(Money.string(line.price, group.currency)).monospacedDigit()
                }
            }
        }
    }

    private func paidCard(_ payload: ExpensePayload) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("ex.paidBy").font(.headline)
            ForEach(payload.paid.sorted { $0.value > $1.value }, id: \.key) { id, amount in
                personLine(id, amount)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func sharesCard(_ payload: ExpensePayload) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("ex.split").font(.headline)
            ForEach(payload.shares.sorted { $0.value > $1.value }, id: \.key) { id, amount in
                personLine(id, amount)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func personLine(_ id: UUID, _ amount: Decimal) -> some View {
        HStack {
            PersonAvatar(name: group.member(id)?.name ?? "?", hue: group.member(id)?.hueIndex ?? 0)
            Text(group.member(id)?.name ?? "?")
            Spacer()
            MoneyText(amount: amount, currency: group.currency, style: .body)
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }
}
