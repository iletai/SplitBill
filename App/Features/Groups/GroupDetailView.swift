import BaseNavigationStack
import SplitBillCore
import SwiftUI

/// Members, balances entry and the expenses feed of one group.
struct GroupDetailView: View {
    let group: SplitGroup
    @Environment(AppRouter.self) private var router
    @Environment(\.isPro) private var isPro

    var body: some View {
        let ledger = GroupLedger(group: group)
        ScrollView {
            VStack(spacing: Spacing.lg) {
                header(ledger)
                actions
                membersCard
                balancesCard(ledger)
                SpendingChartCard(group: group)
                expensesSection
            }
            .padding(Spacing.lg)
        }
        .canvasBackground()
        .navigationTitle(group.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button { _ = router.present(sheet: .invite(group.id)) } label: {
                    Label("inv.title", systemImage: "person.badge.plus")
                }
                .accessibilityIdentifier("group.invite")
                Menu {
                    Button("ge.title.edit", systemImage: "pencil") { _ = router.present(sheet: .groupEdit(group.id)) }
                    Button("exp.title", systemImage: "square.and.arrow.up") {
                        _ = isPro ? router.present(sheet: .export(group.id)) : router.present(cover: .paywall)
                    }
                    .accessibilityIdentifier("group.export")
                } label: {
                    Label("common.more", systemImage: "ellipsis.circle")
                }
                .accessibilityIdentifier("group.menu")
            }
        }
    }

    private func header(_ ledger: GroupLedger) -> some View {
        VStack(spacing: Spacing.sm) {
            Text(group.emoji).font(.largeTitle).accessibilityHidden(true)
            BalanceLabel(balance: group.me.flatMap { ledger.memberBalances[$0.id] } ?? 0,
                         currency: group.currency, alignment: .center)
        }
        .frame(maxWidth: .infinity)
    }

    private var actions: some View {
        VStack(spacing: Spacing.sm) {
            Button { _ = router.present(cover: .scan(group.id)) } label: {
                Label("gd.scan", systemImage: "doc.viewfinder")
                    .font(.headline)
                    .foregroundStyle(Color(.lanternOn))
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Gradients.lantern, in: .capsule)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("group.scan")
            Button { _ = router.present(sheet: .expenseNew(group.id)) } label: {
                Label("gd.add", systemImage: "plus")
            }
            .buttonStyle(.soft)
            .accessibilityIdentifier("group.add")
        }
    }

    private var membersCard: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Button { _ = router.push(.members(group.id)) } label: {
                HStack {
                    Text("gd.members").font(.headline)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(Color(.inkMeta)).accessibilityHidden(true)
                }
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("group.members")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.md) {
                    ForEach(group.memberList) { member in
                        Button { _ = router.push(.person(group: group.id, member: member.id)) } label: {
                            VStack(spacing: Spacing.xs) {
                                PersonAvatar(name: member.name, hue: member.hueIndex, size: 44)
                                Text(member.name).font(.caption).lineLimit(1)
                                if member.household != nil {
                                    Image(systemName: "house.fill").font(.caption2).foregroundStyle(Color(.lanternInk))
                                }
                            }
                            .frame(minWidth: 52, minHeight: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(member.name)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func balancesCard(_ ledger: GroupLedger) -> some View {
        Button { _ = router.push(.balances(group.id)) } label: {
            HStack {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text("gd.balances").font(.headline)
                    if ledger.transfers.isEmpty {
                        Text("bal.allSettled").font(.subheadline).foregroundStyle(Color(.owed))
                    } else {
                        Text("gd.transfers \(ledger.transfers.count)").font(.subheadline).foregroundStyle(Color(.inkSecondary))
                    }
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(Color(.inkMeta)).accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .card()
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("group.balances")
    }

    private var expensesSection: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("gd.expenses").font(.headline)
            if group.expenseList.isEmpty {
                VStack(spacing: Spacing.md) {
                    Image(.emptyExpenses).resizable().scaledToFit().frame(maxHeight: 160).accessibilityHidden(true)
                    Text("gd.empty.title").font(.headline)
                    Text("gd.empty.body").font(.subheadline).foregroundStyle(Color(.inkSecondary))
                }
                .frame(maxWidth: .infinity)
                .card()
            } else {
                ForEach(group.expenseList) { expense in
                    Button { _ = router.push(.expense(expense.id)) } label: { ExpenseRow(expense: expense, group: group) }
                        .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ExpenseRow: View {
    let expense: Expense
    let group: SplitGroup

    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: expense.category.symbol)
                .frame(width: 44, height: 44)
                .background(Color(.fill1), in: .circle)
                .foregroundStyle(Color(.lanternInk))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(expense.title).font(.body.weight(.semibold)).foregroundStyle(Color(.ink))
                if let payer = payerName {
                    Text("gd.paidby \(payer)").font(.footnote).foregroundStyle(Color(.inkSecondary))
                }
            }
            Spacer(minLength: Spacing.sm)
            MoneyText(amount: expense.total, currency: group.currency, style: .body)
                .foregroundStyle(Color(.ink))
        }
        .frame(minHeight: 44)
        .card(padding: Spacing.md)
        .accessibilityElement(children: .combine)
    }

    private var payerName: String? {
        let paid = expense.payload.paid
        guard let first = paid.max(by: { $0.value < $1.value })?.key else { return nil }
        let name = group.member(first)?.name ?? "?"
        return paid.count > 1 ? "\(name) +\(paid.count - 1)" : name
    }
}
