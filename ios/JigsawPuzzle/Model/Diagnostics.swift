import Foundation
import os

/// A small log of problems worth investigating (failed saves, bad gesture values,
/// boards that had to be repaired). Messages go to the system log and to a file
/// in Application Support that can be copied off a device:
///
///     xcrun devicectl device copy from --device <UDID> --domain-type appDataContainer \
///         --domain-identifier com.kaloisi.JigsawPuzzle \
///         --source "Library/Application Support/diagnostics.log" --destination .
enum Diagnostics {
    /// Once the file passes this size, the older half is dropped.
    private static let maxFileSize = 256 * 1024

    private static let logger = Logger(subsystem: "com.kaloisi.JigsawPuzzle", category: "diagnostics")
    private static let queue = DispatchQueue(label: "com.kaloisi.JigsawPuzzle.diagnostics")

    private static var fileURL: URL {
        URL.applicationSupportDirectory.appending(path: "diagnostics.log")
    }

    static func log(_ message: String) {
        logger.error("\(message, privacy: .public)")
        let line = "\(Date().ISO8601Format()) \(message)\n"
        queue.async { append(line) }
    }

    private static func append(_ line: String) {
        let url = fileURL
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(),
                                                withIntermediateDirectories: true)
        var data = (try? Data(contentsOf: url)) ?? Data()
        data.append(Data(line.utf8))
        if data.count > maxFileSize {
            data = data.suffix(maxFileSize / 2)
        }
        try? data.write(to: url, options: .atomic)
    }
}
