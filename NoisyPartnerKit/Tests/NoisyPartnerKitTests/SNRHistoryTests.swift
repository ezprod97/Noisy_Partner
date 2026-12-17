import Foundation
import Testing
@testable import NoisyPartnerKit

private let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "America/Chicago")!
    return c
}()
private func d(_ y: Int, _ m: Int, _ day: Int, _ h: Int = 12, _ min: Int = 0) -> Date {
    cal.date(from: DateComponents(year: y, month: m, day: day, hour: h, minute: min))!
}
/// A finished session; each pickup is (offset, seconds in hand).
private func s(_ start: Date, _ duration: TimeInterval, _ pickups: [(TimeInterval, TimeInterval)] = []) -> Session {
    Session(mode: .workStudy, startedAt: start, endedAt: start.addingTimeInterval(duration),
            pickups: pickups.map { Pickup(at: start.addingTimeInterval($0.0), returnedAt: start.addingTimeInterval($0.0 + $0.1)) })
}

@Test func dayScoreIsTimeWeighted() throws {
    let a = s(d(2026, 12, 10, 10), 2400, [(100, 210)])           // noise 240 → 90
    let b = s(d(2026, 12, 10, 15), 300, [(10, 45), (100, 45)])   // noise 150 → 50
    let scores = SNRHistory.dayScores([a, b], calendar: cal)
    let day = try #require(scores[cal.startOfDay(for: d(2026, 12, 10))])
    #expect(day.signalPercent == 86)
    #expect(day.onTarget)
}

@Test func shortAndUnfinishedSessionsIgnored() {
    let short = s(d(2026, 12, 10, 9), 60)
    let open = Session(mode: .date, startedAt: d(2026, 12, 10, 11))
    #expect(SNRHistory.dayScores([short, open], calendar: cal).isEmpty)
}

@Test func midnightSessionCountsOnStartDay() {
    let late = s(d(2026, 12, 10, 23, 50), 2400)
    let scores = SNRHistory.dayScores([late], calendar: cal)
    #expect(scores.count == 1)
    #expect(scores[cal.startOfDay(for: d(2026, 12, 10))] != nil)
}

@Test func dstDayBucketsCorrectly() throws {
    let dst = s(d(2026, 3, 8, 9), 600)   // DST starts in Chicago on 8 March 2026
    #expect(SNRHistory.dayScores([dst], calendar: cal).keys.first == cal.startOfDay(for: d(2026, 3, 8)))
    let curve = SNRHistory.curve([dst], today: d(2026, 3, 9), calendar: cal)
    #expect(curve.count == 14)
    let entry = try #require(curve.first { $0.day == cal.startOfDay(for: d(2026, 3, 8)) })
    #expect(entry.percent == 100)
    for (a, b) in zip(curve, curve.dropFirst()) { #expect(cal.dateComponents([.day], from: a.day, to: b.day).day == 1) }
}

@Test func weekStartsMonday() {
    let sessions = [
        s(d(2026, 12, 13), 1000, [(10, 150)]),   // Sunday: previous week
        s(d(2026, 12, 14), 1000, [(10, 150)]),   // Monday: noise 180 → 82
        s(d(2026, 12, 16), 1000, [(10, 270)]),   // Wednesday: noise 300 → 70
    ]
    let w = SNRHistory.week(sessions, today: d(2026, 12, 17), calendar: cal)
    #expect(w.daysScored == 2)
    #expect(w.daysOnTarget == 1)
    #expect(w.signalPercent == 76)
}

@Test func emptyWeek() {
    #expect(SNRHistory.week([], today: d(2026, 12, 17), calendar: cal)
            == WeekSummary(signalPercent: nil, daysOnTarget: 0, daysScored: 0))
}

@Test func curveHasFourteenDaysWithGaps() {
    let curve = SNRHistory.curve([s(d(2026, 12, 10), 600), s(d(2026, 12, 17, 9), 600)], today: d(2026, 12, 17), calendar: cal)
    #expect(curve.count == 14)
    #expect(curve.first?.day == cal.startOfDay(for: d(2026, 12, 4)))
    #expect(curve.last?.day == cal.startOfDay(for: d(2026, 12, 17)))
    #expect(curve.filter { $0.percent != nil }.count == 2)
}

@Test func sessionsOnDayNewestFirst() {
    let early = s(d(2026, 12, 10, 8), 600), late = s(d(2026, 12, 10, 20), 600)
    let open = Session(mode: .date, startedAt: d(2026, 12, 10, 21))
    let other = s(d(2026, 12, 11, 8), 600)
    let list = SNRHistory.sessions(on: d(2026, 12, 10), in: [early, other, open, late], calendar: cal)
    #expect(list.map(\.id) == [late.id, early.id])
}

@Test func decemberGrid() {
    let g = MonthGrid(month: d(2026, 12, 10), calendar: cal)
    #expect(g.monthStart == cal.startOfDay(for: d(2026, 12, 1)))
    #expect(g.cells.first! == nil)
    #expect(g.cells[1] == cal.startOfDay(for: d(2026, 12, 1)))
    #expect(g.cells.compactMap { $0 }.count == 31)
    #expect(g.cells.count % 7 == 0)
}

@Test func gridLimits() {
    let g = MonthGrid(month: d(2026, 12, 10), calendar: cal)
    #expect(!g.canGoForward(today: d(2026, 12, 17)))
    #expect(g.shifted(by: -1).canGoForward(today: d(2026, 12, 17)))
    #expect(!g.canGoBack(earliest: nil))
    #expect(g.canGoBack(earliest: d(2026, 11, 3)))
    #expect(!g.shifted(by: -1).canGoBack(earliest: d(2026, 11, 3)))
    #expect(g.shifted(by: -1).monthStart == cal.startOfDay(for: d(2026, 11, 1)))
}

@Test func gridCellsAreStartOfDayWhereDSTStartsAtMidnight() {   // final review
    var santiago = Calendar(identifier: .gregorian)
    santiago.timeZone = TimeZone(identifier: "America/Santiago")!
    for month in 1...12 {
        let g = MonthGrid(month: santiago.date(from: DateComponents(year: 2026, month: month, day: 15, hour: 12))!, calendar: santiago)
        for case let day? in g.cells { #expect(day == santiago.startOfDay(for: day)) }
    }
}
