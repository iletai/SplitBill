// Scan lab harness: the app's Vision pipeline + BillReader on photos, one JSON line per photo.
// swiftc -O -o /tmp/scanlab-ocr scripts/scan-lab/ocr.swift $(find Packages/SplitBillCore/Sources -name '*.swift')
// /tmp/scanlab-ocr photo.jpg ... > results.jsonl
import CoreGraphics
import Foundation
import ImageIO
import Vision

func recognize(_ image: CGImage, orientation: CGImagePropertyOrientation, raw: Bool) throws -> [String] {
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    if raw {
        request.usesLanguageCorrection = false
        request.automaticallyDetectsLanguage = true
    } else {
        request.usesLanguageCorrection = true
        let supported = (try? request.supportedRecognitionLanguages()) ?? []
        request.recognitionLanguages = ["vi-VT", "en-US"].filter { supported.contains($0) }
        request.customWords = ["Tổng cộng", "Tạm tính", "Thành tiền", "Đơn giá", "Số lượng", "Phí dịch vụ", "Phụ thu", "Giảm giá",
                               "Khuyến mãi", "Chiết khấu", "VAT", "GTGT", "Thuế", "Hóa đơn", "Thanh toán", "Phí giao hàng", "Phí áp dụng"]
    }
    try VNImageRequestHandler(cgImage: image, orientation: orientation).perform([request])
    let observations = request.results ?? []
    let boxes = observations.compactMap { obs -> TextBox? in obs.topCandidates(1).first.map { TextBox(text: $0.string, rect: obs.boundingBox) } }
    let size = CGSize(width: image.width, height: image.height)
    let angles = observations.map { atan2(($0.topRight.y - $0.topLeft.y) * size.height, ($0.topRight.x - $0.topLeft.x) * size.width) }
    return TextRows.group(TextRows.deskew(boxes, angle: TextRows.medianAngle(angles), imageSize: size))
}

func money(_ value: Decimal?) -> Any { value.map { NSDecimalNumber(decimal: $0).doubleValue } ?? NSNull() }

for path in CommandLine.arguments.dropFirst() {
    guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { continue }
    let started = Date()
    var lines = (try? recognize(image, orientation: .up, raw: false)) ?? []
    var reading = BillReader.read(lines: lines)
    var pass = "corrected"
    if !reading.reconciles, let rawLines = try? recognize(image, orientation: .up, raw: true) {
        let second = BillReader.read(lines: rawLines)
        if second.receipt.quality > reading.receipt.quality {
            reading = second
            lines = rawLines
            pass = "raw"
        }
    }
    let result: [String: Any] = [
        "file": (path as NSString).lastPathComponent,
        "kind": reading.kind.rawValue,
        "pass": pass,
        "seconds": Date().timeIntervalSince(started),
        "lines": lines,
        "items": reading.items.map { ["name": $0.name, "qty": money($0.quantity), "price": money($0.price), "check": $0.needsCheck] },
        "total": money(reading.printedTotal),
        "computed": money(reading.computedTotal),
        "reconciles": reading.reconciles,
        "confidence": reading.confidence
    ]
    let data = try JSONSerialization.data(withJSONObject: result)
    print(String(decoding: data, as: UTF8.self))
}
