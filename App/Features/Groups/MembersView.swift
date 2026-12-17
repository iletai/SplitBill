import BaseNavigationStack
import SplitBillCore
import SwiftData
import SwiftUI

/// Members of a group: balance per person, households, and Merge / Remove (swipe or long-press).
struct MembersView: View {
    let group: SplitGroup
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @State private var merging: Member?
    @State private var removing: Member?
    @State private var household: Household?

    var body: some View {
        let ledger = GroupLedger(group: group)
        let households = (group.households ?? []).filter { household in group.memberList.contains { $0.household?.id == household.id } }
        List {
            ForEach(households) { household in
                Section {
                    ForEach(group.memberList.filter { $0.household?.id == household.id }) { row($0, ledger) }
                } header: {
                    Button { self.household = household } label: {
                        Label(household.name, systemImage: "house.fill").frame(minHeight: 44)
                    }
                    .accessibilityIdentifier("members.household")
                }
            }
            Section(households.isEmpty ? "" : String(localized: "mem.sec.others")) {
                ForEach(group.memberList.filter { $0.household == nil }) { row($0, ledger) }
            }
            Section { Text("mem.hint").font(.footnote).foregroundStyle(Color(.inkSecondary)) }
        }
        .scrollContentBackground(.hidden)
        .canvasBackground()
        .navigationTitle("gd.members")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
        .sheet(item: $merging) { MemberMergeSheet(group: group, source: $0) }
        .sheet(item: $household) { HouseholdSheet(group: group, household: $0) }
        .memberRemoval(group: group, member: $removing) { _ = router.push(.balances(group.id)) }
    }

    private func row(_ member: Member, _ ledger: GroupLedger) -> some View {
        Button { _ = router.push(.person(group: group.id, member: member.id)) } label: {
            HStack(spacing: Spacing.md) {
                PersonAvatar(name: member.name, hue: member.hueIndex)
                VStack(alignment: .leading, spacing: 2) {
                    Text(member.name).font(.headline).foregroundStyle(Color(.ink))
                    Text(status(of: member, ledger)).font(.footnote).foregroundStyle(Color(.inkSecondary))
                }
                Spacer(minLength: Spacing.sm)
                Image(systemName: "chevron.right").foregroundStyle(Color(.inkMeta)).accessibilityHidden(true)
            }
            .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing) {
            if !member.isMe { Button("mem.swipe.remove", systemImage: "trash", role: .destructive) { requestRemoval(member) } }
            if group.memberList.count > 1 { Button("mem.swipe.merge", systemImage: "arrow.triangle.merge") { merging = member }.tint(Color(.lanternInk)) }
        }
        .contextMenu {
            if group.memberList.count > 1 { Button("mem.swipe.merge", systemImage: "arrow.triangle.merge") { merging = member } }
            if !member.isMe { Button("mem.swipe.remove", systemImage: "trash", role: .destructive) { requestRemoval(member) } }
        }
        .accessibilityIdentifier("members.row")
    }

    private func status(of member: Member, _ ledger: GroupLedger) -> String {
        let balance = ledger.memberBalances[member.id] ?? 0
        if balance > 0 { return String(format: String(localized: "mem.owed"), Money.string(balance, group.currency)) }
        guard balance < 0 else { return String(localized: "balance.settled") }
        let unit = ledger.unitOf(member.id)
        let payee = ledger.transfers.first { $0.from == unit }.map { ledger.name(ofUnit: $0.to) } ?? ""
        return String(format: String(localized: "mem.owes"), payee, Money.string(-balance, group.currency))
    }

    private func requestRemoval(_ member: Member) {
        if group.balance(of: member) == 0 { group.remove(member, context: context) } else { removing = member }
    }
}

/// Alert for removing someone who still owes or is owed: settle first, or remove and keep the history.
struct MemberRemoval: ViewModifier {
    let group: SplitGroup
    @Binding var member: Member?
    let onSettle: () -> Void
    @Environment(\.modelContext) private var context

    func body(content: Content) -> some View {
        content.alert(Text("mem.remove.title \(member?.name ?? "")"), isPresented: Binding(get: { member != nil }, set: { if !$0 { member = nil } })) {
            Button("mem.remove.settle") { onSettle() }
            Button("mem.remove.keep", role: .destructive) { if let member { group.remove(member, context: context) } }
            Button("common.cancel", role: .cancel) {}
        } message: {
            if let member {
                let balance = group.balance(of: member)
                Text(String(format: String(localized: "mem.remove.body"), member.name, Money.string(abs(balance), group.currency)))
            }
        }
    }
}

extension View {
    func memberRemoval(group: SplitGroup, member: Binding<Member?>, onSettle: @escaping () -> Void) -> some View {
        modifier(MemberRemoval(group: group, member: member, onSettle: onSettle))
    }
}

/// Merge is irreversible: all expenses of `source` move to the chosen member.
struct MemberMergeSheet: View {
    let group: SplitGroup
    let source: Member
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var targetID: UUID?

    private var target: Member? { group.memberList.first { $0.id == targetID } }

    var body: some View {
        NavigationStack {
            List {
                Section("mem.merge.into \(source.name)") {
                    ForEach(group.memberList.filter { $0.id != source.id }) { member in
                        Button {
                            targetID = member.id
                        } label: {
                            HStack {
                                PersonAvatar(name: member.name, hue: member.hueIndex)
                                Text(member.name).foregroundStyle(Color(.ink))
                                Spacer()
                                if member.id == targetID { Image(systemName: "checkmark.circle.fill").foregroundStyle(Color(.lanternInk)) }
                            }
                            .frame(minHeight: 44)
                        }
                        .accessibilityAddTraits(member.id == targetID ? .isSelected : [])
                    }
                }
                if let target {
                    Section {
                        Text(String(format: String(localized: "mem.merge.body"), source.name, target.name, source.name)).font(.subheadline)
                        Text(resultText(target)).font(.subheadline.weight(.semibold))
                        Label("mem.merge.warn", systemImage: "exclamationmark.triangle.fill").font(.footnote).foregroundStyle(Color(.owe))
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .canvasBackground()
            .navigationTitle("mem.merge.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("common.cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("mem.merge.cta") {
                        if let target { group.merge(source, into: target, context: context) }
                        dismiss()
                    }
                    .disabled(target == nil)
                    .foregroundStyle(target == nil ? Color(.inkSecondary) : Color(.owe))
                    .accessibilityIdentifier("members.merge.confirm")
                }
            }
        }
    }

    /// "After merging, Bình owes 120.000 ₫."
    private func resultText(_ target: Member) -> String {
        let combined = group.balance(of: source) + group.balance(of: target)
        let amount = Money.string(abs(combined), group.currency)
        return String(format: String(localized: "mem.merge.result"), target.name, combined < 0 ? amount : "0")
    }
}

/// Household: name, who is in it, and each person's weight (Equal splits count a household as the sum of its members).
struct HouseholdSheet: View {
    let group: SplitGroup
    @Bindable var household: Household
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    private var members: [Member] { group.memberList.filter { $0.household?.id == household.id } }
    private var others: [Member] { group.memberList.filter { $0.household?.id != household.id } }

    var body: some View {
        NavigationStack {
            Form {
                Section("mem.hh.name") {
                    TextField("mem.hh.name", text: $household.name, prompt: Text("mem.hh.name").foregroundStyle(Color(.inkMeta)))
                        .frame(minHeight: 44)
                }
                Section {
                    ForEach(members) { member in
                        HStack {
                            PersonAvatar(name: member.name, hue: member.hueIndex)
                            Text(member.name)
                            Spacer()
                            Stepper(value: weight(of: member), in: 0.5...9, step: 0.5) { EmptyView() }
                                .labelsHidden().accessibilityLabel("mem.weight").accessibilityValue(Text(member.weight, format: .number))
                            Text(member.weight, format: .number).monospacedDigit().frame(minWidth: 24)
                            Button("mem.hh.out") { member.household = nil }.font(.footnote)
                        }
                        .frame(minHeight: 44)
                    }
                    if !others.isEmpty {
                        Menu {
                            ForEach(others) { member in Button(member.name) { member.household = household } }
                        } label: {
                            Label("mem.hh.add", systemImage: "plus")
                        }
                        .frame(minHeight: 44)
                    }
                } header: {
                    Text("mem.hh.people")
                } footer: {
                    Text("mem.weight.hint")
                }
                Section {
                    Button("mem.hh.split", role: .destructive) {
                        for member in members { member.household = nil }
                        context.delete(household)
                        dismiss()
                    }
                    .frame(minHeight: 44)
                }
            }
            .scrollContentBackground(.hidden)
            .canvasBackground()
            .navigationTitle(household.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("common.done") { dismiss() } } }
        }
    }

    private func weight(of member: Member) -> Binding<Double> {
        Binding(get: { NSDecimalNumber(decimal: member.weight).doubleValue }, set: { member.weight = Decimal(string: String($0)) ?? 1 })
    }
}
