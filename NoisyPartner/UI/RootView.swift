import NoisyPartnerKit
import SwiftUI

struct RootView: View {
    let controller: SessionController
    let store: SessionStore
    let soundSettings: SoundSettings
    @State private var showHistory = false
    @State private var showSettings = false
    @State private var settingsVersion = 0

    var body: some View {
        ZStack {
            (controller.phase == .faceDown || controller.phase == .waitingFaceDown ? Palette.night : Palette.ground)
                .ignoresSafeArea()
            SceneBackground(phase: controller.phase)
            content
        }
        .preferredColorScheme(.dark)
        #if DEBUG
        .task { if CommandLine.arguments.contains("history") { showHistory = true } }
        .sheet(isPresented: .constant(CommandLine.arguments.contains("snrhelp"))) { SNRExplainerView() }
        #endif
        .sheet(isPresented: $showHistory) { HistoryView(store: store) }
        .sheet(isPresented: $showSettings, onDismiss: { settingsVersion += 1 }) { SettingsView(soundSettings: soundSettings) }
    }

    @ViewBuilder private var content: some View {
        switch controller.phase {
        case .idle:
            StartView(controller: controller, soundSettings: soundSettings,
                      openHistory: { showHistory = true }, openSettings: { showSettings = true })
                .id(settingsVersion)
        case .waitingFaceDown, .faceDown:
            FaceDownView(controller: controller)
        case .prompting:
            PickupPromptView(controller: controller)
                .id(controller.session?.pickups.count ?? 0)
        case .summary:
            if let summary = controller.lastSummary {
                SummaryView(summary: summary, session: controller.session ?? Session(mode: summary.mode, startedAt: .now), headline: controller.partnerLine, closing: controller.closingLine,
                            doneTitle: "New session", onDone: { controller.returnToStart() },
                            onHistory: { controller.returnToStart(); showHistory = true },
                            onAfterFeeling: { controller.setAfterFeeling(mood: $0, note: $1) })
            }
        }
    }
}
