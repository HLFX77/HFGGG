import CoreHaptics
import UIKit

final class HapticManager {
    static let shared = HapticManager()

    var hapticsEnabled: Bool = true
    private var engine: CHHapticEngine?

    private let lightGen = UIImpactFeedbackGenerator(style: .light)
    private let mediumGen = UIImpactFeedbackGenerator(style: .medium)
    private let heavyGen = UIImpactFeedbackGenerator(style: .heavy)
    private let notifyGen = UINotificationFeedbackGenerator()

    private init() {
        prepareEngine()
        lightGen.prepare()
        mediumGen.prepare()
        heavyGen.prepare()
        notifyGen.prepare()
    }

    private func prepareEngine() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            engine = try CHHapticEngine()
            engine?.isAutoShutdownEnabled = true
            try engine?.start()
        } catch {
            engine = nil
        }
    }

    func playCoin() {
        guard hapticsEnabled else { return }
        lightGen.impactOccurred(intensity: 0.55)
    }

    func playGate(positive: Bool) {
        guard hapticsEnabled else { return }
        if positive {
            mediumGen.impactOccurred(intensity: 0.85)
        } else {
            notifyGen.notificationOccurred(.warning)
        }
    }

    func playClashTick() {
        guard hapticsEnabled else { return }
        lightGen.impactOccurred(intensity: 0.45)
    }

    func playBossSlam() {
        guard hapticsEnabled else { return }
        heavyGen.impactOccurred(intensity: 1.0)
        if CHHapticEngine.capabilitiesForHardware().supportsHaptics {
            try? engine?.start()
            let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
            let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0)
            let event = CHHapticEvent(eventType: .hapticTransient, parameters: [intensity, sharpness], relativeTime: 0)
            if let pattern = try? CHHapticPattern(events: [event], parameters: []),
               let player = try? engine?.makePlayer(with: pattern) {
                try? player.start(atTime: 0)
            }
        }
    }

    func playVictory() {
        guard hapticsEnabled else { return }
        notifyGen.notificationOccurred(.success)
    }

    func playDefeat() {
        guard hapticsEnabled else { return }
        notifyGen.notificationOccurred(.error)
    }

    func playButton() {
        guard hapticsEnabled else { return }
        lightGen.impactOccurred(intensity: 0.65)
    }
}
