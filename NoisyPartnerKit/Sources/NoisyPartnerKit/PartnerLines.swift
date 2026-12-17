import Foundation

public enum PartnerExpression: Sendable, Equatable {
    case content, asleep, annoyed, happy, proud
}

public enum Situation: Sendable {
    case sessionStart(Mode)
    case pickedUp
    case answered(mood: Mood?, reason: Reason?)
    case skipped
    case putBack
    case longStreak(minutes: Int)
    case sessionEnd(SessionSummary, Mode)
    case sessionScored(signalPercent: Int)
    case afterFeeling(Mood?)
}

/// Small deterministic generator so line choice can be seeded in tests.
public struct SplitMix64: RandomNumberGenerator, Sendable {
    private var state: UInt64
    public init(seed: UInt64) { state = seed }
    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// The partner's voice: playful but honest, never shaming.
public struct PartnerLines: Sendable {
    private var rng: SplitMix64

    public init(seed: UInt64 = UInt64.random(in: .min ... .max)) { rng = SplitMix64(seed: seed) }

    // MARK: Pools

    public static func startLines(for mode: Mode) -> [String] {
        let shared = ["Phone down. Eyes up.", "Let's see how long we last 👀"]
        switch mode {
        case .date: return shared + ["They're more interesting than your feed. Trust me.", "Eyes on them. I've got the phone."]
        case .eating: return shared + ["Food's hot. Phone's not.", "Taste it. Don't post it."]
        case .cinema: return shared + ["Big screen only tonight.", "The movie's the only screen we need."]
        case .workStudy: return shared + ["Deep work mode. I'll guard the phone.", "One thing at a time. This thing."]
        }
    }

    static let pickedUpLines = ["Hey! What did you grab me for?", "Hey! What was so urgent?", "Oh, hi. Why are we up?", "Hey! Talk to me. Why?"]
    static let skippedLines = ["Skipping? I noticed. 😒", "Fine, keep your secrets.", "No answer? I'm writing that down.", "Mysterious. I'll allow it. Once."]
    static let putBackLines = ["Welcome back. They're still talking to you.", "Ahh, better. Carry on.", "Back where you belong.", "Thank you. I missed the quiet."]

    public static func streakLines(minutes: Int) -> [String] {
        ["\(minutes) minutes. I'm impressed. And a little suspicious.",
         "\(minutes) minutes untouched. Look at you.",
         "\(minutes) minutes and counting. I'm proud. Don't tell anyone.",
         "\(minutes) minutes. Is this what being present feels like?"]
    }

    static func answeredLines(mood: Mood?, reason: Reason?) -> [String] {
        switch reason {
        case .emergency: return ["Go, go! I'll wait. No sulking.", "Emergency? Go. I'm right here."]
        case .message where mood == .anxious || mood == .stressed: return ["Okay… answer it. I'll be right here."]
        case .message: return ["Can it wait ten minutes? Asking for a friend.", "Reply fast, then come back to me."]
        case .bored: return ["Bored?! I'm RIGHT HERE.", "Bored? Look up. Something's happening.", "Bored. Hmm. I'm choosing not to take that personally."]
        case .time: return ["It's still now. You're welcome.", "Time check: it's present o'clock."]
        case .photo: return ["Fine. Get my good side.", "One photo. Then back to real life."]
        case .other: return ["Hmm. Tell me more…", "Noted. I'm watching. Lovingly."]
        case .none: return mood == nil ? skippedLines : ["Feelings noted. Reason… still a mystery."]
        }
    }

    public static var allLines: [String] {
        Mode.allCases.flatMap(startLines(for:)) + pickedUpLines + skippedLines + putBackLines + streakLines(minutes: 40)
            + Reason.allCases.flatMap { r in Mood.allCases.flatMap { answeredLines(mood: $0, reason: r) } }
            + answeredLines(mood: .meh, reason: nil)
            + [0, 2, 9].flatMap { n in Mode.allCases.map { headline(pickups: n, mode: $0) } }
            + closingPool
            + [90, 75, 50].flatMap(snrLines(signalPercent:))
            + ([nil] + Mood.allCases.map(Optional.some)).flatMap(afterFeelingLines(mood:))
    }

    static func headline(pickups n: Int, mode: Mode) -> String {
        let what: String = switch mode {
        case .date: "date"
        case .eating: "dinner"
        case .cinema: "movie"
        case .workStudy: "focus session"
        }
        switch n {
        case 0: return "Zero pickups. Who even are you? I love it."
        case 1: return "1 pickup. That's a great \(what)."
        case 2...3: return "\(n) pickups. That's a good \(what)."
        default: return "\(n) pickups. We'll do better next time. Together."
        }
    }

    /// Summary headlines by SNR band: on target (≥ 80), close (70–79), noisy (< 70).
    public static func snrLines(signalPercent p: Int) -> [String] {
        if p >= SNR.target {
            return ["Clean signal. Above the line.", "Crystal clear. I barely heard the phone.", "All signal. I'm framing this one."]
        } else if p >= 70 {
            return ["Close. A little static.", "Almost clean. One less pickup and we're there.", "A bit of hiss. Still a good one."]
        }
        return ["Noisy one. Happens. Next round's yours.", "Lots of static today. I'm still here.", "Loud session. We'll tune it next time."]
    }

    /// The partner's reply once an after-session mood or note is set.
    public static func afterFeelingLines(mood: Mood?) -> [String] {
        switch mood {
        case .happy: return ["Noted. Proud of us.", "Look at you, glowing."]
        case .meh: return ["Meh is honest. I'll take it.", "Noted. Tomorrow we aim for good."]
        case .tired: return ["Tired but you did it. Rest now.", "Noted. Go recharge. You, not the phone."]
        case .anxious: return ["Noted. Breathe. You showed up anyway.", "Thanks for telling me. One step at a time."]
        case .stressed: return ["Stressed and still focused? Respect.", "Noted. Be gentle with yourself tonight."]
        case .none: return ["Noted. I'll keep it safe.", "Written down. Thanks for sharing."]
        }
    }

    /// A stable seed per session, so its lines stay the same every time History opens.
    public static func seed(for id: UUID) -> UInt64 {
        let b = id.uuid
        return [b.0, b.1, b.2, b.3, b.4, b.5, b.6, b.7].reduce(0) { $0 << 8 | UInt64($1) }
    }

    static let closingPool = ["Next time, bored means look up. I'll be fine.", "Same time tomorrow?", "I had fun. Did you?"]

    // MARK: API

    public mutating func line(for situation: Situation) -> String {
        switch situation {
        case .sessionStart(let mode): return pick(Self.startLines(for: mode))
        case .pickedUp: return pick(Self.pickedUpLines)
        case .answered(let mood, let reason): return pick(Self.answeredLines(mood: mood, reason: reason))
        case .skipped: return pick(Self.skippedLines)
        case .putBack: return pick(Self.putBackLines)
        case .longStreak(let minutes): return pick(Self.streakLines(minutes: minutes))
        case .sessionEnd(let summary, let mode): return Self.headline(pickups: summary.pickupCount, mode: mode)
        case .sessionScored(let p): return pick(Self.snrLines(signalPercent: p))
        case .afterFeeling(let mood): return pick(Self.afterFeelingLines(mood: mood))
        }
    }

    /// The closing remark under the summary, e.g. "Mostly 😐 + Bored. Next time, bored means look up. I'll be fine."
    public mutating func closingLine(for summary: SessionSummary) -> String {
        guard let mood = summary.topMood, let reason = summary.topReason else { return pick(Array(Self.closingPool.dropFirst())) }
        let tail = reason == .bored ? Self.closingPool[0] : pick(Array(Self.closingPool.dropFirst()))
        return "Mostly \(mood.emoji) + \(reason.title). \(tail)"
    }

    public func expression(for situation: Situation) -> PartnerExpression {
        switch situation {
        case .sessionStart, .putBack: return .content
        case .pickedUp, .skipped: return .annoyed
        case .answered(_, let reason):
            switch reason {
            case .emergency: return .happy
            case .bored, .none: return .annoyed
            default: return .content
            }
        case .longStreak: return .asleep
        case .sessionEnd(let summary, _): return summary.pickupCount <= 3 ? .proud : .content
        case .sessionScored(let p): return p >= SNR.target ? .proud : p >= 70 ? .content : .annoyed
        case .afterFeeling: return .happy
        }
    }

    private mutating func pick(_ xs: [String]) -> String {
        xs.randomElement(using: &rng) ?? ""
    }
}
