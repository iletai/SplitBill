import Foundation
import SplitBillCore
import SwiftData

/// Removing and merging members without leaving ghost ids in saved expenses or payments.
extension SplitGroup {
    /// Net balance of one member (positive = is owed), settlements included.
    func balance(of member: Member) -> Decimal { GroupLedger(group: self).memberBalances[member.id] ?? 0 }

    /// Removes `member`: nothing references them -> deleted; otherwise archived so history keeps their name.
    func remove(_ member: Member, context: ModelContext) {
        guard !member.isMe else { return }
        if isReferenced(member) {
            member.isArchived = true
            member.household = nil
        } else {
            members?.removeAll { $0 === member }   // deletes only apply on the next save; the roster must update now
            context.delete(member)
        }
    }

    /// Folds `source` into `target` (irreversible): expenses and payments are rewritten, then `source` is deleted.
    func merge(_ source: Member, into target: Member, context: ModelContext) {
        guard source.id != target.id else { return }
        for expense in Array(expenses ?? []) where expense.payload.personIDs.contains(source.id) {
            expense.payload = expense.payload.merging(source.id, into: target.id)
            expense.updatedAt = Date()
        }
        for payment in Array(payments ?? []) {
            if payment.fromID == source.id { payment.fromID = target.id }
            if payment.toID == source.id { payment.toID = target.id }
            if payment.fromID == payment.toID {
                payments?.removeAll { $0 === payment }
                context.delete(payment)
            }
        }
        if source.isMe { target.isMe = true }
        members?.removeAll { $0 === source }
        context.delete(source)
    }
}
