import BaseNavigationStack
import SplitBillCore
import SwiftUI

/// Who owes whom: simplified over households or pairwise, with Settle up per transfer.
struct BalancesView: View {
    @Bindable var group: SplitGroup
    @Environment(AppRouter.self) private var router
    @State private var showExplain = false

    var body: some View {
        let ledger = GroupLedger(group: group)
        let transfers = ledger.transfers
        ScrollView {
            VStack(spacing: Spacing.lg) {
                simplifyCard
                if transfers.isEmpty {
                    VStack(spacing: Spacing.md) {
                        Image(.settledStamp).resizable().scaledToFit().frame(maxHeight: 160).accessibilityHidden(true)
                        Text("bal.allSettled").displayFont(.title3)
                    }
                    .padding(.top, Spacing.xl)
                } else {
                    VStack(spacing: Spacing.md) {
                        ForEach(transfers, id: \.self) { transfer in transferRow(transfer, ledger) }
                    }
                }
                unitsCard(ledger)
            }
            .padding(Spacing.lg)
        }
        .canvasBackground()
        .navigationTitle("bal.title")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
        .sheet(isPresented: $showExplain) { SimplifyExplainSheet() }
    }

    private var simplifyCard: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Toggle("bal.simplify", isOn: $group.simplifyDebts)
                .font(.headline)
                .frame(minHeight: 44)
                .sensoryFeedback(.selection, trigger: group.simplifyDebts)
                .accessibilityIdentifier("balances.simplify")
            Text("bal.simplify.hint").font(.footnote).foregroundStyle(Color(.inkSecondary))
            Button("bal.simplify.learn") { showExplain = true }.font(.footnote.weight(.semibold)).frame(minHeight: 44)
                .accessibilityIdentifier("balances.explain")
        }
        .card()
    }

    private func transferRow(_ transfer: Transfer, _ ledger: GroupLedger) -> some View {
        Button {
            _ = router.push(.settle(group: group.id, from: transfer.from, to: transfer.to, amount: transfer.amount))
        } label: {
            HStack(spacing: Spacing.md) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("bal.pays \(ledger.name(ofUnit: transfer.from)) \(ledger.name(ofUnit: transfer.to))")
                        .font(.body.weight(.semibold)).foregroundStyle(Color(.ink)).multilineTextAlignment(.leading)
                    Label("gd.settle", systemImage: "qrcode").font(.footnote).foregroundStyle(Color(.lanternInk))
                }
                Spacer(minLength: Spacing.sm)
                MoneyText(amount: transfer.amount, currency: group.currency, style: .title3, weight: .bold)
                    .foregroundStyle(Color(.ink))
            }
            .frame(minHeight: 44)
            .card()
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("balances.transfer")
    }

    private func unitsCard(_ ledger: GroupLedger) -> some View {
        let balances = ledger.unitBalances.sorted { ledger.name(ofUnit: $0.key) < ledger.name(ofUnit: $1.key) }
        return VStack(alignment: .leading, spacing: Spacing.md) {
            ForEach(balances, id: \.key) { unit, balance in
                HStack {
                    if let member = (group.members ?? []).first(where: { ($0.household?.id ?? $0.id) == unit }) {
                        PersonAvatar(name: ledger.name(ofUnit: unit), hue: member.hueIndex)
                        if member.household != nil { Image(systemName: "house.fill").font(.caption).accessibilityHidden(true) }
                    }
                    Text(ledger.name(ofUnit: unit))
                    Spacer()
                    BalanceLabel(balance: balance, currency: group.currency)
                }
                .frame(minHeight: 44)
            }
        }
        .card()
    }
}
