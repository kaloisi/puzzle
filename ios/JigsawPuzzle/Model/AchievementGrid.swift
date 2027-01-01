import CoreGraphics
import Foundation

/// The grid of the start screen's puzzle: one piece per achievement, filling the screen.
struct AchievementGrid: Equatable {
    let rows: Int
    let cols: Int
    /// Cell indices (row by row) in the order in which they are given out: those that
    /// the card covers least first. Does not depend on which pieces are there already,
    /// so that a piece never moves.
    let slots: [Int]

    /// - Parameter cardWidth: Width of the card in the middle of the screen.
    init?(count: Int, size: CGSize, cardWidth: CGFloat) {
        guard count > 0, size.width > 0, size.height > 0 else { return nil }

        // As square as possible, with few cells left over.
        var best: (rows: Int, cols: Int, cost: Double)?
        for cols in 2...max(2, count) {
            let rows = max(2, (count + cols - 1) / cols)
            let shape = Double(size.width) / Double(cols) / (Double(size.height) / Double(rows))
            let spare = Double(rows * cols - count) / Double(count)
            let cost = abs(log(shape)) + 2 * spare
            if best == nil || cost < best!.cost { best = (rows, cols, cost) }
        }
        guard let best else { return nil }
        let (rows, cols) = (best.rows, best.cols)
        self.rows = rows
        self.cols = cols

        // 0 in the middle of the card, more than 1 outside of it. Its height changes,
        // so this takes a typical one.
        func distance(_ cell: Int) -> Double {
            let x = abs((Double(cell % cols) + 0.5) / Double(cols) - 0.5) * Double(size.width)
            let y = abs((Double(cell / cols) + 0.5) / Double(rows) - 0.5)
            return max(x / Double(max(1, cardWidth) / 2), y / 0.36)
        }
        slots = (0..<rows * cols)
            .map { (cell: $0, distance: distance($0)) }
            .sorted { ($1.distance, $0.cell) < ($0.distance, $1.cell) }
            .map(\.cell)
    }

    /// Achievements in the order in which they get a slot: those with the fewest paintings,
    /// which are completed first, get the most visible ones.
    static func order(_ achievements: [CategoryAchievement]) -> [CategoryAchievement] {
        achievements.sorted { ($0.total, $0.id) < ($1.total, $1.id) }
    }
}
