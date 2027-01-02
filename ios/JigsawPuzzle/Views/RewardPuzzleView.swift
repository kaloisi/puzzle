import ImageIO
import SwiftUI

/// The start screen's background: a jigsaw puzzle with a piece for every painter and
/// type of painting. It shows the rewards for the selected level: an earned one adds the
/// picture, with an edge in bronze, silver or gold. The other pieces are only outlined.
struct RewardPuzzleView: View {
    let level: Difficulty
    let size: CGSize
    let cardWidth: CGFloat

    var body: some View {
        let categories = RewardGrid.order(RewardCategory.all(labels: ImageLibrary.shared.labels) { _ in nil })
        if let grid = RewardGrid(count: categories.count, size: size, cardWidth: cardWidth) {
            let layout = PuzzleGenerator.makeLayout(imageSize: size, rows: grid.rows, cols: grid.cols,
                                                    edges: .fixed(rows: grid.rows, cols: grid.cols))
            let slots = zip(categories, grid.slots).map {
                Slot(category: $0, level: level, piece: layout.pieces[$1])
            }
            RewardPieces(layout: layout, level: level,
                         completed: slots.filter { RewardStore.shared.earned.dates[$0.rewardID] != nil },
                         spare: grid.slots.dropFirst(slots.count).map { layout.pieces[$0] }, total: slots.count)
        }
    }
}

private struct Slot: Identifiable {
    let category: RewardCategory
    let level: Difficulty
    let piece: PieceDefinition
    var id: String { category.id }
    /// Also the ID of its image, as each level has another edge.
    var rewardID: String { EarnedRewards.id(category.id, level) }
}

/// Draws the puzzle. Separate, so that the progress of all paintings is not worked out
/// again for every piece that drops in.
private struct RewardPieces: View {
    let layout: PuzzleLayout
    let level: Difficulty
    let completed: [Slot]
    /// Cells without a category.
    let spare: [PieceDefinition]
    let total: Int

    /// Rewards whose piece was already put in, so that only new ones drop in.
    @State private var placed = Set((UserDefaults.standard.stringArray(forKey: Self.placedKey) ?? [])
        .flatMap(Self.rewardIDs))
    /// May still be those of the previous screen size right after the screen turns.
    @State private var sprites: SpriteSet
    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let placedKey = "StartScreenPlacedPieces"

    /// Earlier versions stored a category or its achievement, which are rewards up to Normal now.
    private static func rewardIDs(stored id: String) -> [String] {
        if Difficulty.allCases.contains(where: { id.hasSuffix(".\($0.rawValue)") }) { return [id] }
        return LegacyAchievements.level.andEasier.map {
            EarnedRewards.id(LegacyAchievements.category(of: id) ?? id, $0)
        }
    }

    init(layout: PuzzleLayout, level: Difficulty, completed: [Slot], spare: [PieceDefinition], total: Int) {
        self.layout = layout
        self.level = level
        self.completed = completed
        self.spare = spare
        self.total = total
        _sprites = State(initialValue: RewardSprites.shared.current)
    }

    var body: some View {
        let new = completed.filter { !placed.contains($0.rewardID) }
        // All at once after the update to this version, so not one by one for a minute.
        let interval = min(0.15, 2 / Double(max(1, new.count)))
        return ZStack {
            Canvas { context, _ in
                for piece in layout.pieces {
                    context.fill(Path(piece.path), with: .color(.black.opacity(0.12)))
                    context.stroke(Path(piece.path), with: .color(.white.opacity(0.14)), lineWidth: 1)
                }
                // The grid has a few more cells than categories. Those are always there.
                for piece in spare {
                    context.fill(Path(piece.path), with: .color(.puzzleAccentDark))
                    context.stroke(Path(piece.path), with: .color(.white.opacity(0.4)), lineWidth: 1)
                }
            }

            ForEach(completed) { slot in
                let images = sprites.images(for: layout.imageSize)
                // Right after choosing another level: with the edge of the last one.
                let sprite = images[slot.rewardID]
                    ?? Difficulty.allCases.lazy.compactMap { images[EarnedRewards.id(slot.id, $0)] }.first
                let isPlaced = placed.contains(slot.rewardID) && sprite != nil
                Image(uiImage: sprite ?? UIImage())
                    .scaleEffect(isPlaced || reduceMotion ? 1 : 1.8)
                    .rotationEffect(.degrees(isPlaced || reduceMotion ? 0 : (slot.piece.id.isMultiple(of: 2) ? 14 : -14)))
                    .opacity(isPlaced ? 1 : 0)
                    .transition(.opacity)
                    .position(x: slot.piece.bounds.midX, y: slot.piece.bounds.midY)
            }
        }
        .frame(width: layout.imageSize.width, height: layout.imageSize.height)
        .clipped()
        .animation(.easeInOut(duration: 0.3), value: level)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Reward puzzle, \(level.title), \(completed.count) of \(total) pieces")
        .accessibilityValue(completed.map(\.category.name).joined(separator: ", "))
        .task(id: TaskID(size: layout.imageSize, completed: completed.map(\.rewardID))) {
            let rendered = await RewardSprites.shared.render(completed, size: layout.imageSize, scale: displayScale)
            // When the screen turned meanwhile, these pieces no longer fit the grid.
            guard !Task.isCancelled else { return }
            sprites = rendered
            guard !new.isEmpty else { return }
            try? await Task.sleep(for: .seconds(0.5))
            for slot in new {
                guard !Task.isCancelled else { return }
                withAnimation(.spring(duration: 0.55, bounce: 0.25)) { _ = placed.insert(slot.rewardID) }
                // Saved one by one: starting a game halfway leaves the rest for the next time.
                UserDefaults.standard.set(placed.sorted(), forKey: Self.placedKey)
                try? await Task.sleep(for: .seconds(interval))
            }
        }
    }

    private struct TaskID: Equatable {
        let size: CGSize
        let completed: [String]
    }
}

/// The pieces' images for one screen size. They fit no other size, because the grid
/// has other cells then.
private struct SpriteSet {
    var size: CGSize = .zero
    var images: [String: UIImage] = [:]

    func images(for size: CGSize) -> [String: UIImage] {
        size == self.size ? images : [:]
    }
}

/// Pieces cut out of the categories' pictures, drawn once for a screen size and kept
/// for the next time the start screen is shown. Like the pieces on the board, they are
/// plain images then, which are cheap to show and move.
@MainActor
private final class RewardSprites {
    static let shared = RewardSprites()
    private(set) var current = SpriteSet()

    /// Incomplete when the task is cancelled.
    func render(_ slots: [Slot], size: CGSize, scale: CGFloat) async -> SpriteSet {
        let existing = current.images(for: size)
        let missing = slots.filter { existing[$0.rewardID] == nil }
        guard !missing.isEmpty else { return SpriteSet(size: size, images: existing) }
        let drawing = Task.detached(priority: .userInitiated) {
            var images: [String: UIImage] = [:]
            for slot in missing {
                guard !Task.isCancelled else { break }
                images[slot.rewardID] = Self.sprite(slot, scale: scale)
            }
            return images
        }
        let new = await withTaskCancellationHandler { await drawing.value } onCancel: { drawing.cancel() }
        let all = SpriteSet(size: size, images: existing.merging(new) { $1 })
        if !Task.isCancelled { current = all }
        return all
    }

    private nonisolated static func sprite(_ slot: Slot, scale: CGFloat) -> UIImage {
        // Room for the line around it.
        let bounds = slot.piece.bounds.insetBy(dx: -2, dy: -2)
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = false
        return UIGraphicsImageRenderer(size: bounds.size, format: format).image { context in
            let cg = context.cgContext
            cg.translateBy(x: -bounds.minX, y: -bounds.minY)

            cg.saveGState()
            cg.addPath(slot.piece.path)
            cg.clip()
            if let picture = picture(slot.category.imageName, pixels: max(bounds.width, bounds.height) * scale) {
                let fill = max(bounds.width / picture.size.width, bounds.height / picture.size.height)
                let (width, height) = (picture.size.width * fill, picture.size.height * fill)
                picture.draw(in: CGRect(x: bounds.midX - width / 2, y: bounds.midY - height / 2,
                                        width: width, height: height))
            } else {
                cg.setFillColor(UIColor(Color.puzzleAccent).cgColor)
                cg.fill(bounds)
            }
            cg.restoreGState()

            // The level's metal, with light from the top left.
            let metal = UIColor(slot.level.rewardColor)
            cg.addPath(slot.piece.path)
            cg.setLineWidth(3)
            cg.replacePathWithStrokedPath()
            cg.clip()
            let colors = [metal.cgColor, metal.darker.cgColor]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: nil) {
                cg.drawLinearGradient(gradient, start: bounds.origin, end: CGPoint(x: bounds.maxX, y: bounds.maxY), options: [])
            }
        }
    }

    private nonisolated static func picture(_ name: String, pixels: CGFloat) -> UIImage? {
        guard let url = Bundle.main.url(forResource: name, withExtension: nil),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: max(64, pixels)
        ] as CFDictionary
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options).map { UIImage(cgImage: $0) }
    }
}

private extension UIColor {
    var darker: UIColor {
        var (h, s, b, a): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        getHue(&h, saturation: &s, brightness: &b, alpha: &a)
        return UIColor(hue: h, saturation: s, brightness: b * 0.6, alpha: a)
    }
}
