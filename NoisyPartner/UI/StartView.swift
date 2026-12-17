import NoisyPartnerKit
import SwiftUI

struct StartView: View {
    let controller: SessionController
    let soundSettings: SoundSettings
    let openHistory: () -> Void
    let openSettings: () -> Void
    @State private var picked: Mode = .date

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                Text("Noisy Partner").font(.display(20)).foregroundStyle(Palette.text)
                Spacer()
                Button(action: openSettings) {
                    Image(systemName: "gearshape").font(.system(size: 18, weight: .semibold))
                        .frame(width: 44, height: 44).background(Palette.pill, in: .circle)
                        .foregroundStyle(Palette.muted)
                }
                .accessibilityLabel("Settings")
            }

            VStack(spacing: 16) {
                Text(controller.partnerLine)
                    .font(.display(18, .medium)).foregroundStyle(Palette.ground)
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .background(Palette.text, in: UnevenRoundedRectangle(topLeadingRadius: 20, bottomLeadingRadius: 6, bottomTrailingRadius: 20, topTrailingRadius: 20))
                PartnerFace(expression: .content)
            }
            .padding(.top, 8)

            VStack(alignment: .leading, spacing: 12) {
                Text("What are we doing?").font(.display(22)).foregroundStyle(Palette.text)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(Mode.allCases, id: \.self) { mode in modeButton(mode) }
                }
            }

            Spacer(minLength: 0)

            VStack(spacing: 14) {
                Button("Start · lay me face down") { controller.start(mode: picked) }
                    .buttonStyle(PrimaryButtonStyle())
                Button("Past sessions", action: openHistory)
                    .font(.ui(15)).foregroundStyle(Color(hex: 0xFFB199)).frame(minHeight: 44)
            }
        }
        .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 20)
    }

    private func modeButton(_ mode: Mode) -> some View {
        let on = picked == mode
        let sound = soundSettings.setting(for: mode) == .soundAndHaptic ? "Sound + buzz" : "Buzz only"
        return Button { picked = mode } label: {
            VStack(alignment: .leading) {
                Text(mode.title).font(.display(18))
                Spacer(minLength: 8)
                Text(sound).font(.ui(13)).foregroundStyle(on ? Color(hex: 0x3A2A55) : Palette.muted)
            }
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .padding(.horizontal, 16).padding(.vertical, 14)
            .foregroundStyle(on ? Palette.ground : Palette.text)
            .background(on ? Palette.lilac : Palette.card, in: .rect(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(on ? Palette.lilac : Palette.cardBorder, lineWidth: 2))
        }
        .accessibilityAddTraits(on ? .isSelected : [])
        .accessibilityHint(sound)
    }
}
