import Foundation

public struct Pickup: Codable, Equatable, Sendable {
    public var at: Date
    public var returnedAt: Date?
    public var mood: Mood?
    public var reason: Reason?
    public var note: String?

    public init(at: Date, returnedAt: Date? = nil, mood: Mood? = nil, reason: Reason? = nil, note: String? = nil) {
        self.at = at; self.returnedAt = returnedAt; self.mood = mood; self.reason = reason; self.note = note
    }
}

public struct Session: Codable, Equatable, Sendable, Identifiable {
    public let id: UUID
    public let mode: Mode
    public let startedAt: Date
    public var endedAt: Date?
    public var pickups: [Pickup]

    public init(id: UUID = UUID(), mode: Mode, startedAt: Date, endedAt: Date? = nil, pickups: [Pickup] = []) {
        self.id = id; self.mode = mode; self.startedAt = startedAt; self.endedAt = endedAt; self.pickups = pickups
    }

    public mutating func recordPickup(at date: Date) {
        pickups.append(Pickup(at: date))
    }

    public mutating func recordPutBack(at date: Date) {
        guard let i = pickups.indices.last, pickups[i].returnedAt == nil else { return }
        pickups[i].returnedAt = date
    }

    public mutating func answerLatest(mood: Mood?, reason: Reason?, note: String?) {
        guard let i = pickups.indices.last else { return }
        pickups[i].mood = mood
        pickups[i].reason = reason
        pickups[i].note = note
    }

    public mutating func end(at date: Date) {
        if let i = pickups.indices.last, pickups[i].returnedAt == nil { pickups[i].returnedAt = date }
        endedAt = date
    }

    private func clamp(_ now: Date) -> Date { endedAt.map { min($0, now) } ?? now }

    public func duration(now: Date) -> TimeInterval {
        max(0, clamp(now).timeIntervalSince(startedAt))
    }

    /// Spans when the phone lay untouched: start→first pickup, each return→next pickup, last return→end/now.
    private func untouchedSpans(now: Date) -> [TimeInterval] {
        let end = clamp(now)
        var spans: [TimeInterval] = []
        var from: Date? = startedAt
        for p in pickups {
            if let f = from { spans.append(max(0, p.at.timeIntervalSince(f))) }
            from = p.returnedAt
        }
        if let f = from { spans.append(max(0, end.timeIntervalSince(f))) } else { spans.append(0) }
        return spans
    }

    public func longestUntouched(now: Date) -> TimeInterval { untouchedSpans(now: now).max() ?? 0 }

    public func currentUntouched(now: Date) -> TimeInterval { untouchedSpans(now: now).last ?? 0 }
}
