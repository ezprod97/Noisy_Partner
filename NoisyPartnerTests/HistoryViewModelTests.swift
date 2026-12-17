import Foundation
import Testing
import NoisyPartnerKit
@testable import NoisyPartner

private let cal: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "America/Chicago")!
    return c
}()
private func d(_ day: Int, _ h: Int = 12, month: Int = 12) -> Date {
    cal.date(from: DateComponents(year: 2026, month: month, day: day, hour: h))!
}
/// 1000 s session with one pickup of `inHand` seconds: noise = inHand + 30.
private func s(_ start: Date, inHand: TimeInterval) -> Session {
    Session(mode: .workStudy, startedAt: start, endedAt: start.addingTimeInterval(1000),
            pickups: [Pickup(at: start.addingTimeInterval(100), returnedAt: start.addingTimeInterval(100 + inHand))])
}
private let today = d(17)

@Test @MainActor func startsOnTodayAndCurrentMonth() {
    let m = HistoryModel(sessions: [], today: today, calendar: cal)
    #expect(m.selectedDay == cal.startOfDay(for: today))
    #expect(m.grid.monthStart == cal.startOfDay(for: d(1)))
    #expect(m.curve.count == 14)
}

@Test @MainActor func cannotSelectFutureDay() {
    let m = HistoryModel(sessions: [], today: today, calendar: cal)
    m.select(d(18))
    #expect(m.selectedDay == cal.startOfDay(for: today))
    m.select(d(10))
    #expect(m.selectedDay == cal.startOfDay(for: d(10)))
}

@Test @MainActor func monthNavigationRespectsLimits() {
    let empty = HistoryModel(sessions: [], today: today, calendar: cal)
    empty.previousMonth()
    #expect(empty.grid.monthStart == cal.startOfDay(for: d(1)))
    empty.nextMonth()
    #expect(empty.grid.monthStart == cal.startOfDay(for: d(1)))

    let m = HistoryModel(sessions: [s(d(3, month: 11), inHand: 50)], today: today, calendar: cal)
    #expect(m.canGoBack)
    m.previousMonth()
    #expect(m.grid.monthStart == cal.startOfDay(for: d(1, month: 11)))
    #expect(!m.canGoBack)
    #expect(m.canGoForward)
}

@Test @MainActor func daySessionsFollowSelection() {
    let a = s(d(10), inHand: 50), b = s(d(17, 9), inHand: 50)
    let m = HistoryModel(sessions: [a, b], today: today, calendar: cal)
    #expect(m.sessionsOnSelectedDay.map(\.id) == [b.id])
    m.select(d(10))
    #expect(m.sessionsOnSelectedDay.map(\.id) == [a.id])
}

@Test @MainActor func weekLineText() {
    let four = (14...17).map { s(d($0, 9), inHand: 110) }                 // each 86
    #expect(HistoryModel(sessions: four, today: today, calendar: cal).weekLine
            == "This week: SNR 86 / 14, above target all 4 days.")
    let three = [s(d(14, 9), inHand: 110), s(d(15, 9), inHand: 110), s(d(16, 9), inHand: 270)]   // 86, 86, 70
    #expect(HistoryModel(sessions: three, today: today, calendar: cal).weekLine
            == "This week: SNR 81 / 19, above target 2 of 3 days.")
    #expect(HistoryModel(sessions: [], today: today, calendar: cal).weekLine
            == "No sessions this week yet. I'm ready when you are.")
}
