import Foundation

/// Read-only copy of what widgets and App Intents need, written by the app after every change.
/// Lives in the App Group container; falls back to Application Support when the group is unavailable (unsigned builds).
struct WidgetSnapshot: Codable, Sendable, Equatable {
    struct GroupInfo: Codable, Sendable, Equatable, Identifiable {
        var id: UUID
        var name: String
        var emoji: String
        var coverIndex: Int
        /// Net balance of "me": positive = is owed.
        var balance: Decimal
        var currencyCode: String
        var fractionDigits: Int
    }

    var groups: [GroupInfo] = []
}

enum SnapshotStore {
    private static var appGroupID: String? {
        Bundle.main.object(forInfoDictionaryKey: "APP_GROUP_ID") as? String
    }

    private static var fileURL: URL {
        let base = appGroupID.flatMap { FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) }
            ?? URL.applicationSupportDirectory
        return base.appending(path: "widget-snapshot.json")
    }

    static func load() -> WidgetSnapshot {
        (try? Data(contentsOf: fileURL)).flatMap { try? JSONDecoder().decode(WidgetSnapshot.self, from: $0) } ?? WidgetSnapshot()
    }

    static func save(_ snapshot: WidgetSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: fileURL, options: .atomic)
    }
}
