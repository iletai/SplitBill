import Foundation
import Observation
import SplitBillCore

/// Editable state shared by the manual editor and the scan flow (review -> assign -> save).
@MainActor
@Observable
final class ExpenseDraft {
    struct Person: Identifiable, Hashable {
        let id: UUID
        let name: String
        let hue: Int
        let weight: Decimal
    }

    let people: [Person]
    var currency: Currency
    var title = ""
    var amount: Decimal = 0
    var date = Date()
    var category = ExpenseCategory.food
    var note = ""
    var mode = SplitMode.equal
    var payerID: UUID
    var multiPayer = false
    var paidAmounts: [UUID: Decimal] = [:]
    /// Equal mode: who takes part. Shares/percent/exact: `values` hold the numbers.
    var included: Set<UUID>
    var values: [UUID: Decimal] = [:]
    var items: [ReceiptLine] = []
    var charges: [Charge] = []
    var receiptData: Data?
    var printedTotal: Decimal?
    /// Scanned lines the parser was unsure about; cleared per line once the user edits it.
    var flagged: Set<UUID> = []

    init(people: [Person], currency: Currency, payerID: UUID) {
        self.people = people
        self.currency = currency
        self.payerID = payerID
        included = Set(people.map(\.id))
    }

    var result: SplitResult {
        let participants = people.filter { included.contains($0.id) || mode == .items }
            .map { Participant(id: $0.id, weight: $0.weight) }
        return SplitEngine.compute(SplitRequest(total: amount, currency: currency, mode: mode, participants: participants,
                                                values: values, items: items, charges: charges))
    }

    var total: Decimal { mode == .items ? result.total : amount }

    var paid: [UUID: Decimal] {
        multiPayer ? paidAmounts.filter { $0.value > 0 } : [payerID: total]
    }

    var paidRemaining: Decimal { total - paid.values.reduce(0, +) }

    /// Items subtotal in the draft's currency, for the review screen.
    var itemsSubtotal: Decimal { items.reduce(0) { $0 + currency.round($1.price) } }

    var canSave: Bool {
        total > 0 && result.isValid && paidRemaining == 0 && !title.trimmingCharacters(in: .whitespaces).isEmpty
    }

    func toggleAssign(item itemID: UUID, person personID: UUID) {
        guard let index = items.firstIndex(where: { $0.id == itemID }) else { return }
        if items[index].assignees[personID] == nil {
            items[index].assignees[personID] = 1
        } else {
            items[index].assignees[personID] = nil
        }
    }

    func assignAll(item itemID: UUID) {
        guard let index = items.firstIndex(where: { $0.id == itemID }) else { return }
        let everyone = items[index].assignees.count == people.count
        items[index].assignees = everyone ? [:] : Dictionary(uniqueKeysWithValues: people.map { ($0.id, Decimal(1)) })
    }

    var unassignedCount: Int { items.filter { $0.assignees.isEmpty }.count }

    func payload() -> ExpensePayload {
        ExpensePayload(paid: paid, shares: result.shares, values: values,
                       participants: people.filter { included.contains($0.id) || mode == .items }
                           .map { Participant(id: $0.id, weight: $0.weight) },
                       items: items, charges: charges)
    }

    func apply(to expense: Expense) {
        expense.title = title.trimmingCharacters(in: .whitespaces)
        expense.total = total
        expense.date = date
        expense.categoryRaw = category.rawValue
        expense.note = note
        expense.modeRaw = mode.rawValue
        expense.receiptData = receiptData
        expense.payload = payload()
        expense.updatedAt = Date()
    }

    convenience init(editing expense: Expense, people: [Person], currency: Currency) {
        let payload = expense.payload
        // Keep the household weights the bill was saved with, so a later weight change does not re-split old bills.
        let savedWeights = Dictionary(payload.participants.map { ($0.id, $0.weight) }) { first, _ in first }
        let people = people.map { Person(id: $0.id, name: $0.name, hue: $0.hue, weight: savedWeights[$0.id] ?? $0.weight) }
        self.init(people: people, currency: currency, payerID: payload.paid.keys.first ?? people.first?.id ?? UUID())
        title = expense.title
        amount = expense.total
        date = expense.date
        category = expense.category
        note = expense.note
        mode = expense.mode
        values = payload.values
        items = payload.items
        charges = payload.charges
        receiptData = expense.receiptData
        if !payload.participants.isEmpty { included = Set(payload.participants.map(\.id)) }
        if payload.paid.count > 1 {
            multiPayer = true
            paidAmounts = payload.paid
        }
    }
}

extension ExpenseDraft {
    /// Roster for pickers. `keeping` adds removed members an existing expense still points at.
    static func people(of group: SplitGroup, keeping ids: Set<UUID> = []) -> [Person] {
        (group.memberList + (group.members ?? []).filter { $0.isArchived && ids.contains($0.id) }).map { Person(id: $0.id, name: $0.name, hue: $0.hueIndex, weight: $0.weight) }
    }
}
