import Foundation
import Testing
@testable import NoisyPartnerKit

private let base = Date(timeIntervalSince1970: 1_800_000_000)
private func at(_ minutes: Double) -> Date { base.addingTimeInterval(minutes * 60) }

@Test func longestUntouchedAcrossPickups() {
    var s = Session(mode: .eating, startedAt: at(0))
    s.recordPickup(at: at(31)); s.recordPutBack(at: at(32))
    s.recordPickup(at: at(70)); s.recordPutBack(at: at(71))
    s.end(at: at(72))
    #expect(s.longestUntouched(now: at(72)) == 38 * 60)
    #expect(SessionSummary(s, now: at(72)).pickupCount == 2)
}

@Test func allSkippedPickupsSummarise() {
    var s = Session(mode: .date, startedAt: at(0))
    for m in [5.0, 10, 15] {
        s.recordPickup(at: at(m))
        s.answerLatest(mood: nil, reason: nil, note: nil)
        s.recordPutBack(at: at(m + 1))
    }
    let sum = SessionSummary(s, now: at(20))
    #expect(sum.skippedMood == 3 && sum.skippedReason == 3)
    #expect(sum.topMood == nil && sum.moodCounts.isEmpty)
}

@Test func breakdownMatchesMockup() {
    var s = Session(mode: .date, startedAt: at(0))
    for (m, mood, reason) in [(5.0, Mood.meh, Reason.bored), (10, .meh, .bored), (15, .anxious, .message)] {
        s.recordPickup(at: at(m))
        s.answerLatest(mood: mood, reason: reason, note: nil)
        s.recordPutBack(at: at(m + 1))
    }
    let sum = SessionSummary(s, now: at(20))
    #expect(sum.topMood == .meh && sum.topReason == .bored)
    #expect(sum.reasonCounts.map(\.1) == [2, 1])
}

@Test func longSessionAcrossMidnight() {
    var cal = Calendar(identifier: .gregorian); cal.timeZone = .gmt
    let start = cal.date(from: DateComponents(year: 2026, month: 12, day: 16, hour: 23, minute: 10))!
    let now = cal.date(from: DateComponents(year: 2026, month: 12, day: 17, hour: 1, minute: 40))!
    let s = Session(mode: .workStudy, startedAt: start)
    #expect(s.duration(now: now) == 150 * 60)
    #expect(s.currentUntouched(now: now) == 150 * 60)
}

@Test func phoneStillUpCountsNoUntouchedTime() {
    var s = Session(mode: .date, startedAt: at(0))
    s.recordPickup(at: at(10))
    #expect(s.currentUntouched(now: at(15)) == 0)
}
