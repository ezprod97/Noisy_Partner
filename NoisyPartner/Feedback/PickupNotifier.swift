import NoisyPartnerKit
import UserNotifications

/// Fallback question when the person left the app right after a pickup.
@MainActor final class PickupNotifier: PickupNotifying {
    private let center = UNUserNotificationCenter.current()
    private let requestId = "pickup-question"

    static func registerCategory() {
        let buttons = NotificationReply.buttonReasons.map {
            UNNotificationAction(identifier: NotificationReply.actionId(for: $0), title: $0.title)
        }
        let other = UNTextInputNotificationAction(identifier: NotificationReply.textActionId, title: "Other…",
                                                  textInputButtonTitle: "Send", textInputPlaceholder: "Tell me…")
        let category = UNNotificationCategory(identifier: NotificationReply.categoryId,
                                              actions: buttons + [other], intentIdentifiers: [])
        UNUserNotificationCenter.current().setNotificationCategories([category])
    }

    func prepare() {
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func schedule(after seconds: TimeInterval) {
        let content = UNMutableNotificationContent()
        content.title = "Hey!"
        content.body = "What did you grab me for?"
        content.categoryIdentifier = NotificationReply.categoryId
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
        center.add(UNNotificationRequest(identifier: requestId, content: content, trigger: trigger))
    }

    func cancelAll() {
        center.removePendingNotificationRequests(withIdentifiers: [requestId])
        center.removeDeliveredNotifications(withIdentifiers: [requestId])
    }
}

/// Maps notification replies onto the running session.
final class NotificationReplyHandler: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    // Set once at launch on the main actor, read only on the main actor.
    @MainActor weak var controller: SessionController?

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
        let actionId = response.actionIdentifier
        let typed = (response as? UNTextInputNotificationResponse)?.userText
        await MainActor.run { [weak self] in
            guard let controller = self?.controller else { return }
            if actionId == NotificationReply.textActionId {
                controller.answerFromNotification(reason: .other, note: typed)
            } else if let reason = NotificationReply.reason(forActionId: actionId) {
                controller.answerFromNotification(reason: reason, note: nil)
            }
        }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions { [] }
}
