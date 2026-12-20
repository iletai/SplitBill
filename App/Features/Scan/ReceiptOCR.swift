import SplitBillCore
import UIKit
import Vision

/// Apple Vision on device: text (vi-VT + en-US, rows rebuilt from bounding boxes) and any QR printed on the bill
/// (payment VietQR, e-invoice lookup), in one pass per photo.
enum ReceiptOCR {
    enum OCRError: Error { case noImage }

    struct Output: Sendable {
        /// One list of rows per photo, top to bottom (a long bill shot in parts has several).
        var pages: [[String]]
        /// Raw payloads of the QR codes found on the photos.
        var codes: [String]

        var lines: [String] { LongBill.merge(pages) }
    }

    /// First read: vi + en with language correction. When the bill does not add up (no-diacritic prints, mixed languages,
    /// where correction rewrites words or digits), a second read with auto language and no correction runs, and the one
    /// that reads better wins.
    @concurrent
    static func read(_ images: [UIImage], hint: BillKind) async throws -> Output {
        let first = try read(images, raw: false)
        let parsed = BillReader.read(lines: first.lines, hint: hint, paymentQR: first.codes.first)
        if parsed.reconciles { return first }
        let second = try read(images, raw: true)
        let reread = BillReader.read(lines: second.lines, hint: hint, paymentQR: first.codes.first)
        return reread.receipt.quality > parsed.receipt.quality ? Output(pages: second.pages, codes: first.codes) : first
    }

    /// Reading can try many row pairings on a tilted photo: kept off the main actor.
    @concurrent
    static func bill(lines: [String], hint: BillKind, paymentQR: String?) async -> BillReading {
        BillReader.read(lines: lines, hint: hint, paymentQR: paymentQR)
    }

    private static func read(_ images: [UIImage], raw: Bool) throws -> Output {
        var output = Output(pages: [], codes: [])
        for image in images {
            guard let cgImage = image.cgImage else { throw OCRError.noImage }
            let text = VNRecognizeTextRequest()
            text.recognitionLevel = .accurate
            if raw {
                text.usesLanguageCorrection = false
                text.automaticallyDetectsLanguage = true
            } else {
                text.usesLanguageCorrection = true
                text.recognitionLanguages = supportedLanguages(for: text)
                text.customWords = receiptVocabulary
            }
            let codes = VNDetectBarcodesRequest()
            codes.symbologies = [.qr]
            try VNImageRequestHandler(cgImage: cgImage, orientation: CGImagePropertyOrientation(image.imageOrientation)).perform([text, codes])
            output.codes += (codes.results ?? []).compactMap(\.payloadStringValue)
            // Vision reports boxes in the upright image; rotate swaps width/height for the sideways orientations.
            let sideways = [.left, .leftMirrored, .right, .rightMirrored].contains(image.imageOrientation)
            let size = sideways ? CGSize(width: cgImage.height, height: cgImage.width) : CGSize(width: cgImage.width, height: cgImage.height)
            let observations = text.results ?? []
            let boxes = observations.compactMap { observation -> TextBox? in
                observation.topCandidates(1).first.map { TextBox(text: $0.string, rect: observation.boundingBox) }
            }
            // Photos of receipts are rarely level: straighten by the median baseline angle before grouping rows.
            let angles = observations.map { atan2(($0.topRight.y - $0.topLeft.y) * size.height, ($0.topRight.x - $0.topLeft.x) * size.width) }
            output.pages.append(TextRows.group(TextRows.deskew(boxes, angle: TextRows.medianAngle(angles), imageSize: size)))
        }
        return output
    }

    /// Terms the parsers key on; biases the language model away from near-miss words on thermal paper and app screens.
    private static let receiptVocabulary = ["Tổng cộng", "Tạm tính", "Thành tiền", "Đơn giá", "Số lượng", "Phí dịch vụ", "Phụ thu",
                                            "Giảm giá", "Khuyến mãi", "Chiết khấu", "VAT", "GTGT", "Thuế", "Hóa đơn", "Thanh toán",
                                            "Phí giao hàng", "Phí áp dụng", "Phí vận chuyển", "Phí nền tảng", "Cộng tiền hàng", "Tiền thuế"]

    /// Vietnamese first, English as fallback; only languages this OS build supports are requested.
    private static func supportedLanguages(for request: VNRecognizeTextRequest) -> [String] {
        let supported = (try? request.supportedRecognitionLanguages()) ?? []
        let wanted = ["vi-VT", "en-US"].filter { supported.contains($0) }
        return wanted.isEmpty ? ["en-US"] : wanted
    }
}

private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .upMirrored: self = .upMirrored
        case .down: self = .down
        case .downMirrored: self = .downMirrored
        case .left: self = .left
        case .leftMirrored: self = .leftMirrored
        case .right: self = .right
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
