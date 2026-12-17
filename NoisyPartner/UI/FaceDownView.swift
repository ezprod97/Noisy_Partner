import NoisyPartnerKit
import SwiftUI

struct FaceDownView: View {
    let controller: SessionController

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let s = controller.session
            let elapsed = s?.duration(now: context.date) ?? 0
            VStack(spacing: 28) {
                HStack {
                    Pill(text: "\(s?.mode.title ?? "") · \(soundLabel)")
                    Spacer()
                    Text(clock(elapsed)).font(.display(20).monospacedDigit()).foregroundStyle(Color(hex: 0xC9CBE6))
                        .accessibilityLabel("Session time \(formatMinutes(elapsed))")
                }

                VStack(spacing: 18) {
                    PartnerFace(expression: controller.phase == .waitingFaceDown ? .content : .asleep, size: 168)
                    QuotePanel(text: controller.phase == .waitingFaceDown ? "Lay me face down to begin 👇" : controller.partnerLine)
                }
                .padding(.top, 24)

                HStack(spacing: 12) {
                    StatTile(label: "Pickups", value: "\(s?.pickups.count ?? 0)")
                    StatTile(label: "Untouched for", value: formatMinutes(s?.currentUntouched(now: context.date) ?? 0))
                }

                Spacer(minLength: 0)

                VStack(spacing: 12) {
                    Text("Leave me open — I can't watch if you lock me.\nThe screen goes dark on its own.")
                        .font(.ui(14)).foregroundStyle(Palette.muted).multilineTextAlignment(.center)
                    Button("End session") { controller.end() }.buttonStyle(SecondaryButtonStyle())
                }
            }
            .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 20)
        }
    }

    private var soundLabel: String {
        guard let mode = controller.session?.mode else { return "" }
        return SoundSettings().setting(for: mode) == .soundAndHaptic ? "sound + buzz" : "buzz only"
    }

    private func clock(_ t: TimeInterval) -> String {
        let s = Int(t)
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%02d:%02d", s / 60, s % 60)
    }
}
