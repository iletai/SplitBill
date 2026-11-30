import Foundation
import SwiftData
import WidgetKit

/// Publishes the group list to the App Group snapshot and refreshes widget timelines.
enum SnapshotWriter {
    @MainActor
    static func write(context: ModelContext) {
        let groups = (try? context.fetch(FetchDescriptor<SplitGroup>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        let infos = groups.map { group in
            WidgetSnapshot.GroupInfo(
                id: group.id, name: group.name, emoji: group.emoji, coverIndex: group.coverIndex,
                balance: group.me.flatMap { GroupLedger(group: group).memberBalances[$0.id] } ?? 0,
                currencyCode: group.currencyCode, fractionDigits: group.currency.fractionDigits)
        }
        let snapshot = WidgetSnapshot(groups: infos)
        guard snapshot != SnapshotStore.load() else { return }
        SnapshotStore.save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
