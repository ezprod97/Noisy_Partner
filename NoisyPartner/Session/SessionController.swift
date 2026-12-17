import Foundation
import NoisyPartnerKit
import Observation
import OSLog
import UIKit

private let log = Logger(subsystem: "app.noisypartner", category: "session")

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
    /// The partner's reply to the after-session note; empty until a mood or note is set.
    private(set) var afterFeelingReply: String = ""

    private let motion: MotionSource
    private let store: SessionStore
    private let feedback: FeedbackPlaying
    private let notifier: PickupNotifying
    private var lines: PartnerLines
    private let now: @MainActor () -> Date
    private let setDeviceKeepAwake: @MainActor (Bool) -> Void
    private var detector = PickupDetector()
    private var lastStreakAnnounced = 0
    /// Last raw gravity z, to tell a lock (phone still face down) from leaving the app after a lift.
    private var lastZ: Double?
    /// Locked while lying face down: the unlock on return is the pickup.
    private var lockedFaceDown = false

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
        lastZ = nil; lockedFaceDown = false
        phase = .waitingFaceDown
        say(.sessionStart(mode))
        setDeviceKeepAwake(true)
        notifier.prepare()
        motion.start { [weak self] in self?.ingest($0) }
        persist()
    }

    /// At launch: resume a session the app was killed during, or close it if it is stale (> 12 h idle).
    func recoverUnfinishedSession() {
        guard session == nil,
              let s = (try? store.all())?.first(where: { $0.endedAt == nil }) else { return }
        let last = s.pickups.last
        let lastActivity = [s.startedAt, last?.at, last?.returnedAt].compactMap { $0 }.max() ?? s.startedAt
        if now().timeIntervalSince(lastActivity) > 12 * 3600 {
            var closed = s
            closed.end(at: lastActivity)
            save(closed)
            return
        }
        session = s
        detector.reset()
        lastStreakAnnounced = 0
        if let last, last.returnedAt == nil {
            phase = .prompting
            say(.pickedUp)
        } else {
            phase = .waitingFaceDown
            say(.sessionStart(s.mode))
        }
        setDeviceKeepAwake(true)
        motion.start { [weak self] in self?.ingest($0) }
    }

    @discardableResult
    func end() -> SessionSummary {
        motion.stop()
        setDeviceKeepAwake(false)
        notifier.cancelAll()
        let endDate = now()
        // Lifting the phone to reach "End session" is not a pickup.
        if let last = session?.pickups.last, last.returnedAt == nil, last.mood == nil, last.reason == nil,
           last.note == nil, endDate.timeIntervalSince(last.at) <= 10 {
            session?.pickups.removeLast()
        }
        session?.end(at: endDate)
        let s = session ?? Session(mode: .date, startedAt: endDate)
        save(s)
        let summary = SessionSummary(s, now: endDate)
        lastSummary = summary
        // Seeded by session id, so History shows the same headline and closing later.
        var sessionLines = PartnerLines(seed: PartnerLines.seed(for: s.id))
        let situation: Situation = SNR(s).map { .sessionScored(signalPercent: $0.signalPercent) } ?? .sessionEnd(summary, s.mode)
        partnerLine = sessionLines.line(for: situation)
        expression = sessionLines.expression(for: situation)
        closingLine = sessionLines.closingLine(for: summary)
        phase = .summary
        return summary
    }

    /// Saves how the person feels after the session (both optional) and sets the partner's reply.
    func setAfterFeeling(mood: Mood?, note: String?) {
        guard var s = session else { return }
        s.setAfterFeeling(mood: mood, note: note)
        session = s
        afterFeelingReply = AfterFeelingCard.reply(for: s)
        persist()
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
        persist()
    }

    func skip() {
        session?.answerLatest(mood: nil, reason: nil, note: nil)
        say(.skipped)
        persist()
    }

    /// Reply from the fallback notification: reason (and typed note) only; keeps any mood already given.
    func answerFromNotification(reason: Reason?, note: String?) {
        let mood = session?.pickups.last?.mood
        answer(mood: mood, reason: reason, note: note)
    }

    // MARK: App lifecycle

    func appDidEnterBackground() {
        detector.reset()
        // Still face down: nobody can be looking at the screen, so this is a lock, not a pickup.
        // Core Motion stops while locked; the unlock on return is counted then.
        if phase == .faceDown, let z = lastZ, z >= detector.faceDownZ {
            lockedFaceDown = true
            return
        }
        // Left the app after lifting (within the 1 s hold): that is a pickup too.
        if phase == .faceDown {
            session?.recordPickup(at: now())
            phase = .prompting
            say(.pickedUp)
            persist()
        }
        guard phase == .prompting, let last = session?.pickups.last, last.mood == nil, last.reason == nil else { return }
        notifier.schedule(after: 5)
    }

    func appWillEnterForeground() {
        notifier.cancelAll()
        guard lockedFaceDown else { return }
        lockedFaceDown = false
        guard phase == .faceDown else { return }
        session?.recordPickup(at: now())
        persist()
        if let mode = session?.mode { feedback.pickup(mode: mode) }
        lastStreakAnnounced = 0
        phase = .prompting
        say(.pickedUp)
    }

    // MARK: Motion

    private func ingest(_ sample: GravitySample) {
        guard session != nil, phase != .summary, phase != .idle else { return }
        let date = Date(timeIntervalSince1970: sample.time)
        lastZ = sample.z
        switch detector.ingest(sample) {
        case .settledFaceDown:
            if phase == .prompting { putBack(at: date) } else { phase = .faceDown }
        case .pickedUp(let at):
            session?.recordPickup(at: Date(timeIntervalSince1970: at))
            persist()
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
        persist()
    }

    private func announceStreakIfDue(at date: Date) {
        guard phase == .faceDown, let s = session else { return }
        let minutes = Int(s.currentUntouched(now: date) / 60)
        guard minutes >= 10, minutes % 10 == 0, minutes != lastStreakAnnounced else { return }
        lastStreakAnnounced = minutes
        say(.longStreak(minutes: minutes))
    }

    private func persist() { if let session { save(session) } }

    private func save(_ s: Session) {
        do { try store.save(s) } catch { log.error("Saving session failed: \(error.localizedDescription)") }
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
        case "history":
            // 14 days of sample sessions ending today, a few days skipped.
            session = nil
            let day: TimeInterval = 86_400
            for back in 0..<14 where ![2, 5, 9].contains(back) {
                let start = now().addingTimeInterval(-Double(back) * day - 3 * 3600)
                var d = Session(mode: back % 2 == 0 ? .workStudy : .eating, startedAt: start)
                for k in 0..<(back % 4 + 1) {
                    let at = start.addingTimeInterval(Double(k + 1) * 420)
                    d.recordPickup(at: at); d.answerLatest(mood: .meh, reason: .message, note: nil)
                    d.recordPutBack(at: at.addingTimeInterval(Double(20 + back * 9)))
                }
                d.end(at: start.addingTimeInterval(40 * 60))
                save(d)
            }
        default: break
        }
    }
}
#endif
