import GameKit
import SwiftUI

struct StartScreenView: View {
    var onStart: (GameConfig) -> Void

    @State private var difficulty: Difficulty = .normal
    @State private var date: Date = Calendar.current.startOfDay(for: Date())
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    private let store = GameStore.shared

    private var isCompact: Bool { horizontalSizeClass == .compact }

    private func summary(for difficulty: Difficulty) -> SavedPuzzle.Summary? {
        store.summary(for: GameConfig(date: date, difficulty: difficulty))
    }

    private var dateRange: ClosedRange<Date> {
        let today = Calendar.current.startOfDay(for: Date())
        let first = GameConfig.firstPuzzleDate
        return first...max(first, today)
    }

    var body: some View {
        ZStack {
            BoardBackground()

            GeometryReader { geo in
                ScrollView {
                    card
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: geo.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .onAppear {
            // Game Center button (profile, friends); only shown when signed in.
            GKAccessPoint.shared.location = .topLeading
            GKAccessPoint.shared.isActive = true
        }
        .onDisappear {
            GKAccessPoint.shared.isActive = false
        }
    }

    private var card: some View {
        VStack(spacing: 28) {
            Text("Jigsaw Puzzle")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(.white)

            VStack(alignment: .leading, spacing: 8) {
                sectionLabel("Difficulty")
                difficultyPicker
            }

            VStack(alignment: .leading, spacing: 8) {
                sectionLabel("Select a date")
                datePicker
            }

            VStack(spacing: 10) {
                if let status = statusText {
                    Text(status)
                        .font(.system(size: 14))
                        .foregroundStyle(.white.opacity(0.7))
                }
                Button {
                    onStart(GameConfig(date: date, difficulty: difficulty))
                } label: {
                    Text(startTitle).frame(maxWidth: .infinity)
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(.horizontal, isCompact ? 20 : 40)
        .padding(.vertical, isCompact ? 24 : 36)
        .frame(maxWidth: 460)
        .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.4), radius: 30, y: 20)
        .padding(isCompact ? 16 : 24)
    }

    /// The full calendar does not fit an iPhone card, so iPhone uses the compact
    /// picker that opens the calendar in a popover.
    @ViewBuilder
    private var datePicker: some View {
        if isCompact {
            HStack {
                Text("Puzzle date")
                    .foregroundStyle(.white)
                Spacer()
                DatePicker("Puzzle date", selection: $date, in: dateRange, displayedComponents: .date)
                    .datePickerStyle(.compact)
                    .labelsHidden()
                    .tint(.puzzleAccent)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.07),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        } else {
            DatePicker("Puzzle date", selection: $date, in: dateRange, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .tint(.puzzleAccent)
                .padding(12)
                .background(Color.white.opacity(0.07),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private var startTitle: String {
        guard let saved = summary(for: difficulty) else { return "Start" }
        return saved.isCompleted ? "View" : "Resume"
    }

    private var statusText: String? {
        guard let saved = summary(for: difficulty) else { return nil }
        if saved.isCompleted {
            let best = saved.bestTime ?? saved.elapsed
            return "Completed in \(formatTime(saved.elapsed))" + (best < saved.elapsed ? " · best \(formatTime(best))" : "")
        }
        return "In progress · \(formatTime(saved.elapsed))"
    }

    private var difficultyPicker: some View {
        HStack(spacing: 4) {
            ForEach(Difficulty.allCases) { d in
                let isSelected = d == difficulty
                Button {
                    difficulty = d
                } label: {
                    VStack(spacing: 2) {
                        Text(d.title)
                            .font(.system(size: 16, weight: isSelected ? .bold : .medium))
                        HStack(spacing: 3) {
                            if let saved = summary(for: d) {
                                Image(systemName: saved.isCompleted ? "checkmark.circle.fill" : "circle.lefthalf.filled")
                                    .accessibilityLabel(saved.isCompleted ? "Completed" : "In progress")
                            }
                            Text("\(d.pieceCount) pcs")
                        }
                        .font(.system(size: 12))
                        .opacity(0.6)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(isSelected ? Color.white : Color.white.opacity(0.6))
                    .background(isSelected ? Color.puzzleAccent : Color.clear,
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .animation(.easeOut(duration: 0.15), value: difficulty)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 12))
            .tracking(1)
            .foregroundStyle(.white.opacity(0.6))
    }
}

#Preview {
    StartScreenView { _ in }
}
