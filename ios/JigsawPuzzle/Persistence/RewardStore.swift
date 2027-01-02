import Foundation
import GameKit
import Observation

/// The player's rewards: kept on the device and, as a backup shared between devices,
/// in iCloud's key-value store. That works without Game Center and while offline.
///
/// Rewards are worked out from all saved puzzles each time, so paintings finished on
/// another device count too. Once earned they stay, also when a category gets new
/// paintings.
@MainActor
@Observable
final class RewardStore {
    static let shared = RewardStore()

    private(set) var earned: EarnedRewards
    /// Just earned by finishing a puzzle, to be shown one after another.
    private(set) var announcements: [Announcement] = []

    struct Announcement: Identifiable, Equatable {
        let category: RewardCategory
        let level: Difficulty
        var id: String { EarnedRewards.id(category.id, level) }
    }

    @ObservationIgnored private var hasStarted = false
    private static let storageKey = "Rewards"
    private static let migratedKey = "RewardsMigrated"
    /// One key per reward, so devices never overwrite each other's rewards.
    private static let cloudPrefix = "reward."

    private init() {
        let stored = UserDefaults.standard.dictionary(forKey: Self.storageKey) as? [String: Double] ?? [:]
        earned = EarnedRewards(dates: stored.mapValues(Date.init(timeIntervalSince1970:)))
    }

    /// Call once at launch, before saved puzzles are synced.
    func start() {
        guard !hasStarted else { return }
        hasStarted = true
        Task {
            for await _ in NotificationCenter.default
                .notifications(named: NSUbiquitousKeyValueStore.didChangeExternallyNotification).map({ _ in }) {
                syncWithCloud()
            }
        }
        NSUbiquitousKeyValueStore.default.synchronize()
        syncWithCloud()
        update()
    }

    /// The category's hardest reward.
    func level(of category: String) -> Difficulty? { earned.level(of: category) }

    /// Progress of every category.
    var categories: [RewardCategory] {
        RewardCategory.all(labels: ImageLibrary.shared.labels) { GameStore.shared.finishedLevel(imageURL: $0) }
    }

    /// Adds rewards for everything finished so far. `announce` shows the new ones.
    func update(announce: Bool = false) {
        let categories = categories
        migrateCompletedCategories(categories)
        var all = earned
        for category in categories {
            guard let level = category.completedLevel, all.earn(category.id, level, on: Date()) else { continue }
            if announce { announcements.append(Announcement(category: category, level: level)) }
        }
        store(all)
    }

    func announcementShown() {
        if !announcements.isEmpty { announcements.removeFirst() }
    }

    // MARK: - From achievements to rewards

    /// Once: what counted as completed on this device before there were levels.
    private func migrateCompletedCategories(_ categories: [RewardCategory]) {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: Self.migratedKey) else { return }
        // Saved puzzles without the painting list: try again once there is one.
        guard !categories.isEmpty || GameStore.shared.summaries.isEmpty else { return }
        var all = earned
        // At any level, so the easiest one.
        for category in categories where category.finished[.easy, default: 0] == category.total {
            all.earn(category.id, LegacyAchievements.level, on: Date())
        }
        store(all)
        defaults.set(true, forKey: Self.migratedKey)
    }

    /// Achievements completed in Game Center. Repeated at every launch, as a device
    /// with an older version can still add some. Can go once they are deleted there.
    func migrateGameCenterAchievements() async {
        guard let achievements = try? await GKAchievement.loadAchievements() else { return }
        var all = earned
        for achievement in achievements where achievement.percentComplete >= 100 {
            guard let category = LegacyAchievements.category(of: achievement.identifier) else { continue }
            all.earn(category, LegacyAchievements.level, on: achievement.lastReportedDate)
        }
        store(all)
    }

    // MARK: - Storage

    private func store(_ rewards: EarnedRewards) {
        guard rewards != earned else { return }
        earned = rewards
        UserDefaults.standard.set(rewards.dates.mapValues(\.timeIntervalSince1970), forKey: Self.storageKey)
        syncWithCloud()
    }

    /// Makes this device and iCloud both have all rewards.
    private func syncWithCloud() {
        let cloud = NSUbiquitousKeyValueStore.default
        var dates: [String: Date] = [:]
        for (key, value) in cloud.dictionaryRepresentation where key.hasPrefix(Self.cloudPrefix) {
            guard let time = value as? Double else { continue }
            dates[String(key.dropFirst(Self.cloudPrefix.count))] = Date(timeIntervalSince1970: time)
        }
        let all = earned.merged(with: EarnedRewards(dates: dates))
        for (id, date) in all.dates where dates[id] != date {
            cloud.set(date.timeIntervalSince1970, forKey: Self.cloudPrefix + id)
        }
        store(all)
    }
}
