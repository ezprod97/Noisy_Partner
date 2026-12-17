import NoisyPartnerKit
import SwiftUI

struct SettingsView: View {
    let soundSettings: SoundSettings
    @Environment(\.dismiss) private var dismiss
    @State private var choices: [Mode: SoundSetting] = [:]

    var body: some View {
        NavigationStack {
            ZStack {
            Palette.ground.ignoresSafeArea()
            SceneBackground(phase: .idle)
            Form {
                Section("When you pick up the phone") {
                    ForEach(Mode.allCases, id: \.self) { mode in
                        Picker(mode.title, selection: Binding(
                            get: { choices[mode] ?? soundSettings.setting(for: mode) },
                            set: { choices[mode] = $0; soundSettings.set($0, for: mode) })) {
                            Text("Sound + buzz").tag(SoundSetting.soundAndHaptic)
                            Text("Buzz only").tag(SoundSetting.hapticOnly)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            }
            .navigationTitle("Settings")
            .toolbar { Button("Done") { dismiss() } }
        }
        .preferredColorScheme(.dark)
    }
}
