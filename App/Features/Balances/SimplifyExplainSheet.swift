import SplitBillCore
import SwiftUI

/// Worked example for "Simplify debts": the numbers are produced by the real engine, so the copy cannot drift from it.
struct SimplifyExplainSheet: View {
    @Environment(\.dismiss) private var dismiss

    private struct Person {
        let id: UUID
        let name: String
    }

    private let an = Person(id: UUID(), name: "An")
    private let chi = Person(id: UUID(), name: "Chi")
    private let dung = Person(id: UUID(), name: "Dũng")

    private struct Example {
        let title: LocalizedStringKey
        let payer: LocalizedStringKey
        let amount: Decimal
        let entry: LedgerEntry
    }

    private var expenses: [Example] {
        func entry(_ payer: Person, _ total: Decimal) -> LedgerEntry {
            LedgerEntry(paid: [payer.id: total], owed: Dictionary(uniqueKeysWithValues: [an, chi, dung].map { ($0.id, total / 3) }))
        }
        return [Example(title: "bx.e1", payer: "bx.e1s", amount: 900_000, entry: entry(an, 900_000)),
                Example(title: "bx.e2", payer: "bx.e2s", amount: 300_000, entry: entry(chi, 300_000)),
                Example(title: "bx.e3", payer: "bx.e3s", amount: 600_000, entry: entry(dung, 600_000))]
    }

    var body: some View {
        let entries = expenses.map(\.entry)
        let before = Debts.pairwise(entries: entries)
        let after = Debts.simplify(balances: Ledger.balances(entries: entries))
        NavigationStack {
            List {
                Section { Text("bx.example").font(.subheadline) }
                Section {
                    ForEach(Array(expenses.enumerated()), id: \.offset) { _, item in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(item.title)
                                Text(item.payer).font(.footnote).foregroundStyle(Color(.inkSecondary))
                            }
                            Spacer()
                            Text(Money.string(item.amount, .vnd)).monospacedDigit()
                        }
                    }
                }
                transfers("bx.before", before)
                transfers("bx.after", after)
                Section { Text("bx.body").font(.footnote).foregroundStyle(Color(.inkSecondary)) }
            }
            .scrollContentBackground(.hidden)
            .canvasBackground()
            .navigationTitle("bx.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("common.done") { dismiss() } } }
        }
    }

    private func transfers(_ title: LocalizedStringKey, _ list: [Transfer]) -> some View {
        Section {
            ForEach(list, id: \.self) { transfer in
                HStack {
                    Text(verbatim: "\(name(transfer.from)) → \(name(transfer.to))")
                    Spacer()
                    Text(Money.string(transfer.amount, .vnd)).monospacedDigit()
                }
            }
        } header: {
            HStack {
                Text(title)
                Spacer()
                Text("bx.transfers \(list.count)")
            }
        }
    }

    private func name(_ id: UUID) -> String { [an, chi, dung].first { $0.id == id }?.name ?? "?" }
}
