import Foundation
import Observation
import SplitBillCore
import SwiftData

/// Glue between SwiftData and a `SyncService`: share a group, join by code, push local edits, apply remote changes.
@MainActor
@Observable
final class SyncCoordinator {
    enum Status: Equatable {
        case idle, syncing, failed
    }

    private(set) var status = Status.idle
    let service: SyncService
    @ObservationIgnored private var watchers: [UUID: Task<Void, Never>] = [:]
    @ObservationIgnored private var lastPushed: [UUID: Date] = [:]
    @ObservationIgnored private var lastGroupSignature: [UUID: Int] = [:]

    init(service: SyncService = SyncCoordinator.defaultService()) {
        self.service = service
    }

    var isAvailable: Bool { service.isAvailable }

    static func defaultService() -> SyncService {
        guard let url = SyncConfig.supabaseURL, let key = SyncConfig.anonKey else { return LocalOnlySyncService() }
        return SupabaseSyncService(url: url, anonKey: key)
    }

    /// Publishes the group, stores the invite code and starts listening for remote changes.
    func share(_ group: SplitGroup, context: ModelContext) async {
        guard service.isAvailable else { return }
        status = .syncing
        do {
            group.inviteCode = try await service.publish(SyncMapper.snapshot(of: group))
            group.isShared = true
            try? context.save()
            watch(group, context: context)
            status = .idle
        } catch {
            Log.network.error("share failed: \(error.localizedDescription)")
            status = .failed
        }
    }

    /// Joins a shared group by invite code and adds this device's user as a member.
    func join(code: String, context: ModelContext, myName: String) async -> SplitGroup? {
        guard service.isAvailable else { return nil }
        status = .syncing
        do {
            let remote = try await service.join(code: code)
            let group = SyncMapper.makeGroup(from: remote, in: context)
            let me = Member(name: myName, hueIndex: group.members?.count ?? 0, isMe: true)
            me.group = group
            try? context.save()
            _ = try await service.publish(SyncMapper.snapshot(of: group))
            watch(group, context: context)
            status = .idle
            return group
        } catch {
            Log.network.error("join failed: \(error.localizedDescription)")
            status = .failed
            return nil
        }
    }

    /// Pushes changed records of every shared group. Safe to call often: unchanged records are skipped.
    func pushShared(context: ModelContext) async {
        guard service.isAvailable else { return }
        let groups = (try? context.fetch(FetchDescriptor<SplitGroup>(predicate: #Predicate { $0.isShared }))) ?? []
        for group in groups where needsPush(group) {
            do { _ = try await service.publish(SyncMapper.snapshot(of: group)) } catch {
                Log.network.error("push failed: \(error.localizedDescription)")
                status = .failed
            }
        }
    }

    func startWatching(context: ModelContext) {
        guard service.isAvailable else { return }
        let groups = (try? context.fetch(FetchDescriptor<SplitGroup>(predicate: #Predicate { $0.isShared }))) ?? []
        for group in groups where watchers[group.id] == nil { watch(group, context: context) }
    }

    private func needsPush(_ group: SplitGroup) -> Bool {
        let newest = ((group.expenses ?? []).map(\.updatedAt) + [.distantPast]).max() ?? .distantPast
        // Everything the group document carries: a rename, weight or household change must be pushed too.
        let people = (group.members ?? []).sorted { $0.name < $1.name }.map { "\($0.id)|\($0.name)|\($0.weight)|\($0.hueIndex)|\($0.isArchived)|\($0.household?.id.uuidString ?? "")" }
        let households = (group.households ?? []).map { "\($0.id)|\($0.name)" }.sorted()
        let signature = ([group.name, group.emoji, "\(group.coverIndex)", "\(group.payments?.count ?? 0)", "\(group.simplifyDebts)"] + people + households).hashValue
        defer { lastPushed[group.id] = newest; lastGroupSignature[group.id] = signature }
        return (lastPushed[group.id] ?? .distantPast) < newest || lastGroupSignature[group.id] != signature
    }

    private func watch(_ group: SplitGroup, context: ModelContext) {
        let id = group.id
        watchers[id]?.cancel()
        watchers[id] = Task { [service] in
            for await _ in service.changes(groupID: id) {
                guard !Task.isCancelled, let remote = try? await service.fetch(groupID: id) else { continue }
                let target = try? context.fetch(FetchDescriptor<SplitGroup>(predicate: #Predicate { $0.id == id })).first
                if let target { SyncMapper.apply(remote, to: target, in: context) }
            }
        }
    }
}
