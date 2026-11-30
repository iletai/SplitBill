import SwiftUI

/// Spacing scale from tokens.css (--space-1..8).
enum Spacing {
    static let xs: CGFloat = 4
    static let sm: CGFloat = 8
    static let md: CGFloat = 12
    static let lg: CGFloat = 16
    static let xl: CGFloat = 20
    static let xxl: CGFloat = 24
    static let huge: CGFloat = 32
}

enum Radius {
    static let card: CGFloat = 20
}

/// Signature lantern gradient: scan CTA, group covers, paywall hero. Never on rows or text.
enum Gradients {
    static let lantern = LinearGradient(colors: [Color(.lantern0), Color(.lantern1), Color(.lantern2)],
                                        startPoint: .topLeading, endPoint: .bottomTrailing)

    /// Group cover gradients, picked by `SplitGroup.coverIndex`.
    static func cover(_ index: Int) -> LinearGradient {
        let sets: [[Color]] = [
            [Color(.lantern0), Color(.lantern1), Color(.lantern2)],
            [Color(.plum), Color(.sky)],
            [Color(.person3), Color(.sky)],
            [Color(.person6), Color(.person5)]
        ]
        return LinearGradient(colors: sets[abs(index) % sets.count], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static let coverCount = 4
}

/// Canvas colour plus a soft lantern glow at the top. Flat under Reduce Transparency.
struct CanvasBackground: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        ZStack {
            Color(.canvas)
            if !reduceTransparency {
                RadialGradient(colors: [Color(.glowTop), Color(.canvas).opacity(0)], center: .top,
                               startRadius: 0, endRadius: 420)
            }
        }
        .ignoresSafeArea()
    }
}

extension View {
    func canvasBackground() -> some View { background { CanvasBackground() } }

    /// Surface card: 20 pt continuous corners, hairline border, no shadow.
    func card(padding: CGFloat = Spacing.lg) -> some View {
        self.padding(padding)
            .background(Color(.surface), in: .rect(cornerRadius: Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color(.borderSoft))
            }
    }

    /// Rounded display face with tabular digits for amounts.
    func amountFont(_ style: Font.TextStyle = .title3, weight: Font.Weight = .bold) -> some View {
        font(.system(style, design: .rounded, weight: weight)).monospacedDigit()
    }

    func displayFont(_ style: Font.TextStyle = .largeTitle) -> some View {
        font(.system(style, design: .rounded, weight: .bold))
    }
}
