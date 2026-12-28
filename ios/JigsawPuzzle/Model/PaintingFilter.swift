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

/// The start screen's painter and type filters; nil shows everything.
struct PaintingFilter: Equatable, Sendable {
    struct Option: Equatable, Identifiable, Sendable {
        let name: String
        let count: Int
        var id: String { name }
    }

    var painter: String?
    var type: String?

    var isActive: Bool { painter != nil || type != nil }

    func matches(_ labels: PaintingLabels?) -> Bool {
        (painter == nil || labels?.painter == painter) && (type == nil || labels?.type == type)
    }

    func apply(to images: [URL], labels: [URL: PaintingLabels]) -> [URL] {
        isActive ? images.filter { matches(labels[$0]) } : images
    }

    /// Painters to choose from, by name. Only those with more than one painting of the
    /// chosen type.
    func painterOptions(in images: [URL], labels: [URL: PaintingLabels]) -> [Option] {
        Self.options(PaintingFilter(type: type).apply(to: images, labels: labels).map { labels[$0]?.painter },
                     selected: painter)
    }

    /// Types to choose from, by name. Only those with more than one painting by the chosen painter.
    func typeOptions(in images: [URL], labels: [URL: PaintingLabels]) -> [Option] {
        Self.options(PaintingFilter(painter: painter).apply(to: images, labels: labels).map { labels[$0]?.type },
                     selected: type)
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
