import SwiftUI

/// Primary CTA: amber capsule, ink label, >= 50 pt, pressed scale 0.97.
struct LanternButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            // Disabled is fill-2 + secondary ink, never amber at low opacity (fails contrast).
            .foregroundStyle(Color(isEnabled ? .lanternOn : .inkSecondary))
            .frame(maxWidth: .infinity, minHeight: 50)
            .padding(.horizontal, Spacing.lg)
            .background(isEnabled ? Color(.lantern).opacity(configuration.isPressed ? 0.82 : 1) : Color(.fill2), in: .capsule)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Secondary: soft-filled capsule.
struct SoftButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color(isEnabled ? .ink : .inkSecondary))
            .frame(maxWidth: .infinity, minHeight: 50)
            .padding(.horizontal, Spacing.lg)
            .background(Color(.fill2).opacity(configuration.isPressed ? 1.6 : 1), in: .capsule)
    }
}

extension ButtonStyle where Self == LanternButtonStyle {
    static var lantern: LanternButtonStyle { LanternButtonStyle() }
}

extension ButtonStyle where Self == SoftButtonStyle {
    static var soft: SoftButtonStyle { SoftButtonStyle() }
}
