import Foundation
import NoisyPartnerKit
import Observation
import UIKit

@MainActor protocol FeedbackPlaying { func pickup(mode: Mode) }
@MainActor protocol PickupNotifying {
    /// Called on every session start; asks for notification permission the first time.
    func prepare()
    func schedule(after: TimeInterval)
    func cancelAll()
}

/// Turns proximity monitoring and auto-lock prevention on/off for a session.
@MainActor func liveKeepAwake(_ on: Bool) {
    UIDevice.current.isProximityMonitoringEnabled = on
    UIApplication.shared.isIdleTimerDisabled = on
}

@MainActor @Observable final class SessionController {
    enum Phase: Equatable { case idle, waitingFaceDown, faceDown, prompting, summary }

    fileprivate(set) var session: Session?
    fileprivate(set) var phase: Phase = .idle
    private(set) var partnerLine: String = "Phone down. Eyes up."
    private(set) var expression: PartnerExpression = .content
    private(set) var lastSummary: SessionSummary?
    private(set) var closingLine: String = ""

    private let motion: MotionSource
    private let store: SessionStore
    private let feedback: FeedbackPlaying
    private let notifier: PickupNotifying
    private var lines: PartnerLines
    private let now: @MainActor () -> Date
    private let setDeviceKeepAwake: @MainActor (Bool) -> Void
    private var detector = PickupDetector()
    private var lastStreakAnnounced = 0

    init(motion: MotionSource, store: SessionStore, feedback: FeedbackPlaying, notifier: PickupNotifying,
         lines: PartnerLines = PartnerLines(), now: @escaping @MainActor () -> Date = { Date() },
         setDeviceKeepAwake: @escaping @MainActor (Bool) -> Void = liveKeepAwake) {
        self.motion = motion; self.store = store; self.feedback = feedback; self.notifier = notifier
        self.lines = lines; self.now = now; self.setDeviceKeepAwake = setDeviceKeepAwake
    }

    // MARK: Session lifecycle

    func start(mode: Mode) {
        session = Session(mode: mode, startedAt: now())
        detector.reset()
        lastStreakAnnounced = 0
        phase = .waitingFaceDown
        say(.sessionStart(mode))
        setDeviceKeepAwake(true)
        notifier.prepare()
        motion.start { [weak self] in self?.ingest($0) }
    }

    @discardableResult
    func end() -> SessionSummary {
        motion.stop()
        setDeviceKeepAwake(false)
        notifier.cancelAll()
        let endDate = now()
        session?.end(at: endDate)
        let s = session ?? Session(mode: .date, startedAt: endDate)
        try? store.save(s)
        let summary = SessionSummary(s, now: endDate)
        lastSummary = summary
        say(.sessionEnd(summary, s.mode))
        closingLine = lines.closingLine(for: summary)
        phase = .summary
        return summary
    }

    func returnToStart() {
        session = nil
        lastSummary = nil
        phase = .idle
    }

    // MARK: Pickup prompt

    func answer(mood: Mood?, reason: Reason?, note: String?) {
        session?.answerLatest(mood: mood, reason: reason, note: note)
        say(.answered(mood: mood, reason: reason))
    }

    func skip() {
        session?.answerLatest(mood: nil, reason: nil, note: nil)
        say(.skipped)
    }

    /// Reply from the fallback notification: reason (and typed note) only; keeps any mood already given.
    func answerFromNotification(reason: Reason?, note: String?) {
        let mood = session?.pickups.last?.mood
        answer(mood: mood, reason: reason, note: note)
    }

    // MARK: App lifecycle

    func appDidEnterBackground() {
        detector.reset()
        guard phase == .prompting, let last = session?.pickups.last, last.mood == nil, last.reason == nil else { return }
        notifier.schedule(after: 5)
    }

    func appWillEnterForeground() {
        notifier.cancelAll()
    }

    // MARK: Motion

    private func ingest(_ sample: GravitySample) {
        guard session != nil, phase != .summary, phase != .idle else { return }
        let date = Date(timeIntervalSince1970: sample.time)
        switch detector.ingest(sample) {
        case .settledFaceDown:
            if phase == .prompting { putBack(at: date) } else { phase = .faceDown }
        case .pickedUp(let at):
            session?.recordPickup(at: Date(timeIntervalSince1970: at))
            if let mode = session?.mode { feedback.pickup(mode: mode) }
            lastStreakAnnounced = 0
            phase = .prompting
            say(.pickedUp)
        case .putBack(let at):
            putBack(at: Date(timeIntervalSince1970: at))
        case nil:
            break
        }
        announceStreakIfDue(at: date)
    }

    private func putBack(at date: Date) {
        session?.recordPutBack(at: date)
        phase = .faceDown
        say(.putBack)
    }

    private func announceStreakIfDue(at date: Date) {
        guard phase == .faceDown, let s = session else { return }
        let minutes = Int(s.currentUntouched(now: date) / 60)
        guard minutes >= 10, minutes % 10 == 0, minutes != lastStreakAnnounced else { return }
        lastStreakAnnounced = minutes
        say(.longStreak(minutes: minutes))
    }

    fileprivate func say(_ situation: Situation) {
        partnerLine = lines.line(for: situation)
        expression = lines.expression(for: situation)
    }
}

#if DEBUG
extension SessionController {
    /// Debug only: jump to a screen with sample data (launch argument `-demo facedown|pickup|summary`).
    func loadDemo(_ name: String) {
        let start = now().addingTimeInterval(-42 * 60)
        var s = Session(mode: .date, startedAt: start)
        s.recordPickup(at: start.addingTimeInterval(5 * 60)); s.answerLatest(mood: .meh, reason: .bored, note: nil)
        s.recordPutBack(at: start.addingTimeInterval(6 * 60))
        s.recordPickup(at: start.addingTimeInterval(11 * 60)); s.answerLatest(mood: .anxious, reason: .message, note: nil)
        s.recordPutBack(at: start.addingTimeInterval(11.5 * 60))
        session = s
        switch name {
        case "facedown": phase = .faceDown; say(.longStreak(minutes: 30))
        case "pickup": session?.recordPickup(at: now()); phase = .prompting; say(.pickedUp)
        case "summary": end()
        default: break
        }
    }
}
#endif
