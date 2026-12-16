import NoisyPartnerKit
import OSLog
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
        container = Self.makeContainer(at: support.appending(path: "NoisyPartner.store"))
        store = SessionStore(context: container.mainContext, container: container)
        controller = SessionController(motion: LiveMotionSource(), store: store,
                                       feedback: FeedbackPlayer(settings: soundSettings), notifier: PickupNotifier())
        replyHandler.controller = controller
        UNUserNotificationCenter.current().delegate = replyHandler
        PickupNotifier.registerCategory()
        controller.recoverUnfinishedSession()
        #if DEBUG
        if let i = CommandLine.arguments.firstIndex(of: "-demo"), i + 1 < CommandLine.arguments.count {
            controller.loadDemo(CommandLine.arguments[i + 1])
        }
        #endif
    }
}

extension AppModel {
    /// Opens the store; if it can't be opened, moves it aside and starts fresh, and as a last resort uses memory.
    nonisolated static func makeContainer(at url: URL) -> ModelContainer {
        let log = Logger(subsystem: "app.noisypartner", category: "store")
        if let c = try? ModelContainer(for: SessionRecord.self, configurations: ModelConfiguration(url: url)) { return c }
        log.error("Store could not be opened; moving it aside.")
        let stamp = Int(Date().timeIntervalSince1970)
        for suffix in ["", "-shm", "-wal"] {
            let file = URL(filePath: url.path() + suffix)
            try? FileManager.default.moveItem(at: file, to: URL(filePath: url.path() + ".broken-\(stamp)" + suffix))
        }
        if let c = try? ModelContainer(for: SessionRecord.self, configurations: ModelConfiguration(url: url)) { return c }
        log.error("Fresh store failed too; using memory only.")
        return try! ModelContainer(for: SessionRecord.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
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
