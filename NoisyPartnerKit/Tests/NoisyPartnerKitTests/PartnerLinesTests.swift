import Foundation
import Testing
@testable import NoisyPartnerKit

private let banned = ["shame", "pathetic", "addict", "weak", "disappoint", "should be ashamed"]

private func allStreakLines(_ minutes: Int) -> [String] { PartnerLines.streakLines(minutes: minutes) }

@Test func emergencyIsForgiven() {
    let lines = PartnerLines()
    #expect(lines.expression(for: .answered(mood: nil, reason: .emergency)) == .happy)
}

@Test func anxiousMessageIsGentle() {
    var lines = PartnerLines()
    #expect(lines.line(for: .answered(mood: .anxious, reason: .message)) == "Okay… answer it. I'll be right here.")
}

@Test func boredSulks() {
    let lines = PartnerLines()
    #expect(lines.expression(for: .answered(mood: .meh, reason: .bored)) == .annoyed)
}

@Test func streakInterpolatesMinutes() {
    #expect(allStreakLines(40).allSatisfy { $0.contains("40 minutes") })
    #expect(allStreakLines(40).contains("40 minutes. I'm impressed. And a little suspicious."))
}

@Test func noShamingWords() {
    #expect(PartnerLines.allLines.allSatisfy { line in !banned.contains { line.lowercased().contains($0) } })
}

@Test func everyModeHasStartLines() {
    #expect(Mode.allCases.allSatisfy { !PartnerLines.startLines(for: $0).isEmpty })
}

@Test func mockupLinesArePresent() {
    for line in ["Phone down. Eyes up.", "Hey! What did you grab me for?", "Bored?! I'm RIGHT HERE.",
                 "Go, go! I'll wait. No sulking.", "Welcome back. They're still talking to you."] {
        #expect(PartnerLines.allLines.contains(line), "missing: \(line)")
    }
}

@Test func scoredLinesByBand() {
    let high = PartnerLines.snrLines(signalPercent: 87)
    let mid = PartnerLines.snrLines(signalPercent: 75)
    let low = PartnerLines.snrLines(signalPercent: 50)
    #expect(high.contains("Clean signal. Above the line."))
    #expect(mid.contains("Close. A little static."))
    #expect(low.contains("Noisy one. Happens. Next round's yours."))
    #expect([high, mid, low].allSatisfy { $0.count >= 3 })
    #expect(Set(high).isDisjoint(with: mid) && Set(mid).isDisjoint(with: low) && Set(high).isDisjoint(with: low))
    #expect(PartnerLines.snrLines(signalPercent: 80) == high)
    #expect(PartnerLines.snrLines(signalPercent: 70) == mid)
    #expect(PartnerLines.snrLines(signalPercent: 69) == low)
}

@Test func scoredLineComesFromBand() {
    var lines = PartnerLines(seed: 1)
    #expect(PartnerLines.snrLines(signalPercent: 80).contains(lines.line(for: .sessionScored(signalPercent: 80))))
    #expect(lines.expression(for: .sessionScored(signalPercent: 85)) == .proud)
    #expect(lines.expression(for: .sessionScored(signalPercent: 72)) == .content)
    #expect(lines.expression(for: .sessionScored(signalPercent: 40)) == .annoyed)
    #expect(PartnerLines.allLines.contains("Close. A little static."))
}

@Test func seedIsStablePerSession() {
    let a = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
    let b = UUID(uuidString: "99999999-2222-3333-4444-555555555555")!
    #expect(PartnerLines.seed(for: a) == PartnerLines.seed(for: a))
    #expect(PartnerLines.seed(for: a) != PartnerLines.seed(for: b))
}

@Test func afterFeelingReplies() {
    var lines = PartnerLines(seed: 3)
    let reply = lines.line(for: .afterFeeling(.happy))
    #expect(PartnerLines.afterFeelingLines(mood: .happy).contains(reply))
    #expect(PartnerLines.afterFeelingLines(mood: .happy).contains("Noted. Proud of us."))
    #expect(Mood.allCases.allSatisfy { PartnerLines.afterFeelingLines(mood: $0).count >= 2 })
    #expect(PartnerLines.afterFeelingLines(mood: nil).count >= 2)
    #expect(PartnerLines.allLines.contains("Noted. Proud of us."))
}
