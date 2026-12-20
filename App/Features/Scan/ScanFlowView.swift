import BaseNavigationStack
import PhotosUI
import SplitBillCore
import SwiftUI
import UniformTypeIdentifiers

/// Full-screen cover: pick the bill type (or let the app tell) -> capture -> review -> split -> finish.
struct ScanFlowView: View {
    let group: SplitGroup
    @State private var model: ScanFlowModel
    @Environment(AppRouter.self) private var router
    @Environment(\.isPro) private var isPro
    @Environment(\.openURL) private var openURL
    @State private var photos: [PhotosPickerItem] = []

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
        .fileImporter(isPresented: $model.showFileImporter, allowedContentTypes: [.xml, .pdf]) { result in
            if case .success(let url) = result { Task { await model.handle(file: url, isPro: isPro) } }
        }
        .sheet(isPresented: $model.showPaywall) { PaywallHostView(limitReached: true) }
        .onChange(of: photos) { _, items in
            Task {
                await model.handle(photos: items, isPro: isPro)
                photos = []
            }
        }
        .task {
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-scanDemo") { model.apply(lines: ScanFlowModel.demoLines) }
            #endif
        }
    }

    private var landing: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.xl) {
                kindPicker
                switch model.phase {
                case .reading: reading
                case .failed: failed
                case .idle: idle
                }
            }
            .padding(.vertical, Spacing.lg)
        }
        .canvasBackground()
        .navigationTitle("scan.title")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("common.cancel") { router.dismissModals() }.accessibilityIdentifier("scan.cancel")
            }
        }
    }

    /// The bill types as chips; the hint under them says what the reader does with the picked type.
    private var kindPicker: some View {
        VStack(alignment: .leading, spacing: Spacing.md) {
            Text("scan.kind.title").font(.headline).padding(.horizontal, Spacing.lg)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.sm) {
                    ForEach(BillKind.pickable) { kind in
                        Button { model.kind = kind } label: {
                            Label(kind.titleKey, systemImage: kind.symbol)
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 14)
                                .frame(minHeight: 40)
                                .foregroundStyle(Color(model.kind == kind ? .lanternOn : .ink))
                                .background(model.kind == kind ? Color(.lantern) : Color(.surface), in: .capsule)
                                .overlay { Capsule().strokeBorder(Color(model.kind == kind ? .lantern : .borderSoft)) }
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(model.kind == kind ? .isSelected : [])
                        .accessibilityIdentifier("scan.kind.\(kind.rawValue)")
                    }
                }
                .padding(.horizontal, Spacing.lg)
            }
            Text(model.kind.hintKey)
                .font(.subheadline)
                .foregroundStyle(Color(.inkSecondary))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Spacing.lg)
        }
    }

    private var idle: some View {
        VStack(spacing: Spacing.md) {
            if model.cameraDenied {
                Text("scan.denied.title").displayFont(.title2)
                Text("scan.denied.body").multilineTextAlignment(.center).foregroundStyle(Color(.inkSecondary))
                Button("scan.denied.cta") { if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) } }
                    .buttonStyle(.soft)
            } else if model.cameraAvailable {
                Button { model.startCamera(isPro: isPro) } label: {
                    Label(model.kind == .eInvoice ? "scan.capture.qr" : "scan.capture", systemImage: "doc.viewfinder")
                }
                .buttonStyle(.lantern)
                .accessibilityIdentifier("scan.capture")
            }
            HStack(spacing: Spacing.sm) {
                PhotosPicker(selection: $photos, maxSelectionCount: 6, matching: .images) {
                    Label("scan.photos", systemImage: "photo.on.rectangle")
                }
                .buttonStyle(.soft)
                .accessibilityIdentifier("scan.photos")
                Button { model.showFileImporter = true } label: { Label("scan.file", systemImage: "doc.badge.arrow.up") }
                    .buttonStyle(.soft)
                    .accessibilityIdentifier("scan.file")
            }
            tips
            if !isPro {
                Text("pw.limit \(ScanQuotaStore.policy.freeScansPerMonth - ScanQuotaStore.remaining(isPro: false)) \(ScanQuotaStore.policy.freeScansPerMonth)")
                    .font(.footnote).foregroundStyle(Color(.inkMeta))
            }
            Button("rv.manual") { model.enterByHand() }.frame(minHeight: 44).accessibilityIdentifier("scan.manual")
        }
        .padding(.horizontal, Spacing.lg)
    }

    /// Three habits that make a scan read right on the first try.
    private var tips: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Label("scan.tip.long", systemImage: "rectangle.split.1x2")
            Label("scan.tip.flat", systemImage: "light.max")
            Label("scan.tip.qr", systemImage: "qrcode.viewfinder")
        }
        .font(.footnote)
        .foregroundStyle(Color(.inkSecondary))
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var reading: some View {
        VStack(spacing: Spacing.md) {
            ProgressView()
            Text("scan.reading").font(.headline)
            Text(model.kind.titleKey).font(.subheadline).foregroundStyle(Color(.inkSecondary))
        }
        .frame(maxWidth: .infinity, minHeight: 240)
        .accessibilityElement(children: .combine)
    }

    private var failed: some View {
        VStack(spacing: Spacing.md) {
            Text("rv.ocrfail.title").displayFont(.title2)
            Text("rv.ocrfail.body").multilineTextAlignment(.center).foregroundStyle(Color(.inkSecondary))
            Button("rv.retake") { model.phase = .idle }.buttonStyle(.lantern)
            Button("rv.manual") { model.enterByHand() }.frame(minHeight: 44)
        }
        .padding(.horizontal, Spacing.lg)
        .frame(maxWidth: .infinity)
    }
}
