import SwiftData
import SwiftUI

/// Last step: name the expense, choose who paid, save.
struct ScanFinishView: View {
    @Bindable var model: ScanFlowModel
    let group: SplitGroup
    let onDone: () -> Void
    @Environment(\.modelContext) private var context

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                VStack(spacing: Spacing.xs) {
                    Text("common.total").font(.footnote).foregroundStyle(Color(.inkMeta))
                    MoneyText(amount: model.draft.total, currency: model.draft.currency, style: .largeTitle, weight: .bold)
                        .foregroundStyle(Color(.ink))
                }
                TextField("ex.desc", text: $model.draft.title, prompt: Text("ex.desc").foregroundStyle(Color(.inkMeta)))
                    .frame(minHeight: 44)
                    .card()
                    .accessibilityIdentifier("finish.title")
                ExpensePayersSection(draft: model.draft)
                Button("common.save") { save() }
                    .buttonStyle(.lantern)
                    .disabled(!model.draft.canSave)
                    .accessibilityIdentifier("finish.save")
            }
            .padding(Spacing.lg)
        }
        .keyboardDismissible()
        .canvasBackground()
        .navigationTitle("ex.title.new")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if model.draft.title.isEmpty { model.draft.title = group.name } }
    }

    private func save() {
        let expense = Expense(title: model.draft.title, total: model.draft.total)
        context.insert(expense)
        expense.group = group
        model.draft.apply(to: expense)
        AnalyticsService.shared.log(.expenseAdded(mode: model.draft.mode))
        onDone()
    }
}
