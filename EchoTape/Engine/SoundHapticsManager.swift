import AudioToolbox
import UIKit

@MainActor
final class SoundHapticsManager {
    static let shared = SoundHapticsManager()

    var hapticsEnabled: Bool = true
    var soundEnabled: Bool = true

    private init() {}

    func deckClick(heavy: Bool = false) {
        if hapticsEnabled {
            let style: UIImpactFeedbackGenerator.FeedbackStyle = heavy ? .medium : .light
            let generator = UIImpactFeedbackGenerator(style: style)
            generator.prepare()
            generator.impactOccurred()
        }
        if soundEnabled {
            // Subtle iOS system mechanical key/tock feedback
            let soundID: SystemSoundID = heavy ? 1105 : 1104
            AudioServicesPlaySystemSound(soundID)
        }
    }

    func selectionTick() {
        if hapticsEnabled {
            let generator = UISelectionFeedbackGenerator()
            generator.prepare()
            generator.selectionChanged()
        }
    }

    func notifySuccess() {
        if hapticsEnabled {
            let generator = UINotificationFeedbackGenerator()
            generator.prepare()
            generator.notificationOccurred(.success)
        }
        if soundEnabled {
            AudioServicesPlaySystemSound(1113)
        }
    }

    func notifySoftWarning() {
        if hapticsEnabled {
            let generator = UINotificationFeedbackGenerator()
            generator.prepare()
            generator.notificationOccurred(.warning)
        }
    }
}
