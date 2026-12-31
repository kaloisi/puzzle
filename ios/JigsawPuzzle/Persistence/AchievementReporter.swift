import GameKit
import Observation

/// Sends the progress of the category achievements to Game Center.
///
/// Progress is worked out from all saved puzzles each time, so paintings finished
/// before the achievements existed, offline or on another device count too.
@MainActor
@Observable
final class AchievementReporter {
    static let shared = AchievementReporter()

    /// Percentages Game Center already has, for the achievements set up in App Store
    /// Connect; nil until loaded for the signed-in player.
    private var reported: [String: Double]?
    @ObservationIgnored private var isUpdating = false
    @ObservationIgnored private var needsUpdate = false

    private init() {}

    /// Whether the signed-in player has completed the achievement in Game Center.
    func isEarned(_ id: String) -> Bool {
        (reported?[id] ?? 0) >= 100
    }

    /// Forget the previous player's progress, after a sign-in or sign-out.
    func playerChanged() {
        reported = nil
    }

    /// Report any progress Game Center doesn't have yet. Calls while an update is
    /// running are combined into one more update.
    func update() {
        needsUpdate = true
        guard !isUpdating else { return }
        isUpdating = true
        Task {
            while needsUpdate {
                needsUpdate = false
                await reportProgress()
            }
            isUpdating = false
        }
    }

    private func reportProgress() async {
        // An old list could miss new paintings and complete a category too early.
        guard GKLocalPlayer.local.isAuthenticated, ImageLibrary.shared.isListCurrent else { return }
        let player = GKLocalPlayer.local.gamePlayerID
        do {
            let known: [String: Double]
            if let reported {
                known = reported
            } else {
                // Only those set up in App Store Connect: reporting others is an error.
                let descriptions = try await GKAchievementDescription.loadAchievementDescriptions()
                let achievements = try await GKAchievement.loadAchievements()
                var loaded = Dictionary(descriptions.map { ($0.identifier, 0.0) }, uniquingKeysWith: max)
                for achievement in achievements { loaded[achievement.identifier] = achievement.percentComplete }
                known = loaded
            }

            let progress = CategoryAchievement.all(labels: ImageLibrary.shared.labels) {
                GameStore.shared.isFinished(imageURL: $0)
            }
            // Never lower it: new paintings don't take progress away.
            let changed = progress.filter { achievement in
                known[achievement.id].map { achievement.percentComplete > $0 } ?? false
            }
            if !changed.isEmpty {
                try await GKAchievement.report(changed.map {
                    let achievement = GKAchievement(identifier: $0.id)
                    achievement.percentComplete = $0.percentComplete
                    achievement.showsCompletionBanner = true
                    return achievement
                })
            }
            guard GKLocalPlayer.local.gamePlayerID == player else { return }
            reported = known.merging(changed.map { ($0.id, $0.percentComplete) }, uniquingKeysWith: max)
        } catch {
            // Offline: worked out again by `GameStore.catchUp` or the next finished puzzle.
        }
    }
}
