import AppIntents
import Foundation

/// A group as seen by Shortcuts, Siri and the widget configuration (backed by the snapshot file).
struct GroupEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Group")
    static let defaultQuery = GroupQuery()

    let id: UUID
    @Property(title: "Name") var name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }

    init(id: UUID, name: String) {
        self.id = id
        self.name = name
    }
}

struct GroupQuery: EntityQuery {
    func entities(for identifiers: [UUID]) async throws -> [GroupEntity] {
        SnapshotStore.load().groups.filter { identifiers.contains($0.id) }.map { GroupEntity(id: $0.id, name: $0.name) }
    }

    func suggestedEntities() async throws -> [GroupEntity] {
        SnapshotStore.load().groups.map { GroupEntity(id: $0.id, name: $0.name) }
    }

    func defaultResult() async -> GroupEntity? {
        SnapshotStore.load().groups.first.map { GroupEntity(id: $0.id, name: $0.name) }
    }
}
