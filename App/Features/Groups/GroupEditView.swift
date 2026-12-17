import SplitBillCore
import SwiftData
import SwiftUI

struct GroupEditLoader: View {
    let id: UUID?
    var body: some View {
        if let id { WithGroup(id: id) { GroupEditView(group: $0, isNew: false) } } else { GroupEditView(group: nil, isNew: true) }
    }
}

/// Create/edit a group: name, cover, currency, members with weights, households.
struct GroupEditView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPro) private var isPro
    @AppStorage(Profile.nameKey) private var profileName = ""
    @State private var group: SplitGroup
    let isNew: Bool
    @State private var showError = false
    @State private var newMemberName = ""
    @State private var removing: Member?

    init(group: SplitGroup?, isNew: Bool) {
        self.isNew = isNew
        _group = State(initialValue: group ?? SplitGroup(name: ""))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("ge.name", text: $group.name, prompt: Text("ge.name").foregroundStyle(Color(.inkMeta))).frame(minHeight: 44).accessibilityIdentifier("group.name")
                    if showError && group.name.trimmingCharacters(in: .whitespaces).isEmpty {
                        Text("ge.name.error").font(.footnote).foregroundStyle(Color(.owe))
                    }
                    TextField("ge.emoji", text: $group.emoji, prompt: Text("ge.emoji").foregroundStyle(Color(.inkMeta))).frame(minHeight: 44)
                    coverPicker
                    currencyPicker
                }
                membersSection
                householdsSection
            }
            .keyboardDismissible()
            .scrollContentBackground(.hidden)
            .canvasBackground()
            .navigationTitle(isNew ? "ge.title.new" : "ge.title.edit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("common.cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isNew ? "ge.create" : "common.done") { commit() }.accessibilityIdentifier("group.create")
                }
            }
            .sensoryFeedback(.error, trigger: showError)
            .memberRemoval(group: group, member: $removing) { dismiss() }
        }
    }

    private var coverPicker: some View {
        HStack(spacing: Spacing.md) {
            Text("ge.cover")
            Spacer()
            ForEach(0..<Gradients.coverCount, id: \.self) { index in
                Button { group.coverIndex = index } label: {
                    Gradients.cover(index).frame(width: 32, height: 32).clipShape(.circle)
                        .overlay { if group.coverIndex == index { Circle().strokeBorder(Color(.ink), lineWidth: 3).padding(-3) } }
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("ge.cover.option \(index + 1)")
                .accessibilityAddTraits(group.coverIndex == index ? .isSelected : [])
            }
        }
    }

    private var currencyPicker: some View {
        Picker("ge.currency", selection: $group.currencyCode) {
            ForEach(Currency.all, id: \.code) { currency in
                Text(currency.code).tag(currency.code)
                    .disabled(currency != .vnd && !isPro && currency.code != group.currencyCode)
            }
        }
        .frame(minHeight: 44)
        .disabled(group.isCurrencyLocked)
    }

    private var membersSection: some View {
        Section {
            ForEach(group.memberList) { member in MemberEditRow(member: member, group: group) }
                .onDelete { offsets in
                    let list = group.memberList
                    for index in offsets where !list[index].isMe {
                        // Nothing owed: removed at once (archived when old expenses mention them); else the alert asks.
                        if group.balance(of: list[index]) == 0 { group.remove(list[index], context: context) } else { removing = list[index] }
                    }
                }
            HStack {
                TextField("ge.addMember", text: $newMemberName, prompt: Text("ge.addMember").foregroundStyle(Color(.inkMeta))).onSubmit(addMember).frame(minHeight: 44)
                    .accessibilityIdentifier("group.newMember")
                Button("ge.addMember", systemImage: "plus.circle.fill", action: addMember)
                    .labelStyle(.iconOnly)
                    .disabled(newMemberName.trimmingCharacters(in: .whitespaces).isEmpty || isDuplicateName)
            }
        } header: {
            Text("ge.members")
        } footer: {
            if isDuplicateName { Text("ge.member.duplicate").foregroundStyle(Color(.owe)) }
        }
    }

    private var householdsSection: some View {
        Section {
            ForEach(group.households ?? []) { household in
                TextField("ge.households", text: Binding(get: { household.name }, set: { household.name = $0 }), prompt: Text("ge.households").foregroundStyle(Color(.inkMeta)))
                    .frame(minHeight: 44)
            }
            .onDelete { offsets in
                let list = group.households ?? []
                for index in offsets { context.delete(list[index]) }
            }
            Button("ge.addHousehold", systemImage: "house.fill") {
                let household = Household(name: String(localized: "common.household") + " \((group.households?.count ?? 0) + 1)")
                household.group = group
            }
            .frame(minHeight: 44)
        } header: {
            Text("ge.households")
        } footer: {
            Text("ge.household.hint")
        }
    }

    private func addMember() {
        let name = newMemberName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty, !group.hasMember(named: name) else { return }
        let member = Member(name: name, hueIndex: (group.members?.count ?? 0))
        member.group = group
        newMemberName = ""
    }

    private var isDuplicateName: Bool { group.hasMember(named: newMemberName) }

    private func commit() {
        guard !group.name.trimmingCharacters(in: .whitespaces).isEmpty else { showError = true; return }
        if isNew {
            let me = Member(name: profileName.isEmpty ? String(localized: "common.you") : profileName, isMe: true)
            me.group = group
            context.insert(group)
            AnalyticsService.shared.log(.groupCreated)
        }
        dismiss()
    }
}

private struct MemberEditRow: View {
    @Bindable var member: Member
    let group: SplitGroup

    var body: some View {
        HStack(spacing: Spacing.md) {
            PersonAvatar(name: member.name, hue: member.hueIndex)
            TextField("ge.members", text: $member.name, prompt: Text("ge.members").foregroundStyle(Color(.inkMeta))).frame(minHeight: 44)
            Menu {
                Button("common.none") { member.household = nil }
                ForEach(group.households ?? []) { household in
                    Button(household.name) { member.household = household }
                }
            } label: {
                Image(systemName: member.household == nil ? "house" : "house.fill").frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("ge.households")
            Stepper(value: weightBinding, in: 0.5...10, step: 0.5) { EmptyView() }
                .labelsHidden()
                .accessibilityLabel("ge.weight")
                .accessibilityValue(Text(member.weight, format: .number))
            Text(member.weight, format: .number).monospacedDigit().font(.footnote).frame(minWidth: 24)
        }
    }

    private var weightBinding: Binding<Double> {
        Binding(get: { NSDecimalNumber(decimal: member.weight).doubleValue },
                set: { member.weight = Decimal(string: String($0)) ?? 1 })
    }
}
