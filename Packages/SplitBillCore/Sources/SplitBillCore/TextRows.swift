import CoreGraphics
import Foundation

/// A recognised text fragment with its bounding box in normalised image space (origin bottom-left, as Vision reports).
public struct TextBox: Sendable, Equatable {
    public var text: String
    public var rect: CGRect

    public init(text: String, rect: CGRect) {
        self.text = text
        self.rect = rect
    }
}

public enum TextRows {
    private struct Row { var boxes: [TextBox]; var meanY: CGFloat; var height: CGFloat }

    /// Median of the per-box baseline angles (radians, counter-clockwise, image space); 0 when there are none.
    public static func medianAngle(_ angles: [CGFloat]) -> CGFloat {
        guard !angles.isEmpty else { return 0 }
        let sorted = angles.sorted()
        return sorted[sorted.count / 2]
    }

    /// Rotates box centres by `-angle` around the image centre so the rows of a tilted photo line up horizontally.
    /// Sizes are kept; only the position changes. `imageSize` is in pixels (normalised coordinates are not square).
    public static func deskew(_ boxes: [TextBox], angle: CGFloat, imageSize: CGSize) -> [TextBox] {
        guard abs(angle) > 0.002, imageSize.width > 0, imageSize.height > 0 else { return boxes }
        let (cosA, sinA) = (cos(angle), sin(angle))
        return boxes.map { box in
            let dx = box.rect.midX * imageSize.width - imageSize.width / 2
            let dy = box.rect.midY * imageSize.height - imageSize.height / 2
            let x = (dx * cosA + dy * sinA + imageSize.width / 2) / imageSize.width
            let y = (-dx * sinA + dy * cosA + imageSize.height / 2) / imageSize.height
            return TextBox(text: box.text, rect: CGRect(x: x - box.rect.width / 2, y: y - box.rect.height / 2, width: box.rect.width, height: box.rect.height))
        }
    }

    /// Joins fragments that sit on the same visual row (item name left, price right) into one line,
    /// top to bottom, left to right. A box joins the current row when its vertical centre is within half a line of the
    /// row's running mean centre.
    public static func group(_ boxes: [TextBox]) -> [String] {
        var rows: [Row] = []
        for box in boxes.sorted(by: { $0.rect.midY > $1.rect.midY }) {
            if let last = rows.indices.last,
               abs(rows[last].meanY - box.rect.midY) < max(rows[last].height, box.rect.height) * 0.5 {
                rows[last].boxes.append(box)
                let count = CGFloat(rows[last].boxes.count)
                rows[last].meanY += (box.rect.midY - rows[last].meanY) / count
                rows[last].height = max(rows[last].height, box.rect.height)
            } else {
                rows.append(Row(boxes: [box], meanY: box.rect.midY, height: box.rect.height))
            }
        }
        return rows.map { $0.boxes.sorted { $0.rect.minX < $1.rect.minX }.map(\.text).joined(separator: " ") }
    }
}
