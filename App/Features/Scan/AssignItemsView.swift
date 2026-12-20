import SplitBillCore
import SwiftUI

/// Assign: tap people on each item; the tray at the bottom shows live per-person totals incl. VAT and service.
struct AssignItemsView: View {
    @Bindable var model: ScanFlowModel
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var splitLine: ReceiptLine?
    @State private var showBreakdown = false

    private var draft: ExpenseDraft { model.draft }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text("assign.hint").foregroundStyle(Color(.inkSecondary))
                    if draft.unassignedCount > 0 {
                        Text("assign.unassigned \(draft.unassignedCount)").font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color(.lanternInk))
                    }
                }
                ForEach(draft.items) { line in itemCard(line) }
            }
            .padding(Spacing.lg)
        }
        .canvasBackground()
        .safeAreaInset(edge: .bottom) { tray }
        .navigationTitle("assign.title")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("assign.toEqual") { model.choose(.equal, replacing: true) }.accessibilityIdentifier("assign.toEqual")
            }
        }
        .sheet(item: $splitLine) { line in ItemSharesSheet(draft: draft, lineID: line.id) }
        .sheet(isPresented: $showBreakdown) { BreakdownSheet(draft: draft) }
    }

    private func itemCard(_ line: ReceiptLine) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                Text(line.name).font(.headline).foregroundStyle(Color(.ink))
                Spacer()
                Text(Money.string(line.price, draft.currency)).amountFont(.subheadline, weight: .semibold)
                    .foregroundStyle(Color(.inkSecondary))
            }
            ItemChipRow(draft: draft, lineID: line.id)
            HStack {
                Text("assign.shared \(line.assignees.count)").font(.subheadline).foregroundStyle(Color(.inkSecondary))
                Spacer()
                Button("assign.everyone") { draft.assignAll(item: line.id) }.frame(minHeight: 44)
                    .accessibilityIdentifier("assign.everyone")
                if line.assignees.count > 1 {
                    Button("assign.splitItem") { splitLine = line }.frame(minHeight: 44)
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color(.lanternInk))
        }
        .card()
        .accessibilityElement(children: .contain)
    }

    private var tray: some View {
        let shares = draft.result.shares
        return VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                Button { showBreakdown = true } label: {
                    Label("bd.title", systemImage: "list.bullet.below.rectangle").font(.footnote.weight(.semibold))
                }
                .frame(minHeight: 44)
                .accessibilityIdentifier("assign.breakdown")
                Spacer()
                Button("assign.done") { model.path.append(.finish) }
                    .buttonStyle(.lantern)
                    .frame(maxWidth: 140)
                    .disabled(draft.unassignedCount > 0)
                    .accessibilityIdentifier("assign.done")
            }
            Text("assign.includes").font(.caption).foregroundStyle(Color(.inkMeta))
            RoundingToggle(draft: draft)
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Spacing.sm) { ForEach(draft.people) { trayRow($0, shares) } }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Spacing.lg) { ForEach(draft.people) { trayRow($0, shares) } }
                }
            }
        }
        .padding(Spacing.lg)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }

    @ViewBuilder
    private func trayRow(_ person: ExpenseDraft.Person, _ shares: [UUID: Decimal]) -> some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(HStackLayout(spacing: Spacing.md)) : AnyLayout(VStackLayout(spacing: Spacing.xs))
        layout {
            PersonAvatar(name: person.name, hue: person.hue, size: 32)
            // Never truncate an amount: the tray scrolls sideways, each cell is at least 96 pt wide.
            Text(Money.string(shares[person.id] ?? 0, draft.currency)).amountFont(.footnote, weight: .semibold)
                .contentTransition(.numericText())
                .fixedSize(horizontal: true, vertical: false)
        }
        .frame(minWidth: typeSize.isAccessibilitySize ? nil : 96)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(person.name), \(Money.spoken(shares[person.id] ?? 0, draft.currency))")
    }
}

/// Per-share counts for one item (e.g. A had two portions, B one).
struct ItemSharesSheet: View {
    let draft: ExpenseDraft
    let lineID: UUID
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                ForEach(draft.people.filter { draft.items.first { $0.id == lineID }?.assignees[$0.id] != nil }) { person in
                    Stepper(value: binding(person.id), in: 0.5...20, step: 0.5) {
                        HStack {
                            PersonAvatar(name: person.name, hue: person.hue)
                            Text(person.name)
                            Spacer()
                            Text(binding(person.id).wrappedValue, format: .number).monospacedDigit()
                        }
                    }
                    .frame(minHeight: 44)
                }
            }
            .navigationTitle("assign.splitItem")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("common.done") { dismiss() } } }
        }
        .presentationDetents([.medium])
    }

    private func binding(_ id: UUID) -> Binding<Double> {
        Binding(
            get: {
                let value = draft.items.first { $0.id == lineID }?.assignees[id] ?? 1
                return NSDecimalNumber(decimal: value).doubleValue
            },
            set: { newValue in
                guard let index = draft.items.firstIndex(where: { $0.id == lineID }) else { return }
                draft.items[index].assignees[id] = Decimal(string: String(newValue)) ?? 1
            })
    }
}
