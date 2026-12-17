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
    /// How the person felt once the session was over; both optional.
    public private(set) var afterMood: Mood?
    public private(set) var afterNote: String?
    public static let afterNoteLimit = 140

    public init(id: UUID = UUID(), mode: Mode, startedAt: Date, endedAt: Date? = nil, pickups: [Pickup] = [],
                afterMood: Mood? = nil, afterNote: String? = nil) {
        self.id = id; self.mode = mode; self.startedAt = startedAt; self.endedAt = endedAt; self.pickups = pickups
        setAfterFeeling(mood: afterMood, note: afterNote)
    }

    /// Trims the note, caps it at `afterNoteLimit` characters, and treats blank text as no note.
    public mutating func setAfterFeeling(mood: Mood?, note: String?) {
        afterMood = mood
        let trimmed = (note ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        afterNote = trimmed.isEmpty ? nil : String(trimmed.prefix(Self.afterNoteLimit))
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
    func untouchedRanges(now: Date) -> [(from: Date, to: Date)] {
        let end = clamp(now)
        var ranges: [(from: Date, to: Date)] = []
        var from: Date? = startedAt
        for p in pickups {
            if let f = from { ranges.append((f, max(f, p.at))) }
            from = p.returnedAt
        }
        if let f = from { ranges.append((f, max(f, end))) } else { ranges.append((end, end)) }
        return ranges
    }

    private func untouchedSpans(now: Date) -> [TimeInterval] {
        untouchedRanges(now: now).map { $0.to.timeIntervalSince($0.from) }
    }

    public func longestUntouched(now: Date) -> TimeInterval { untouchedSpans(now: now).max() ?? 0 }

    public func currentUntouched(now: Date) -> TimeInterval { untouchedSpans(now: now).last ?? 0 }
}
