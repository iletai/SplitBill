import SwiftUI

/// Invite sheet: deep link + QR. The link only opens the app; live sync needs the Supabase keys (see GATES.md).
struct InviteView: View {
    let group: SplitGroup
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPro) private var isPro
    @Environment(\.modelContext) private var context
    @Environment(SyncCoordinator.self) private var sync
    @State private var copied = false

    /// The invite code only exists once the group is shared through the sync backend.
    private var link: String {
        group.inviteCode.isEmpty ? "splitbill://add?group=\(group.id.uuidString)" : "splitbill://join?code=\(group.inviteCode)"
    }

    @ViewBuilder
    private var liveSync: some View {
        if !sync.isAvailable {
            Label("inv.syncOff", systemImage: "icloud.slash").font(.footnote).foregroundStyle(Color(.inkMeta))
        } else if group.isShared {
            Label("inv.live.on", systemImage: "dot.radiowaves.left.and.right").font(.footnote).foregroundStyle(Color(.owed))
        } else if isPro {
            Button("inv.live") { Task { await sync.share(group, context: context) } }
                .buttonStyle(.soft)
                .disabled(sync.status == .syncing)
        } else {
            Label("inv.live.pro", systemImage: "crown.fill").font(.footnote).foregroundStyle(Color(.inkMeta))
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    Text("inv.body").multilineTextAlignment(.center).foregroundStyle(Color(.inkSecondary))
                    if let image = QRCode.image(for: link) {
                        Image(uiImage: image).interpolation(.none).resizable().scaledToFit()
                            .padding(Spacing.md).background(.white, in: .rect(cornerRadius: 16))
                            .frame(maxWidth: 220)
                            .accessibilityLabel("inv.qr.alt")
                    }
                    liveSync
                    HStack(spacing: Spacing.md) {
                        Button {
                            UIPasteboard.general.string = link
                            copied = true
                        } label: { Label("inv.copy", systemImage: "doc.on.doc") }
                            .buttonStyle(.soft)
                        ShareLink(item: link) { Label("inv.share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity, minHeight: 50) }
                            .buttonStyle(.lantern)
                    }
                    if copied { Text("inv.copied").font(.footnote.weight(.semibold)).foregroundStyle(Color(.owed)) }
                }
                .padding(Spacing.lg)
            }
            .canvasBackground()
            .navigationTitle("inv.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("common.done") { dismiss() } } }
            .sensoryFeedback(.success, trigger: copied)
        }
        .presentationDetents([.medium, .large])
    }
}
