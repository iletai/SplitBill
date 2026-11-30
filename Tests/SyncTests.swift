import Foundation
import Synchronization
import SplitBillCore
import SwiftData
import Testing
@testable import SplitBill

/// In-memory backend standing in for Supabase.
final class FakeSyncService: SyncService, Sendable {
    private let store = Mutex<RemoteGroup?>(nil)
    var isAvailable: Bool { true }

    func publish(_ remote: RemoteGroup) async throws -> String {
        store.withLock { $0 = remote }
        return "abc123"
    }

    func join(code: String) async throws -> RemoteGroup {
        guard code == "abc123", let value = store.withLock({ $0 }) else { throw SyncError.unavailable }
        return value
    }

    func fetch(groupID: UUID) async throws -> RemoteGroup {
        guard let value = store.withLock({ $0 }) else { throw SyncError.unavailable }
        return value
    }

    func changes(groupID: UUID) -> AsyncStream<Void> { AsyncStream { $0.finish() } }
}

@MainActor
struct SyncTests {
    private func container() throws -> ModelContainer {
        try ModelContainer(for: AppContainer.schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    @Test func withoutKeysTheAppStaysLocal() async throws {
        let container = try container()
        let coordinator = SyncCoordinator(service: LocalOnlySyncService())
        SampleData.seed(in: container.mainContext)
        let group = try #require(try container.mainContext.fetch(FetchDescriptor<SplitGroup>()).first)
        #expect(!coordinator.isAvailable)
        await coordinator.share(group, context: container.mainContext)
        #expect(!group.isShared)
        #expect(await coordinator.join(code: "x", context: container.mainContext, myName: "Me") == nil)
        #expect(!SyncConfig.isConfigured)
    }

    @Test func shareThenJoinOnAnotherStoreCopiesExpensesAndMembers() async throws {
        let service = FakeSyncService()
        let hostStore = try container()
        SampleData.seed(in: hostStore.mainContext)
        let host = try #require(try hostStore.mainContext.fetch(FetchDescriptor<SplitGroup>()).first { $0.name == "Lẩu thứ Sáu" })
        let hostSync = SyncCoordinator(service: service)
        await hostSync.share(host, context: hostStore.mainContext)
        #expect(host.isShared)
        #expect(host.inviteCode == "abc123")

        let guestStore = try container()
        let guestSync = SyncCoordinator(service: service)
        let joined = try #require(await guestSync.join(code: "abc123", context: guestStore.mainContext, myName: "Guest"))
        #expect(joined.id == host.id)
        #expect(joined.expenseList.count == 1)
        #expect(joined.expenseList.first?.total == 767_270)
        #expect(joined.memberList.count == 6)   // 5 members + the guest
        #expect(joined.me?.name == "Guest")
    }

    @Test func applyingRemoteIsIdempotentAndKeepsNewerLocalEdits() async throws {
        let service = FakeSyncService()
        let store = try container()
        SampleData.seed(in: store.mainContext)
        let group = try #require(try store.mainContext.fetch(FetchDescriptor<SplitGroup>()).first { $0.name == "Lẩu thứ Sáu" })
        let remote = SyncMapper.snapshot(of: group)
        _ = try await service.publish(remote)
        let expense = try #require(group.expenseList.first)
        expense.title = "Edited locally"
        expense.updatedAt = Date().addingTimeInterval(60)
        SyncMapper.apply(remote, to: group, in: store.mainContext)
        SyncMapper.apply(remote, to: group, in: store.mainContext)
        #expect(group.expenseList.count == 1)
        #expect(expense.title == "Edited locally")
    }
}
