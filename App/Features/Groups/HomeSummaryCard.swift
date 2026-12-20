import SplitBillCore
import SwiftUI

/// Top of Home: the net across every group, with what others owe and what the user owes as two tiles.
/// Shown only when every group uses one currency, since balances in different currencies cannot be added.
struct HomeSummaryCard: View {
    let groups: [SplitGroup]

    private var currency: Currency? {
        let all = Set(groups.map(\.currency.code))
        return all.count == 1 ? groups.first?.currency : nil
    }

    private var balances: [Decimal] {
        groups.compactMap { group in group.me.map { GroupLedger(group: group).memberBalances[$0.id] ?? 0 } }
    }

    var body: some View {
        if let currency {
            let owed = balances.filter { $0 > 0 }.reduce(0, +)
            let owe = -balances.filter { $0 < 0 }.reduce(0, +)
            VStack(alignment: .leading, spacing: Spacing.md) {
                Text("home.summary.title").font(.footnote).opacity(0.85)
                if owed - owe == 0 {
                    Label("balance.settled", systemImage: "checkmark.seal.fill").font(.title.weight(.bold))
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(owed - owe > 0 ? "+" : "−").font(.system(.largeTitle, design: .rounded, weight: .bold))
                        MoneyText(amount: abs(owed - owe), currency: currency, style: .largeTitle, weight: .bold)
                    }
                }
                HStack(spacing: Spacing.sm) {
                    tile("home.summary.owed", owed, currency)
                    tile("home.summary.owe", owe, currency)
                }
            }
            .foregroundStyle(Color(.lanternOn))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(Spacing.xl)
            .background(Gradients.lantern, in: .rect(cornerRadius: 22, style: .continuous))
            .accessibilityElement(children: .combine)
        }
    }

    private func tile(_ title: LocalizedStringKey, _ amount: Decimal, _ currency: Currency) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.caption).opacity(0.9)
            MoneyText(amount: amount, currency: currency, style: .callout, weight: .semibold)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, 10)
        .background(.white.opacity(0.14), in: .rect(cornerRadius: 14, style: .continuous))
    }
}
