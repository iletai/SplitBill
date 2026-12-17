import SplitBillCore
import SwiftData
import SwiftUI

/// Manual expense editor (new + edit): VND keypad, payers, 5-mode split.
struct ExpenseEditorView: View {
    let group: SplitGroup
    var expense: Expense?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var draft: ExpenseDraft

    init(group: SplitGroup, expense: Expense? = nil) {
        self.group = group
        self.expense = expense
        let people = ExpenseDraft.people(of: group, keeping: expense?.payload.personIDs ?? [])
        if let expense {
            _draft = State(initialValue: ExpenseDraft(editing: expense, people: people, currency: group.currency))
        } else {
            _draft = State(initialValue: ExpenseDraft(people: people, currency: group.currency,
                                                      payerID: group.me?.id ?? people.first?.id ?? UUID()))
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    if draft.mode != .items { amountCard }
                    detailsCard
                    ExpensePayersSection(draft: draft)
                    ExpenseSplitSection(draft: draft)
                    if draft.mode == .items { ExpenseItemsSection(draft: draft) }
                    if expense != nil { deleteButton }
                }
                .padding(Spacing.lg)
            }
            .keyboardDismissible()
            .canvasBackground()
            .navigationTitle(expense == nil ? "ex.title.new" : "ex.title.edit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("common.cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.save") { save() }
                        .disabled(!draft.canSave)
                        .accessibilityIdentifier("expense.save")
                }
            }
        }
        .presentationDragIndicator(.visible)
    }

    private var amountCard: some View {
        VStack(spacing: Spacing.lg) {
            VStack(spacing: Spacing.xs) {
                Text("ex.amount").font(.footnote).foregroundStyle(Color(.inkMeta))
                MoneyText(amount: draft.amount, currency: draft.currency, style: .largeTitle, weight: .bold)
                    .foregroundStyle(Color(.ink))
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .animation(.snappy, value: draft.amount)
                    .accessibilityIdentifier("expense.amount")
            }
            VNDKeypad(amount: $draft.amount)
        }
        .card()
    }

    private var detailsCard: some View {
        VStack(spacing: 0) {
            TextField("ex.desc", text: $draft.title, prompt: Text("ex.desc").foregroundStyle(Color(.inkMeta)))
                .frame(minHeight: 44)
                .accessibilityIdentifier("expense.title")
            Divider()
            DatePicker("ex.date", selection: $draft.date, displayedComponents: .date).frame(minHeight: 44)
            Divider()
            Picker("ex.category", selection: $draft.category) {
                ForEach(ExpenseCategory.allCases, id: \.self) { category in
                    Label(LocalizedStringKey(category.titleKey), systemImage: category.symbol).tag(category)
                }
            }
            .frame(minHeight: 44)
            Divider()
            TextField("ex.note", text: $draft.note, prompt: Text("ex.note").foregroundStyle(Color(.inkMeta)), axis: .vertical).frame(minHeight: 44)
        }
        .card(padding: Spacing.lg)
    }

    private var deleteButton: some View {
        Button("ex.delete", role: .destructive) {
            if let expense { context.delete(expense) }
            dismiss()
        }
        .frame(minHeight: 44)
        .accessibilityIdentifier("expense.delete")
    }

    private func save() {
        let target = expense ?? Expense(title: draft.title, total: draft.total)
        if expense == nil {
            context.insert(target)
            target.group = group
            AnalyticsService.shared.log(.expenseAdded(mode: draft.mode))
        }
        draft.apply(to: target)
        dismiss()
    }
}
