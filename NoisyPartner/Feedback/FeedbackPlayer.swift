import AVFoundation
import NoisyPartnerKit
import UIKit

/// Buzz on every pickup; a playful sound too when the mode's setting allows it.
@MainActor final class FeedbackPlayer: FeedbackPlaying {
    private let settings: SoundSettings
    private let haptics = UINotificationFeedbackGenerator()
    private var players: [AVAudioPlayer] = []

    init(settings: SoundSettings = SoundSettings()) {
        self.settings = settings
        // .ambient: mixes with other audio and respects the silent switch.
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
        players = ["huff", "groan", "hey"].compactMap { name in
            Bundle.main.url(forResource: name, withExtension: "caf").flatMap { try? AVAudioPlayer(contentsOf: $0) }
        }
        players.forEach { $0.prepareToPlay() }
    }

    func pickup(mode: Mode) {
        haptics.notificationOccurred(.warning)
        guard settings.setting(for: mode) == .soundAndHaptic, let player = players.randomElement() else { return }
        player.currentTime = 0
        player.play()
    }
}
