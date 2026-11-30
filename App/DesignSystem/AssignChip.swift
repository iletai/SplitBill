import SwiftUI

/// Item-assign chip: a 44 pt person token. Selected = solid hue + amber glow ring + check.
struct AssignChip: View {
    let name: String
    let hue: Int
    let isOn: Bool
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Button(action: action) {
            Text(name.prefix(1).uppercased())
                .font(.system(.body, design: .rounded, weight: .bold))
                .foregroundStyle(Color(.personInk).opacity(isOn ? 1 : 0.6))
                .frame(width: 44, height: 44)
                .background(PersonPalette.color(hue).opacity(isOn ? 1 : 0.24), in: .circle)
                .overlay {
                    if isOn { Circle().strokeBorder(Color(.lantern), lineWidth: contrast == .increased ? 4 : 3).padding(-3) }
                }
                .overlay(alignment: .bottomTrailing) {
                    if isOn {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(Color(.lanternOn), Color(.lantern))
                            .offset(x: 4, y: 4)
                    }
                }
                .frame(minWidth: 52, minHeight: 52)
        }
        .buttonStyle(.plain)
        .animation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.55), value: isOn)
        .sensoryFeedback(.selection, trigger: isOn)
        .accessibilityLabel(name)
        .accessibilityValue(Text(isOn ? "chip.assigned" : "chip.notAssigned"))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}
