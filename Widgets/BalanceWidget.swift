import AppIntents
import SwiftUI
import WidgetKit

struct SelectGroupIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Group"
    static let description = IntentDescription("Choose which group's balance to show.")

    @Parameter(title: "Group") var group: GroupEntity?
}

struct BalanceEntry: TimelineEntry {
    let date: Date
    let group: WidgetSnapshot.GroupInfo?
}

struct BalanceProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> BalanceEntry {
        BalanceEntry(date: .now, group: .init(id: UUID(), name: "SplitBill", emoji: "🍲", coverIndex: 0, balance: 0,
                                              currencyCode: "VND", fractionDigits: 0))
    }

    func snapshot(for configuration: SelectGroupIntent, in context: Context) async -> BalanceEntry {
        entry(for: configuration)
    }

    func timeline(for configuration: SelectGroupIntent, in context: Context) async -> Timeline<BalanceEntry> {
        Timeline(entries: [entry(for: configuration)], policy: .never)   // the app reloads timelines after every change
    }

    private func entry(for configuration: SelectGroupIntent) -> BalanceEntry {
        let groups = SnapshotStore.load().groups
        return BalanceEntry(date: .now, group: groups.first { $0.id == configuration.group?.id } ?? groups.first)
    }
}

struct BalanceWidgetView: View {
    let entry: BalanceEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        if let group = entry.group {
            content(group)
                .widgetURL(WidgetLinks.add(group.id))
                .containerBackground(for: .widget) { Color(.surface) }
        } else {
            Text("widget.empty").font(.footnote).multilineTextAlignment(.center)
                .foregroundStyle(Color(.inkSecondary))
                .containerBackground(for: .widget) { Color(.surface) }
        }
    }

    private func content(_ group: WidgetSnapshot.GroupInfo) -> some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("widget.brand").font(.caption.weight(.semibold)).foregroundStyle(Color(.lanternInk))
                Text(group.name).font(.subheadline.weight(.semibold)).lineLimit(1).foregroundStyle(Color(.ink))
                Spacer(minLength: 0)
                Text(group.balance >= 0 ? "widget.owed" : "widget.owe")
                    .font(.caption).foregroundStyle(Color(.inkMeta))
                Text(WidgetMoney.string(abs(group.balance), code: group.currencyCode, digits: group.fractionDigits))
                    .font(.system(family == .systemSmall ? .title3 : .title, design: .rounded, weight: .bold))
                    .monospacedDigit().minimumScaleFactor(0.6).lineLimit(1)
                    .foregroundStyle(Color(group.balance >= 0 ? .owed : .owe))
            }
            if family != .systemSmall {
                Spacer()
                VStack(spacing: 8) {
                    Link(destination: WidgetLinks.scan(group.id)) {
                        Label("widget.scan", systemImage: "doc.viewfinder").widgetButton(filled: true)
                    }
                    Link(destination: WidgetLinks.add(group.id)) {
                        Label("widget.add", systemImage: "plus").widgetButton(filled: false)
                    }
                }
                .frame(maxWidth: 150)
            }
        }
    }
}

/// Small "Scan a bill" tile: opens the camera straight away.
struct ScanWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "SplitBillScan", intent: NoOptionsIntent.self, provider: TotalProvider()) { _ in
            VStack(alignment: .leading) {
                Image(systemName: "doc.viewfinder").font(.system(size: 30, weight: .semibold)).foregroundStyle(Color(.lanternOn))
                Spacer()
                Text("widget.scan").font(.headline).foregroundStyle(Color(.lanternOn))
                Text("widget.scan.sub").font(.caption).foregroundStyle(Color(.lanternOn).opacity(0.9))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .widgetURL(WidgetLinks.scan(nil))
            .containerBackground(for: .widget) {
                LinearGradient(colors: [Color(.lantern0), Color(.lantern2)], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
        .configurationDisplayName("widget.scan.name")
        .description("widget.scan.description")
        .supportedFamilies([.systemSmall])
    }
}

/// Lock Screen: what the user is owed across all groups (one currency), and a tap target that opens the scanner.
struct TotalEntry: TimelineEntry {
    let date: Date
    let net: Decimal?
    let currencyCode: String
    let digits: Int
    let openCount: Int
}

/// No options: these widgets always show every group.
struct NoOptionsIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "SplitBill"
}

struct TotalProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> TotalEntry { TotalEntry(date: .now, net: 1_245_000, currencyCode: "VND", digits: 0, openCount: 2) }
    func snapshot(for configuration: NoOptionsIntent, in context: Context) async -> TotalEntry { entry() }
    func timeline(for configuration: NoOptionsIntent, in context: Context) async -> Timeline<TotalEntry> {
        Timeline(entries: [entry()], policy: .never)   // the app reloads timelines after every change
    }

    private func entry() -> TotalEntry {
        let groups = SnapshotStore.load().groups
        let codes = Set(groups.map(\.currencyCode))
        let net: Decimal? = codes.count == 1 ? groups.reduce(0) { $0 + $1.balance } : nil
        return TotalEntry(date: .now, net: net, currencyCode: groups.first?.currencyCode ?? "VND", digits: groups.first?.fractionDigits ?? 0,
                          openCount: groups.filter { $0.balance != 0 }.count)
    }
}

struct LockScreenWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "SplitBillLock", intent: NoOptionsIntent.self, provider: TotalProvider()) { entry in
            LockScreenView(entry: entry).widgetURL(WidgetLinks.scan(nil)).containerBackground(for: .widget) { Color.clear }
        }
        .configurationDisplayName("widget.lock.name")
        .description("widget.lock.description")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct LockScreenView: View {
    let entry: TotalEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Text("\(entry.openCount)").font(.title3.weight(.bold))
                    Text("widget.lock.open").font(.system(size: 9))
                }
            }
        case .accessoryInline:
            Text(inlineText)
        default:
            VStack(alignment: .leading, spacing: 2) {
                Text("widget.lock.title").font(.caption2)
                Text(amount).font(.headline).minimumScaleFactor(0.7)
                Text("widget.lock.tap").font(.caption2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var amount: String {
        guard let net = entry.net else { return "—" }
        return (net < 0 ? "−" : "+") + WidgetMoney.string(abs(net), code: entry.currencyCode, digits: entry.digits)
    }

    private var inlineText: String { "SplitBill \(amount)" }
}

enum WidgetLinks {
    static func add(_ group: UUID) -> URL { URL(string: "splitbill://add?group=\(group.uuidString)") ?? URL(fileURLWithPath: "/") }
    static func scan(_ group: UUID?) -> URL {
        URL(string: "splitbill://scan" + (group.map { "?group=\($0.uuidString)" } ?? "")) ?? URL(fileURLWithPath: "/")
    }
}

enum WidgetMoney {
    static func string(_ value: Decimal, code: String, digits: Int) -> String {
        value.formatted(.currency(code: code).precision(.fractionLength(digits)))
    }
}

private extension View {
    func widgetButton(filled: Bool) -> some View {
        font(.caption.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 36)
            .background(filled ? Color(.lantern) : Color(.fill2), in: .capsule)
            .foregroundStyle(filled ? Color(.lanternOn) : Color(.ink))
    }
}

struct BalanceWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "SplitBillBalance", intent: SelectGroupIntent.self, provider: BalanceProvider()) { entry in
            BalanceWidgetView(entry: entry)
        }
        .configurationDisplayName("widget.name")
        .description("widget.description")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct SplitBillWidgetsBundle: WidgetBundle {
    var body: some Widget {
        BalanceWidget()
        ScanWidget()
        LockScreenWidget()
    }
}
