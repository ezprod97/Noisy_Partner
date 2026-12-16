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
