import Foundation
import SwiftData
import Testing
import NoisyPartnerKit
@testable import NoisyPartner

@MainActor final class FakeMotion: MotionSource {
    var handler: (@MainActor (GravitySample) -> Void)?
    func start(_ handler: @escaping @MainActor (GravitySample) -> Void) { self.handler = handler }
    func stop() { handler = nil }
    /// Pushes z held over [from, to) seconds after `base`, at `hz`.
    func push(_ z: Double, from: Double, to: Double, hz: Double = 10) {
        var t = from
        while t < to - 1e-9 { handler?(GravitySample(z: z, time: base + t)); t += 1 / hz }
    }
}
let base: TimeInterval = 1_800_000_000

@MainActor final class SpyFeedback: FeedbackPlaying { var calls: [Mode] = []; func pickup(mode: Mode) { calls.append(mode) } }
@MainActor final class SpyNotifier: PickupNotifying {
    var scheduled: [TimeInterval] = []; var cancels = 0; var prepared = 0
    func prepare() { prepared += 1 }
    func schedule(after: TimeInterval) { scheduled.append(after) }
    func cancelAll() { cancels += 1 }
}

@MainActor struct Harness {
    let motion = FakeMotion(), feedback = SpyFeedback(), notifier = SpyNotifier()
    let store: SessionStore
    let controller: SessionController
    var keepAwake: KeepAwakeSpy
    init() throws {
        let container = try ModelContainer(for: SessionRecord.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        store = SessionStore(context: ModelContext(container), container: container)
        keepAwake = KeepAwakeSpy()
        let spy = keepAwake
        controller = SessionController(motion: motion, store: store, feedback: feedback, notifier: notifier,
                                       lines: PartnerLines(seed: 1), now: { Date(timeIntervalSince1970: base) },
                                       setDeviceKeepAwake: { spy.calls.append($0) })
    }
}
@MainActor final class KeepAwakeSpy { var calls: [Bool] = [] }

@Test @MainActor func pickupPromptsAndBuzzes() throws {
    let h = try Harness()
    h.controller.start(mode: .date)
    h.motion.push(1.0, from: 0, to: 2)
    h.motion.push(-0.3, from: 2, to: 3.3)
    #expect(h.controller.phase == .prompting)
    #expect(h.feedback.calls == [.date])
    #expect(h.controller.session?.pickups.count == 1)
}

@Test @MainActor func backgroundWhilePromptingSchedulesNotification() throws {
    let h = try Harness()
    h.controller.start(mode: .eating)
    h.motion.push(1.0, from: 0, to: 2); h.motion.push(-0.3, from: 2, to: 3.3)
    h.controller.appDidEnterBackground()
    #expect(h.notifier.scheduled == [5])
}

@Test @MainActor func returningFromBackgroundDoesNotDoubleCount() throws {
    let h = try Harness()
    h.controller.start(mode: .eating)
    h.motion.push(1.0, from: 0, to: 2); h.motion.push(-0.3, from: 2, to: 3.3)
    h.controller.appDidEnterBackground()
    h.controller.appWillEnterForeground()
    h.motion.push(-1.0, from: 20, to: 23)
    #expect(h.controller.session?.pickups.count == 1)
    #expect(h.notifier.cancels == 1)
}

@Test @MainActor func settleAfterForegroundCountsAsPutBack() throws {
    let h = try Harness()
    h.controller.start(mode: .eating)
    h.motion.push(1.0, from: 0, to: 2); h.motion.push(-0.3, from: 2, to: 3.3)
    h.controller.appDidEnterBackground(); h.controller.appWillEnterForeground()
    h.motion.push(1.0, from: 30, to: 31)
    #expect(h.controller.phase == .faceDown)
    #expect(h.controller.session?.pickups.first?.returnedAt != nil)
}

@Test @MainActor func longStreakLineAfterTenMinutes() throws {
    let h = try Harness()
    h.controller.start(mode: .workStudy)
    h.motion.push(1.0, from: 0, to: 601, hz: 1)
    #expect(h.controller.partnerLine.contains("10 minutes"))
}

@Test @MainActor func endSavesAndReleasesKeepAwake() throws {
    let h = try Harness()
    h.controller.start(mode: .cinema)
    h.motion.push(1.0, from: 0, to: 2)
    _ = h.controller.end()
    #expect(h.keepAwake.calls == [true, false])
    #expect(try h.store.all().count == 1)
    #expect(h.controller.phase == .summary)
}

// MARK: Final-review fixes

@MainActor struct ClockHarness {
    let motion = FakeMotion(), feedback = SpyFeedback(), notifier = SpyNotifier()
    let container: ModelContainer
    let store: SessionStore
    let clock: ClockBox
    init(container: ModelContainer? = nil) throws {
        let c = try container ?? ModelContainer(for: SessionRecord.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        self.container = c
        store = SessionStore(context: ModelContext(c), container: c)
        clock = ClockBox()
    }
    func make() -> SessionController {
        let clock = self.clock
        return SessionController(motion: motion, store: store, feedback: feedback, notifier: notifier,
                                 lines: PartnerLines(seed: 1), now: { clock.now }, setDeviceKeepAwake: { _ in })
    }
}
@MainActor final class ClockBox { var now = Date(timeIntervalSince1970: base) }

@Test @MainActor func liftingToEndDoesNotCountAPickup() throws {   // review #1
    let h = try ClockHarness(); let c = h.make()
    c.start(mode: .date)
    h.motion.push(1.0, from: 0, to: 60)
    h.motion.push(-0.3, from: 60, to: 62)
    h.clock.now = Date(timeIntervalSince1970: base + 63)
    let summary = c.end()
    #expect(summary.pickupCount == 0)
}

@Test @MainActor func answeredPickupStillCountsWhenEnding() throws {
    let h = try ClockHarness(); let c = h.make()
    c.start(mode: .date)
    h.motion.push(1.0, from: 0, to: 60); h.motion.push(-0.3, from: 60, to: 62)
    c.answer(mood: .meh, reason: .bored, note: nil)
    h.clock.now = Date(timeIntervalSince1970: base + 63)
    #expect(c.end().pickupCount == 1)
}

@Test @MainActor func backgroundWhileFaceDownCountsAPickup() throws {   // review #2
    let h = try ClockHarness(); let c = h.make()
    c.start(mode: .eating)
    h.motion.push(1.0, from: 0, to: 30)
    h.motion.push(-0.3, from: 30, to: 30.5)   // lifted, then left the app within the 1 s hold
    h.clock.now = Date(timeIntervalSince1970: base + 30.5)
    c.appDidEnterBackground()
    #expect(c.session?.pickups.count == 1)
    #expect(c.phase == .prompting)
    #expect(h.notifier.scheduled == [5])
}

@Test @MainActor func lockingWhileFaceDownIsNotAPickup() throws {   // spike finding 5
    let h = try ClockHarness(); let c = h.make()
    c.start(mode: .eating)
    h.motion.push(1.0, from: 0, to: 30)
    h.clock.now = Date(timeIntervalSince1970: base + 30)
    c.appDidEnterBackground()
    #expect(c.session?.pickups.isEmpty == true)
    #expect(c.phase == .faceDown)
    #expect(h.notifier.scheduled.isEmpty)
}

@Test @MainActor func unlockingAfterFaceDownLockCountsOnePickupAtReturn() throws {   // spike finding 5
    let h = try ClockHarness(); let c = h.make()
    c.start(mode: .eating)
    h.motion.push(1.0, from: 0, to: 30)
    h.clock.now = Date(timeIntervalSince1970: base + 30)
    c.appDidEnterBackground()
    h.clock.now = Date(timeIntervalSince1970: base + 600)
    c.appWillEnterForeground()
    #expect(c.session?.pickups.count == 1)
    #expect(c.session?.pickups.first?.at == Date(timeIntervalSince1970: base + 600))
    #expect(c.phase == .prompting)
    #expect(h.feedback.calls == [.eating])
    c.appWillEnterForeground()   // a second foreground without a lock adds nothing
    #expect(c.session?.pickups.count == 1)
}


@Test @MainActor func pickupIsSavedBeforeSessionEnds() throws {   // review #3
    let h = try ClockHarness(); let c = h.make()
    c.start(mode: .eating)
    h.motion.push(1.0, from: 0, to: 2); h.motion.push(-0.3, from: 2, to: 3.3)
    c.answer(mood: .tired, reason: .message, note: nil)
    let saved = try h.store.all()
    #expect(saved.first?.pickups.first?.reason == .message)
    #expect(saved.first?.endedAt == nil)
}

@Test @MainActor func relaunchResumesRecentUnfinishedSession() throws {   // review #3
    let h = try ClockHarness(); let c = h.make()
    c.start(mode: .eating)
    h.motion.push(1.0, from: 0, to: 2); h.motion.push(-0.3, from: 2, to: 3.3)
    // app killed; a new controller over the same store
    let h2c = h.make()
    h.clock.now = Date(timeIntervalSince1970: base + 120)
    h2c.recoverUnfinishedSession()
    #expect(h2c.session?.pickups.count == 1)
    #expect(h2c.phase == .prompting)
    h2c.answerFromNotification(reason: .bored, note: nil)
    #expect(try h.store.all().first?.pickups.first?.reason == .bored)
}

@Test @MainActor func relaunchEndsStaleUnfinishedSession() throws {
    let h = try ClockHarness(); let c = h.make()
    c.start(mode: .date)
    h.motion.push(1.0, from: 0, to: 2)
    let later = h.make()
    h.clock.now = Date(timeIntervalSince1970: base + 13 * 3600)
    later.recoverUnfinishedSession()
    #expect(later.session == nil && later.phase == .idle)
    #expect(try h.store.all().first?.endedAt != nil)
}

@Test func backgroundAnimationPausesWhileFaceDown() {   // review #4
    #expect(SceneBackground.isPaused(phase: .faceDown, reduceMotion: false))
    #expect(!SceneBackground.isPaused(phase: .waitingFaceDown, reduceMotion: false))   // visible while settling in
    #expect(!SceneBackground.isPaused(phase: .prompting, reduceMotion: false))
    #expect(!SceneBackground.isPaused(phase: .idle, reduceMotion: false))
    #expect(SceneBackground.isPaused(phase: .idle, reduceMotion: true))
}

@Test @MainActor func corruptStoreFallsBackInsteadOfCrashing() throws {   // review #5
    let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let url = dir.appending(path: "NoisyPartner.store")
    try Data("not a database".utf8).write(to: url)
    let container = AppModel.makeContainer(at: url)
    let store = SessionStore(context: ModelContext(container), container: container)
    try store.save(Session(mode: .date, startedAt: Date()))
    #expect(try store.all().count == 1)
}

@Test @MainActor func endHeadlineUsesScore() throws {   // v2 Task 4
    let h = try ClockHarness(); let c = h.make()
    h.clock.now = Date(timeIntervalSince1970: base)
    c.start(mode: .workStudy)
    h.motion.push(1.0, from: 0, to: 300)
    h.motion.push(-0.3, from: 300, to: 330)
    h.motion.push(1.0, from: 330, to: 600)
    h.clock.now = Date(timeIntervalSince1970: base + 600)
    c.end()
    let session = try #require(c.session)
    let snr = try #require(SNR(session))
    #expect(PartnerLines.snrLines(signalPercent: snr.signalPercent).contains(c.partnerLine))
}

@Test @MainActor func endHeadlineFallsBackWhenTooShort() throws {
    let h = try ClockHarness(); let c = h.make()
    h.clock.now = Date(timeIntervalSince1970: base)
    c.start(mode: .workStudy)
    h.motion.push(1.0, from: 0, to: 60)
    h.clock.now = Date(timeIntervalSince1970: base + 60)
    c.end()
    let all = [90, 75, 50].flatMap(PartnerLines.snrLines(signalPercent:))
    #expect(!all.contains(c.partnerLine))
}

@Test @MainActor func endHeadlineMatchesWhatHistoryShows() throws {   // final review #2
    let h = try ClockHarness(); let c = h.make()
    h.clock.now = Date(timeIntervalSince1970: base)
    c.start(mode: .workStudy)
    h.motion.push(1.0, from: 0, to: 300)
    h.motion.push(-0.3, from: 300, to: 330)
    h.motion.push(1.0, from: 330, to: 600)
    h.clock.now = Date(timeIntervalSince1970: base + 600)
    let summary = c.end()
    let s = try #require(c.session)
    let snr = try #require(SNR(s))
    var lines = PartnerLines(seed: PartnerLines.seed(for: s.id))
    #expect(c.partnerLine == lines.line(for: .sessionScored(signalPercent: snr.signalPercent)))
    #expect(c.closingLine == lines.closingLine(for: summary))
}

@Test @MainActor func summaryOffersHistoryAtSessionEnd() throws {   // final review #1
    let s = Session(mode: .date, startedAt: Date(timeIntervalSince1970: base), endedAt: Date(timeIntervalSince1970: base + 600))
    var opened = false
    let view = SummaryView(summary: SessionSummary(s, now: s.endedAt!), session: s, headline: "", closing: "",
                           doneTitle: "New session", onDone: {}, onHistory: { opened = true })
    view.onHistory?()
    #expect(opened)
}

@Test @MainActor func afterFeelingIsSavedWithSession() throws {   // after-session note
    let h = try ClockHarness(); let c = h.make()
    h.clock.now = Date(timeIntervalSince1970: base)
    c.start(mode: .workStudy)
    h.motion.push(1.0, from: 0, to: 300)
    h.clock.now = Date(timeIntervalSince1970: base + 300)
    c.end()
    c.setAfterFeeling(mood: .happy, note: "Finished the chapter")
    let saved = try #require(try h.store.all().first)
    #expect(saved.afterMood == .happy)
    #expect(saved.afterNote == "Finished the chapter")
    #expect(PartnerLines.afterFeelingLines(mood: .happy).contains(c.afterFeelingReply))
}
