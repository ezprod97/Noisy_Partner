import Foundation
import Testing
@testable import NoisyPartnerKit

private let t0 = Date(timeIntervalSince1970: 1_800_000_000)
private func at(_ s: TimeInterval) -> Date { t0.addingTimeInterval(s) }
private func session(_ duration: TimeInterval, _ pickups: [(TimeInterval, TimeInterval?)]) -> Session {
    Session(mode: .workStudy, startedAt: t0, endedAt: at(duration),
            pickups: pickups.map { Pickup(at: at($0.0), returnedAt: $0.1.map(at)) })
}
private let owner = session(1160, [(164, 188), (677, 691), (1052, 1072)])

@Test func ownerTestSession() throws {
    let snr = try #require(SNR(owner))
    #expect(snr.inHand == 58)
    #expect(snr.noise == 148)
    #expect(snr.signalPercent == 87)
    #expect(snr.noisePercent == 13)
    #expect(snr.label == "87 / 13")
    #expect(snr.onTarget)
}

@Test func noPickupsIsPerfect() throws {
    let snr = try #require(SNR(session(600, [])))
    #expect(snr.signalPercent == 100)
    #expect(snr.noisePercent == 0)
}

@Test func pickupNeverReturnedRunsToEnd() throws {
    let snr = try #require(SNR(session(600, [(500, nil)])))
    #expect(snr.inHand == 100)
    #expect(snr.noise == 130)
}

@Test func noiseCappedAtDuration() throws {
    let snr = try #require(SNR(session(130, [(0, 20), (30, 50), (60, 80), (90, 110)])))
    #expect(snr.noise == 130)
    #expect(snr.signalPercent == 0)
    #expect(!snr.onTarget)
}

@Test func exactlyEightyIsOnTarget() throws {
    let snr = try #require(SNR(session(300, [(100, 130)])))
    #expect(snr.signalPercent == 80)
    #expect(snr.onTarget)
}

@Test func underTwoMinutesHasNoScore() {
    #expect(SNR(session(119, [])) == nil)
    #expect(SNR(session(120, [])) != nil)
}

@Test func unfinishedHasNoScore() {
    #expect(SNR(Session(mode: .date, startedAt: t0)) == nil)
}

@Test func marksAreWidenedAndClamped() {
    let marks = owner.noiseMarks()
    #expect(marks.count == 3)
    #expect(abs(marks[0].start - 164.0 / 1160) < 0.0001)
    #expect(marks.allSatisfy { $0.end - $0.start >= 0.025 - 1e-9 })
    let late = session(600, [(599, 600)]).noiseMarks()
    #expect(late[0].end == 1)
    #expect(late[0].end - late[0].start >= 0.025 - 1e-9)
}

@Test func longestStretchOffsets() throws {
    let s = try #require(owner.longestStretch())
    #expect(s.from == 188)
    #expect(s.to == 677)
    #expect(Session(mode: .date, startedAt: t0).longestStretch() == nil)
}

@Test func explainerMatchesTheMaths() {
    let text = SNR.explainer.map { $0.title + " " + $0.body }.joined(separator: " ")
    #expect(SNR.explainer.count >= 4)
    #expect(text.contains("30 s"))
    #expect(text.contains("80 / 20"))
    #expect(text.contains("2 minutes"))
    #expect(text.contains("87 / 13"))
}
