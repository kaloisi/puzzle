import Network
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
    @Environment(\.scenePhase) private var scenePhase
    @State private var wasInBackground = false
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
        .task { await catchUpWhenReconnected() }
        .task {
            guard ProcessInfo.processInfo.environment["AUTOSTART"] != nil else { return }
            while ImageLibrary.shared.availableImages?.first == nil { try? await Task.sleep(for: .seconds(1)) }
            config = GameConfig(imageURL: ImageLibrary.shared.availableImages![0], difficulty: .easy)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                wasInBackground = true
            } else if phase == .active, wasInBackground {
                wasInBackground = false
                Task { await GameStore.shared.catchUp() }
            }
        }
    }

    /// Syncs each time the device gets its connection back.
    private func catchUpWhenReconnected() async {
        let monitor = NWPathMonitor()
        var wasConnected = true
        for await path in monitor {
            let isConnected = path.status == .satisfied
            if isConnected, !wasConnected {
                // The first requests on a new connection can still fail.
                try? await Task.sleep(for: .seconds(2))
                await GameStore.shared.catchUp()
            }
            wasConnected = isConnected
        }
    }
}
