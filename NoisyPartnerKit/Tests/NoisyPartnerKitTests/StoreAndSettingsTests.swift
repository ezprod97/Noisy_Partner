import Foundation
import SwiftData
import Testing
@testable import NoisyPartnerKit

@MainActor private func makeStore() throws -> SessionStore {
    let container = try ModelContainer(for: SessionRecord.self,
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    return SessionStore(context: ModelContext(container), container: container)
}

@Test @MainActor func saveTwiceUpdates() throws {
    let store = try makeStore()
    var s = Session(mode: .date, startedAt: Date(timeIntervalSince1970: 1000))
    try store.save(s)
    s.recordPickup(at: Date(timeIntervalSince1970: 1100))
    try store.save(s)
    let all = try store.all()
    #expect(all.count == 1)
    #expect(all.first?.pickups.count == 1)
}

@Test @MainActor func newestFirst() throws {
    let store = try makeStore()
    let older = Session(mode: .date, startedAt: Date(timeIntervalSince1970: 1000))
    let newer = Session(mode: .cinema, startedAt: Date(timeIntervalSince1970: 5000))
    try store.save(older); try store.save(newer)
    #expect(try store.all().map(\.id) == [newer.id, older.id])
}

@Test func soundFallsBackToModeDefault() {
    let settings = SoundSettings(defaults: UserDefaults(suiteName: UUID().uuidString)!)
    #expect(settings.setting(for: .date) == .hapticOnly)
    settings.set(.soundAndHaptic, for: .date)
    #expect(settings.setting(for: .date) == .soundAndHaptic)
    #expect(settings.setting(for: .cinema) == .hapticOnly)
}

@Test func replyRoundTrip() {
    let buttons = Reason.allCases.filter { $0 != .other }
    #expect(buttons.allSatisfy { NotificationReply.reason(forActionId: NotificationReply.actionId(for: $0)) == $0 })
    #expect(NotificationReply.reason(forActionId: "nonsense") == nil)
}

@Test func afterFeelingTrimsAndCaps() {
    var s = Session(mode: .date, startedAt: Date(timeIntervalSince1970: 0))
    s.setAfterFeeling(mood: .happy, note: "  Finished the chapter \n")
    #expect(s.afterMood == .happy)
    #expect(s.afterNote == "Finished the chapter")
    s.setAfterFeeling(mood: nil, note: "   ")
    #expect(s.afterMood == nil)
    #expect(s.afterNote == nil)
    s.setAfterFeeling(mood: nil, note: String(repeating: "a", count: 200))
    #expect(s.afterNote?.count == Session.afterNoteLimit)
    #expect(Session.afterNoteLimit == 140)
}

@Test @MainActor func afterFeelingSurvivesStore() throws {
    let container = try ModelContainer(for: SessionRecord.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let store = SessionStore(context: ModelContext(container), container: container)
    var s = Session(mode: .workStudy, startedAt: Date(timeIntervalSince1970: 0), endedAt: Date(timeIntervalSince1970: 600))
    try store.save(s)
    #expect(try store.all().first?.afterNote == nil)
    s.setAfterFeeling(mood: .tired, note: "Long day")
    try store.save(s)
    let loaded = try #require(try store.all().first)
    #expect(loaded.afterMood == .tired)
    #expect(loaded.afterNote == "Long day")
    #expect(try store.all().count == 1)
}
