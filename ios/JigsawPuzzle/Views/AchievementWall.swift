import SwiftUI

/// The badges of all completed achievements, behind the start screen's card.
struct AchievementWall: View {
    let size: CGSize
    /// Where the card is, so that the badges go around it.
    let card: CGRect

    /// Room for the Game Center button in the top left corner.
    private static let accessPoint = CGRect(x: 0, y: 0, width: 90, height: 80)
    /// Room for the About button in the top right corner.
    private var aboutButton: CGRect { CGRect(x: size.width - 68, y: 0, width: 68, height: 60) }

    /// Finished on this device's records, or already earned in Game Center: an earned
    /// achievement stays, also when its category gets new paintings.
    private var completed: [CategoryAchievement] {
        CategoryAchievement.all(labels: ImageLibrary.shared.labels) {
            GameStore.shared.isFinished(imageURL: $0)
        }
        .filter { $0.isCompleted || AchievementReporter.shared.isEarned($0.id) }
    }

    var body: some View {
        let completed = completed
        let layout = BadgeLayout(count: completed.count, size: size, avoiding: [card, Self.accessPoint, aboutButton])
        ZStack {
            ForEach(Array(zip(completed, layout.centers)), id: \.0.id) { achievement, center in
                badge(achievement, diameter: layout.diameter)
                    .position(center)
            }
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Completed achievements: " + completed.map(\.name).joined(separator: ", "))
        .accessibilityHidden(completed.isEmpty)
    }

    private func badge(_ achievement: CategoryAchievement, diameter: CGFloat) -> some View {
        VStack(spacing: 2) {
            Group {
                if let image = UIImage(named: achievement.imageName) {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Image(systemName: "medal.fill")
                        .font(.system(size: diameter * 0.45))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.puzzleAccent)
                }
            }
            .frame(width: diameter, height: diameter)
            .clipShape(Circle())
            .overlay(Circle().stroke(Color.white.opacity(0.7), lineWidth: 2))
            .shadow(color: .black.opacity(0.4), radius: 6, y: 3)

            // Names would be cut off below the small badges on an iPhone.
            Text(diameter >= 80 ? achievement.name : "")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: diameter, height: BadgeLayout.captionHeight - 2)
        }
    }
}
