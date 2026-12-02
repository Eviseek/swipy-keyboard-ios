import SwiftUI
import UIKit

/// A transparent layer that reports every finger on the keyboard separately.
///
/// UIKit is required here: SwiftUI's `DragGesture` follows one finger at a time, so with
/// two thumbs the second key, which lands before the first one lifts, was lost.
struct TouchSurface: UIViewRepresentable {
    let onTouch: (SurfaceTouch) -> Void

    func makeUIView(context: Context) -> SurfaceView {
        SurfaceView()
    }

    func updateUIView(_ view: SurfaceView, context: Context) {
        // Refreshed on every render, so the handler always sees the current layout.
        view.onTouch = onTouch
    }
}

extension TouchSurface {
    final class SurfaceView: UIView {
        var onTouch: (SurfaceTouch) -> Void = { _ in }

        override init(frame: CGRect) {
            super.init(frame: frame)
            isMultipleTouchEnabled = true
            backgroundColor = .clear
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) {
            nil
        }

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            report(touches, .began)
        }

        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
            report(touches, .moved)
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            report(touches, .ended)
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            report(touches, .cancelled)
        }

        /// Oldest first, so two fingers in one batch keep the order they landed in.
        private func report(_ touches: Set<UITouch>, _ phase: SurfaceTouch.Phase) {
            for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
                onTouch(SurfaceTouch(id: ObjectIdentifier(touch), phase: phase, location: touch.location(in: self)))
            }
        }
    }
}
