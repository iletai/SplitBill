import BaseNavigationStack
import PhotosUI
import SwiftUI

/// Full-screen cover: scan -> review -> assign or equal split -> finish. Cancel closes the whole flow.
struct ScanFlowView: View {
    let group: SplitGroup
    @State private var model: ScanFlowModel
    @Environment(AppRouter.self) private var router
    @Environment(\.isPro) private var isPro
    @Environment(\.openURL) private var openURL
    @State private var photo: PhotosPickerItem?

    init(group: SplitGroup) {
        self.group = group
        let people = ExpenseDraft.people(of: group)
        let draft = ExpenseDraft(people: people, currency: group.currency, payerID: group.me?.id ?? people.first?.id ?? UUID())
        draft.mode = .items
        _model = State(initialValue: ScanFlowModel(draft: draft))
    }

    var body: some View {
        NavigationStack(path: $model.path) {
            landing
                .navigationDestination(for: ScanFlowModel.Step.self) { step in
                    switch step {
                    case .review: ReceiptReviewView(model: model)
                    case .assign: AssignItemsView(model: model)
                    case .equal: EqualSplitView(model: model)
                    case .finish: ScanFinishView(model: model, group: group) { router.dismissModals() }
                    }
                }
        }
        .fullScreenCover(isPresented: $model.showCamera) {
            DocumentCamera(
                onFinish: { images in
                    model.showCamera = false
                    Task { await model.handle(images: images, isPro: isPro) }
                },
                onCancel: { model.showCamera = false }
            )
            .ignoresSafeArea()
        }
        .sheet(isPresented: $model.showPaywall) { PaywallHostView(limitReached: true) }
        .onChange(of: photo) { _, item in Task { await model.handle(photo: item, isPro: isPro) } }
        .task {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-scanDemo") { model.apply(lines: ScanFlowModel.demoLines) }
            #endif
        }
    }

    private var landing: some View {
        VStack(spacing: Spacing.xl) {
            Spacer()
            Image(.onboarding2Scan).resizable().scaledToFit().frame(maxHeight: 240).accessibilityHidden(true)
            switch model.phase {
            case .reading: reading
            case .failed: failed
            case .idle: idle
            }
            Spacer()
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity)
        .canvasBackground()
        .navigationTitle("scan.title")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("common.cancel") { router.dismissModals() }.accessibilityIdentifier("scan.cancel")
            }
        }
    }

    private var idle: some View {
        VStack(spacing: Spacing.md) {
            if model.cameraDenied {
                Text("scan.denied.title").displayFont(.title2)
                Text("scan.denied.body").multilineTextAlignment(.center).foregroundStyle(Color(.inkSecondary))
                Button("scan.denied.cta") { if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) } }
                    .buttonStyle(.soft)
            } else {
                Text("scan.hint").multilineTextAlignment(.center).foregroundStyle(Color(.inkSecondary))
                if !isPro {
                    Text("pw.limit \(ScanQuotaStore.policy.freeScansPerMonth - ScanQuotaStore.remaining(isPro: false)) \(ScanQuotaStore.policy.freeScansPerMonth)")
                        .font(.footnote).foregroundStyle(Color(.inkMeta))
                }
                if model.cameraAvailable {
                    Button { model.startCamera(isPro: isPro) } label: {
                        Label("scan.capture", systemImage: "doc.viewfinder")
                            .font(.headline).foregroundStyle(Color(.lanternOn))
                            .frame(maxWidth: .infinity, minHeight: 50).background(Gradients.lantern, in: .capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("scan.capture")
                }
            }
            PhotosPicker(selection: $photo, matching: .images) { Label("scan.photos", systemImage: "photo.on.rectangle") }
                .buttonStyle(.soft)
                .accessibilityIdentifier("scan.photos")
            Button("rv.manual") { model.enterByHand() }.frame(minHeight: 44).accessibilityIdentifier("scan.manual")
        }
    }

    private var reading: some View {
        VStack(spacing: Spacing.md) {
            ProgressView()
            Text("scan.reading").font(.headline)
        }
        .accessibilityElement(children: .combine)
    }

    private var failed: some View {
        VStack(spacing: Spacing.md) {
            Text("rv.ocrfail.title").displayFont(.title2)
            Text("rv.ocrfail.body").multilineTextAlignment(.center).foregroundStyle(Color(.inkSecondary))
            Button("rv.retake") { model.phase = .idle }.buttonStyle(.lantern)
            Button("rv.manual") { model.enterByHand() }.frame(minHeight: 44)
        }
    }
}
