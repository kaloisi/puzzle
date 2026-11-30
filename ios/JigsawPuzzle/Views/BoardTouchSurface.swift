import SwiftUI
import UIKit

/// The board's touch surface: a one-finger drag, a pinch and a two-finger twist,
/// all at once. SwiftUI's drag, magnify and rotate gestures sometimes stopped
/// delivering touches until the board was rebuilt, so this uses UIKit, which
/// reports the start, end and cancellation of every touch and gesture.
struct BoardTouchSurface: UIViewRepresentable {
    let game: PuzzleGame

    func makeUIView(context: Context) -> TouchSurfaceView {
        let view = TouchSurfaceView()
        view.game = game
        return view
    }

    func updateUIView(_ view: TouchSurfaceView, context: Context) {
        view.game = game
    }
}

final class TouchSurfaceView: UIView, UIGestureRecognizerDelegate {
    var game: PuzzleGame?

    /// The finger that drives the drag: the first one down. Later fingers only pinch or twist.
    private var dragTouch: UITouch?
    private var dragStart: CGPoint = .zero
    private var pinchAnchor: CGPoint = .zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isMultipleTouchEnabled = true

        let pinch = UIPinchGestureRecognizer(target: self, action: #selector(handlePinch))
        let twist = UIRotationGestureRecognizer(target: self, action: #selector(handleTwist))
        for recognizer in [pinch, twist] as [UIGestureRecognizer] {
            recognizer.delegate = self
            // Keep delivering touches to the view so the drag carries on during a pinch or twist.
            recognizer.cancelsTouchesInView = false
            addGestureRecognizer(recognizer)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - One-finger drag

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let current = dragTouch, !(event?.allTouches?.contains(current) ?? false) {
            // UIKit never reported this finger lifting; finish its drag rather than ignore every new touch.
            Diagnostics.log("Finished a drag whose touch end was never delivered")
            endDrag()
        }
        guard dragTouch == nil, let touch = touches.first else { return }
        dragTouch = touch
        dragStart = touch.location(in: self)
        game?.dragBegan()
        game?.dragChanged(start: dragStart, location: dragStart)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = dragTouch, touches.contains(touch) else { return }
        game?.dragChanged(start: dragStart, location: touch.location(in: self))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let touch = dragTouch, touches.contains(touch) { endDrag() }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let touch = dragTouch, touches.contains(touch) { endDrag() }
    }

    private func endDrag() {
        dragTouch = nil
        game?.dragEnded()
    }

    // MARK: - Pinch and twist

    @objc private func handlePinch(_ recognizer: UIPinchGestureRecognizer) {
        switch recognizer.state {
        case .began:
            pinchAnchor = recognizer.location(in: self)
            game?.magnifyBegan()
            game?.magnifyChanged(magnification: recognizer.scale, anchor: pinchAnchor)
        case .changed:
            game?.magnifyChanged(magnification: recognizer.scale, anchor: pinchAnchor)
        case .ended, .cancelled, .failed:
            game?.magnifyEnded()
        default:
            break
        }
    }

    @objc private func handleTwist(_ recognizer: UIRotationGestureRecognizer) {
        switch recognizer.state {
        case .began:
            game?.twistBegan()
            game?.twistChanged(.radians(recognizer.rotation))
        case .changed:
            game?.twistChanged(.radians(recognizer.rotation))
        case .ended, .cancelled, .failed:
            game?.twistEnded()
        default:
            break
        }
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        true
    }
}
