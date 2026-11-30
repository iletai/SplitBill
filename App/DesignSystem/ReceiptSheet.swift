import SwiftUI

/// Torn-edge receipt outline: flat top, zigzag bottom.
struct ReceiptShape: Shape {
    var tooth: CGFloat = 10

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - tooth))
        var x = rect.maxX
        var down = false
        while x > rect.minX {
            x = max(rect.minX, x - tooth)
            path.addLine(to: CGPoint(x: x, y: rect.maxY - (down ? tooth : 0)))
            down.toggle()
        }
        path.closeSubpath()
        return path
    }
}

/// The signature "Lantern Receipt": paper stays paper at night, lit by a lantern glow from above.
struct ReceiptSheet<Content: View>: View {
    @ViewBuilder var content: Content
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) { content }
            .font(.system(.callout, design: .monospaced))
            .foregroundStyle(Color(.receiptInk))
            .padding(.horizontal, Spacing.lg)
            .padding(.top, Spacing.xl)
            .padding(.bottom, Spacing.xxl + 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.receiptPaper), in: ReceiptShape())
            .shadow(color: reduceTransparency ? .clear : Color(.lantern).opacity(0.35), radius: 24, y: -6)
    }
}

/// Dashed thermal-print divider for receipt content.
struct ReceiptDivider: View {
    var body: some View {
        Rectangle().stroke(Color(.receiptInk).opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            .frame(height: 1)
            .accessibilityHidden(true)
    }
}
