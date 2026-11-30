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
    /// Joins fragments that sit on the same visual row (item name left, price right) into one line,
    /// top to bottom, left to right. Two boxes share a row when their vertical centres are closer than half a line.
    public static func group(_ boxes: [TextBox]) -> [String] {
        var rows: [[TextBox]] = []
        for box in boxes.sorted(by: { $0.rect.midY > $1.rect.midY }) {
            if let last = rows.indices.last, let anchor = rows[last].first,
               abs(anchor.rect.midY - box.rect.midY) < max(anchor.rect.height, box.rect.height) * 0.5 {
                rows[last].append(box)
            } else {
                rows.append([box])
            }
        }
        return rows.map { $0.sorted { $0.rect.minX < $1.rect.minX }.map(\.text).joined(separator: " ") }
    }
}
