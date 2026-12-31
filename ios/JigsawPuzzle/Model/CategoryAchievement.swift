import Foundation

/// The Game Center achievement for finishing every painting of one category
/// (a painter or a type of painting), on any difficulty.
struct CategoryAchievement: Equatable, Sendable {
    /// Types with fewer paintings have no achievement; every painter has one.
    /// Same rule as `MINIMUM_TYPE_PAINTINGS` in `game-center/sync-achievements.mjs`.
    static let minimumTypePaintings = 3
    private static let idPrefix = "com.kaloisi.JigsawPuzzle"

    let id: String
    /// The painter or type of painting.
    let name: String
    let finished: Int
    let total: Int

    var isCompleted: Bool { finished == total }

    /// Its picture in `Achievements`, which App Store Connect gets too.
    var imageName: String {
        id.dropFirst(Self.idPrefix.count + 1).replacingOccurrences(of: ".", with: "_") + ".jpg"
    }

    /// 100 only when every painting is finished.
    var percentComplete: Double {
        isCompleted ? 100 : Double(finished) / Double(total) * 100
    }

    /// Progress of every achievement, given the paintings' labels.
    static func all(labels: [URL: PaintingLabels], isFinished: (URL) -> Bool) -> [CategoryAchievement] {
        var counts: [String: (name: String, finished: Int, total: Int)] = [:]
        var painters: Set<String> = []
        for (url, label) in labels {
            let finished = isFinished(url) ? 1 : 0
            for (kind, name) in [("painter", label.painter), ("type", label.type)] {
                guard let name else { continue }
                let id = "\(idPrefix).\(kind).\(slug(name))"
                if kind == "painter" { painters.insert(id) }
                let count = counts[id] ?? (name, 0, 0)
                counts[id] = (name, count.finished + finished, count.total + 1)
            }
        }
        return counts.filter { painters.contains($0.key) || $0.value.total >= minimumTypePaintings }
            .map { CategoryAchievement(id: $0.key, name: $0.value.name, finished: $0.value.finished, total: $0.value.total) }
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
