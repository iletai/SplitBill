import Foundation
import Observation

/// Pending navigation requests from App Intents, widgets and URLs (`splitbill://`).
@MainActor
@Observable
final class DeepLinkCenter {
    enum Action: Equatable {
        case addExpense(group: UUID)
        case scan(group: UUID?)
        case join(code: String)
    }

    var pending: Action?

    /// splitbill://add?group=<uuid>, splitbill://scan[?group=<uuid>] and splitbill://join?code=<invite code>
    nonisolated static func action(for url: URL) -> Action? {
        guard url.scheme == "splitbill" else { return nil }
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func value(_ name: String) -> String? { items.first { $0.name == name }?.value }
        switch url.host {
        case "add": return value("group").flatMap(UUID.init(uuidString:)).map { Action.addExpense(group: $0) }
        case "scan": return .scan(group: value("group").flatMap(UUID.init(uuidString:)))
        case "join":
            guard let code = value("code"), !code.isEmpty else { return nil }
            return .join(code: code)
        default: return nil
        }
    }

    func open(_ url: URL) {
        if let action = Self.action(for: url) { pending = action }
    }
}
