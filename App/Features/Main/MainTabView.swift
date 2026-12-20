import BaseNavigationStack
import SwiftData
import SwiftUI

enum MainTab: Int, CaseIterable, Hashable {
    case groups, activity, settings
}

/// System TabView (Liquid Glass on iOS 26+), tinted lantern; one router per tab keeps each stack alive.
struct MainTabView: View {
    @State private var routers = MainTab.allCases.map { _ in AppRouter() }
    @State private var selection = MainTab.groups
    @Environment(DeepLinkCenter.self) private var deepLinks
    @Environment(SyncCoordinator.self) private var sync
    @Environment(\.modelContext) private var context
    @AppStorage(Profile.nameKey) private var profileName = ""

    var body: some View {
        TabView(selection: $selection) {
            Tab("tab.groups", systemImage: "person.3.fill", value: MainTab.groups) { container(.groups) }
            Tab("tab.activity", systemImage: "clock.arrow.circlepath", value: MainTab.activity) { container(.activity) }
            Tab("tab.settings", systemImage: "gearshape.fill", value: MainTab.settings) { container(.settings) }
        }
        .tint(Color(.lanternInk))
        .sensoryFeedback(.selection, trigger: selection)
        .onChange(of: deepLinks.pending) { _, action in
            guard let action else { return }
            routers[MainTab.groups.rawValue].dismissModals()
            selection = .groups
            switch action {
            case .addExpense(let group): _ = routers[MainTab.groups.rawValue].present(sheet: .expenseNew(group))
            case .scan(let group): scan(group)
            case .join(let code): join(code)
            }
            deepLinks.pending = nil
        }
    }

    /// The widget's Scan button: the group it names, else the newest group.
    private func scan(_ id: UUID?) {
        let groups = (try? context.fetch(FetchDescriptor<SplitGroup>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)]))) ?? []
        guard let group = groups.first(where: { $0.id == id }) ?? groups.first else { return }
        _ = routers[MainTab.groups.rawValue].present(cover: .scan(group.id))
    }

    private func join(_ code: String) {
        let name = profileName.isEmpty ? String(localized: "common.you") : profileName
        Task {
            guard let group = await sync.join(code: code, context: context, myName: name) else { return }
            _ = routers[MainTab.groups.rawValue].push(.group(group.id))
        }
    }

    private func container(_ tab: MainTab) -> some View {
        BaseNavigationContainer(
            router: routers[tab.rawValue],
            content: { root(tab) },
            destination: { AppRouteView(route: $0) },
            sheet: { AppSheetView(sheet: $0) },
            cover: { AppCoverView(cover: $0) }
        )
    }

    @ViewBuilder
    private func root(_ tab: MainTab) -> some View {
        switch tab {
        case .groups: GroupsView()
        case .activity: ActivityView()
        case .settings: SettingsView(showsDone: false)
        }
    }
}
