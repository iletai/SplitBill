import AVFoundation
import Observation
import PDFKit
import PhotosUI
import SplitBillCore
import SwiftUI

/// State of the scan -> review -> split -> save flow.
@MainActor
@Observable
final class ScanFlowModel {
    enum Step: Hashable { case review, assign, equal, finish }
    enum Phase { case idle, reading, failed }

    static let kindKey = "scan.lastKind"

    var draft: ExpenseDraft
    var path: [Step] = []
    var phase = Phase.idle
    var showCamera = false
    var showPaywall = false
    var showFileImporter = false
    var cameraDenied = false
    /// The user's pick on the scan screen; remembered for next time.
    var kind: BillKind {
        didSet { UserDefaults.standard.set(kind.rawValue, forKey: Self.kindKey) }
    }
    /// What the reader made of the bill: detected layout, checks, confidence.
    var reading: BillReading?
    /// Cash-register e-invoice QR: the tax office lookup link (opened only when the user taps it).
    var lookupURL: URL?

    init(draft: ExpenseDraft) {
        self.draft = draft
        kind = UserDefaults.standard.string(forKey: Self.kindKey).flatMap(BillKind.init(rawValue:)) ?? .auto
    }

    var cameraAvailable: Bool { DocumentCamera.isSupported && !cameraDenied }

    func startCamera(isPro: Bool) {
        guard ScanQuotaStore.remaining(isPro: isPro) > 0 else { showPaywall = true; return }
        if AVCaptureDevice.authorizationStatus(for: .video) == .denied {
            cameraDenied = true
            return
        }
        showCamera = true
    }

    /// Camera pages or library photos; several images are parts of one long bill, merged where they overlap.
    func handle(images: [UIImage], isPro: Bool) async {
        guard let first = images.first else { return }
        guard ScanQuotaStore.remaining(isPro: isPro) > 0 else { showPaywall = true; return }
        phase = .reading
        AnalyticsService.shared.log(.scanStarted)
        draft.receiptData = first.jpegData(compressionQuality: 0.6)
        do {
            let output = try await ReceiptOCR.read(images, hint: kind)
            lookupURL = output.codes.lazy.compactMap { EInvoiceQR.parse($0)?.lookupURL }.first
            apply(await ReceiptOCR.bill(lines: output.lines, hint: kind, paymentQR: output.codes.first { PaymentQR.parse($0) != nil }))
            // A read that found no items is a failure, not a used-up scan.
            if phase != .failed { ScanQuotaStore.recordScan() }
        } catch {
            Log.app.error("OCR failed: \(error.localizedDescription)")
            phase = .failed
        }
        AnalyticsService.shared.log(phase == .failed ? .scanFailed : .scanSucceeded(itemCount: draft.items.count))
    }

    func handle(photos items: [PhotosPickerItem], isPro: Bool) async {
        guard !items.isEmpty else { return }
        var images: [UIImage] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) { images.append(image) }
        }
        guard !images.isEmpty else {
            phase = .failed
            AnalyticsService.shared.log(.scanFailed)
            return
        }
        await handle(images: images, isPro: isPro)
    }

    /// An e-invoice file: the XML is read exactly; a PDF by its text layer, or by OCR of its pages when it has none.
    func handle(file url: URL, isPro: Bool) async {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        phase = .reading
        if url.pathExtension.lowercased() == "xml", let data = try? Data(contentsOf: url), let reading = BillReader.read(eInvoiceXML: data) {
            kind = .eInvoice
            apply(reading)
            return
        }
        guard let document = PDFDocument(url: url) else { phase = .failed; return }
        let text = document.string ?? ""
        if text.count > 40 {
            apply(await ReceiptOCR.bill(lines: text.components(separatedBy: .newlines), hint: kind == .auto ? .eInvoice : kind, paymentQR: nil))
        } else {
            let images = (0..<min(document.pageCount, 4)).compactMap { document.page(at: $0)?.thumbnail(of: CGSize(width: 1600, height: 2200), for: .mediaBox) }
            await handle(images: images, isPro: isPro)
        }
    }

    /// Turns a reading into draft items; no items found means the "couldn't read" state.
    func apply(_ reading: BillReading) {
        guard !reading.items.isEmpty else { phase = .failed; return }
        self.reading = reading
        draft.mode = .items
        let lines = reading.items.map { ReceiptLine(name: $0.name, quantity: $0.quantity, price: $0.price) }
        draft.items = lines
        draft.flagged = Set(zip(lines, reading.items).filter(\.1.needsCheck).map(\.0.id))
        draft.charges = reading.charges
        draft.printedTotal = reading.printedTotal
        if draft.title.isEmpty, let platform = reading.platform { draft.title = platform.displayName }
        phase = .idle
        path = [.review]
    }

    func apply(lines: [String]) {
        apply(BillReader.read(lines: lines, hint: kind))
    }

    /// The printed total is the truth: a difference the user cannot find becomes its own line (or a discount), so the
    /// split adds up to what was paid.
    func addDifferenceLine() {
        guard let printed = draft.printedTotal else { return }
        let difference = printed - draft.itemsTotal
        if difference > 0 {
            draft.items.append(ReceiptLine(name: String(localized: "rv.difference.line"), price: difference))
        } else if difference < 0 {
            draft.charges.append(Charge(kind: .discount, value: .fixed(-difference)))
        }
    }

    /// Review's choice: sets the draft's split mode and opens its step. `replacing` swaps the current step
    /// (Equal <-> Assign) so Back still leads to Review. Equal starts from the receipt total unless one is already entered.
    func choose(_ mode: SplitMode, replacing: Bool = false) {
        draft.mode = mode
        if mode != .items, !replacing || draft.amount == 0 { draft.amount = draft.receiptTotal }
        if replacing { path.removeLast() }
        path.append(mode == .items ? .assign : .equal)
    }

    func enterByHand() {
        draft.mode = .items
        draft.items = []
        draft.flagged = []
        reading = nil
        phase = .idle
        path = [.review]
    }

    /// Back to the capture screen with a clean draft (blurry photo, wrong receipt).
    func retake() {
        draft.items = []
        draft.flagged = []
        draft.charges = []
        draft.printedTotal = nil
        reading = nil
        lookupURL = nil
        phase = .idle
        path = []
    }

    #if DEBUG
    /// `-scanDemo` launch argument: skips the camera with the Lẩu Phan bill from the design (UI gallery / tests).
    static let demoLines = ["LẨU PHAN - CN Q.3", "Lẩu bò nhúng 1 459.000", "Bò Mỹ thêm 2 129.000 258.000", "Rau nấm thập cẩm 69.000",
                            "Bia Tiger bạc 12 32.000 384.000", "Coca 2 25.000 50.000", "Khăn lạnh 5 3.000 15.000", "Tạm tính 1.235.000",
                            "Phí phục vụ 5% 61.750", "VAT 8% 103.740", "Giảm giá thẻ -50.000", "TỔNG CỘNG 1.350.490"]
    #endif
}

extension DeliveryPlatform {
    var displayName: String {
        switch self {
        case .grab: "GrabFood"
        case .shopeeFood: "ShopeeFood"
        case .be: "beFood"
        case .baemin: "Baemin"
        case .gojek: "GoFood"
        case .other: String(localized: "scan.kind.delivery")
        }
    }
}

extension BillKind {
    var titleKey: LocalizedStringKey {
        switch self {
        case .auto: "scan.kind.auto"
        case .restaurant: "scan.kind.restaurant"
        case .cafe: "scan.kind.cafe"
        case .vatInvoice: "scan.kind.vat"
        case .eInvoice: "scan.kind.einvoice"
        case .delivery: "scan.kind.delivery"
        case .supermarket: "scan.kind.supermarket"
        case .handwritten: "scan.kind.handwritten"
        }
    }

    var hintKey: LocalizedStringKey {
        switch self {
        case .auto: "scan.kind.auto.hint"
        case .restaurant: "scan.kind.restaurant.hint"
        case .cafe: "scan.kind.cafe.hint"
        case .vatInvoice: "scan.kind.vat.hint"
        case .eInvoice: "scan.kind.einvoice.hint"
        case .delivery: "scan.kind.delivery.hint"
        case .supermarket: "scan.kind.supermarket.hint"
        case .handwritten: "scan.kind.handwritten.hint"
        }
    }

    var symbol: String {
        switch self {
        case .auto: "sparkles"
        case .restaurant: "fork.knife"
        case .cafe: "cup.and.saucer"
        case .vatInvoice: "doc.text"
        case .eInvoice: "qrcode"
        case .delivery: "bicycle"
        case .supermarket: "cart"
        case .handwritten: "pencil.and.scribble"
        }
    }
}
