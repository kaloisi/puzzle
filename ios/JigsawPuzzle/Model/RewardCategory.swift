import Foundation

/// A painter or type of painting with its rewards: one for finishing all its
/// paintings at each difficulty. A painting finished at a harder level counts for
/// the easier ones too.
struct RewardCategory: Identifiable, Equatable, Sendable {
    /// Types with fewer paintings have no rewards; every painter has them.
    static let minimumTypePaintings = 3

    /// Such as `painter.vincent_van_gogh`.
    let id: String
    /// The painter or type of painting.
    let name: String
    let total: Int
    /// Paintings finished at exactly this level or a harder one.
    let finished: [Difficulty: Int]

    var isPainter: Bool { id.hasPrefix("painter.") }

    /// Its picture in `Rewards`.
    var imageName: String { id.replacingOccurrences(of: ".", with: "_") + ".jpg" }

    /// The hardest level at which every painting is finished.
    var completedLevel: Difficulty? {
        Difficulty.allCases.last { finished[$0, default: 0] == total }
    }

    /// Progress of every category, given the paintings' labels and the hardest level
    /// at which each painting was finished.
    static func all(labels: [URL: PaintingLabels], finishedLevel: (URL) -> Difficulty?) -> [RewardCategory] {
        struct Count {
            let name: String
            var total = 0
            var finished: [Difficulty: Int] = [:]
        }
        var counts: [String: Count] = [:]
        for (url, label) in labels {
            let levels = finishedLevel(url)?.andEasier ?? []
            for (kind, name) in [("painter", label.painter), ("type", label.type)] {
                guard let name else { continue }
                var count = counts["\(kind).\(slug(name))"] ?? Count(name: name)
                count.total += 1
                for level in levels { count.finished[level, default: 0] += 1 }
                counts["\(kind).\(slug(name))"] = count
            }
        }
        return counts
            .map { RewardCategory(id: $0.key, name: $0.value.name, total: $0.value.total, finished: $0.value.finished) }
            .filter { $0.isPainter || $0.total >= minimumTypePaintings }
            .sorted { $0.id < $1.id }
    }

    /// The name part of an ID, such as `still_life_flowers`. Earned rewards are stored
    /// under it, so it must stay the same.
    static func slug(_ name: String) -> String {
        name.folding(options: .diacriticInsensitive, locale: Locale(identifier: "en_US_POSIX"))
            .lowercased()
            .split { !($0.isASCII && ($0.isLetter || $0.isNumber)) }
            .joined(separator: "_")
    }
}

extension Difficulty {
    /// This level and those below it.
    var andEasier: [Difficulty] {
        Array(Self.allCases.prefix { $0 != self }) + [self]
    }
}

/// The rewards the player has earned, with the date of each. Rewards are only ever
/// added, so copies from several devices can always be combined.
struct EarnedRewards: Equatable, Sendable {
    /// By reward: a category's ID and a level, such as `painter.vincent_van_gogh.normal`.
    private(set) var dates: [String: Date] = [:]

    static func id(_ category: String, _ level: Difficulty) -> String { "\(category).\(level.rawValue)" }

    init(dates: [String: Date] = [:]) { self.dates = dates }

    /// The hardest level earned.
    func level(of category: String) -> Difficulty? {
        Difficulty.allCases.last { dates[Self.id(category, $0)] != nil }
    }

    /// Adds the category's reward for `level` and those for easier levels. Returns
    /// whether `level` is new.
    @discardableResult
    mutating func earn(_ category: String, _ level: Difficulty, on date: Date) -> Bool {
        let isNew = dates[Self.id(category, level)] == nil
        // Whole seconds, which are the same again after storing them as a number.
        let date = Date(timeIntervalSince1970: date.timeIntervalSince1970.rounded())
        for level in level.andEasier where dates[Self.id(category, level)] == nil {
            dates[Self.id(category, level)] = date
        }
        return isNew
    }

    /// Everything in either, with the earliest dates.
    func merged(with other: EarnedRewards) -> EarnedRewards {
        EarnedRewards(dates: dates.merging(other.dates, uniquingKeysWith: min))
    }
}

/// Before rewards, the app had a Game Center achievement per category. It was
/// completed by finishing all paintings at any level, and becomes the reward for Normal.
enum LegacyAchievements {
    static let level = Difficulty.normal
    private static let idPrefix = "com.kaloisi.JigsawPuzzle."

    /// The category of an achievement ID such as `com.kaloisi.JigsawPuzzle.type.interior`.
    static func category(of id: String) -> String? {
        guard id.hasPrefix(idPrefix) else { return nil }
        return String(id.dropFirst(idPrefix.count))
    }
}
