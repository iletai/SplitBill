import Foundation
import Testing
@testable import SplitBillCore

struct SyncMergeTests {
    private func expense(_ n: Int, title: String, at seconds: TimeInterval) -> ExpenseDTO {
        ExpenseDTO(id: person(n), title: title, total: 100, date: Date(timeIntervalSince1970: 0),
                   categoryRaw: "food", note: "", modeRaw: "equal", payload: Data(), updatedAt: Date(timeIntervalSince1970: seconds))
    }

    @Test func unionKeepsRecordsFromBothSides() {
        let merged = SyncMerge.merge(local: [expense(1, title: "a", at: 1)], remote: [expense(2, title: "b", at: 1)])
        #expect(Set(merged.map(\.id)) == [person(1), person(2)])
    }

    @Test func newerSideWinsOnConflict() {
        let local = [expense(1, title: "local", at: 10)]
        let remote = [expense(1, title: "remote", at: 20)]
        #expect(SyncMerge.merge(local: local, remote: remote).first?.title == "remote")
        #expect(SyncMerge.merge(local: remote, remote: local).first?.title == "remote")
    }

    @Test func tieKeepsLocal() {
        let merged = SyncMerge.merge(local: [expense(1, title: "local", at: 5)], remote: [expense(1, title: "remote", at: 5)])
        #expect(merged.first?.title == "local")
    }

    @Test func mergeIsIdempotent() {
        let both = [expense(1, title: "a", at: 1), expense(2, title: "b", at: 2)]
        #expect(SyncMerge.merge(local: both, remote: both).count == 2)
    }

    @Test func groupDTORoundTripsThroughJSON() throws {
        let dto = GroupDTO(id: person(9), name: "Lẩu", emoji: "🍲", coverIndex: 1, currencyCode: "VND", simplifyDebts: true,
                           members: [MemberDTO(id: person(1), name: "An", hueIndex: 0, weight: 1, isMe: false, householdID: nil)],
                           households: [], updatedAt: Date(timeIntervalSince1970: 100))
        let data = try JSONEncoder().encode(dto)
        #expect(try JSONDecoder().decode(GroupDTO.self, from: data) == dto)
    }
}
