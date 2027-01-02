import CryptoKit
import Foundation
import ImageIO
import Observation
import UIKit

/// The paintings the app can offer, with a local copy of each image so puzzles
/// work offline. On launch it checks the image service for new paintings. A painting
/// is downloaded when it is played, or with all others when the player asks for it.
@MainActor
@Observable
final class ImageLibrary {
    static let shared = ImageLibrary()

    /// Downloads running at once while downloading all, to stay polite to the image host.
    private static let maxConcurrentDownloads = 2
    /// Widths to download, out of those Wikimedia makes (others are turned down).
    private static let imageWidth = 1920
    private static let thumbnailWidth = 500
    /// Of the paintings at `imageWidth`, measured in January 2027.
    private static let averageImageBytes: Int64 = 1_200_000
    /// Wikimedia asks apps to say who they are.
    private static let userAgent = "GoghToPieces/\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0") (iOS app)"

    /// Every painting from the image service, or the last list it returned when offline.
    private(set) var images: [URL]?
    /// Painter and type of each painting, for the start screen filters.
    private(set) var labels: [URL: PaintingLabels] = [:]
    /// Paintings with a local copy.
    private(set) var cached: Set<URL> = []
    /// Whether only paintings with a local copy can be played.
    private(set) var isOffline = false
    /// Whether `images` and `labels` came from the image service since launch.
    private(set) var isListCurrent = false

    /// Progress of `downloadAll`; kept when it ends, to tell if some failed.
    private(set) var downloadProgress: DownloadProgress?
    private var downloadTask: Task<Void, Never>?
    var isDownloadingAll: Bool { downloadTask != nil }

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

    /// Fetch the painting list.
    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let data = try await Self.fetch(GameConfig.imagesListURL)
            let rows = try JSONDecoder().decode([PaintingRow].self, from: data)
            let list = rows.map(\.url)
            labels = Dictionary(rows.map { ($0.url, $0.labels) }, uniquingKeysWith: { first, _ in first })
            images = list
            isOffline = false
            isListCurrent = true
            ImageCache.saveList(list)
            ImageCache.saveLabels(labels)
            RewardStore.shared.update()
        } catch {
            // After a stalled or refused request the paintings in the stored list may
            // still load. Without a connection only those with a local copy do.
            let noConnection: [URLError.Code] = [.notConnectedToInternet, .dataNotAllowed, .internationalRoamingOff]
            isOffline = images == nil || (error as? URLError).map { noConnection.contains($0.code) } == true
        }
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
            let data = try await Self.fetch(Self.resized(url, width: Self.imageWidth))
            try await Task.detached { try ImageCache.store(data, for: url) }.value
            return data
        }
        downloads[url] = task
        defer { downloads[url] = nil }

        let data = try await task.value
        cached.insert(url)
        return data
    }

    /// The painting's picture for the carousel: the local copy, or a small one
    /// downloaded and stored if missing. nil if that fails.
    func thumbnail(for url: URL) async -> UIImage? {
        if let image = await ImageCache.thumbnail(for: url) { return image }
        guard let data = try? await Self.fetch(Self.resized(url, width: Self.thumbnailWidth)) else { return nil }
        return await Task.detached { ImageCache.storeThumbnail(data, for: url) }.value
    }

    // MARK: - Download everything

    /// Paintings without a local copy.
    var missing: [URL] { (images ?? []).filter { !cached.contains($0) } }

    /// Roughly what `downloadAll` will download, in bytes.
    var missingBytes: Int64 { Int64(missing.count) * Self.averageImageBytes }

    /// Download every painting that has no local copy. Only on the player's request:
    /// it is a lot of data.
    func downloadAll() {
        let missing = missing
        guard downloadTask == nil, !missing.isEmpty else { return }
        downloadProgress = DownloadProgress(total: missing.count)
        downloadTask = Task {
            var queue = missing.makeIterator()
            await withTaskGroup(of: Bool.self) { group in
                for _ in 0..<Self.maxConcurrentDownloads {
                    guard let url = queue.next() else { break }
                    group.addTask { (try? await self.imageData(for: url)) != nil }
                }
                while let succeeded = await group.next() {
                    guard !Task.isCancelled else { return }
                    downloadProgress?.finished += 1
                    if !succeeded { downloadProgress?.failed += 1 }
                    guard let url = queue.next() else { continue }
                    group.addTask { (try? await self.imageData(for: url)) != nil }
                }
            }
            guard !Task.isCancelled else { return }
            downloadTask = nil
        }
    }

    /// Paintings that are downloaded already are kept.
    func cancelDownloadAll() {
        downloadTask?.cancel()
        downloadTask = nil
        downloadProgress = nil
    }

    // MARK: - Requests

    /// The same picture in another width. Wikimedia only makes some widths.
    private static func resized(_ url: URL, width: Int) -> URL {
        guard var parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.queryItems?.contains(where: { $0.name == "width" }) == true else { return url }
        parts.queryItems = parts.queryItems?.map {
            $0.name == "width" ? URLQueryItem(name: "width", value: String(width)) : $0
        }
        return parts.url ?? url
    }

    /// Wikimedia turns down requests (429) when there are many at once and asks to
    /// try again a little later. When a connection fails or
    /// stalls, there is one more try on a new one.
    private static func fetch(_ url: URL) async throws -> Data {
        // The timeout is for receiving nothing at all, so slow downloads go on.
        var request = URLRequest(url: url, timeoutInterval: 12)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        var session = URLSession.shared
        var attempt = 0
        while true {
            let (data, response): (Data, URLResponse)
            do {
                (data, response) = try await session.data(for: request)
            } catch let error as URLError where error.code != .cancelled {
                Diagnostics.log("Request to \(url.host() ?? "?") failed: \(error.code.rawValue)")
                guard error.code != .notConnectedToInternet, attempt == 0 else { throw error }
                attempt += 1
                // The shared session could use the same stalled connection again.
                session = URLSession(configuration: .ephemeral)
                request.timeoutInterval = 30
                continue
            }
            guard let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) else { return data }
            guard [429, 503].contains(http.statusCode), attempt < 4 else { throw URLError(.badServerResponse) }
            Diagnostics.log("\(url.host() ?? "?") is busy (\(http.statusCode)), attempt \(attempt + 1)")
            let asked = http.value(forHTTPHeaderField: "Retry-After").flatMap(Double.init) ?? 0
            try await Task.sleep(for: .seconds(min(30, max(asked, pow(2, Double(attempt))))))
            attempt += 1
        }
    }
}

struct DownloadProgress: Equatable {
    let total: Int
    /// Including those that failed.
    var finished = 0
    var failed = 0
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

    /// Store a thumbnail of a painting that isn't downloaded itself.
    static func storeThumbnail(_ data: Data, for url: URL) -> UIImage? {
        guard let thumbnail = makeThumbnail(from: data) else { return nil }
        try? prepareDirectory()
        try? thumbnail.write(to: thumbnailURL(for: url), options: .atomic)
        return UIImage(data: thumbnail)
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
