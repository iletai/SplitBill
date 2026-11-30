import SplitBillCore
import UIKit
import Vision

/// Apple Vision text recognition (vi-VT + en-US), on device. Rows are rebuilt from bounding boxes.
enum ReceiptOCR {
    enum OCRError: Error { case noImage }

    @concurrent
    static func recognizeLines(in images: [UIImage]) async throws -> [String] {
        var lines: [String] = []
        for image in images {
            guard let cgImage = image.cgImage else { throw OCRError.noImage }
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = supportedLanguages(for: request)
            request.customWords = receiptVocabulary
            try VNImageRequestHandler(cgImage: cgImage, orientation: .up).perform([request])
            let boxes = (request.results ?? []).compactMap { observation -> TextBox? in
                observation.topCandidates(1).first.map { TextBox(text: $0.string, rect: observation.boundingBox) }
            }
            lines += TextRows.group(boxes)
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
