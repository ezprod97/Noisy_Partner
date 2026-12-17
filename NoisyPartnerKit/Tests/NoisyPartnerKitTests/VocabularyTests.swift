import Testing
@testable import NoisyPartnerKit

@Test func modesAndDefaults() {
    #expect(Mode.allCases.map(\.title) == ["Date", "Eating", "Cinema", "Work / Study"])
    #expect(Mode.date.defaultSound == .hapticOnly)
    #expect(Mode.cinema.defaultSound == .hapticOnly)
    #expect(Mode.eating.defaultSound == .soundAndHaptic)
    #expect(Mode.workStudy.defaultSound == .soundAndHaptic)
}

@Test func moodsInOrder() {
    #expect(Mood.allCases.map(\.emoji) == ["😊", "😐", "😴", "😰", "😩"])
}

@Test func reasonsInOrder() {
    #expect(Reason.allCases.map(\.title) == ["Time", "Message", "Bored", "Photo", "Emergency", "Other"])
}
