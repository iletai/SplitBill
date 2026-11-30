import SwiftUI

/// Custom keypad: 1-9, 000, 0, delete. No decimal key (VND has no minor unit). Long-press delete clears.
struct VNDKeypad: View {
    @Binding var amount: Decimal
    /// Keeps the amount inside what Decimal and the UI can show without overflow.
    static let maxAmount: Decimal = 999_999_999_999

    @State private var tick = 0

    private let rows: [[Key]] = [
        [.digit(1), .digit(2), .digit(3)], [.digit(4), .digit(5), .digit(6)],
        [.digit(7), .digit(8), .digit(9)], [.triple, .digit(0), .delete]
    ]

    enum Key: Hashable {
        case digit(Int), triple, delete
    }

    var body: some View {
        Grid(horizontalSpacing: Spacing.sm, verticalSpacing: Spacing.sm) {
            ForEach(rows.indices, id: \.self) { row in
                GridRow {
                    ForEach(rows[row], id: \.self) { key in keyView(key) }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: tick)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("keypad")
    }

    @ViewBuilder
    private func keyView(_ key: Key) -> some View {
        switch key {
        case .delete:
            Button { press(key) } label: {
                Image(systemName: "delete.left").font(.title2).frame(maxWidth: .infinity, minHeight: 64)
            }
            .buttonStyle(KeyStyle())
            .accessibilityIdentifier("key.delete")
            .simultaneousGesture(LongPressGesture(minimumDuration: 0.5).onEnded { _ in
                amount = 0
                tick += 1
            })
            .accessibilityLabel("keypad.delete")
            .accessibilityAction(named: "keypad.clear") { amount = 0 }
        case .digit(let digit):
            Button { press(key) } label: {
                Text("\(digit)").font(.title.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 64)
            }
            .buttonStyle(KeyStyle())
            .accessibilityIdentifier("key.\(digit)")
        case .triple:
            Button { press(key) } label: {
                Text("000").font(.title2.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 64)
            }
            .buttonStyle(KeyStyle())
            .accessibilityLabel("keypad.thousand")
            .accessibilityIdentifier("key.000")
        }
    }

    private func press(_ key: Key) {
        tick += 1
        switch key {
        case .digit(let digit): append(Decimal(digit), factor: 10)
        case .triple: append(0, factor: 1000)
        case .delete:
            var result = Decimal()
            var value = amount / 10
            NSDecimalRound(&result, &value, 0, .down)
            amount = result
        }
    }

    private func append(_ digit: Decimal, factor: Decimal) {
        let next = amount * factor + digit
        if next <= Self.maxAmount { amount = next }
    }
}

private struct KeyStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Color(.ink))
            .background(Color(.fill1).opacity(configuration.isPressed ? 2 : 1), in: .rect(cornerRadius: 16, style: .continuous))
    }
}
