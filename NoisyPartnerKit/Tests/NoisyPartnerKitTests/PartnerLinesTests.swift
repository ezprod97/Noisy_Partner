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
