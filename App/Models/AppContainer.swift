import Foundation
import SwiftData

enum AppContainer {
    /// One container for the UI and App Intents (they share the same store).
    @MainActor static let shared = make()

    static let schema = Schema([SplitGroup.self, Member.self, Household.self, Expense.self, Payment.self])

    /// `-seedDemo` (tests, UI gallery) uses an in-memory store with the demo groups from strings.md.
    @MainActor
    static func make(arguments: [String] = ProcessInfo.processInfo.arguments) -> ModelContainer {
        let seed = arguments.contains("-seedDemo")
        // cloudKitDatabase stays .none until a sync backend is chosen at runtime (models are CloudKit-shaped already).
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: seed, cloudKitDatabase: .none)
        do {
            let container = try ModelContainer(for: schema, configurations: configuration)
            if seed { SampleData.seed(in: container.mainContext) }
            return container
        } catch {
            Log.app.error("Persistent store failed, falling back to memory: \(error.localizedDescription)")
            // swiftlint:disable:next force_try
            return try! ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        }
    }
}
