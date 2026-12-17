import SplitBillCore
import SwiftUI

/// Items mode in the manual editor: add lines, tap people per line (same cards as the scan flow).
struct ExpenseItemsSection: View {
    @Bindable var draft: ExpenseDraft

    var body: some View {
        VStack(spacing: Spacing.md) {
            ForEach($draft.items) { $line in
                VStack(spacing: Spacing.sm) {
                    HStack {
                        TextField("rv.itemName", text: $line.name, prompt: Text("rv.itemName").foregroundStyle(Color(.inkMeta))).frame(minHeight: 44)
                        TextField("0", value: $line.price, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 110, minHeight: 44)
                    }
                    ItemChipRow(draft: draft, lineID: line.id)
                }
                .card()
            }
            Button {
                draft.items.append(ReceiptLine(name: "", price: 0))
            } label: {
                Label("rv.addItem", systemImage: "plus")
            }
            .buttonStyle(.soft)
            .accessibilityIdentifier("expense.addItem")
            if !draft.items.isEmpty { Text("assign.includes").font(.footnote).foregroundStyle(Color(.inkMeta)) }
        }
    }
}

/// Wrapping row of assign chips for one item.
struct ItemChipRow: View {
    let draft: ExpenseDraft
    let lineID: UUID

    var body: some View {
        let line = draft.items.first { $0.id == lineID }
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: Spacing.xs)], alignment: .leading, spacing: Spacing.xs) {
            ForEach(draft.people) { person in
                AssignChip(name: person.name, hue: person.hue, isOn: line?.assignees[person.id] != nil) {
                    draft.toggleAssign(item: lineID, person: person.id)
                }
            }
        }
    }
}
