import AVFoundation
import Observation
import PhotosUI
import SplitBillCore
import SwiftUI

/// State of the scan -> review -> assign -> save flow.
@MainActor
@Observable
final class ScanFlowModel {
    enum Step: Hashable { case review, assign, equal, finish }
    enum Phase { case idle, reading, failed }

    var draft: ExpenseDraft
    var path: [Step] = []
    var phase = Phase.idle
    var showCamera = false
    var showPaywall = false
    var cameraDenied = false

    init(draft: ExpenseDraft) {
        self.draft = draft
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

    func handle(images: [UIImage], isPro: Bool) async {
        guard let first = images.first else { return }
        guard ScanQuotaStore.remaining(isPro: isPro) > 0 else { showPaywall = true; return }
        phase = .reading
        AnalyticsService.shared.log(.scanStarted)
        draft.receiptData = first.jpegData(compressionQuality: 0.6)
        do {
            let lines = try await ReceiptOCR.recognizeLines(in: images)
            apply(lines: lines)
            // A read that found no items is a failure, not a used-up scan.
            if phase != .failed { ScanQuotaStore.recordScan() }
        } catch {
            Log.app.error("OCR failed: \(error.localizedDescription)")
            phase = .failed
        }
        AnalyticsService.shared.log(phase == .failed ? .scanFailed : .scanSucceeded(itemCount: draft.items.count))
    }

    func handle(photo item: PhotosPickerItem?, isPro: Bool) async {
        guard let item else { return }
        guard let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) else {
            phase = .failed
            AnalyticsService.shared.log(.scanFailed)
            return
        }
        await handle(images: [image], isPro: isPro)
    }

    /// Turns OCR lines into draft items; no items found means the "couldn't read" state.
    func apply(lines: [String]) {
        let parsed = ReceiptParser.parse(lines: lines)
        guard !parsed.items.isEmpty else { phase = .failed; return }
        draft.mode = .items
        let lines = parsed.items.map { ReceiptLine(name: $0.name, quantity: $0.quantity, price: $0.price) }
        draft.items = lines
        draft.flagged = Set(zip(lines, parsed.items).filter(\.1.needsCheck).map(\.0.id))
        draft.charges = parsed.charges
        draft.printedTotal = parsed.printedTotal
        phase = .idle
        path = [.review]
    }

    /// Review's choice: sets the draft's split mode and opens its step. `replacing` swaps the current step
    /// (Equal <-> Assign) so Back still leads to Review. Equal starts from the receipt total unless one is already entered.
    func choose(_ mode: SplitMode, replacing: Bool = false) {
        draft.mode = mode
        if mode == .equal, !replacing || draft.amount == 0 { draft.amount = draft.receiptTotal }
        if replacing { path.removeLast() }
        path.append(mode == .equal ? .equal : .assign)
    }

    func enterByHand() {
        draft.mode = .items
        draft.items = []
        draft.flagged = []
        phase = .idle
        path = [.review]
    }

    /// Back to the capture screen with a clean draft (blurry photo, wrong receipt).
    func retake() {
        draft.items = []
        draft.flagged = []
        draft.charges = []
        draft.printedTotal = nil
        phase = .idle
        path = []
    }

    #if DEBUG
    /// `-scanDemo` launch argument: skips the camera with the demo bill from strings.md (UI gallery / tests).
    static let demoLines = ["Lẩu Thái 289.000", "Bò nhúng giấm 185.000", "Rau thập cẩm 65.000", "Bia Sài Gòn x6 120.000",
                            "Trà đá x4 20.000", "Tạm tính 679.000", "VAT 8% 54.320", "Phí dịch vụ 5% 33.950", "Tổng cộng 767.270"]
    #endif
}
