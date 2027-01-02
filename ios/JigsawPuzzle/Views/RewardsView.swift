import SwiftUI

/// All rewards with the progress towards them.
struct RewardsView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let store = RewardStore.shared
        let categories = store.categories.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        NavigationStack {
            List {
                Section {
                    HStack {
                        ForEach(Difficulty.allCases) { level in
                            let count = categories.filter { (store.earned.dates[EarnedRewards.id($0.id, level)]) != nil }.count
                            VStack(spacing: 4) {
                                Medal(level: level, isEarned: count > 0).font(.title)
                                Text(level.title).font(.subheadline.weight(.semibold))
                                Text("\(count) of \(categories.count)")
                                    .font(.footnote.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .padding(.vertical, 6)
                } footer: {
                    Text("Finish every painting by a painter, or of a type, to earn its reward. Each level has its own, and a harder level also counts for the easier ones.")
                }

                section("Types", categories.filter { !$0.isPainter })
                section("Painters", categories.filter(\.isPainter))
            }
            .navigationTitle("Rewards")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(.puzzleAccent)
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private func section(_ title: String, _ categories: [RewardCategory]) -> some View {
        if !categories.isEmpty {
            Section(title) {
                ForEach(categories) { RewardRow(category: $0) }
            }
        }
    }
}

private struct RewardRow: View {
    let category: RewardCategory

    var body: some View {
        HStack(spacing: 12) {
            RewardPicture(category: category, size: 44)
            Text(category.name)
                .frame(maxWidth: .infinity, alignment: .leading)
            ForEach(Difficulty.allCases) { level in
                let isEarned = isEarned(level)
                VStack(spacing: 2) {
                    Medal(level: level, isEarned: isEarned).font(.title3)
                    Text(isEarned ? " " : "\(category.finished[level, default: 0])/\(category.total)")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(width: 44)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(category.name)
        .accessibilityValue(Difficulty.allCases.map {
            isEarned($0) ? "\($0.title) earned" : "\($0.title) \(category.finished[$0, default: 0]) of \(category.total)"
        }.joined(separator: ", "))
    }

    private func isEarned(_ level: Difficulty) -> Bool {
        RewardStore.shared.earned.dates[EarnedRewards.id(category.id, level)] != nil
    }
}

/// Bronze, silver or gold for the level, or only its outline.
struct Medal: View {
    let level: Difficulty
    let isEarned: Bool

    var body: some View {
        Image(systemName: isEarned ? "medal.fill" : "medal")
            .foregroundStyle(isEarned ? level.rewardColor : .white.opacity(0.25))
            .accessibilityHidden(true)
    }
}

/// The category's picture, with an edge in the color of `level`.
struct RewardPicture: View {
    let category: RewardCategory
    var level: Difficulty?
    let size: CGFloat

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size / 6, style: .continuous)
        Group {
            if let image = UIImage(named: category.imageName) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Color.puzzleAccent
            }
        }
        .frame(width: size, height: size)
        .clipShape(shape)
        .overlay { if let level { shape.stroke(level.rewardColor, lineWidth: 2) } }
    }
}

/// Shows rewards as they are earned, one after another.
struct RewardBanner: View {
    var body: some View {
        let store = RewardStore.shared
        let current = store.announcements.first
        ZStack {
            if let current {
                HStack(spacing: 12) {
                    RewardPicture(category: current.category, level: current.level, size: 48)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Reward earned")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(current.level.rewardColor)
                        Text(current.category.name).font(.headline)
                        Text("All \(current.category.total) paintings · \(current.level.title)")
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    Medal(level: current.level, isEarned: true).font(.title)
                }
                .foregroundStyle(.white)
                .padding(12)
                .background(Color.black.opacity(0.85), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: .black.opacity(0.4), radius: 16, y: 8)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .id(current.id)
                .transition(.move(edge: .top).combined(with: .opacity))
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .allowsHitTesting(false)
        .animation(.spring(duration: 0.4), value: current?.id)
        .task(id: current?.id) {
            guard let current else { return }
            AccessibilityNotification.Announcement("Reward earned: \(current.category.name), \(current.level.title)").post()
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            store.announcementShown()
        }
    }
}

extension Difficulty {
    var rewardColor: Color {
        switch self {
        case .easy: return Color(hex: 0xD08A4E)
        case .normal: return Color(hex: 0xD3DAE0)
        case .hard: return Color(hex: 0xFFC83D)
        }
    }
}
