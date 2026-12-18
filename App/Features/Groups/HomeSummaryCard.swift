import SplitBillCore
import SwiftUI

/// Top of the Groups tab: what the user is owed or owes across all groups, on the lantern gradient with a string of lights.
/// Shown only when every group uses one currency, since balances in different currencies cannot be added.
struct HomeSummaryCard: View {
    let groups: [SplitGroup]

    private var currency: Currency? {
        let all = Set(groups.map(\.currency.code))
        return all.count == 1 ? groups.first?.currency : nil
    }

    private var net: Decimal {
        groups.reduce(0) { sum, group in
            guard let me = group.me else { return sum }
            return sum + (GroupLedger(group: group).memberBalances[me.id] ?? 0)
        }
    }

    var body: some View {
        if let currency {
            VStack(alignment: .leading, spacing: Spacing.sm) {
                Text("home.summary.title").font(.footnote.weight(.semibold)).textCase(.uppercase).opacity(0.75)
                if net == 0 {
                    Label("balance.settled", systemImage: "checkmark.seal.fill").font(.title2.weight(.bold))
                } else {
                    Label(net > 0 ? "balance.owed.label" : "balance.owe.label", systemImage: net > 0 ? "arrow.down.left" : "arrow.up.right")
                        .font(.subheadline.weight(.semibold))
                    MoneyText(amount: abs(net), currency: currency, style: .largeTitle, weight: .bold)
                }
                Text("home.summary.groups \(groups.count)").font(.footnote).opacity(0.75)
            }
            .foregroundStyle(Color(.lanternOn))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.lg)
            .padding(.top, 56)
            .padding(.bottom, Spacing.lg)
            .background {
                ZStack(alignment: .top) {
                    Gradients.lantern
                    StringLights().frame(height: 52)
                }
            }
            .clipShape(.rect(cornerRadius: Radius.card, style: .continuous))
            .accessibilityElement(children: .combine)
        }
    }
}

/// Sagging cord with glowing bulbs, drawn in code so it scales and follows the card width.
private struct StringLights: View {
    private let bulbs: [Color] = [.white, Color(red: 1, green: 0.89, blue: 0.66), .white, Color(red: 1, green: 0.89, blue: 0.66), .white, Color(red: 1, green: 0.89, blue: 0.66), .white]

    var body: some View {
        Canvas { context, size in
            func point(_ t: CGFloat) -> CGPoint { CGPoint(x: size.width * t, y: 8 + sin(t * .pi) * 22) }
            var cord = Path()
            cord.move(to: point(0))
            for step in 1...40 { cord.addLine(to: point(CGFloat(step) / 40)) }
            context.stroke(cord, with: .color(.white.opacity(0.55)), lineWidth: 1.5)
            for (index, color) in bulbs.enumerated() {
                let center = point((CGFloat(index) + 0.5) / CGFloat(bulbs.count))
                context.fill(Path(ellipseIn: CGRect(x: center.x - 14, y: center.y - 14, width: 28, height: 28)), with: .color(color.opacity(0.3)))
                context.fill(Path(ellipseIn: CGRect(x: center.x - 5, y: center.y - 3, width: 10, height: 12)), with: .color(color.opacity(0.95)))
            }
        }
        .accessibilityHidden(true)
    }
}
