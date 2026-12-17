import Foundation

/// One day's time-weighted SNR across the finished, scored sessions that started that day.
public struct DayScore: Equatable, Sendable {
    public let day: Date
    public let signalPercent: Int
    public var onTarget: Bool { signalPercent >= SNR.target }
}

public struct WeekSummary: Equatable, Sendable {
    public let signalPercent: Int?
    public let daysOnTarget: Int
    public let daysScored: Int
    public init(signalPercent: Int?, daysOnTarget: Int, daysScored: Int) {
        self.signalPercent = signalPercent; self.daysOnTarget = daysOnTarget; self.daysScored = daysScored
    }
}

public enum SNRHistory {
    /// Scored sessions with their start day; one pass, used by everything below.
    private static func scored(_ sessions: [Session], calendar: Calendar) -> [(day: Date, snr: SNR)] {
        sessions.compactMap { s in SNR(s).map { (calendar.startOfDay(for: s.startedAt), $0) } }
    }

    private static func percent(_ items: [SNR]) -> Int? {
        let duration = items.reduce(0) { $0 + $1.duration }
        guard duration > 0 else { return nil }
        let signal = items.reduce(0) { $0 + $1.signal }
        return Int((100 * signal / duration).rounded())
    }

    public static func dayScores(_ sessions: [Session], calendar: Calendar) -> [Date: DayScore] {
        var byDay: [Date: [SNR]] = [:]
        for item in scored(sessions, calendar: calendar) { byDay[item.day, default: []].append(item.snr) }
        var result: [Date: DayScore] = [:]
        for (day, items) in byDay { if let p = percent(items) { result[day] = DayScore(day: day, signalPercent: p) } }
        return result
    }

    /// Monday of `today`'s week through `today`.
    public static func week(_ sessions: [Session], today: Date, calendar: Calendar) -> WeekSummary {
        var mondayCal = calendar
        mondayCal.firstWeekday = 2
        let monday = mondayCal.dateInterval(of: .weekOfYear, for: today)?.start ?? calendar.startOfDay(for: today)
        let todayStart = calendar.startOfDay(for: today)
        let inWeek = scored(sessions, calendar: calendar).filter { $0.day >= monday && $0.day <= todayStart }
        let days = dayScores(sessions, calendar: calendar).values.filter { $0.day >= monday && $0.day <= todayStart }
        return WeekSummary(signalPercent: percent(inWeek.map(\.snr)),
                           daysOnTarget: days.filter(\.onTarget).count,
                           daysScored: days.count)
    }

    /// `days` entries, oldest first, ending with today; nil where no session was scored.
    public static func curve(_ sessions: [Session], today: Date, days: Int = 14, calendar: Calendar) -> [(day: Date, percent: Int?)] {
        let scores = dayScores(sessions, calendar: calendar)
        let end = calendar.startOfDay(for: today)
        return (0..<days).reversed().compactMap { back in
            guard let day = calendar.date(byAdding: .day, value: -back, to: end) else { return nil }
            let start = calendar.startOfDay(for: day)
            return (start, scores[start]?.signalPercent)
        }
    }

    /// Finished sessions that started on `day`, newest first.
    public static func sessions(on day: Date, in sessions: [Session], calendar: Calendar) -> [Session] {
        let start = calendar.startOfDay(for: day)
        return sessions
            .filter { $0.endedAt != nil && calendar.startOfDay(for: $0.startedAt) == start }
            .sorted { $0.startedAt > $1.startedAt }
    }
}

/// A Monday-first month of day cells, padded with nils to whole weeks.
public struct MonthGrid: Sendable {
    public let monthStart: Date
    public let cells: [Date?]
    private let calendar: Calendar

    public init(month: Date, calendar: Calendar) {
        self.calendar = calendar
        let start = calendar.dateInterval(of: .month, for: month)?.start ?? calendar.startOfDay(for: month)
        monthStart = start
        let lead = (calendar.component(.weekday, from: start) + 5) % 7
        let count = calendar.range(of: .day, in: .month, for: start)?.count ?? 30
        var cells: [Date?] = Array(repeating: nil, count: lead)
        for i in 0..<count { cells.append(calendar.date(byAdding: .day, value: i, to: start)) }
        while cells.count % 7 != 0 { cells.append(nil) }
        self.cells = cells
    }

    private func monthOf(_ date: Date) -> Date { calendar.dateInterval(of: .month, for: date)?.start ?? date }

    public func canGoBack(earliest: Date?) -> Bool {
        guard let earliest else { return false }
        return monthOf(earliest) < monthStart
    }

    public func canGoForward(today: Date) -> Bool { monthStart < monthOf(today) }

    public func shifted(by months: Int) -> MonthGrid {
        MonthGrid(month: calendar.date(byAdding: .month, value: months, to: monthStart) ?? monthStart, calendar: calendar)
    }
}
