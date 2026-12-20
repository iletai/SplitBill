import SplitBillCore
import SwiftUI

/// Equal split of the receipt total: pick who takes part; households count by weight, leftover đồng by largest remainder.
struct EqualSplitView: View {
    @Bindable var model: ScanFlowModel
    @State private var showEditTotal = false

    private var draft: ExpenseDraft { model.draft }

    var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                totalCard
                whoCard
                RoundingToggle(draft: draft).card()
                roundingNote
            }
            .padding(Spacing.lg)
        }
        .canvasBackground()
        .safeAreaInset(edge: .bottom) { footer }
        .navigationTitle("eq.title")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showEditTotal) { EditTotalSheet(draft: draft) }
    }

    private var totalCard: some View {
        VStack(spacing: Spacing.xs) {
            Text("eq.total").font(.footnote).foregroundStyle(Color(.inkMeta))
            MoneyText(amount: draft.amount, currency: draft.currency, style: .largeTitle, weight: .bold)
                .foregroundStyle(Color(.ink))
                .lineLimit(2)
                .minimumScaleFactor(0.6)
                .accessibilityIdentifier("equal.total")
            source
            if !draft.charges.isEmpty { Text("assign.includes").font(.caption).foregroundStyle(Color(.inkMeta)) }
            Button("eq.editTotal") { showEditTotal = true }
                .frame(minHeight: 44)
                .accessibilityIdentifier("equal.editTotal")
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    @ViewBuilder
    private var source: some View {
        if draft.amount != draft.receiptTotal {
            Text("eq.edited \(Money.string(draft.receiptTotal, draft.currency))")
                .font(.subheadline).foregroundStyle(Color(.inkSecondary)).multilineTextAlignment(.center)
        } else {
            VStack(spacing: 2) {
                Text("eq.fromReceipt").font(.subheadline).foregroundStyle(Color(.inkSecondary))
                if let printed = draft.printedTotal {
                    let diff = draft.itemsTotal - printed
                    if diff == 0 {
                        Label("rv.match", systemImage: "checkmark.seal.fill").foregroundStyle(Color(.owed))
                    } else {
                        Label("rv.mismatch \(Money.string(abs(diff), draft.currency))", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(Color(.owe))
                    }
                }
            }
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
        }
    }

    // MARK: Who's in

    private var whoCard: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack(alignment: .firstTextBaseline) {
                Text("eq.who").font(.headline)
                Spacer()
                Text(countText(draft.people.filter { draft.included.contains($0.id) })).font(.footnote).foregroundStyle(Color(.inkSecondary))
            }
            ForEach(blocks, id: \.id) { block in
                if let name = block.name {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(name).font(.subheadline.weight(.semibold))
                        Text(countText(block.people.filter { draft.included.contains($0.id) })).font(.caption).foregroundStyle(Color(.inkMeta))
                    }
                    .padding(.top, Spacing.xs)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                }
                ForEach(block.people) { row($0) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    /// Household members sit together under the household's name, at the position of its first member.
    private var blocks: [Block] {
        var result: [Block] = []
        for person in draft.people {
            if let name = person.householdName, let index = result.firstIndex(where: { $0.name == name }) {
                result[index].people.append(person)
            } else {
                result.append(Block(id: person.id, name: person.householdName, people: [person]))
            }
        }
        return result
    }

    private struct Block {
        let id: UUID
        let name: String?
        var people: [ExpenseDraft.Person]
    }

    private func countText(_ people: [ExpenseDraft.Person]) -> String {
        String(format: String(localized: "eq.count"), people.count, people.reduce(Decimal(0)) { $0 + $1.weight }.formatted())
    }

    private func row(_ person: ExpenseDraft.Person) -> some View {
        Toggle(isOn: includedBinding(person.id)) {
            HStack(spacing: Spacing.md) {
                PersonAvatar(name: person.name, hue: person.hue)
                VStack(alignment: .leading, spacing: 2) {
                    Text(person.name).lineLimit(2)
                    if person.weight != 1 {
                        Text("eq.weight \(person.weight.formatted())").font(.caption).foregroundStyle(Color(.inkSecondary))
                    }
                }
                Spacer(minLength: Spacing.sm)
                Text(Money.string(draft.result.shares[person.id] ?? 0, draft.currency))
                    .amountFont(.subheadline, weight: .semibold)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .frame(minHeight: 44)
        .accessibilityIdentifier("equal.person")
    }

    private func includedBinding(_ id: UUID) -> Binding<Bool> {
        Binding(get: { draft.included.contains(id) },
                set: { if $0 { draft.included.insert(id) } else { draft.included.remove(id) } })
    }

    @ViewBuilder
    private var roundingNote: some View {
        let rounding = draft.equalRounding
        if rounding.remainder > 0 {
            Text(String(format: String(localized: "adj.round.body"), Money.string(rounding.remainder, draft.currency),
                        rounding.names.formatted(.list(type: .and))))
                .font(.footnote).foregroundStyle(Color(.inkSecondary))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: Footer

    private var blocker: LocalizedStringKey? {
        if draft.included.isEmpty { return "eq.none" }
        return draft.amount > 0 ? nil : "eq.zero"
    }

    private var footer: some View {
        VStack(spacing: Spacing.sm) {
            if let blocker {
                Label(blocker, systemImage: "info.circle").font(.footnote).foregroundStyle(Color(.inkSecondary))
            }
            Button("eq.next") { model.path.append(.finish) }
                .buttonStyle(.lantern)
                .disabled(blocker != nil)
                .accessibilityIdentifier("equal.next")
            Button("eq.toItems") { model.choose(.items, replacing: true) }
                .font(.subheadline.weight(.semibold)).foregroundStyle(Color(.lanternInk))
                .frame(minHeight: 44)
                .accessibilityIdentifier("equal.toItems")
        }
        .padding(Spacing.lg)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
}

/// Keypad to correct the total; "Use the receipt total" goes back to the printed amount.
private struct EditTotalSheet: View {
    @Bindable var draft: ExpenseDraft
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    MoneyText(amount: draft.amount, currency: draft.currency, style: .largeTitle, weight: .bold)
                        .foregroundStyle(Color(.ink))
                        .lineLimit(2)
                        .minimumScaleFactor(0.6)
                    VNDKeypad(amount: $draft.amount)
                    Button("eq.resetTotal") { draft.amount = draft.receiptTotal }
                        .frame(minHeight: 44)
                        .disabled(draft.amount == draft.receiptTotal)
                        .accessibilityIdentifier("equal.resetTotal")
                }
                .padding(Spacing.lg)
            }
            .canvasBackground()
            .navigationTitle("eq.editTotal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("common.done") { dismiss() } } }
        }
        .presentationDetents([.large])
    }
}
