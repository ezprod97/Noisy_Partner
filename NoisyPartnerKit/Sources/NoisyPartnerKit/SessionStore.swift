import Foundation
import SwiftData

@Model
public final class SessionRecord {
    @Attribute(.unique) public var id: UUID
    public var modeRaw: String
    public var startedAt: Date
    public var endedAt: Date?
    public var pickupsData: Data

    public init(_ s: Session) {
        id = s.id
        modeRaw = s.mode.rawValue
        startedAt = s.startedAt
        endedAt = s.endedAt
        pickupsData = (try? JSONEncoder().encode(s.pickups)) ?? Data()
    }

    func update(from s: Session) {
        endedAt = s.endedAt
        pickupsData = (try? JSONEncoder().encode(s.pickups)) ?? Data()
    }

    public var session: Session {
        Session(id: id,
                mode: Mode(rawValue: modeRaw) ?? .date,
                startedAt: startedAt,
                endedAt: endedAt,
                pickups: (try? JSONDecoder().decode([Pickup].self, from: pickupsData)) ?? [])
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
