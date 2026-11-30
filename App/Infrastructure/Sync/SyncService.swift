import Foundation
import SplitBillCore

/// A group and everything in it, as stored by a backend.
struct RemoteGroup: Sendable {
    var group: GroupDTO
    var expenses: [ExpenseDTO]
    var payments: [PaymentDTO]
    var inviteCode: String
}

enum SyncError: Error {
    case unavailable
}

/// Backend-agnostic sync. The app is local-first: SwiftData is the source of truth and every call here is optional.
protocol SyncService: Sendable {
    /// False when no backend is configured (no keys): the UI hides sharing and the app stays fully local.
    var isAvailable: Bool { get }
    /// Creates or updates the remote copy; returns the invite code.
    func publish(_ remote: RemoteGroup) async throws -> String
    func join(code: String) async throws -> RemoteGroup
    func fetch(groupID: UUID) async throws -> RemoteGroup
    /// Emits once per remote change to the group (realtime). The stream ends when the consumer stops iterating.
    func changes(groupID: UUID) -> AsyncStream<Void>
}

/// Used whenever Supabase keys are missing.
struct LocalOnlySyncService: SyncService {
    var isAvailable: Bool { false }
    func publish(_ remote: RemoteGroup) async throws -> String { throw SyncError.unavailable }
    func join(code: String) async throws -> RemoteGroup { throw SyncError.unavailable }
    func fetch(groupID: UUID) async throws -> RemoteGroup { throw SyncError.unavailable }
    func changes(groupID: UUID) -> AsyncStream<Void> { AsyncStream { $0.finish() } }
}
