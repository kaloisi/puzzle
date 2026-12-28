import CryptoKit
import Foundation

/// One piece or merged group as stored in a saved game.
struct SavedEntity: Codable, Equatable, Sendable {
    var pieces: [Int]
    /// Centroid position as a fraction of the board size. Outside 0...1 for pieces
    /// placed beyond the screen's edges while zoomed out or panned.
    var x: Double
    var y: Double
    /// Rotation in degrees.
    var rotation: Double
}

/// Size of the board a game was saved on, in points.
struct SavedBoardSize: Codable, Equatable, Sendable {
    var width: Double
    var height: Double
}

/// Everything needed to resume one painting's puzzle at one difficulty.
/// Stored as JSON, locally and as a Game Center saved game named `key`.
struct SavedPuzzle: Codable, Equatable, Sendable {
    static let currentVersion = 1
    static let keyPrefix = "puzzle-"

    var version: Int = SavedPuzzle.currentVersion
    /// The painting's image URL, as listed by the image service.
    var image: String
    var difficulty: Difficulty
    var rows: Int
    var cols: Int
    var edges: PuzzleEdges
    /// Back to front.
    var entities: [SavedEntity]
    /// Seconds played so far (or the finishing time once completed).
    var elapsed: Int
    var isCompleted: Bool
    /// Fastest finishing time for this puzzle, kept across replays.
    var bestTime: Int?
    var savedAt: Date
    /// The board the positions are fractions of. Missing in saves from older versions.
    var board: SavedBoardSize?

    var key: String { Self.key(image: image, difficulty: difficulty) }

    /// `puzzle-<image hash>-<difficulty>`: short, file-name and Game Center safe,
    /// and the same on every device for the same painting.
    static func key(image: String, difficulty: Difficulty) -> String {
        let digest = SHA256.hash(data: Data(image.utf8))
        let hash = digest.prefix(8).map { String(format: "%02x", $0) }.joined()
        return "\(keyPrefix)\(hash)-\(difficulty.rawValue)"
    }

    static func key(imageURL: URL, difficulty: Difficulty) -> String {
        key(image: imageURL.absoluteString, difficulty: difficulty)
    }

    static func key(for config: GameConfig) -> String {
        key(imageURL: config.imageURL, difficulty: config.difficulty)
    }

    /// Small description of a save, for the start screen.
    struct Summary: Equatable, Sendable {
        var isCompleted: Bool
        var elapsed: Int
        var bestTime: Int?
        var savedAt: Date
    }

    var summary: Summary {
        Summary(isCompleted: isCompleted, elapsed: elapsed, bestTime: bestTime, savedAt: savedAt)
    }

    /// Combine two versions of the same puzzle (for example from two devices):
    /// the most recently saved one wins, and the best time is the fastest of both.
    func merged(with other: SavedPuzzle) -> SavedPuzzle {
        var winner = other.savedAt > savedAt ? other : self
        winner.bestTime = [bestTime, other.bestTime].compactMap { $0 }.min()
        return winner
    }

    // MARK: - Coding

    func encoded() -> Data? {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .millisecondsSince1970
        return try? encoder.encode(self)
    }

    static func decode(_ data: Data) -> SavedPuzzle? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .millisecondsSince1970
        guard let puzzle = try? decoder.decode(SavedPuzzle.self, from: data),
              puzzle.version <= currentVersion else { return nil }
        return puzzle
    }
}
