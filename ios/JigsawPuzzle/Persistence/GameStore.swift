import GameKit
import Observation
import UIKit

/// Stores puzzle progress on the device and syncs it through Game Center saved
/// games, so a puzzle started on one device can be continued on another.
///
/// Every save is written to a local JSON file first, so the game works offline
/// and when the player is not signed in to Game Center. When Game Center is
/// available the save is also uploaded (debounced), and on sign-in, when the app
/// comes back to the foreground and when the connection returns, all saves are
/// reconciled with the copies in Game Center: the most recently saved version of
/// each puzzle wins, and a finish on any device is kept.
@MainActor
@Observable
final class GameStore {
    static let shared = GameStore()

    /// Delay before a routine save is uploaded, so dragging pieces around does
    /// not upload on every move. Pausing, leaving and finishing upload at once.
    static let uploadDelay: Duration = .seconds(10)
    /// Longest time a puzzle waits for Game Center before opening with the local copy.
    static let loadTimeout: Duration = .seconds(6)

    /// True once the local player is signed in to Game Center.
    private(set) var isGameCenterEnabled = false
    /// Saved games on this device, by key.
    private(set) var summaries: [String: SavedPuzzle.Summary] = [:]

    /// What was last known to be identical locally and in Game Center.
    private struct SyncRecord: Codable {
        /// `GKSavedGame.modificationDate` of the Game Center copy.
        var remoteModified: Date
        /// `SavedPuzzle.savedAt` of that copy.
        var savedAt: Date
    }

    private let directory: URL
    @ObservationIgnored private var syncRecords: [String: SyncRecord]
    @ObservationIgnored private var pendingUploads: [String: Task<Void, Never>] = [:]
    @ObservationIgnored private var isSyncing = false
    @ObservationIgnored private var needsSync = false
    /// Keys worked out so far: the start screen looks up every painting each time it updates.
    @ObservationIgnored private var keys: [URL: [Difficulty: String]] = [:]
    private static let syncRecordsKey = "GameCenterSyncRecords"
    private static let importedLegacySavesKey = "ImportedLegacySaves"

    private init() {
        let fm = FileManager.default
        let base = (try? fm.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                appropriateFor: nil, create: true)) ?? fm.temporaryDirectory
        directory = base.appendingPathComponent("SavedPuzzles", isDirectory: true)
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)

        if let data = UserDefaults.standard.data(forKey: Self.syncRecordsKey),
           let records = try? JSONDecoder().decode([String: SyncRecord].self, from: data) {
            syncRecords = records
        } else {
            syncRecords = [:]
        }

        var found: [String: SavedPuzzle.Summary] = [:]
        let files = (try? fm.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.pathExtension == "json" {
            if let data = try? Data(contentsOf: file), let puzzle = SavedPuzzle.decode(data) {
                found[puzzle.key] = puzzle.summary
            }
        }
        summaries = found
        importLegacySaves()
    }

    // MARK: - Public API

    func summary(imageURL: URL, difficulty: Difficulty) -> SavedPuzzle.Summary? {
        let key: String
        if let known = keys[imageURL]?[difficulty] {
            key = known
        } else {
            key = SavedPuzzle.key(imageURL: imageURL, difficulty: difficulty)
            keys[imageURL, default: [:]][difficulty] = key
        }
        return summaries[key]
    }

    /// Whether the painting was ever completed, on any difficulty. Replaying it doesn't undo that.
    func isFinished(imageURL: URL) -> Bool {
        Difficulty.allCases.contains {
            guard let saved = summary(imageURL: imageURL, difficulty: $0) else { return false }
            return saved.isCompleted || saved.bestTime != nil
        }
    }

    /// Signs in to Game Center. Call once at launch. If the player still needs to
    /// sign in, Game Center's own sign-in screen is presented.
    func authenticate() {
        GKLocalPlayer.local.authenticateHandler = { viewController, _ in
            Task { @MainActor in
                let store = GameStore.shared
                if let viewController {
                    store.present(viewController)
                    return
                }
                store.isGameCenterEnabled = GKLocalPlayer.local.isAuthenticated
                AchievementReporter.shared.playerChanged()
                if store.isGameCenterEnabled {
                    await store.syncAll()
                    AchievementReporter.shared.update()
                }
            }
        }
    }

    /// Sends and fetches whatever couldn't be while offline or in the background:
    /// the painting list, saved puzzles and achievements.
    func catchUp() async {
        // Achievements need the current list; getting it reports them too.
        if !ImageLibrary.shared.isListCurrent || ImageLibrary.shared.isOffline {
            Task { await ImageLibrary.shared.refresh() }
        }
        await syncAll()
        AchievementReporter.shared.update()
    }

    /// The saved game for `key`, after checking Game Center for a newer copy
    /// (waiting at most `loadTimeout`).
    func load(key: String) async -> SavedPuzzle? {
        if GKLocalPlayer.local.isAuthenticated {
            await withTimeout(Self.loadTimeout) {
                await GameStore.shared.refresh(key: key)
            }
        }
        return readLocal(key)
    }

    /// Saves locally right away and uploads to Game Center, either now or after
    /// `uploadDelay` (later saves of the same puzzle restart the delay).
    func save(_ puzzle: SavedPuzzle, uploadNow: Bool) {
        var puzzle = puzzle
        if let known = summaries[puzzle.key]?.bestTime {
            puzzle.bestTime = min(known, puzzle.bestTime ?? known)
        }
        writeLocal(puzzle)
        scheduleUpload(puzzle.key, delay: uploadNow ? .zero : Self.uploadDelay)
        if puzzle.isCompleted { AchievementReporter.shared.update() }
    }

    // MARK: - Local files

    private func fileURL(for key: String) -> URL {
        directory.appendingPathComponent(key).appendingPathExtension("json")
    }

    private func readLocal(_ key: String) -> SavedPuzzle? {
        guard let data = try? Data(contentsOf: fileURL(for: key)) else { return nil }
        return SavedPuzzle.decode(data)
    }

    @discardableResult
    private func writeLocal(_ puzzle: SavedPuzzle) -> Bool {
        guard let data = puzzle.encoded() else { return false }
        do {
            try data.write(to: fileURL(for: puzzle.key), options: .atomic)
            summaries[puzzle.key] = puzzle.summary
            return true
        } catch {
            // Disk full or similar: keep playing; the next save tries again.
            return false
        }
    }

    /// Brings back progress saved by versions from before `GameStore`. Each old save
    /// is imported once; Game Center gets it with the next sync.
    private func importLegacySaves() {
        let defaults = UserDefaults.standard
        guard let index = defaults.dictionary(forKey: LegacySaves.indexKey) else { return }
        var imported = Set(defaults.stringArray(forKey: Self.importedLegacySavesKey) ?? [])
        for entry in index.keys where !imported.contains(entry) {
            guard let old = LegacySaves.load(indexEntry: entry, from: directory,
                                             screenSize: UIScreen.main.bounds.size) else { continue }
            if let puzzle = LegacySaves.resolve(old: old, current: readLocal(old.key), now: Date()) {
                guard writeLocal(puzzle) else { continue }
            }
            imported.insert(entry)
        }
        defaults.set(Array(imported), forKey: Self.importedLegacySavesKey)
    }

    private func saveSyncRecords() {
        if let data = try? JSONEncoder().encode(syncRecords) {
            UserDefaults.standard.set(data, forKey: Self.syncRecordsKey)
        }
    }

    // MARK: - Game Center sync

    /// Reconciles every saved puzzle with Game Center. Calls while a sync is
    /// running are combined into one more sync.
    private func syncAll() async {
        needsSync = true
        guard !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }
        while needsSync {
            needsSync = false
            await syncOnce()
        }
    }

    private func syncOnce() async {
        guard GKLocalPlayer.local.isAuthenticated,
              let games = try? await GKLocalPlayer.local.fetchSavedGames() else { return }
        let remote = Dictionary(grouping: games.filter { $0.name?.hasPrefix(SavedPuzzle.keyPrefix) == true }) {
            $0.name ?? ""
        }
        for (key, versions) in remote {
            await reconcile(key: key, versions: versions)
        }
        // Saves made on this device that Game Center has never seen.
        for key in summaries.keys where remote[key] == nil {
            scheduleUpload(key, delay: .zero)
        }
    }

    /// Reconciles one puzzle with Game Center.
    private func refresh(key: String) async {
        guard let games = try? await GKLocalPlayer.local.fetchSavedGames() else { return }
        let versions = games.filter { $0.name == key }
        if versions.isEmpty {
            if summaries[key] != nil { scheduleUpload(key, delay: .zero) }
            return
        }
        await reconcile(key: key, versions: versions)
    }

    /// Makes the local copy and Game Center agree on the newest version of `key`.
    /// `versions` has more than one entry when devices saved in conflict.
    private func reconcile(key: String, versions: [GKSavedGame]) async {
        let local = summaries[key]

        // Game Center copy unchanged since the last sync: only upload if this
        // device has saved since then.
        if versions.count == 1, let record = syncRecords[key],
           versions[0].modificationDate == record.remoteModified {
            if let local, Self.isNewer(local.savedAt, than: record.savedAt) {
                scheduleUpload(key, delay: .zero)
            }
            return
        }

        var best: SavedPuzzle?
        for version in versions {
            guard let data = try? await version.loadData(), let puzzle = SavedPuzzle.decode(data) else { continue }
            best = best.map { $0.merged(with: puzzle) } ?? puzzle
        }
        guard var remote = best else {
            // Unreadable remote data: replace it with ours if we have any.
            if local != nil { scheduleUpload(key, delay: .zero) }
            return
        }

        var resolvedGames = versions
        if versions.count > 1, let data = remote.encoded(),
           let resolved = try? await GKLocalPlayer.local.resolveConflictingSavedGames(versions, with: data) {
            resolvedGames = resolved
        }

        if let localPuzzle = readLocal(key) {
            let merged = localPuzzle.merged(with: remote)
            if Self.isNewer(merged.savedAt, than: remote.savedAt) || merged.bestTime != remote.bestTime {
                // This device has newer progress, or finished the puzzle (faster)
                // before another device saved it again.
                writeLocal(merged)
                scheduleUpload(key, delay: .zero)
                return
            }
            remote = merged
        }
        writeLocal(remote)
        if let modified = resolvedGames.first(where: { $0.name == key })?.modificationDate {
            syncRecords[key] = SyncRecord(remoteModified: modified, savedAt: remote.savedAt)
            saveSyncRecords()
        }
    }

    /// Saves store milliseconds, so the same time can differ slightly after a round trip.
    private static func isNewer(_ date: Date, than other: Date) -> Bool {
        date.timeIntervalSince(other) > 0.002
    }

    private func scheduleUpload(_ key: String, delay: Duration) {
        pendingUploads[key]?.cancel()
        pendingUploads[key] = Task { @MainActor in
            if delay > .zero {
                try? await Task.sleep(for: delay)
            }
            guard !Task.isCancelled else { return }
            await GameStore.shared.upload(key)
        }
    }

    private func upload(_ key: String) async {
        pendingUploads[key] = nil
        guard GKLocalPlayer.local.isAuthenticated, let puzzle = readLocal(key), let data = puzzle.encoded() else {
            return
        }
        // Let the upload finish if the app is moving to the background.
        let backgroundTask = UIApplication.shared.beginBackgroundTask(withName: "Save puzzle", expirationHandler: nil)
        defer {
            if backgroundTask != .invalid { UIApplication.shared.endBackgroundTask(backgroundTask) }
        }
        do {
            let saved = try await GKLocalPlayer.local.saveGameData(data, withName: key)
            if let modified = saved.modificationDate {
                syncRecords[key] = SyncRecord(remoteModified: modified, savedAt: puzzle.savedAt)
                saveSyncRecords()
            }
        } catch {
            // Offline or iCloud unavailable: the local copy is kept and is
            // uploaded on the next sync.
        }
    }

    // MARK: - Helpers

    private func present(_ viewController: UIViewController) {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let windows = scenes.flatMap(\.windows)
        guard var top = (windows.first(where: \.isKeyWindow) ?? windows.first)?.rootViewController else { return }
        while let presented = top.presentedViewController { top = presented }
        top.present(viewController, animated: true)
    }

    /// Runs `operation`, but returns after `timeout` even if it has not finished
    /// (the operation keeps running in the background).
    private func withTimeout(_ timeout: Duration, _ operation: @escaping @MainActor () async -> Void) async {
        final class Once: @unchecked Sendable {
            private var done = false
            private let lock = NSLock()
            func claim() -> Bool {
                lock.lock()
                defer { lock.unlock() }
                if done { return false }
                done = true
                return true
            }
        }
        let once = Once()
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            Task { @MainActor in
                await operation()
                if once.claim() { continuation.resume() }
            }
            Task {
                try? await Task.sleep(for: timeout)
                if once.claim() { continuation.resume() }
            }
        }
    }
}
