import SwiftUI
import UIKit

/// A picture that fits the screen and can be pinched, dragged and double-tapped to
/// zoom, like in Photos. A single tap anywhere calls `onTap`.
struct ZoomableImage: UIViewRepresentable {
    let image: UIImage
    /// Space around the picture while it isn't zoomed in.
    let margin: CGFloat
    let onTap: () -> Void

    func makeUIView(context: Context) -> ZoomableImageView {
        ZoomableImageView(image: image)
    }

    func updateUIView(_ view: ZoomableImageView, context: Context) {
        view.margin = margin
        view.onTap = onTap
    }
}

final class ZoomableImageView: UIScrollView, UIScrollViewDelegate {
    /// How far in the picture zooms, compared with fitting the screen.
    private static let maxMagnification: CGFloat = 8
    private static let doubleTapMagnification: CGFloat = 3

    var onTap: () -> Void = {}
    var margin: CGFloat = 0 {
        didSet { if margin != oldValue { fittedSize = .zero; setNeedsLayout() } }
    }

    private let imageView: UIImageView
    /// The size the picture was last fitted to.
    private var fittedSize: CGSize = .zero

    init(image: UIImage) {
        imageView = UIImageView(image: image)
        super.init(frame: .zero)
        delegate = self
        backgroundColor = .clear
        showsHorizontalScrollIndicator = false
        showsVerticalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never
        decelerationRate = .fast
        addSubview(imageView)
        contentSize = imageView.bounds.size

        imageView.isAccessibilityElement = true
        imageView.accessibilityLabel = "Original painting"
        imageView.accessibilityTraits = .image

        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap))
        doubleTap.numberOfTapsRequired = 2
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        tap.require(toFail: doubleTap)
        addGestureRecognizer(doubleTap)
        addGestureRecognizer(tap)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Fit the picture when it opens and after the device is turned.
        if bounds.size != fittedSize { fit() }
    }

    private func fit() {
        guard let size = imageView.image?.size, size.width > 0, size.height > 0,
              bounds.width > 2 * margin, bounds.height > 2 * margin else { return }
        fittedSize = bounds.size
        let scale = min((bounds.width - 2 * margin) / size.width, (bounds.height - 2 * margin) / size.height)
        minimumZoomScale = scale
        maximumZoomScale = scale * Self.maxMagnification
        zoomScale = scale
        center()
        contentOffset = CGPoint(x: -contentInset.left, y: -contentInset.top)
    }

    /// Keeps the picture in the middle where it is smaller than the screen.
    private func center() {
        let x = max(0, (bounds.width - contentSize.width) / 2)
        let y = max(0, (bounds.height - contentSize.height) / 2)
        contentInset = UIEdgeInsets(top: y, left: x, bottom: y, right: x)
    }

    func viewForZooming(in scrollView: UIScrollView) -> UIView? { imageView }

    func scrollViewDidZoom(_ scrollView: UIScrollView) { center() }

    @objc private func handleTap() { onTap() }

    @objc private func handleDoubleTap(_ recognizer: UITapGestureRecognizer) {
        toggleZoom(around: recognizer.location(in: imageView))
    }

    /// Zooms in around `point` of the picture, or back out if already zoomed in.
    func toggleZoom(around point: CGPoint) {
        guard zoomScale < minimumZoomScale * 1.05 else {
            setZoomScale(minimumZoomScale, animated: true)
            return
        }
        let scale = minimumZoomScale * Self.doubleTapMagnification
        let size = CGSize(width: bounds.width / scale, height: bounds.height / scale)
        zoom(to: CGRect(x: point.x - size.width / 2, y: point.y - size.height / 2,
                        width: size.width, height: size.height), animated: true)
    }
}
