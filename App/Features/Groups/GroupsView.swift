import BaseNavigationStack
import SplitBillCore
import SwiftData
import SwiftUI

/// Groups tab root: cover cards with the net balance of "me" in each group.
struct GroupsView: View {
    @Query(sort: \SplitGroup.createdAt, order: .reverse) private var groups: [SplitGroup]
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            if groups.isEmpty {
                emptyState
            } else {
                LazyVStack(spacing: Spacing.lg) {
                    HomeSummaryCard(groups: groups)
                    ForEach(groups) { group in
                        Button { _ = router.push(.group(group.id)) } label: { GroupCard(group: group) }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("group.\(group.name)")
                    }
                }
                .padding(Spacing.lg)
            }
        }
        .canvasBackground()
        .navigationTitle("groups.title")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { _ = router.present(sheet: .groupEdit(nil)) } label: {
                    Label("groups.add", systemImage: "plus")
                }
                .accessibilityIdentifier("groups.add")
            }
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

struct GroupCard: View {
    let group: SplitGroup

    var body: some View {
        VStack(spacing: 0) {
            Gradients.cover(group.coverIndex)
                .frame(height: 72)
                .overlay(alignment: .bottomLeading) {
                    Text(group.emoji).font(.largeTitle).padding(Spacing.md).accessibilityHidden(true)
                }
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    Text(group.name).displayFont(.title3).foregroundStyle(Color(.ink)).multilineTextAlignment(.leading)
                    AvatarStack(members: group.memberList.map { ($0.name, $0.hueIndex) })
                }
                Spacer(minLength: Spacing.md)
                BalanceLabel(balance: myBalance, currency: group.currency)
            }
            .padding(Spacing.lg)
        }
        .background(Color(.surfaceWarm), in: .rect(cornerRadius: Radius.card, style: .continuous))
        .clipShape(.rect(cornerRadius: Radius.card, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: Radius.card, style: .continuous).strokeBorder(Color(.borderSoft)) }
        .accessibilityElement(children: .combine)
    }

    private var myBalance: Decimal {
        guard let me = group.me else { return 0 }
        return GroupLedger(group: group).memberBalances[me.id] ?? 0
    }
}
