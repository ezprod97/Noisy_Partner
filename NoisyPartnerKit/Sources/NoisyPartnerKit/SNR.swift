import Foundation

/// Signal-to-noise for one finished session: noise = time in hand + a refocus cost per pickup.
public struct SNR: Equatable, Sendable {
    public static let target = 80
    public static let minimumDuration: TimeInterval = 120
    public static let refocusCost: TimeInterval = 30

    public let duration: TimeInterval
    public let inHand: TimeInterval
    public let pickups: Int

    public var noise: TimeInterval { min(duration, inHand + Self.refocusCost * Double(pickups)) }
    public var signal: TimeInterval { duration - noise }
    public var signalPercent: Int { Int((100 * signal / duration).rounded()) }
    public var noisePercent: Int { 100 - signalPercent }
    public var onTarget: Bool { signalPercent >= Self.target }
    public var label: String { "\(signalPercent) / \(noisePercent)" }

    /// Nil for an unfinished session or one shorter than `minimumDuration`.
    public init?(_ session: Session) {
        guard let end = session.endedAt else { return nil }
        let duration = end.timeIntervalSince(session.startedAt)
        guard duration >= Self.minimumDuration else { return nil }
        self.duration = duration
        pickups = session.pickups.count
        inHand = session.pickups.reduce(0) { sum, p in
            let from = max(p.at, session.startedAt)
            let to = min(p.returnedAt ?? end, end)
            return sum + max(0, to.timeIntervalSince(from))
        }
    }
}

/// Where a pickup falls on a session, as fractions 0…1 of its length.
public struct NoiseMark: Equatable, Sendable {
    public let start: Double
    public let end: Double
    public static let minimumWidth = 0.025
}

extension Session {
    /// One mark per pickup, widened to at least `NoiseMark.minimumWidth` and kept inside 0…1.
    public func noiseMarks() -> [NoiseMark] {
        guard let end = endedAt else { return [] }
        let duration = end.timeIntervalSince(startedAt)
        guard duration > 0 else { return [] }
        let w = NoiseMark.minimumWidth
        return pickups.map { p in
            var s = min(1, max(0, p.at.timeIntervalSince(startedAt) / duration))
            var e = min(1, max(s, min(p.returnedAt ?? end, end).timeIntervalSince(startedAt) / duration))
            if e - s < w { e = s + w }
            if e > 1 { e = 1; s = max(0, 1 - max(w, e - s)) }
            return NoiseMark(start: s, end: e)
        }
    }

    /// Offsets from `startedAt` of the longest untouched span; nil while unfinished.
    public func longestStretch() -> (from: TimeInterval, to: TimeInterval)? {
        guard let end = endedAt else { return nil }
        guard let r = untouchedRanges(now: end).max(by: {
            $0.to.timeIntervalSince($0.from) < $1.to.timeIntervalSince($1.from)
        }) else { return nil }
        return (r.from.timeIntervalSince(startedAt), r.to.timeIntervalSince(startedAt))
    }
}

extension SNR {
    /// The plain-language explanation shown behind the ⓘ button, built from the real constants.
    public static var explainer: [(title: String, body: String)] {
        let refocus = Int(refocusCost), minMinutes = Int(minimumDuration / 60)
        return [
            ("Signal and noise",
             "Signal is the time your phone stayed down. Noise is the time it spent in your hand."),
            ("Every pickup costs a little more",
             "Each pickup adds \(refocus) s of noise on top, because it takes a moment to get your focus back after even a quick glance."),
            ("Reading your score",
             "87 / 13 means 87% of the session was signal and 13% was noise. Higher first number, cleaner session."),
            ("The target: \(target) / \(100 - target)",
             "Aim for \(target) / \(100 - target) or better: most of your time on what matters, a little room for real life. It's the dashed line on your charts."),
            ("Days and short sessions",
             "Sessions under \(minMinutes) minutes don't get a score. A day's score weighs each session by its length, so one long, focused session counts more than a quick slip."),
        ]
    }
}
