import Foundation

public struct SessionSummary: Sendable {
    public let mode: Mode
    public let duration: TimeInterval
    public let pickupCount: Int
    public let longestUntouched: TimeInterval
    /// Sorted by count descending, then by `Mood.allCases` order; zero counts omitted.
    public let moodCounts: [(Mood, Int)]
    public let reasonCounts: [(Reason, Int)]
    public let skippedMood: Int
    public let skippedReason: Int
    public var topMood: Mood? { moodCounts.first?.0 }
    public var topReason: Reason? { reasonCounts.first?.0 }

    public init(_ s: Session, now: Date) {
        mode = s.mode
        duration = s.duration(now: now)
        pickupCount = s.pickups.count
        longestUntouched = s.longestUntouched(now: now)
        moodCounts = Self.counts(s.pickups.compactMap(\.mood))
        reasonCounts = Self.counts(s.pickups.compactMap(\.reason))
        skippedMood = s.pickups.filter { $0.mood == nil }.count
        skippedReason = s.pickups.filter { $0.reason == nil }.count
    }

    private static func counts<T: CaseIterable & Equatable>(_ xs: [T]) -> [(T, Int)] {
        var result: [(T, Int)] = []
        for c in T.allCases {
            let n = xs.filter { $0 == c }.count
            if n > 0 { result.append((c, n)) }
        }
        // Stable sort: ties keep allCases order.
        var sorted: [(T, Int)] = []
        for item in result {
            let i = sorted.firstIndex { $0.1 < item.1 } ?? sorted.count
            sorted.insert(item, at: i)
        }
        return sorted
    }
}
