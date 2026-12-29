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
    /// Stored on the device, so the filters stay set after leaving a puzzle or the app.
    @State private var filter = PaintingFilter.load()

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
        .onChange(of: filter) { _, newValue in newValue.save() }
        .task { await ImageLibrary.shared.refresh() }
        .task {
            // Sign in to Game Center and sync saved puzzles between devices.
            GameStore.shared.authenticate()
        }
    }
}
