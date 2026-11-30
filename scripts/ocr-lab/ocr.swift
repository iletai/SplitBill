import Foundation
import Vision
import CoreGraphics
import ImageIO

for path in CommandLine.arguments.dropFirst() {
    guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(src, 0, nil) else { print("cannot read \(path)"); continue }
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    let supported = (try? request.supportedRecognitionLanguages()) ?? []
    request.recognitionLanguages = ["vi-VT", "en-US"].filter { supported.contains($0) }
    request.customWords = ["Tổng cộng", "Tạm tính", "Thành tiền", "Đơn giá", "Số lượng", "Phí dịch vụ", "Phụ thu", "Giảm giá", "Khuyến mãi", "Chiết khấu", "VAT", "GTGT", "Thuế", "Hóa đơn", "Thanh toán"]
    var orientation = CGImagePropertyOrientation.up
    if let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any], let o = props[kCGImagePropertyOrientation] as? UInt32 { orientation = CGImagePropertyOrientation(rawValue: o) ?? .up }
    try VNImageRequestHandler(cgImage: image, orientation: orientation).perform([request])
    let obs = request.results ?? []
    let boxes = obs.compactMap { o -> TextBox? in o.topCandidates(1).first.map { TextBox(text: $0.string, rect: o.boundingBox) } }
    let sideways = [5, 6, 7, 8].contains(Int(orientation.rawValue))
    let size = sideways ? CGSize(width: image.height, height: image.width) : CGSize(width: image.width, height: image.height)
    let angles = obs.map { atan2(($0.topRight.y - $0.topLeft.y) * size.height, ($0.topRight.x - $0.topLeft.x) * size.width) }
    let lines = TextRows.group(TextRows.deskew(boxes, angle: TextRows.medianAngle(angles), imageSize: size))
    let parsed = ReceiptParser.parse(lines: lines)
    print("== \((path as NSString).lastPathComponent)")
    if ProcessInfo.processInfo.environment["SHOW_LINES"] == "1" { lines.forEach { print("  | \($0)") } }
    for i in parsed.items { print("  item: \(i.name) x\(i.quantity) = \(i.price)") }
    print("  subtotal: \(parsed.subtotal.map { "\($0)" } ?? "-")  charges: \(parsed.charges.map { "\($0.kind)/\($0.value)" })  total: \(parsed.printedTotal.map { "\($0)" } ?? "-")")
}
