import BaseNavigationStack
import SwiftData
import SwiftUI

/// Pushed screens. Payloads are ids; screens load the model from SwiftData.
enum AppRoute: Hashable, Sendable {
    case group(UUID)
    case expense(UUID)
    case person(group: UUID, member: UUID)
    case balances(UUID)
    case members(UUID)
    case settle(group: UUID, from: UUID, to: UUID, amount: Decimal)
    case settings
    case help
    case about
}

/// Sheets (parent stays visible, dimmed by the system).
enum AppSheet: Identifiable, Hashable, Sendable {
    case groupEdit(UUID?)
    case invite(UUID)
    case expenseNew(UUID)
    case expenseEdit(UUID)
    case export(UUID)

    var id: String {
        switch self {
        case .groupEdit(let id): "groupEdit-\(id?.uuidString ?? "new")"
        case .invite(let id): "invite-\(id)"
        case .expenseNew(let id): "expenseNew-\(id)"
        case .expenseEdit(let id): "expenseEdit-\(id)"
        case .export(let id): "export-\(id)"
        }
    }
}

extension AppSheet: SheetPresentable {
    var sheetOptions: SheetOptions {
        switch self {
        case .invite, .export: SheetOptions(detents: [.medium, .large], dragIndicator: .visible, cornerRadius: 28)
        default: SheetOptions(detents: [.large], dragIndicator: .visible, cornerRadius: 28)
        }
    }
}

/// Full-screen covers: the scan flow and the paywall.
enum AppCover: Identifiable, Hashable, Sendable {
    case scan(UUID)
    case paywall

    var id: String {
        switch self {
        case .scan(let id): "scan-\(id)"
        case .paywall: "paywall"
        }
    }
}

typealias AppRouter = NavigationRouter<AppRoute, AppSheet, AppCover>

struct AppRouteView: View {
    let route: AppRoute

    var body: some View {
        // Pushed screens hide the floating tab bar (it covered their last rows); only tab roots keep it.
        destination.toolbarVisibility(.hidden, for: .tabBar)
    }

    @ViewBuilder
    private var destination: some View {
        switch route {
        case .group(let id): WithGroup(id: id) { GroupDetailView(group: $0) }
        case .expense(let id): ExpenseDetailLoader(id: id)
        case .person(let group, let member): WithGroup(id: group) { PersonDetailView(group: $0, memberID: member) }
        case .balances(let id): WithGroup(id: id) { BalancesView(group: $0) }
        case .members(let id): WithGroup(id: id) { MembersView(group: $0) }
        case .settle(let group, let from, let to, let amount):
            WithGroup(id: group) { SettleView(group: $0, fromUnit: from, toUnit: to, amount: amount) }
        case .settings: SettingsView(showsDone: false)
        case .help: HelpView()
        case .about: AboutView()
        }
    }
}

struct AppSheetView: View {
    let sheet: AppSheet

    var body: some View {
        switch sheet {
        case .groupEdit(let id): GroupEditLoader(id: id)
        case .invite(let id): WithGroup(id: id) { InviteView(group: $0) }
        case .expenseNew(let id): WithGroup(id: id) { ExpenseEditorView(group: $0) }
        case .expenseEdit(let id): ExpenseEditLoader(id: id)
        case .export(let id): WithGroup(id: id) { ExportView(group: $0) }
        }
    }
}

struct AppCoverView: View {
    let cover: AppCover

    var body: some View {
        switch cover {
        case .scan(let id): WithGroup(id: id) { ScanFlowView(group: $0) }
        case .paywall: PaywallHostView()
        }
    }
}

/// Loads a group by id; shows a neutral empty view if it was deleted meanwhile.
struct WithGroup<Content: View>: View {
    @Query private var groups: [SplitGroup]
    private let content: (SplitGroup) -> Content

    init(id: UUID, @ViewBuilder content: @escaping (SplitGroup) -> Content) {
        _groups = Query(filter: #Predicate { $0.id == id })
        self.content = content
    }

    var body: some View {
        if let group = groups.first {
            content(group)
        } else {
            ContentUnavailableView("common.error.title", systemImage: "questionmark.folder")
        }
    }
}
