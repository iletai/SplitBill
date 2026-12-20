import BaseNavigationStack
import SplitBillCore
import SwiftData
import SwiftUI

/// Home: the balance across groups, the three things people do most (scan, add by hand, collect by QR),
/// the groups, and the latest bills.
struct GroupsView: View {
    @Query(sort: \SplitGroup.createdAt, order: .reverse) private var groups: [SplitGroup]
    @Query(GroupsView.recentDescriptor) private var recent: [Expense]
    @Environment(AppRouter.self) private var router
    @State private var pendingAction: QuickAction?

    private static var recentDescriptor: FetchDescriptor<Expense> {
        var descriptor = FetchDescriptor<Expense>(sortBy: [SortDescriptor(\.date, order: .reverse)])
        descriptor.fetchLimit = 3
        return descriptor
    }

    enum QuickAction: Hashable { case scan, manual, collect }

    var body: some View {
        ScrollView {
            if groups.isEmpty {
                emptyState
            } else {
                VStack(alignment: .leading, spacing: Spacing.lg) {
                    HomeSummaryCard(groups: groups)
                    quickActions
                    section("home.groups") {
                        ForEach(groups) { group in
                            Button { _ = router.push(.group(group.id)) } label: { GroupRow(group: group) }
                                .buttonStyle(.plain)
                                .accessibilityIdentifier("group.\(group.name)")
                            if group.id != groups.last?.id { Divider().padding(.leading, 66) }
                        }
                    }
                    if !recent.isEmpty {
                        section("home.recent") {
                            ForEach(recent) { expense in
                                Button { _ = router.push(.expense(expense.id)) } label: { RecentBillRow(expense: expense) }
                                    .buttonStyle(.plain)
                                if expense.id != recent.last?.id { Divider().padding(.leading, 66) }
                            }
                        }
                    }
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.bottom, Spacing.huge)
            }
        }
        .canvasBackground()
        .navigationTitle("groups.title")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { _ = router.present(sheet: .groupEdit(nil)) } label: { Label("groups.add", systemImage: "plus") }
                    .accessibilityIdentifier("groups.add")
            }
        }
        .confirmationDialog("home.pickGroup", isPresented: Binding(get: { pendingAction != nil }, set: { if !$0 { pendingAction = nil } }),
                            titleVisibility: .visible) {
            ForEach(groups) { group in
                Button(group.name) { if let action = pendingAction { run(action, in: group) } }
            }
        }
    }

    private var quickActions: some View {
        HStack(spacing: Spacing.sm) {
            actionTile("home.action.scan", symbol: "doc.viewfinder", action: .scan).accessibilityIdentifier("home.scan")
            actionTile("home.action.manual", symbol: "plus", action: .manual)
            actionTile("home.action.collect", symbol: "qrcode", action: .collect)
        }
    }

    private func actionTile(_ title: LocalizedStringKey, symbol: String, action: QuickAction) -> some View {
        Button {
            if groups.count == 1, let only = groups.first { run(action, in: only) } else { pendingAction = action }
        } label: {
            VStack(spacing: Spacing.sm) {
                Image(systemName: symbol).font(.title2.weight(.semibold)).foregroundStyle(Color(.lanternInk))
                Text(title).font(.footnote.weight(.semibold)).foregroundStyle(Color(.ink)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 84)
            .background(Color(.surface), in: .rect(cornerRadius: 18, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color(.borderSoft)) }
        }
        .buttonStyle(.plain)
    }

    private func run(_ action: QuickAction, in group: SplitGroup) {
        pendingAction = nil
        switch action {
        case .scan: _ = router.present(cover: .scan(group.id))
        case .manual: _ = router.present(sheet: .expenseNew(group.id))
        case .collect: _ = router.push(.balances(group.id))
        }
    }

    private func section<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(title).font(.title3.weight(.bold)).foregroundStyle(Color(.ink)).padding(.top, Spacing.sm)
            VStack(spacing: 0, content: content).card(padding: 0)
        }
    }

    private var emptyState: some View {
        VStack(spacing: Spacing.lg) {
            Image(.emptyGroups).resizable().scaledToFit().frame(maxHeight: 220).accessibilityHidden(true)
            Text("groups.empty.title").displayFont(.title2)
            Text("groups.empty.body").multilineTextAlignment(.center).foregroundStyle(Color(.inkSecondary))
            Button("groups.empty.cta") { _ = router.present(sheet: .groupEdit(nil)) }
                .buttonStyle(.lantern)
                .accessibilityIdentifier("groups.empty.cta")
        }
        .padding(Spacing.xxl)
        .frame(maxWidth: .infinity)
    }
}

/// One group on Home: initial tile, member and bill count, and the user's balance in it.
struct GroupRow: View {
    let group: SplitGroup

    var body: some View {
        HStack(spacing: Spacing.md) {
            Text(group.emoji.isEmpty ? String(group.name.prefix(1)).uppercased() : group.emoji)
                .font(.headline)
                .foregroundStyle(Color(.lanternInk))
                .frame(width: 42, height: 42)
                .background(Color(.surfaceWarm), in: .rect(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(group.name).font(.body.weight(.semibold)).foregroundStyle(Color(.ink)).lineLimit(1)
                Text("home.group.meta \(group.memberList.count) \((group.expenses ?? []).count)")
                    .font(.caption).foregroundStyle(Color(.inkMeta))
            }
            Spacer(minLength: Spacing.sm)
            BalanceLabel(balance: myBalance, currency: group.currency, compact: true)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.md)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var myBalance: Decimal {
        guard let me = group.me else { return 0 }
        return GroupLedger(group: group).memberBalances[me.id] ?? 0
    }
}

/// A recent bill: category tile, title, group and date, total.
struct RecentBillRow: View {
    let expense: Expense

    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: expense.category.symbol)
                .font(.body.weight(.semibold))
                .foregroundStyle(Color(.warn))
                .frame(width: 42, height: 42)
                .background(Color(.warnFill), in: .rect(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(expense.title).font(.body.weight(.semibold)).foregroundStyle(Color(.ink)).lineLimit(1)
                Text("\(expense.group?.name ?? "") · \(expense.date.formatted(.relative(presentation: .named)))")
                    .font(.caption).foregroundStyle(Color(.inkMeta)).lineLimit(1)
            }
            Spacer(minLength: Spacing.sm)
            MoneyText(amount: expense.total, currency: expense.group?.currency ?? .vnd, style: .body, weight: .semibold)
                .foregroundStyle(Color(.ink))
        }
        .padding(Spacing.md)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
