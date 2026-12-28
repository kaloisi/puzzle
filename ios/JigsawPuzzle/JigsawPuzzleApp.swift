import SwiftUI

@main
struct JigsawPuzzleApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

struct RootView: View {
    @State private var config: GameConfig?
    /// Kept here so the filters are still set after leaving a puzzle.
    @State private var filter = PaintingFilter()

    var body: some View {
        Group {
            if let config {
                PuzzleBoardView(config: config) {
                    self.config = nil
                }
                .id(config.id)
                .transition(.opacity)
            } else {
                StartScreenView(filter: $filter) { newConfig in
                    self.config = newConfig
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: config?.id)
        .preferredColorScheme(.dark)
        .task { await ImageLibrary.shared.refresh() }
        .task {
            // Sign in to Game Center and sync saved puzzles between devices.
            GameStore.shared.authenticate()
        }
    }
}
