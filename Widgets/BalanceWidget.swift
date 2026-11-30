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
                .widgetURL(addURL(group))
                .containerBackground(for: .widget) { Color(.canvas) }
        } else {
            Text("widget.empty").font(.footnote).multilineTextAlignment(.center)
                .foregroundStyle(Color(.inkSecondary))
                .containerBackground(for: .widget) { Color(.canvas) }
        }
    }

    private func content(_ group: WidgetSnapshot.GroupInfo) -> some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 4) {
                Text("\(group.emoji) \(group.name)").font(.headline).lineLimit(1).foregroundStyle(Color(.ink))
                Spacer(minLength: 0)
                Label(group.balance >= 0 ? "widget.owed" : "widget.owe",
                      systemImage: group.balance >= 0 ? "arrow.down.left" : "arrow.up.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color(group.balance >= 0 ? .owed : .owe))
                Text(amount(abs(group.balance), group))
                    .font(.system(family == .systemSmall ? .title3 : .title, design: .rounded, weight: .bold))
                    .monospacedDigit().minimumScaleFactor(0.6).lineLimit(1).foregroundStyle(Color(.ink))
            }
            if family != .systemSmall {
                Spacer()
                Link(destination: addURL(group)) {
                    Label("widget.add", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 14).frame(minHeight: 44)
                        .background(Color(.lantern), in: .capsule)
                        .foregroundStyle(Color(.lanternOn))
                }
            }
        }
    }

    private func amount(_ value: Decimal, _ group: WidgetSnapshot.GroupInfo) -> String {
        value.formatted(.currency(code: group.currencyCode).precision(.fractionLength(group.fractionDigits)))
    }

    private func addURL(_ group: WidgetSnapshot.GroupInfo) -> URL {
        URL(string: "splitbill://add?group=\(group.id.uuidString)") ?? URL(fileURLWithPath: "/")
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
    var body: some Widget { BalanceWidget() }
}
