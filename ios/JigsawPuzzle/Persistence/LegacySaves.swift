import CryptoKit
import Foundation

/// Reads the saves written before progress moved to `GameStore`. They are in the
/// same folder, but use other file names and store positions in screen points.
/// The old files are never changed or deleted.
enum LegacySaves {
    /// UserDefaults dictionary with an entry, keyed `<difficulty>|<image URL>`, for
    /// every old save. The files themselves don't say which painting they are for.
    static let indexKey = "puzzleProgress"

    struct Save: Decodable {
        struct Edges: Decodable {
            var horizontal: [[Bool]]
            var vertical: [[Bool]]
        }

        struct Entity: Decodable {
            var pieceIDs: [Int]
            var position: CGPoint
            var rotation: Double
            var zIndex: Int
        }

        var edges: Edges
        var entities: [Entity]
        var elapsed: Int
        var isCompleted: Bool
    }

    static func fileName(forIndexEntry entry: String) -> String {
        SHA256.hash(data: Data(entry.utf8)).map { String(format: "%02x", $0) }.joined() + ".json"
    }

    /// The old save for `entry` in the current format, or nil if there is none.
    static func load(indexEntry entry: String, from directory: URL, screenSize: CGSize) -> SavedPuzzle? {
        let parts = entry.split(separator: "|", maxSplits: 1).map(String.init)
        guard parts.count == 2, let difficulty = Difficulty(rawValue: parts[0]) else { return nil }
        let file = directory.appendingPathComponent(fileName(forIndexEntry: entry))
        guard let data = try? Data(contentsOf: file),
              let save = try? JSONDecoder().decode(Save.self, from: data) else { return nil }
        let modified = (try? FileManager.default.attributesOfItem(atPath: file.path))?[.modificationDate] as? Date
        return convert(save, image: parts[1], difficulty: difficulty, screenSize: screenSize,
                       savedAt: modified ?? Date(timeIntervalSince1970: 0))
    }

    static func convert(_ save: Save, image: String, difficulty: Difficulty,
                        screenSize: CGSize, savedAt: Date) -> SavedPuzzle? {
        guard let cols = save.edges.horizontal.first?.count, !save.entities.isEmpty,
              screenSize.width > 0, screenSize.height > 0 else { return nil }

        // The board filled the screen, but the save doesn't say which way it was
        // turned. Pieces are spread over the whole board, so their extent tells.
        let maxX = save.entities.map(\.position.x).max() ?? 0
        let maxY = save.entities.map(\.position.y).max() ?? 0
        let long = max(screenSize.width, screenSize.height)
        let short = min(screenSize.width, screenSize.height)
        let board = maxX > maxY ? CGSize(width: long, height: short) : CGSize(width: short, height: long)

        return SavedPuzzle(
            image: image,
            difficulty: difficulty,
            rows: save.edges.vertical.count,
            cols: cols,
            edges: PuzzleEdges(horizontal: save.edges.horizontal.map { $0.map { $0 ? 1 : -1 } },
                               vertical: save.edges.vertical.map { $0.map { $0 ? 1 : -1 } }),
            entities: save.entities.sorted { $0.zIndex < $1.zIndex }.map {
                SavedEntity(pieces: $0.pieceIDs,
                            x: Double($0.position.x / board.width),
                            y: Double($0.position.y / board.height),
                            rotation: $0.rotation)
            },
            elapsed: save.elapsed,
            isCompleted: save.isCompleted,
            bestTime: save.isCompleted ? save.elapsed : nil,
            savedAt: savedAt
        )
    }

    /// What to keep when an old save is imported next to `current`, a save of the
    /// same puzzle made since the update: the one with more pieces joined, so that
    /// a puzzle started over by accident doesn't hide the old progress. Returns nil
    /// if `current` should stay as it is.
    static func resolve(old: SavedPuzzle, current: SavedPuzzle?, now: Date) -> SavedPuzzle? {
        guard let current else { return old }
        var winner = old.entities.count < current.entities.count ? old : current
        winner.bestTime = [old.bestTime, current.bestTime].compactMap { $0 }.min()
        if winner == current { return nil }
        // Newer than the copy of `current` that Game Center may already have.
        winner.savedAt = now
        return winner
    }
}
