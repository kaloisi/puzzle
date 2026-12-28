import Foundation

/// The Game Center achievement for finishing every painting of one category
/// (a painter or a type of painting), on any difficulty.
struct CategoryAchievement: Equatable, Sendable {
    /// Categories with fewer paintings have no achievement.
    /// Same rule as `MINIMUM_PAINTINGS` in `game-center/sync-achievements.mjs`.
    static let minimumPaintings = 6
    private static let idPrefix = "com.kaloisi.JigsawPuzzle"

    let id: String
    let finished: Int
    let total: Int

    /// 100 only when every painting is finished.
    var percentComplete: Double {
        finished == total ? 100 : Double(finished) / Double(total) * 100
    }

    /// Progress of every achievement, given the paintings' labels.
    static func all(labels: [URL: PaintingLabels], isFinished: (URL) -> Bool) -> [CategoryAchievement] {
        var counts: [String: (finished: Int, total: Int)] = [:]
        for (url, label) in labels {
            let finished = isFinished(url) ? 1 : 0
            for (kind, name) in [("painter", label.painter), ("type", label.type)] {
                guard let name else { continue }
                let id = "\(idPrefix).\(kind).\(slug(name))"
                let count = counts[id] ?? (0, 0)
                counts[id] = (count.finished + finished, count.total + 1)
            }
        }
        return counts.filter { $0.value.total >= minimumPaintings }
            .map { CategoryAchievement(id: $0.key, finished: $0.value.finished, total: $0.value.total) }
            .sorted { $0.id < $1.id }
    }

    /// The name part of an achievement ID, such as `still_life_flowers`.
    /// Must match `slug` in `game-center/sync-achievements.mjs`.
    static func slug(_ name: String) -> String {
        name.folding(options: .diacriticInsensitive, locale: Locale(identifier: "en_US_POSIX"))
            .lowercased()
            .split { !($0.isASCII && ($0.isLetter || $0.isNumber)) }
            .joined(separator: "_")
    }
}
