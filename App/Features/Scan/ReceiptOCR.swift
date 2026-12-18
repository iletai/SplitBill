import SplitBillCore
import UIKit
import Vision

/// Apple Vision text recognition (vi-VT + en-US), on device. Rows are rebuilt from bounding boxes.
enum ReceiptOCR {
    enum OCRError: Error { case noImage }

    /// First read: vi + en with language correction. When its items do not add up to the printed total (no-diacritic prints,
    /// mixed languages, where correction rewrites words or digits), a second read with auto language and no correction runs,
    /// and the one that reconciles (or looks more complete) wins.
    @concurrent
    static func recognizeLines(in images: [UIImage]) async throws -> [String] {
        let first = try read(images, raw: false)
        let parsed = ReceiptParser.parse(lines: first)
        if parsed.reconciles { return first }
        let second = try read(images, raw: true)
        return ReceiptParser.parse(lines: second).quality > parsed.quality ? second : first
    }

    private static func read(_ images: [UIImage], raw: Bool) throws -> [String] {
        var lines: [String] = []
        for image in images {
            guard let cgImage = image.cgImage else { throw OCRError.noImage }
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            if raw {
                request.usesLanguageCorrection = false
                request.automaticallyDetectsLanguage = true
            } else {
                request.usesLanguageCorrection = true
                request.recognitionLanguages = supportedLanguages(for: request)
                request.customWords = receiptVocabulary
            }
            try VNImageRequestHandler(cgImage: cgImage, orientation: CGImagePropertyOrientation(image.imageOrientation)).perform([request])
            // Vision reports boxes in the upright image; rotate swaps width/height for the sideways orientations.
            let sideways = [.left, .leftMirrored, .right, .rightMirrored].contains(image.imageOrientation)
            let size = sideways ? CGSize(width: cgImage.height, height: cgImage.width) : CGSize(width: cgImage.width, height: cgImage.height)
            let observations = request.results ?? []
            let boxes = observations.compactMap { observation -> TextBox? in
                observation.topCandidates(1).first.map { TextBox(text: $0.string, rect: observation.boundingBox) }
            }
            // Photos of receipts are rarely level: straighten by the median baseline angle before grouping rows.
            let angles = observations.map { atan2(($0.topRight.y - $0.topLeft.y) * size.height, ($0.topRight.x - $0.topLeft.x) * size.width) }
            lines += TextRows.group(TextRows.deskew(boxes, angle: TextRows.medianAngle(angles), imageSize: size))
        }
        return lines
    }

    /// Terms the parser keys on; biases the language model away from near-miss words on thermal paper.
    private static let receiptVocabulary = ["Tổng cộng", "Tạm tính", "Thành tiền", "Đơn giá", "Số lượng", "Phí dịch vụ", "Phụ thu",
                                            "Giảm giá", "Khuyến mãi", "Chiết khấu", "VAT", "GTGT", "Thuế", "Hóa đơn", "Thanh toán"]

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
