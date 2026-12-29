import Foundation

/// The painter and type of painting (landscape, portrait, …) of one painting.
struct PaintingLabels: Codable, Equatable, Sendable {
    var painter: String?
    var type: String?
}

/// One painting in the image service's list.
struct PaintingRow: Decodable, Sendable {
    let url: URL
    let labels: PaintingLabels

    private enum CodingKeys: String, CodingKey { case url, categories }
    private struct Category: Decodable {
        let kind: String
        let name: String
    }

    init(from decoder: Decoder) throws {
        let row = try decoder.container(keyedBy: CodingKeys.self)
        url = try row.decode(URL.self, forKey: .url)
        // Categories only drive the filters, so a problem with them must not hide the painting.
        let categories = (try? row.decode([Category].self, forKey: .categories)) ?? []
        labels = PaintingLabels(painter: categories.first { $0.kind == "painter" }?.name,
                                type: categories.first { $0.kind == "type" }?.name)
    }
}

/// How far a painting's puzzle is, at one difficulty.
enum BoardProgress: String, CaseIterable, Codable, Identifiable, Sendable {
    case notStarted
    case inProgress
    case completed

    var id: String { rawValue }

    var title: String {
        switch self {
        case .notStarted: return "Not started"
        case .inProgress: return "In progress"
        case .completed: return "Completed"
        }
    }
}

/// The start screen's filters; nil shows everything.
struct PaintingFilter: Codable, Equatable, Sendable {
    struct Option: Equatable, Identifiable, Sendable {
        let name: String
        let count: Int
        var id: String { name }
    }

    var painter: String?
    var type: String?
    var progress: BoardProgress?

    var isActive: Bool { painter != nil || type != nil || progress != nil }

    func apply(to images: [URL], labels: [URL: PaintingLabels], progress progressOf: (URL) -> BoardProgress) -> [URL] {
        guard isActive else { return images }
        return images.filter {
            (painter == nil || labels[$0]?.painter == painter)
                && (type == nil || labels[$0]?.type == type)
                && (progress == nil || progressOf($0) == progress)
        }
    }

    // MARK: - Choices

    /// How many paintings each state has with the other filters applied.
    func progressCounts(in images: [URL], labels: [URL: PaintingLabels],
                        progress progressOf: (URL) -> BoardProgress) -> [BoardProgress: Int] {
        var others = self
        others.progress = nil
        return Dictionary(grouping: others.apply(to: images, labels: labels, progress: progressOf), by: progressOf)
            .mapValues(\.count)
    }

    /// Painters to choose from, by name. Only those with more than one painting of the
    /// chosen type and state.
    func painterOptions(in images: [URL], labels: [URL: PaintingLabels],
                        progress progressOf: (URL) -> BoardProgress) -> [Option] {
        var others = self
        others.painter = nil
        return Self.options(others.apply(to: images, labels: labels, progress: progressOf).map { labels[$0]?.painter },
                            selected: painter)
    }

    /// Types to choose from, by name. Only those with more than one painting by the chosen
    /// painter and in the chosen state.
    func typeOptions(in images: [URL], labels: [URL: PaintingLabels],
                     progress progressOf: (URL) -> BoardProgress) -> [Option] {
        var others = self
        others.type = nil
        return Self.options(others.apply(to: images, labels: labels, progress: progressOf).map { labels[$0]?.type },
                            selected: type)
    }

    // MARK: - Storage

    private static let storageKey = "StartScreenFilter"

    /// The filters as last chosen on this device.
    static func load(from defaults: UserDefaults = .standard) -> PaintingFilter {
        guard let data = defaults.data(forKey: storageKey) else { return PaintingFilter() }
        return (try? JSONDecoder().decode(PaintingFilter.self, from: data)) ?? PaintingFilter()
    }

    func save(to defaults: UserDefaults = .standard) {
        defaults.set(try? JSONEncoder().encode(self), forKey: Self.storageKey)
    }

    private static func options(_ names: [String?], selected: String?) -> [Option] {
        var counts: [String: Int] = [:]
        for case let name? in names { counts[name, default: 0] += 1 }
        // A single painting is not worth filtering for. The current choice stays listed.
        counts = counts.filter { $0.value > 1 || $0.key == selected }
        if let selected, counts[selected] == nil { counts[selected] = 0 }
        return counts.map { Option(name: $0.key, count: $0.value) }
            .sorted { $0.name.compare($1.name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedAscending }
    }
}
