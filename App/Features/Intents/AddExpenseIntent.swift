import AppIntents
import SplitBillCore
import SwiftData
import WidgetKit

/// "Add expense in SplitBill": equal split among all members, paid by me. Runs in the app process, no UI.
struct AddExpenseIntent: AppIntent {
    static let title: LocalizedStringResource = "intent.add"
    static let description = IntentDescription("intent.add.description")

    @Parameter(title: "Group") var group: GroupEntity
    @Parameter(title: "Amount") var amount: Int
    @Parameter(title: "Title") var title: String?

    static var parameterSummary: some ParameterSummary {
        Summary("Add \(\.$amount) to \(\.$group)") { \.$title }
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let context = AppContainer.shared.mainContext
        let id = group.id
        guard let found = try context.fetch(FetchDescriptor<SplitGroup>(predicate: #Predicate { $0.id == id })).first,
              amount > 0 else { throw AddExpenseError.invalid }
        let people = ExpenseDraft.people(of: found)
        let draft = ExpenseDraft(people: people, currency: found.currency, payerID: found.me?.id ?? people.first?.id ?? UUID())
        draft.title = (title?.isEmpty == false ? title : nil) ?? found.name
        draft.amount = Decimal(amount)
        guard draft.canSave else { throw AddExpenseError.invalid }
        let expense = Expense(title: draft.title, total: draft.total)
        context.insert(expense)
        expense.group = found
        draft.apply(to: expense)
        try context.save()
        SnapshotWriter.write(context: context)
        return .result(dialog: "intent.added")
    }

    enum AddExpenseError: Error, CustomLocalizedStringResourceConvertible {
        case invalid
        var localizedStringResource: LocalizedStringResource { "intent.invalid" }
    }
}

struct SplitBillShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: AddExpenseIntent(), phrases: ["Add an expense in \(.applicationName)", "Thêm khoản chi trong \(.applicationName)"],
                    shortTitle: "intent.add", systemImageName: "plus.circle")
    }
}
