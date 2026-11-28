import SceneKit
import SwiftUI
import UIKit

struct GameplayContainerView: UIViewRepresentable {
    @ObservedObject var coordinator: GameCoordinator

    func makeCoordinator() -> TouchCoordinator {
        TouchCoordinator(coordinator: coordinator)
    }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.scene = coordinator.sceneController.scene
        view.delegate = coordinator.sceneController
        view.isPlaying = true
        view.rendersContinuously = true
        view.autoenablesDefaultLighting = false
        view.backgroundColor = UIColor(hex: "#0D1A36")

        let profile = coordinator.store.profile
        view.antialiasingMode = profile.highQualityGraphics ? .multisampling2X : .none
        view.preferredFramesPerSecond = profile.highFrameRateEnabled ? 120 : 60

        let pan = UIPanGestureRecognizer(
            target: context.coordinator,
            action: #selector(TouchCoordinator.handlePan(_:))
        )
        pan.maximumNumberOfTouches = 1
        pan.minimumNumberOfTouches = 1
        view.addGestureRecognizer(pan)

        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        let profile = coordinator.store.profile
        let desiredFPS = profile.highFrameRateEnabled ? 120 : 60
        if uiView.preferredFramesPerSecond != desiredFPS {
            uiView.preferredFramesPerSecond = desiredFPS
        }
        let desiredAA: SCNAntialiasingMode = profile.highQualityGraphics ? .multisampling2X : .none
        if uiView.antialiasingMode != desiredAA {
            uiView.antialiasingMode = desiredAA
        }
    }

    final class TouchCoordinator: NSObject {
        private let coordinator: GameCoordinator
        private var lastTranslationX: CGFloat = 0

        init(coordinator: GameCoordinator) {
            self.coordinator = coordinator
        }

        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            guard let view = gesture.view else { return }
            let width = max(1.0, view.bounds.width)
            switch gesture.state {
            case .began:
                lastTranslationX = 0
            case .changed:
                let tx = gesture.translation(in: view).x
                let dx = tx - lastTranslationX
                lastTranslationX = tx
                let normalized = Float(dx / width)
                Task { @MainActor in
                    coordinator.handleDragDelta(dxNormalized: normalized)
                }
            default:
                lastTranslationX = 0
            }
        }
    }
}
