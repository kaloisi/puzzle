import CoreGraphics
import Foundation

/// Where the badges of completed achievements go on the start screen: spread over the
/// space around the card, as large as fits. If there is no room left around it, the
/// rest go behind the card, which is see-through.
struct BadgeLayout: Equatable {
    static let largestDiameter: CGFloat = 116
    static let smallestDiameter: CGFloat = 52
    /// Height of the name below a badge.
    static let captionHeight: CGFloat = 18
    private static let spacing: CGFloat = 12

    let diameter: CGFloat
    /// Centers of the badges with their names.
    let centers: [CGPoint]

    init(count: Int, size: CGSize, avoiding obstacles: [CGRect]) {
        var diameter = Self.largestDiameter
        var cells = Self.cells(diameter: diameter, size: size)
        func free() -> [CGPoint] {
            cells.filter { center in
                let frame = Self.frame(center: center, diameter: diameter)
                return !obstacles.contains { $0.intersects(frame) }
            }
        }
        while free().count < count, diameter > Self.smallestDiameter {
            diameter = max(Self.smallestDiameter, diameter - 8)
            cells = Self.cells(diameter: diameter, size: size)
        }
        // Too many even with those behind the card: shrink further rather than leave any out.
        while cells.count < count, diameter > 20 {
            diameter -= 4
            cells = Self.cells(diameter: diameter, size: size)
        }
        self.diameter = diameter

        let around = free()
        if around.count >= count {
            // Spread out evenly rather than bunched up in one corner.
            centers = (0..<max(0, count)).map { around[(2 * $0 + 1) * around.count / (2 * count)] }
        } else {
            centers = around + cells.filter { !around.contains($0) }.prefix(count - around.count)
        }
    }

    static func frame(center: CGPoint, diameter: CGFloat) -> CGRect {
        let height = diameter + captionHeight
        return CGRect(x: center.x - diameter / 2, y: center.y - height / 2, width: diameter, height: height)
    }

    /// Centers of a grid filling `size`, row by row.
    private static func cells(diameter: CGFloat, size: CGSize) -> [CGPoint] {
        let width = diameter + spacing
        let height = diameter + captionHeight + spacing
        let columns = Int(size.width / width)
        let rows = Int(size.height / height)
        guard columns > 0, rows > 0 else { return [] }
        let stepX = size.width / CGFloat(columns)
        let stepY = size.height / CGFloat(rows)
        return (0..<rows).flatMap { row in
            (0..<columns).map { CGPoint(x: (CGFloat($0) + 0.5) * stepX, y: (CGFloat(row) + 0.5) * stepY) }
        }
    }
}
