import ImageIO
import SwiftUI

/// The start screen's background: a jigsaw puzzle with a piece for every achievement.
/// Completing an achievement adds its picture; the other pieces are only outlined.
struct AchievementPuzzleView: View {
    let size: CGSize
    let cardWidth: CGFloat

    /// Finished on this device's records, or already earned in Game Center: an earned
    /// achievement stays, also when its category gets new paintings.
    private func isCompleted(_ achievement: CategoryAchievement) -> Bool {
        achievement.isCompleted || AchievementReporter.shared.isEarned(achievement.id)
    }

    var body: some View {
        let achievements = AchievementGrid.order(
            CategoryAchievement.all(labels: ImageLibrary.shared.labels) { GameStore.shared.isFinished(imageURL: $0) }
        )
        if let grid = AchievementGrid(count: achievements.count, size: size, cardWidth: cardWidth) {
            let layout = PuzzleGenerator.makeLayout(imageSize: size, rows: grid.rows, cols: grid.cols,
                                                    edges: .fixed(rows: grid.rows, cols: grid.cols))
            let slots = zip(achievements, grid.slots).map { Slot(achievement: $0, piece: layout.pieces[$1]) }
            AchievementPieces(layout: layout, completed: slots.filter { isCompleted($0.achievement) },
                              spare: grid.slots.dropFirst(slots.count).map { layout.pieces[$0] }, total: slots.count)
        }
    }
}

private struct Slot: Identifiable {
    let achievement: CategoryAchievement
    let piece: PieceDefinition
    var id: String { achievement.id }
}

/// Draws the puzzle. Separate, so that the progress of all paintings is not worked out
/// again for every piece that drops in.
private struct AchievementPieces: View {
    let layout: PuzzleLayout
    let completed: [Slot]
    /// Cells without an achievement.
    let spare: [PieceDefinition]
    let total: Int

    /// Achievements whose piece was already put in, so that only new ones drop in.
    @State private var placed = Set(UserDefaults.standard.stringArray(forKey: Self.placedKey) ?? [])
    @State private var pictures = AchievementPictures.shared.loaded
    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let placedKey = "StartScreenPlacedPieces"

    var body: some View {
        let new = completed.filter { !placed.contains($0.id) }
        // All at once after the update to this version, so not one by one for a minute.
        let interval = min(0.15, 2 / Double(max(1, new.count)))
        let pixels = (layout.pieces.first.map { max($0.bounds.width, $0.bounds.height) } ?? 0) * displayScale
        return ZStack {
            Canvas { context, _ in
                for piece in layout.pieces {
                    context.fill(Path(piece.path), with: .color(.black.opacity(0.12)))
                    context.stroke(Path(piece.path), with: .color(.white.opacity(0.14)), lineWidth: 1)
                }
                // The grid has a few more cells than achievements. Those are always there.
                for piece in spare {
                    context.fill(Path(piece.path), with: .color(.puzzleAccentDark))
                    context.stroke(Path(piece.path), with: .color(.white.opacity(0.4)), lineWidth: 1)
                }
            }

            ForEach(completed) { slot in
                let picture = pictures[slot.achievement.imageName]
                let isPlaced = placed.contains(slot.id) && picture != nil
                pieceView(slot.piece, picture: picture)
                    .scaleEffect(isPlaced || reduceMotion ? 1 : 1.8)
                    .rotationEffect(.degrees(isPlaced || reduceMotion ? 0 : (slot.piece.id.isMultiple(of: 2) ? 14 : -14)))
                    .opacity(isPlaced ? 1 : 0)
                    .position(x: slot.piece.bounds.midX, y: slot.piece.bounds.midY)
            }
        }
        .frame(width: layout.imageSize.width, height: layout.imageSize.height)
        .clipped()
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Achievement puzzle, \(completed.count) of \(total) pieces")
        .accessibilityValue(completed.map(\.achievement.name).joined(separator: ", "))
        .task(id: completed.map(\.id)) {
            pictures = await AchievementPictures.shared.load(completed.map(\.achievement.imageName), pixels: pixels)
            guard !new.isEmpty else { return }
            try? await Task.sleep(for: .seconds(0.5))
            for slot in new {
                guard !Task.isCancelled else { return }
                withAnimation(.spring(duration: 0.55, bounce: 0.25)) { _ = placed.insert(slot.id) }
                // Saved one by one: starting a game halfway leaves the rest for the next time.
                UserDefaults.standard.set(placed.sorted(), forKey: Self.placedKey)
                try? await Task.sleep(for: .seconds(interval))
            }
        }
    }

    private func pieceView(_ piece: PieceDefinition, picture: UIImage?) -> some View {
        let shape = PieceShape(piece: piece)
        return Group {
            if let picture {
                Image(uiImage: picture).resizable().scaledToFill()
            } else {
                Color.puzzleAccent
            }
        }
        .frame(width: piece.bounds.width, height: piece.bounds.height)
        .clipShape(shape)
        // Light from the top left, like a cut edge.
        .overlay(shape.stroke(LinearGradient(colors: [.white.opacity(0.7), .black.opacity(0.5)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5))
    }
}

/// A piece's outline in a frame the size of its bounds.
private struct PieceShape: Shape {
    let piece: PieceDefinition

    func path(in rect: CGRect) -> Path {
        Path(piece.path).offsetBy(dx: rect.minX - piece.bounds.minX, dy: rect.minY - piece.bounds.minY)
    }
}

/// The achievements' pictures, scaled down to the size of a piece and kept for the next
/// time the start screen is shown.
@MainActor
private final class AchievementPictures {
    static let shared = AchievementPictures()
    private(set) var loaded: [String: UIImage] = [:]

    func load(_ names: [String], pixels: CGFloat) async -> [String: UIImage] {
        let missing = names.filter { loaded[$0] == nil }
        if !missing.isEmpty {
            let images = await Task.detached(priority: .userInitiated) {
                missing.compactMap { name in Self.thumbnail(name, pixels: pixels).map { (name, $0) } }
            }.value
            loaded.merge(images) { $1 }
        }
        return loaded
    }

    private nonisolated static func thumbnail(_ name: String, pixels: CGFloat) -> UIImage? {
        guard let url = Bundle.main.url(forResource: name, withExtension: nil),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: max(64, pixels)
        ] as CFDictionary
        return CGImageSourceCreateThumbnailAtIndex(source, 0, options).map { UIImage(cgImage: $0) }
    }
}
