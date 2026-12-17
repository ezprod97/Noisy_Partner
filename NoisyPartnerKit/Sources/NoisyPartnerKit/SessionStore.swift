import Foundation
import SwiftData

@Model
public final class SessionRecord {
    @Attribute(.unique) public var id: UUID
    public var modeRaw: String
    public var startedAt: Date
    public var endedAt: Date?
    public var pickupsData: Data
    // Added in v2; optional so stores from v1 migrate without loss.
    public var afterMoodRaw: String?
    public var afterNote: String?

    public init(_ s: Session) {
        id = s.id
        modeRaw = s.mode.rawValue
        startedAt = s.startedAt
        endedAt = s.endedAt
        pickupsData = (try? JSONEncoder().encode(s.pickups)) ?? Data()
        afterMoodRaw = s.afterMood?.rawValue
        afterNote = s.afterNote
    }

    func update(from s: Session) {
        endedAt = s.endedAt
        pickupsData = (try? JSONEncoder().encode(s.pickups)) ?? Data()
        afterMoodRaw = s.afterMood?.rawValue
        afterNote = s.afterNote
    }

    public var session: Session {
        Session(id: id,
                mode: Mode(rawValue: modeRaw) ?? .date,
                startedAt: startedAt,
                endedAt: endedAt,
                pickups: (try? JSONDecoder().decode([Pickup].self, from: pickupsData)) ?? [],
                afterMood: afterMoodRaw.flatMap(Mood.init(rawValue:)),
                afterNote: afterNote)
    }
}

@MainActor
public struct SessionStore {
    private let context: ModelContext
    private let container: ModelContainer?   // keeps an owned container alive

    public init(context: ModelContext, container: ModelContainer? = nil) {
        self.context = context
        self.container = container
    }

    public func save(_ s: Session) throws {
        let id = s.id
        let existing = try context.fetch(FetchDescriptor<SessionRecord>(predicate: #Predicate { $0.id == id })).first
        if let existing { existing.update(from: s) } else { context.insert(SessionRecord(s)) }
        try context.save()
    }

    /// Newest first.
    public func all() throws -> [Session] {
        try context.fetch(FetchDescriptor<SessionRecord>(sortBy: [SortDescriptor(\.startedAt, order: .reverse)]))
            .map(\.session)
    }
}
