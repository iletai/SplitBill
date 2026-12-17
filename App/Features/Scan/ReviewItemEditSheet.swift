import SplitBillCore
import SwiftUI

/// Fix or add one receipt line: name, quantity, unit price and line total (quantity x unit price stays in sync).
struct ReviewItemEditSheet: View {
    let draft: ExpenseDraft
    /// nil adds a new line.
    let lineID: UUID?
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var quantity: Decimal = 1
    @State private var unit: Decimal = 0
    @State private var total: Decimal = 0
    @State private var scannedName = ""

    private var currency: Currency { draft.currency }
    private var canSave: Bool { total > 0 && !name.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("ocr.edit.name", text: $name, prompt: Text("ocr.edit.name").foregroundStyle(Color(.inkMeta)))
                        .frame(minHeight: 44)
                        .accessibilityIdentifier("review.edit.name")
                    if lineID != nil, !scannedName.isEmpty, scannedName != name {
                        Text("ocr.edit.scanned \(scannedName)").font(.footnote).foregroundStyle(Color(.inkMeta))
                    }
                }
                Section {
                    LabeledContent("ocr.edit.qty") {
                        TextField("1", value: quantityBinding, format: .number)
                            .keyboardType(.decimalPad).multilineTextAlignment(.trailing)
                    }
                    .frame(minHeight: 44)
                    LabeledContent("ocr.edit.unit") {
                        TextField("0", value: unitBinding, format: .number)
                            .keyboardType(.numberPad).multilineTextAlignment(.trailing)
                    }
                    .frame(minHeight: 44)
                    LabeledContent("ocr.edit.line") {
                        TextField("0", value: totalBinding, format: .number)
                            .keyboardType(.numberPad).multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("review.edit.total")
                    }
                    .frame(minHeight: 44)
                } footer: {
                    Text("ocr.edit.lineHint")
                }
                if lineID != nil {
                    Section {
                        Button("ocr.edit.delete", role: .destructive) {
                            draft.items.removeAll { $0.id == lineID }
                            dismiss()
                        }
                        .frame(minHeight: 44)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .canvasBackground()
            .navigationTitle(lineID == nil ? "rv.addItem" : "ocr.edit.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("common.cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.save", action: save).disabled(!canSave).accessibilityIdentifier("review.edit.save")
                }
            }
        }
        .presentationDetents([.large])
        .onAppear(perform: load)
    }

    private var quantityBinding: Binding<Decimal> {
        Binding(get: { quantity }, set: { quantity = max($0, 0); total = currency.round(quantity * unit) })
    }

    private var unitBinding: Binding<Decimal> {
        Binding(get: { unit }, set: { unit = max($0, 0); total = currency.round(quantity * unit) })
    }

    private var totalBinding: Binding<Decimal> {
        Binding(get: { total }, set: { total = max($0, 0); unit = quantity > 0 ? currency.round(total / quantity) : total })
    }

    private func load() {
        guard let lineID, let line = draft.items.first(where: { $0.id == lineID }) else { return }
        name = line.name
        scannedName = line.name
        quantity = max(line.quantity, 1)
        total = line.price
        unit = currency.round(line.price / quantity)
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        if let lineID, let index = draft.items.firstIndex(where: { $0.id == lineID }) {
            draft.items[index].name = trimmed
            draft.items[index].quantity = quantity
            draft.items[index].price = total
            draft.flagged.remove(lineID)
        } else {
            draft.items.append(ReceiptLine(name: trimmed, quantity: quantity, price: total))
        }
        dismiss()
    }
}
