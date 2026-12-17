import Foundation
import NoisyPartnerKit
import Observation

/// Everything the History screen shows, computed once from the saved sessions.
@MainActor @Observable final class HistoryModel {
    let today: Date
    let dayScores: [Date: DayScore]
    let curve: [(day: Date, percent: Int?)]
    let week: WeekSummary
    private(set) var grid: MonthGrid
    private(set) var selectedDay: Date
    private var sessions: [Session]
    private let earliest: Date?
    private let calendar: Calendar

    init(sessions: [Session], today: Date, calendar: Calendar) {
        self.sessions = sessions
        self.today = today
        self.calendar = calendar
        dayScores = SNRHistory.dayScores(sessions, calendar: calendar)
        curve = SNRHistory.curve(sessions, today: today, calendar: calendar)
        week = SNRHistory.week(sessions, today: today, calendar: calendar)
        earliest = sessions.map(\.startedAt).min()
        grid = MonthGrid(month: today, calendar: calendar)
        selectedDay = calendar.startOfDay(for: today)
    }

    var canGoBack: Bool { grid.canGoBack(earliest: earliest) }
    var canGoForward: Bool { grid.canGoForward(today: today) }
    func previousMonth() { if canGoBack { grid = grid.shifted(by: -1) } }
    func nextMonth() { if canGoForward { grid = grid.shifted(by: 1) } }

    func isFuture(_ day: Date) -> Bool { calendar.startOfDay(for: day) > calendar.startOfDay(for: today) }
    func isToday(_ day: Date) -> Bool { calendar.isDate(day, inSameDayAs: today) }

    /// Future days are ignored.
    func select(_ day: Date) {
        guard !isFuture(day) else { return }
        selectedDay = calendar.startOfDay(for: day)
    }

    /// Replaces a session after its after-session note was edited (scores don't change).
    func update(_ s: Session) {
        if let i = sessions.firstIndex(where: { $0.id == s.id }) { sessions[i] = s }
    }

    var sessionsOnSelectedDay: [Session] { SNRHistory.sessions(on: selectedDay, in: sessions, calendar: calendar) }

    var weekLine: String {
        guard let p = week.signalPercent, week.daysScored > 0 else { return "No sessions this week yet. I'm ready when you are." }
        let n = week.daysScored, k = week.daysOnTarget
        let tail: String
        if k == n { tail = n == 1 ? "on target." : "above target all \(n) days." }
        else { tail = "above target \(k) of \(n) day\(n == 1 ? "" : "s")." }
        return "This week: SNR \(p) / \(100 - p), \(tail)"
    }
}
