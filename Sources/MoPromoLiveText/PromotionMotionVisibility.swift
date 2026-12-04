#if os(iOS)
import SwiftUI
import UIKit

/// Geometry changes trigger a clipped-window observation; no polling/display link.
@MainActor
struct PromotionMotionVisibility: UIViewRepresentable {
    let globalFrame: CGRect
    let changed: (Bool) -> Void

    func makeUIView(context: Context) -> Probe { Probe() }
    func updateUIView(_ view: Probe, context: Context) {
        view.changed = changed
        view.observe()
    }

    final class Probe: UIView {
        var changed: ((Bool) -> Void)?
        private var last: Bool?
        private var revision = 0

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            isAccessibilityElement = false
            backgroundColor = .clear
        }
        required init?(coder: NSCoder) { return nil }
        override func didMoveToWindow() { super.didMoveToWindow(); observe() }
        override func layoutSubviews() { super.layoutSubviews(); observe() }

        func observe() {
            var visible = false
            if let window, bounds.width > 0, bounds.height > 0 {
                let source = convert(bounds, to: window)
                var intersection = source.intersection(window.bounds)
                var parent: UIView? = self
                while let current = parent {
                    if current.isHidden || current.alpha < 0.01 { intersection = .null; break }
                    if current.clipsToBounds {
                        intersection = intersection.intersection(current.convert(current.bounds, to: window))
                    }
                    parent = current.superview
                }
                visible = !intersection.isNull && intersection.width * intersection.height >= source.width * source.height * 0.7
            }
            guard last != visible else { return }
            last = visible
            revision += 1
            let expected = revision
            let observed = visible
            DispatchQueue.main.async { [weak self] in
                guard let self, self.revision == expected else { return }
                self.changed?(observed)
            }
        }
    }
}
#endif
