import Observation
import SwiftUI
import UIKit

/// View model for one puzzle session: loading, board state, sprites,
/// zoom/pan, timer and gesture handling.
@MainActor
@Observable
final class PuzzleGame {
    enum Phase: Equatable {
        case loading
        case ready
        case failed(String)
    }

    static let minZoom: CGFloat = 0.25
    static let maxZoom: CGFloat = 5
    /// Touch radius of the rotation handle, in screen points.
    static let handleHitRadius: CGFloat = 30
    /// Distance of the rotation handle's center above the sprite's top edge, in board points.
    static let handleOffset: CGFloat = 36
    /// How often an in-progress board is saved while it's open, in seconds.
    static let autosaveInterval: TimeInterval = 60

    let config: GameConfig

    private(set) var phase: Phase = .loading
    private(set) var state: PuzzleState?
    private(set) var sprites: [String: EntitySprite] = [:]
    private(set) var originalImage: UIImage?

    var zoom: CGFloat = 1
    var pan: CGPoint = .zero
    private(set) var isPaused = false
    private(set) var elapsed = 0
    /// Fastest finishing time for this puzzle, from earlier plays (any device).
    private(set) var bestTime: Int?
    /// The original painting is open over the board; the timer waits meanwhile.
    var showOriginal = false
    var multiSelectMode = false
    /// Changed to rebuild the board's touch surface, which resets its gesture recognizers.
    private(set) var gestureSurfaceID = 0

    // MARK: Non-observed working state

    private enum DragMode {
        case pan(startPan: CGPoint)
        case piece(id: String, last: CGPoint, toggleOnTap: Bool)
        case rotate(id: String, startRotation: Double, startAngle: Double)
        case ignored
    }

    @ObservationIgnored private var renderer: SpriteRenderer?
    @ObservationIgnored private var boardSize: CGSize = .zero
    @ObservationIgnored private var displayScale: CGFloat = 2
    @ObservationIgnored private var loadTask: Task<Void, Never>?
    @ObservationIgnored private var dragMode: DragMode?
    @ObservationIgnored private var dragMoved = false
    @ObservationIgnored private var pinchStart: (zoom: CGFloat, pan: CGPoint)?
    @ObservationIgnored private var twistStart: (id: String?, rotation: Double)?
    @ObservationIgnored private let store = GameStore.shared
    /// Board changed (or time passed on a saved game) since the last save.
    @ObservationIgnored private var isDirty = false
    /// A save exists for this puzzle, so elapsed time is worth saving too.
    @ObservationIgnored private var hasSave = false
    /// Kinds of bad gesture value already logged, so a broken gesture doesn't flood the log.
    @ObservationIgnored private var reportedRejections: Set<String> = []

    init(config: GameConfig) {
        self.config = config
    }

    var isPlaying: Bool {
        phase == .ready && !isPaused && !(state?.isCompleted ?? true)
    }

    var isCompleted: Bool { state?.isCompleted ?? false }

    /// The single selected entity, if exactly one is selected.
    var singleSelection: PuzzleEntity? {
        guard let state, state.selectedIDs.count == 1 else { return nil }
        return state.entity(state.selectedIDs[0])
    }

    // MARK: - Loading

    /// Starts loading once the board has a size. Safe to call repeatedly.
    func start(boardSize: CGSize, displayScale: CGFloat) {
        guard loadTask == nil, boardSize.width > 0, boardSize.height > 0 else { return }
        self.boardSize = boardSize
        self.displayScale = displayScale
        begin(fresh: false)
    }

    /// Starts this puzzle over with a new shuffle (keeps the best time).
    func playAgain() {
        loadTask?.cancel()
        loadTask = nil
        cancelGestures()
        dragMode = nil
        state = nil
        sprites = [:]
        renderer = nil
        elapsed = 0
        isPaused = false
        showOriginal = false
        resetZoom()
        begin(fresh: true)
    }

    /// Loads the painting and either resumes the saved game or deals a new one.
    private func begin(fresh: Bool) {
        phase = .loading
        isDirty = false

        let url = config.imageURL
        let pieceCount = config.pieceCount
        let boardSize = self.boardSize
        let key = SavedPuzzle.key(for: config)
        let cachedImage = fresh ? originalImage : nil
        // Render a bit above screen resolution so pieces stay crisp when zoomed in.
        let pixelScale = min(3, max(1, displayScale) * 1.5)

        // Look for a saved game (locally and in Game Center) while the image downloads.
        let savedTask: Task<SavedPuzzle?, Never> = Task { @MainActor in
            if fresh { return nil }
            return await GameStore.shared.load(key: key)
        }

        loadTask = Task { [weak self] in
            do {
                let image: UIImage
                if let cachedImage {
                    image = cachedImage
                } else {
                    let data = try await ImageLibrary.shared.imageData(for: url)
                    guard let decoded = UIImage(data: data), decoded.size.width > 0, decoded.size.height > 0 else {
                        throw URLError(.cannotDecodeContentData)
                    }
                    image = decoded
                }
                let saved = await savedTask.value

                let prepared = await Task.detached(priority: .userInitiated) {
                    Self.prepare(image: image, pieceCount: pieceCount, boardSize: boardSize,
                                 pixelScale: pixelScale, saved: saved)
                }.value

                guard let self, !Task.isCancelled else { return }
                self.originalImage = image
                self.renderer = prepared.renderer
                self.sprites = prepared.sprites
                self.state = prepared.state
                self.hasSave = prepared.restored
                self.elapsed = prepared.restored ? (saved?.elapsed ?? 0) : 0
                self.bestTime = saved?.bestTime ?? self.store.summaries[key]?.bestTime
                // Pieces can be outside the screen; start zoomed out far enough to see them.
                if prepared.restored, !prepared.state.isCompleted,
                   let view = prepared.state.viewFitting(boardSize: boardSize, minZoom: Self.minZoom) {
                    self.zoom = view.zoom
                    self.pan = view.pan
                }
                self.phase = .ready
            } catch {
                guard let self, !Task.isCancelled else { return }
                self.phase = .failed("Failed to load the painting image. Please check your connection and try again.")
            }
        }
    }

    func retry() {
        loadTask?.cancel()
        loadTask = nil
        start(boardSize: boardSize, displayScale: displayScale)
    }

    /// Saves progress and stops loading. Call when leaving the puzzle.
    func close() {
        save(uploadNow: true)
        loadTask?.cancel()
    }

    private struct Prepared: @unchecked Sendable {
        let state: PuzzleState
        let renderer: SpriteRenderer
        let sprites: [String: EntitySprite]
        /// True if `state` came from a saved game.
        let restored: Bool
    }

    nonisolated private static func prepare(
        image: UIImage, pieceCount: Int, boardSize: CGSize, pixelScale: CGFloat, saved: SavedPuzzle?
    ) -> Prepared {
        // A saved game keeps its own grid: the one worked out from the picture's shape can
        // differ when the picture comes in another size, which is rounded differently.
        let layout = if let saved, saved.rows >= 2, saved.cols >= 2,
                        saved.edges.matches(rows: saved.rows, cols: saved.cols) {
            PuzzleGenerator.makeLayout(imageSize: image.size, rows: saved.rows, cols: saved.cols, edges: saved.edges)
        } else {
            PuzzleGenerator.makeLayout(imageSize: image.size, pieceCount: pieceCount)
        }
        var restoredState: PuzzleState?
        if let saved, saved.edges == layout.edges {
            restoredState = PuzzleState(layout: layout, boardSize: boardSize, restoring: saved.entities,
                                        savedBoard: saved.board.map { CGSize(width: $0.width, height: $0.height) })
        }
        let state = restoredState ?? PuzzleState(layout: layout, boardSize: boardSize)
        let renderer = SpriteRenderer(image: image, layout: layout,
                                      scale: state.scale, pixelScale: pixelScale)
        var sprites: [String: EntitySprite] = [:]
        for entity in state.entities {
            sprites[entity.id] = renderer.sprite(for: entity)
        }
        return Prepared(state: state, renderer: renderer, sprites: sprites, restored: restoredState != nil)
    }

    /// Render sprites for newly merged groups and drop sprites of entities that no longer exist.
    /// An entity without a sprite isn't drawn, so `reportMissing` logs any found outside a merge.
    private func refreshSprites(reportMissing: Bool = false) {
        guard let state, let renderer else { return }
        let live = Set(state.entities.map(\.id))
        var updated = sprites.filter { live.contains($0.key) }
        for entity in state.entities where updated[entity.id] == nil {
            if reportMissing {
                Diagnostics.log("Drew \(entity.id) (\(entity.pieceIDs.count) piece(s)), which had no sprite")
            }
            updated[entity.id] = renderer.sprite(for: entity)
        }
        if updated.count != sprites.count || updated.keys.contains(where: { sprites[$0] == nil }) {
            sprites = updated
        }
    }

    // MARK: - Saving

    /// Call after the player changes the board.
    private func boardChanged() {
        isDirty = true
        save(uploadNow: isCompleted)
    }

    /// Saves progress if anything changed. Routine saves are uploaded to Game
    /// Center after a short delay; pass `uploadNow` when leaving or pausing.
    func save(uploadNow: Bool) {
        guard phase == .ready, isDirty, boardSize.width > 0 else { return }
        repairNonFiniteValues()
        guard let state else { return }
        if state.isCompleted {
            bestTime = min(bestTime ?? elapsed, elapsed)
        }
        let puzzle = SavedPuzzle(
            image: config.imageURL.absoluteString,
            difficulty: config.difficulty,
            rows: state.layout.rows,
            cols: state.layout.cols,
            edges: state.layout.edges,
            entities: state.savedEntities(boardSize: boardSize),
            elapsed: elapsed,
            isCompleted: state.isCompleted,
            bestTime: bestTime,
            savedAt: Date(),
            board: SavedBoardSize(width: Double(boardSize.width), height: Double(boardSize.height))
        )
        store.save(puzzle, uploadNow: uploadNow || state.isCompleted)
        isDirty = false
        hasSave = true
    }

    /// NaN or infinite values can't be encoded, so one would make every later save
    /// fail, and a bad pan makes every touch miss every piece. Put them back in range.
    private func repairNonFiniteValues() {
        if !zoom.isFinite || !pan.isFinite {
            Diagnostics.log("Repaired board view: zoom \(zoom), pan \(pan)")
            zoom = 1
            pan = .zero
        }
        // Put repaired pieces where the player is looking.
        let center = boardPoint(fromScreen: CGPoint(x: boardSize.width / 2, y: boardSize.height / 2))
        if let repaired = state?.repairNonFiniteValues(fallback: center), repaired > 0 {
            Diagnostics.log("Repaired \(repaired) piece(s) with a NaN or infinite position or rotation")
        }
    }

    /// Whether `isValid` holds, logging the first bad value of each kind.
    private func accept(_ isValid: Bool, _ kind: String, _ value: @autoclosure () -> String) -> Bool {
        if !isValid, reportedRejections.insert(kind).inserted {
            Diagnostics.log("Ignored \(kind) with a non-finite value: \(value())")
        }
        return isValid
    }

    // MARK: - Timer / pause

    func tick() {
        if isPlaying, !showOriginal {
            elapsed += 1
            if hasSave { isDirty = true }
        }
    }

    func togglePause() {
        guard phase == .ready, !isCompleted else { return }
        isPaused.toggle()
        if isPaused {
            cancelGestures()
            save(uploadNow: true)
        } else {
            resetGestures()
        }
    }

    /// Start gesture handling from scratch, as reopening the board would: forget
    /// any gesture in progress and rebuild the gesture surface.
    private func resetGestures() {
        dragMode = nil
        dragMoved = false
        pinchStart = nil
        twistStart = nil
        repairNonFiniteValues()
        gestureSurfaceID += 1
    }

    /// Pauses and saves, e.g. when the app leaves the foreground.
    func pauseIfPlaying() {
        if isPlaying {
            isPaused = true
            cancelGestures()
        }
        save(uploadNow: true)
    }

    private func cancelGestures() {
        if dragMode != nil { dragMode = .ignored }
        if twistStart != nil { twistStart = (nil, 0) }
    }

    // MARK: - Zoom

    func boardPoint(fromScreen p: CGPoint) -> CGPoint {
        CGPoint(x: (p.x - pan.x) / zoom, y: (p.y - pan.y) / zoom)
    }

    func zoom(by factor: CGFloat) {
        let center = CGPoint(x: boardSize.width / 2, y: boardSize.height / 2)
        setZoom(zoom * factor, around: center, fromZoom: zoom, fromPan: pan)
    }

    func resetZoom() {
        zoom = 1
        pan = .zero
    }

    private func setZoom(_ newZoom: CGFloat, around anchor: CGPoint, fromZoom: CGFloat, fromPan: CGPoint) {
        let clamped = min(Self.maxZoom, max(Self.minZoom, newZoom))
        let k = clamped / fromZoom
        let newPan = anchor - (anchor - fromPan) * k
        guard accept(newPan.isFinite, "zoom pan", "\(newPan)") else { return }
        pan = newPan
        zoom = clamped
    }

    // MARK: - Rotation helpers

    /// Center of the rotation handle for `entity`, in board coordinates.
    func handlePoint(for entity: PuzzleEntity) -> CGPoint? {
        guard let sprite = sprites[entity.id] else { return nil }
        let local = CGPoint(x: 0, y: -Self.handleOffset - sprite.anchor.y)
        return entity.position + local.rotated(byDegrees: entity.rotation)
    }

    /// Rotate the single selected entity to the next/previous multiple of 45 degrees.
    func rotateSelection(clockwise: Bool) {
        guard isPlaying, let entity = singleSelection else { return }
        let step = 45.0
        let target = clockwise
            ? (floor(entity.rotation / step + 1e-9) + 1) * step
            : (ceil(entity.rotation / step - 1e-9) - 1) * step
        state?.setRotation(entity.id, degrees: target)
        finishRotation(entity.id, snapToRightAngle: false)
    }

    private func finishRotation(_ id: String, snapToRightAngle: Bool) {
        if snapToRightAngle { state?.snapRotationToRightAngle(id) }
        state?.trySnap(id)
        refreshSprites()
        boardChanged()
    }

    // MARK: - One-finger drag (select / move / rotate handle / pan)

    /// A new touch sequence started on the board. The drag begins on the first
    /// touch, so any drag, pinch or twist still in progress is left over from a
    /// gesture whose end was never delivered. Finish those now; otherwise a stale
    /// pinch or twist makes `beginDrag` ignore every drag until the board reopens.
    func dragBegan() {
        if dragMode != nil || pinchStart != nil || twistStart != nil {
            Diagnostics.log("Finished gestures left over from a missed end: drag \(dragMode != nil), "
                            + "pinch \(pinchStart != nil), twist \(twistStart != nil)")
        }
        if dragMode != nil { dragEnded() }
        if pinchStart != nil { magnifyEnded() }
        if twistStart != nil { twistEnded() }
        repairNonFiniteValues()
        refreshSprites(reportMissing: true)
    }

    func dragChanged(start: CGPoint, location: CGPoint) {
        guard state != nil,
              accept(start.isFinite && location.isFinite, "drag", "start \(start), location \(location)")
        else { return }
        if dragMode == nil { beginDrag(at: start) }

        let translation = location - start
        if abs(translation.x) > 4 || abs(translation.y) > 4 { dragMoved = true }

        guard let mode = dragMode else { return }
        switch mode {
        case .pan(let startPan):
            let newPan = startPan + translation
            if accept(newPan.isFinite, "pan", "\(newPan)") { pan = newPan }

        case .piece(let id, let last, let toggleOnTap):
            let p = boardPoint(fromScreen: location)
            let delta = p - last
            if hypot(delta.x, delta.y) > max(boardSize.width, boardSize.height) {
                Diagnostics.log("\(id) jumped by \(delta) in one drag update (zoom \(zoom), pan \(pan))")
            }
            dragMode = .piece(id: id, last: p, toggleOnTap: toggleOnTap)
            guard let st = state else { return }
            if st.selectedIDs.count > 1 && st.selectedIDs.contains(id) {
                state?.moveSelected(by: delta)
            } else {
                state?.move(id, by: delta)
            }

        case .rotate(let id, let startRotation, let startAngle):
            guard let entity = state?.entity(id) else { return }
            let angle = angleDegrees(from: entity.position, to: boardPoint(fromScreen: location))
            state?.setRotation(id, degrees: startRotation + angle - startAngle)

        case .ignored:
            break
        }
    }

    func dragEnded() {
        defer {
            dragMode = nil
            dragMoved = false
        }
        guard let mode = dragMode else { return }

        switch mode {
        case .pan:
            if !dragMoved { state?.clearSelection() }

        case .piece(let id, _, let toggleOnTap):
            if toggleOnTap && !dragMoved {
                state?.deselect(id)
            } else if let st = state, st.selectedIDs.count > 1, st.selectedIDs.contains(id) {
                state?.trySnapSelected()
                refreshSprites()
                if dragMoved { boardChanged() }
            } else {
                state?.trySnap(id)
                refreshSprites()
                if dragMoved { boardChanged() }
            }

        case .rotate(let id, _, _):
            finishRotation(id, snapToRightAngle: true)

        case .ignored:
            break
        }
    }

    private func beginDrag(at screenPoint: CGPoint) {
        guard isPlaying, let st = state, pinchStart == nil, twistStart == nil else {
            if isPlaying {
                Diagnostics.log("Ignored a drag during a pinch (\(pinchStart != nil)) or twist (\(twistStart != nil))")
            }
            dragMode = .ignored
            return
        }
        let p = boardPoint(fromScreen: screenPoint)

        // Rotation handle of the single selected entity
        if let entity = singleSelection, let handle = handlePoint(for: entity),
           handle.distance(to: p) <= Self.handleHitRadius / zoom {
            dragMode = .rotate(id: entity.id, startRotation: entity.rotation,
                               startAngle: angleDegrees(from: entity.position, to: p))
            return
        }

        guard let id = st.entityID(at: p) else {
            dragMode = .pan(startPan: pan)
            return
        }

        if multiSelectMode {
            if st.selectedIDs.contains(id) {
                // Tap toggles it off; a drag moves the whole selection.
                dragMode = .piece(id: id, last: p, toggleOnTap: true)
            } else {
                state?.select(id, additive: true)
                dragMode = .piece(id: id, last: p, toggleOnTap: false)
            }
        } else {
            state?.select(id, additive: false)
            dragMode = .piece(id: id, last: p, toggleOnTap: false)
        }
    }

    // MARK: - Two-finger gestures

    /// A new pinch started; drop the start of any pinch whose end was missed.
    func magnifyBegan() {
        pinchStart = nil
    }

    /// A new twist started; finish any twist whose end was missed.
    func twistBegan() {
        if twistStart != nil { twistEnded() }
    }

    func magnifyChanged(magnification: CGFloat, anchor: CGPoint) {
        guard phase == .ready,
              accept(magnification.isFinite && anchor.isFinite, "pinch",
                     "magnification \(magnification), anchor \(anchor)")
        else { return }
        if pinchStart == nil {
            pinchStart = (zoom, pan)
            // A pinch that began as a background pan should not keep panning or deselect.
            if case .pan = dragMode { dragMode = .ignored }
        }
        guard let start = pinchStart else { return }
        setZoom(start.zoom * magnification, around: anchor, fromZoom: start.zoom, fromPan: start.pan)
    }

    func magnifyEnded() {
        pinchStart = nil
    }

    /// Two-finger twist rotates the single selected entity.
    func twistChanged(_ angle: Angle) {
        guard accept(angle.degrees.isFinite, "twist", "\(angle.degrees)") else { return }
        if twistStart == nil {
            if isPlaying, let entity = singleSelection {
                twistStart = (entity.id, entity.rotation)
            } else {
                twistStart = (nil, 0)
            }
        }
        guard let start = twistStart, let id = start.id else { return }
        state?.setRotation(id, degrees: start.rotation + angle.degrees)
    }

    func twistEnded() {
        defer { twistStart = nil }
        guard let id = twistStart?.id else { return }
        finishRotation(id, snapToRightAngle: true)
    }
}
