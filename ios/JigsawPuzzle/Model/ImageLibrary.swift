import CryptoKit
import Foundation
import ImageIO
import Observation
import UIKit

/// The paintings the app can offer, with a local copy of each image so puzzles
/// work offline. On launch it checks the image service for new paintings and
/// downloads any it doesn't have yet.
@MainActor
@Observable
final class ImageLibrary {
    static let shared = ImageLibrary()

    /// Downloads running at once while syncing, to stay polite to the image host.
    private static let maxConcurrentDownloads = 2

    /// Every painting from the image service, or the last list it returned when offline.
    private(set) var images: [URL]?
    /// Painter and type of each painting, for the start screen filters.
    private(set) var labels: [URL: PaintingLabels] = [:]
    /// Paintings with a local copy.
    private(set) var cached: Set<URL> = []
    /// Whether the last check of the image service failed.
    private(set) var isOffline = false
    /// Whether `images` and `labels` came from the image service since launch.
    private(set) var isListCurrent = false

    @ObservationIgnored private var downloads: [URL: Task<Data, Error>] = [:]
    @ObservationIgnored private var isRefreshing = false

    private init() {
        images = ImageCache.loadList()
        labels = ImageCache.loadLabels()
        cached = Set((images ?? []).filter(ImageCache.contains))
    }

    /// Paintings that can be played right now: all of them online, only cached ones offline.
    var availableImages: [URL]? {
        guard let images else { return nil }
        return isOffline ? images.filter(cached.contains) : images
    }

    /// Fetch the painting list and download any paintings not stored yet.
    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let (data, response) = try await URLSession.shared.data(from: GameConfig.imagesListURL)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw URLError(.badServerResponse)
            }
            let rows = try JSONDecoder().decode([PaintingRow].self, from: data)
            let list = rows.map(\.url)
            labels = Dictionary(rows.map { ($0.url, $0.labels) }, uniquingKeysWith: { first, _ in first })
            images = list
            isOffline = false
            isListCurrent = true
            ImageCache.saveList(list)
            ImageCache.saveLabels(labels)
            AchievementReporter.shared.update()
        } catch {
            isOffline = true
            return
        }

        await downloadMissing()
    }

    /// The painting's image data: the local copy, or downloaded and stored if missing.
    func imageData(for url: URL) async throws -> Data {
        if let task = downloads[url] { return try await task.value }
        if let data = await Task.detached(operation: { ImageCache.data(for: url) }).value {
            return data
        }
        // Another caller may have started this download while the cache was read.
        if let task = downloads[url] { return try await task.value }

        let task = Task {
            let (data, response) = try await URLSession.shared.data(from: url)
            if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                throw URLError(.badServerResponse)
            }
            try await Task.detached { try ImageCache.store(data, for: url) }.value
            return data
        }
        downloads[url] = task
        defer { downloads[url] = nil }

        let data = try await task.value
        cached.insert(url)
        return data
    }

    private func downloadMissing() async {
        let missing = (images ?? []).filter { !cached.contains($0) }
        var queue = missing.makeIterator()
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<Self.maxConcurrentDownloads {
                guard let url = queue.next() else { break }
                group.addTask { _ = try? await self.imageData(for: url) }
            }
            // A failed download is retried on the next launch.
            while await group.next() != nil {
                guard let url = queue.next() else { continue }
                group.addTask { _ = try? await self.imageData(for: url) }
            }
        }
    }
}

/// Files behind `ImageLibrary`: the painting list, each painting's image and a
/// small thumbnail for the start screen carousel.
enum ImageCache {
    /// Longest side of a carousel thumbnail, in pixels.
    private static let thumbnailSize = 480

    private static var directory: URL {
        URL.applicationSupportDirectory.appending(path: "Paintings", directoryHint: .isDirectory)
    }

    private static var listURL: URL { directory.appending(path: "list.json") }
    private static var labelsURL: URL { directory.appending(path: "labels.json") }

    static func loadList() -> [URL]? {
        guard let data = try? Data(contentsOf: listURL) else { return nil }
        return try? JSONDecoder().decode([URL].self, from: data)
    }

    static func saveList(_ list: [URL]) {
        try? prepareDirectory()
        try? JSONEncoder().encode(list).write(to: listURL, options: .atomic)
    }

    static func loadLabels() -> [URL: PaintingLabels] {
        guard let data = try? Data(contentsOf: labelsURL) else { return [:] }
        return (try? JSONDecoder().decode([URL: PaintingLabels].self, from: data)) ?? [:]
    }

    static func saveLabels(_ labels: [URL: PaintingLabels]) {
        try? prepareDirectory()
        try? JSONEncoder().encode(labels).write(to: labelsURL, options: .atomic)
    }

    static func contains(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: imageURL(for: url).path)
    }

    static func data(for url: URL) -> Data? {
        try? Data(contentsOf: imageURL(for: url))
    }

    /// Store a downloaded painting and its thumbnail.
    static func store(_ data: Data, for url: URL) throws {
        guard UIImage(data: data) != nil else { throw URLError(.cannotDecodeContentData) }
        try prepareDirectory()
        try? makeThumbnail(from: data)?.write(to: thumbnailURL(for: url), options: .atomic)
        // Written last, so a stored image always has its thumbnail attempted.
        try data.write(to: imageURL(for: url), options: .atomic)
    }

    /// The carousel thumbnail of a stored painting, made from the image if missing.
    static func thumbnail(for url: URL) async -> UIImage? {
        await Task.detached(priority: .userInitiated) {
            let file = thumbnailURL(for: url)
            if let image = UIImage(contentsOfFile: file.path) { return image }
            guard let data = data(for: url), let thumbnail = makeThumbnail(from: data) else { return nil }
            try? thumbnail.write(to: file, options: .atomic)
            return UIImage(data: thumbnail)
        }.value
    }

    private static func makeThumbnail(from data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: thumbnailSize,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: image).jpegData(compressionQuality: 0.8)
    }

    /// Create the folder, kept out of device backups since every file can be downloaded again.
    private static func prepareDirectory() throws {
        var dir = directory
        guard !FileManager.default.fileExists(atPath: dir.path) else { return }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try dir.setResourceValues(values)
    }

    private static func imageURL(for url: URL) -> URL {
        directory.appending(path: "\(name(for: url)).img")
    }

    private static func thumbnailURL(for url: URL) -> URL {
        directory.appending(path: "\(name(for: url)).thumb.jpg")
    }

    private static func name(for url: URL) -> String {
        SHA256.hash(data: Data(url.absoluteString.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}
