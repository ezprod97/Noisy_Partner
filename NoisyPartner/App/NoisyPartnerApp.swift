import NoisyPartnerKit
import SwiftData
import SwiftUI
import UserNotifications

/// Owns the long-lived objects: storage, the session controller and the notification reply handler.
@MainActor final class AppModel {
    let container: ModelContainer
    let store: SessionStore
    let soundSettings = SoundSettings()
    let controller: SessionController
    private let replyHandler = NotificationReplyHandler()

    init() {
        let support = URL.applicationSupportDirectory
        try? FileManager.default.createDirectory(at: support, withIntermediateDirectories: true)
        container = try! ModelContainer(for: SessionRecord.self,
                                        configurations: ModelConfiguration(url: support.appending(path: "NoisyPartner.store")))
        store = SessionStore(context: container.mainContext, container: container)
        controller = SessionController(motion: LiveMotionSource(), store: store,
                                       feedback: FeedbackPlayer(settings: soundSettings), notifier: PickupNotifier())
        replyHandler.controller = controller
        UNUserNotificationCenter.current().delegate = replyHandler
        PickupNotifier.registerCategory()
        #if DEBUG
        if let i = CommandLine.arguments.firstIndex(of: "-demo"), i + 1 < CommandLine.arguments.count {
            controller.loadDemo(CommandLine.arguments[i + 1])
        }
        #endif
    }
}

@main
struct NoisyPartnerApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView(controller: model.controller, store: model.store, soundSettings: model.soundSettings)
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background: model.controller.appDidEnterBackground()
            case .active: model.controller.appWillEnterForeground()
            default: break
            }
        }
    }
}
