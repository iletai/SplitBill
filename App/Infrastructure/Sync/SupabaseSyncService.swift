import Foundation
import SplitBillCore
import Supabase

/// Supabase backend: anonymous auth, JSON documents in `sb_*` tables, realtime via postgres changes.
/// Schema + RLS: supabase/migrations/20261130000000_splitbill_sync.sql. [unverified against a live project: no keys yet]
final class SupabaseSyncService: SyncService, @unchecked Sendable {
    // @unchecked: SupabaseClient is internally thread-safe and this class holds no other mutable state.
    private let client: SupabaseClient

    var isAvailable: Bool { true }

    init(url: URL, anonKey: String) {
        client = SupabaseClient(supabaseURL: url, supabaseKey: anonKey)
    }

    private func ensureSession() async throws {
        if (try? await client.auth.session) == nil { try await client.auth.signInAnonymously() }
    }

    func publish(_ remote: RemoteGroup) async throws -> String {
        try await ensureSession()
        let id = remote.group.id
        try await client.from("sb_groups").upsert(SBGroupInsert(id: id, payload: remote.group)).execute()
        if !remote.expenses.isEmpty {
            try await client.from("sb_expenses").upsert(remote.expenses.map { SBDocRow(id: $0.id, groupID: id, payload: $0) }).execute()
        }
        if !remote.payments.isEmpty {
            try await client.from("sb_payments").upsert(remote.payments.map { SBDocRow(id: $0.id, groupID: id, payload: $0) }).execute()
        }
        let rows: [SBGroupRow] = try await client.from("sb_groups").select().eq("id", value: id).execute().value
        return rows.first?.inviteCode ?? ""
    }

    func join(code: String) async throws -> RemoteGroup {
        try await ensureSession()
        let groupID: UUID = try await client.rpc("join_group", params: ["p_code": code]).execute().value
        return try await fetch(groupID: groupID)
    }

    func fetch(groupID: UUID) async throws -> RemoteGroup {
        try await ensureSession()
        let groups: [SBGroupRow] = try await client.from("sb_groups").select().eq("id", value: groupID).execute().value
        guard let group = groups.first else { throw SyncError.unavailable }
        let expenses: [SBDocRow<ExpenseDTO>] = try await client.from("sb_expenses").select().eq("group_id", value: groupID).execute().value
        let payments: [SBDocRow<PaymentDTO>] = try await client.from("sb_payments").select().eq("group_id", value: groupID).execute().value
        return RemoteGroup(group: group.payload, expenses: expenses.map(\.payload), payments: payments.map(\.payload),
                           inviteCode: group.inviteCode ?? "")
    }

    func changes(groupID: UUID) -> AsyncStream<Void> {
        AsyncStream { continuation in
            let task = Task {
                try? await ensureSession()
                let channel = client.channel("group-\(groupID.uuidString)")
                let expenses = channel.postgresChange(AnyAction.self, schema: "public", table: "sb_expenses",
                                                      filter: .eq("group_id", value: groupID))
                let payments = channel.postgresChange(AnyAction.self, schema: "public", table: "sb_payments",
                                                      filter: .eq("group_id", value: groupID))
                do { try await channel.subscribeWithError() } catch { continuation.finish(); return }
                await withTaskGroup(of: Void.self) { group in
                    group.addTask { for await _ in expenses { continuation.yield() } }
                    group.addTask { for await _ in payments { continuation.yield() } }
                }
                await channel.unsubscribe()
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}

private struct SBGroupRow: Codable {
    var id: UUID
    var payload: GroupDTO
    var inviteCode: String?
    enum CodingKeys: String, CodingKey { case id, payload, inviteCode = "invite_code" }
}

private struct SBDocRow<Payload: Codable>: Codable {
    var id: UUID
    var groupID: UUID
    var payload: Payload
    enum CodingKeys: String, CodingKey { case id, groupID = "group_id", payload }
}

private struct SBGroupInsert: Codable {
    var id: UUID
    var payload: GroupDTO
}
