import SplitBillCore
import SwiftUI

/// Split mode picker plus the per-person inputs for the chosen mode.
struct ExpenseSplitSection: View {
    @Bindable var draft: ExpenseDraft

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("ex.split").font(.headline)
            SplitModePicker(mode: $draft.mode)
            if draft.mode != .items {
                ForEach(draft.people) { person in row(person) }
                status
                if draft.mode != .exact { RoundingToggle(draft: draft) }
            }
        }
        .card()
        .onChange(of: draft.mode) { _, mode in seedValues(for: mode) }
    }

    private func row(_ person: ExpenseDraft.Person) -> some View {
        HStack(spacing: Spacing.md) {
            PersonAvatar(name: person.name, hue: person.hue)
            Text(person.name).lineLimit(2)
            Spacer(minLength: Spacing.sm)
            input(person)
            Text(Money.string(draft.result.shares[person.id] ?? 0, draft.currency))
                .amountFont(.subheadline, weight: .semibold)
                .frame(minWidth: 84, alignment: .trailing)
        }
        .frame(minHeight: 44)
    }

    @ViewBuilder
    private func input(_ person: ExpenseDraft.Person) -> some View {
        switch draft.mode {
        case .equal:
            Toggle("", isOn: includedBinding(person.id)).labelsHidden()
                .accessibilityLabel(person.name)
        case .shares:
            Stepper(value: valueBinding(person.id), in: 0...99, step: 0.5) {
                Text(valueBinding(person.id).wrappedValue, format: .number).monospacedDigit()
            }
            .fixedSize()
        case .percent, .exact:
            TextField("0", value: valueBinding(person.id), format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 90, minHeight: 44)
        case .items:
            EmptyView()
        }
    }

    @ViewBuilder
    private var status: some View {
        let result = draft.result
        if !result.isValid {
            Label {
                switch result.issues.first {
                case .percentTotal(let total): Text("ex.percentTotal \(total.formatted())")
                default: Text("ex.remaining \(Money.string(result.remaining, draft.currency))")
                }
            } icon: {
                Image(systemName: "exclamationmark.triangle.fill")
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color(.owe))
        }
    }

    private func includedBinding(_ id: UUID) -> Binding<Bool> {
        Binding(get: { draft.included.contains(id) },
                set: { if $0 { draft.included.insert(id) } else { draft.included.remove(id) } })
    }

    private func valueBinding(_ id: UUID) -> Binding<Decimal> {
        Binding(get: { draft.values[id] ?? 0 }, set: { draft.set(\.values, id, to: $0) })
    }

    /// Sensible starting numbers when a mode is picked, so the split is valid right away.
    private func seedValues(for mode: SplitMode) {
        switch mode {
        case .shares: draft.values = Dictionary(uniqueKeysWithValues: draft.people.map { ($0.id, Decimal(1)) })
        case .percent:
            let parts = Allocator.allocate(100, weights: draft.people.map { _ in 1 }, currency: .vnd)
            draft.values = Dictionary(uniqueKeysWithValues: zip(draft.people.map(\.id), parts))
        case .exact:
            let parts = Allocator.allocate(draft.amount, weights: draft.people.map { _ in 1 }, currency: draft.currency)
            draft.values = Dictionary(uniqueKeysWithValues: zip(draft.people.map(\.id), parts))
        default: break
        }
    }
}
