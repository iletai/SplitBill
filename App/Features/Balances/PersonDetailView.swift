import SplitBillCore
import SwiftUI

/// One member: balance with me, bank account for VietQR, and shared expenses.
struct PersonDetailView: View {
    let group: SplitGroup
    let memberID: UUID

    var body: some View {
        if let member = group.member(memberID) {
            content(member)
        } else {
            ContentUnavailableView("common.error.title", systemImage: "person.slash")
        }
    }

    private func content(_ member: Member) -> some View {
        let ledger = GroupLedger(group: group)
        let shared = group.expenseList.filter { $0.payload.paid[member.id] != nil || ($0.payload.shares[member.id] ?? 0) > 0 }
        return ScrollView {
            VStack(spacing: Spacing.lg) {
                VStack(spacing: Spacing.sm) {
                    PersonAvatar(name: member.name, hue: member.hueIndex, size: 72)
                    Text(member.name).displayFont(.title2)
                    if let household = member.household {
                        Label("ps.inHousehold \(household.name)", systemImage: "house.fill")
                            .font(.subheadline).foregroundStyle(Color(.inkSecondary))
                    }
                    if let me = group.me, me.id != member.id {
                        Text("ps.balanceWith \(member.name)").font(.footnote).foregroundStyle(Color(.inkMeta))
                        BalanceLabel(balance: balanceWith(member, me: me, ledger: ledger), currency: group.currency, alignment: .center)
                    }
                }
                .frame(maxWidth: .infinity)
                if !member.isMe { BankFields(member: member) }
                VStack(alignment: .leading, spacing: Spacing.md) {
                    Text("ps.shared").font(.headline)
                    ForEach(shared) { expense in ExpenseRow(expense: expense, group: group) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(Spacing.lg)
        }
        .keyboardDismissible()
        .canvasBackground()
        .navigationTitle(member.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Net between me and this person from pairwise debts: positive = they owe me.
    private func balanceWith(_ member: Member, me: Member, ledger: GroupLedger) -> Decimal {
        let pairs = Debts.pairwise(entries: ledger.entries, settlements: ledger.settlements, currency: group.currency)
        let owedToMe = pairs.filter { $0.from == member.id && $0.to == me.id }.reduce(0) { $0 + $1.amount }
        let iOwe = pairs.filter { $0.from == me.id && $0.to == member.id }.reduce(0) { $0 + $1.amount }
        return owedToMe - iOwe
    }
}

/// Where friends pay this person (VietQR payee).
private struct BankFields: View {
    @Bindable var member: Member

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("set.bank").font(.headline)
            Picker("set.bank", selection: $member.bankBIN) {
                Text("set.profile.empty").tag("")
                ForEach(VietnameseBank.all) { Text($0.name).tag($0.bin) }
            }
            .frame(minHeight: 44)
            TextField("set.profile.account", text: $member.bankAccount, prompt: Text("set.profile.account").foregroundStyle(Color(.inkMeta))).keyboardType(.numberPad).frame(minHeight: 44)
            TextField("set.profile.holder", text: $member.bankHolder, prompt: Text("set.profile.holder").foregroundStyle(Color(.inkMeta))).textInputAutocapitalization(.characters).frame(minHeight: 44)
        }
        .card()
    }
}
