public enum SoundSetting: String, Codable, Sendable, CaseIterable {
    case soundAndHaptic, hapticOnly
}

public enum Mode: String, CaseIterable, Codable, Sendable {
    case date, eating, cinema, workStudy

    public var title: String {
        switch self {
        case .date: "Date"
        case .eating: "Eating"
        case .cinema: "Cinema"
        case .workStudy: "Work / Study"
        }
    }

    public var defaultSound: SoundSetting {
        switch self {
        case .date, .cinema: .hapticOnly
        case .eating, .workStudy: .soundAndHaptic
        }
    }
}

public enum Mood: String, CaseIterable, Codable, Sendable {
    case happy, meh, tired, anxious, stressed

    public var emoji: String {
        switch self {
        case .happy: "😊"
        case .meh: "😐"
        case .tired: "😴"
        case .anxious: "😰"
        case .stressed: "😩"
        }
    }

    public var label: String {
        switch self {
        case .happy: "Happy"
        case .meh: "Meh"
        case .tired: "Tired"
        case .anxious: "Anxious"
        case .stressed: "Stressed"
        }
    }
}

public enum Reason: String, CaseIterable, Codable, Sendable {
    case time, message, bored, photo, emergency, other

    public var title: String {
        switch self {
        case .time: "Time"
        case .message: "Message"
        case .bored: "Bored"
        case .photo: "Photo"
        case .emergency: "Emergency"
        case .other: "Other"
        }
    }
}
