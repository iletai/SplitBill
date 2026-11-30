import SwiftUI

/// Primary CTA: amber capsule, ink label, >= 50 pt, pressed scale 0.97.
struct LanternButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color(.lanternOn))
            .frame(maxWidth: .infinity, minHeight: 50)
            .padding(.horizontal, Spacing.lg)
            .background(Color(.lantern).opacity(configuration.isPressed ? 0.82 : 1), in: .capsule)
            .opacity(isEnabled ? 1 : 0.4)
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
            .foregroundStyle(Color(.ink))
            .frame(maxWidth: .infinity, minHeight: 50)
            .padding(.horizontal, Spacing.lg)
            .background(Color(.fill2).opacity(configuration.isPressed ? 1.6 : 1), in: .capsule)
            .opacity(isEnabled ? 1 : 0.4)
    }
}

extension ButtonStyle where Self == LanternButtonStyle {
    static var lantern: LanternButtonStyle { LanternButtonStyle() }
}

extension ButtonStyle where Self == SoftButtonStyle {
    static var soft: SoftButtonStyle { SoftButtonStyle() }
}
