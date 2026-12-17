/// Identifiers shared by the pickup notification and its reply handler.
/// The notification asks the reason only; mood stays nil for replies from it.
public enum NotificationReply {
    public static let categoryId = "PICKUP_REASON"
    public static let textActionId = "REASON_OTHER"
    private static let prefix = "REASON_"

    public static func actionId(for reason: Reason) -> String {
        reason == .other ? textActionId : prefix + reason.rawValue.uppercased()
    }

    public static func reason(forActionId id: String) -> Reason? {
        guard id.hasPrefix(prefix) else { return nil }
        return Reason(rawValue: id.dropFirst(prefix.count).lowercased())
    }

    /// Button actions shown on the notification (Other is the text action).
    public static var buttonReasons: [Reason] { Reason.allCases.filter { $0 != .other } }
}
