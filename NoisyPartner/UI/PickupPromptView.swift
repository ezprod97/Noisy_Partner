import NoisyPartnerKit
import SwiftUI

struct PickupPromptView: View {
    let controller: SessionController
    @State private var mood: Mood?
    @State private var reason: Reason?
    @State private var note = ""
    @State private var done = false
    @FocusState private var noteFocused: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack {
                    Pill(text: controller.session?.mode.title ?? "")
                    Spacer()
                    Text("Pickup #\(controller.session?.pickups.count ?? 1)")
                        .font(.display(15)).foregroundStyle(Palette.ground)
                        .padding(.horizontal, 14).padding(.vertical, 8).background(Palette.coral, in: .capsule)
                }

                VStack(spacing: 14) {
                    PartnerFace(expression: controller.expression, size: 128)
                    Text(done ? "Now put me back down 👇" : controller.partnerLine)
                        .font(.display(19, .medium)).foregroundStyle(Palette.ground).multilineTextAlignment(.center)
                        .padding(.horizontal, 18).padding(.vertical, 12)
                        .background(Palette.text, in: .rect(cornerRadius: 20))
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("How do you feel?").font(.display(18)).foregroundStyle(Palette.text)
                    HStack(spacing: 8) {
                        ForEach(Mood.allCases, id: \.self) { m in
                            Button { mood = m; send() } label: {
                                Text(m.emoji).font(.system(size: 28))
                                    .frame(maxWidth: .infinity, minHeight: 58)
                                    .background(mood == m ? Color(hex: 0x3B3470) : Palette.card, in: .rect(cornerRadius: 16))
                                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(mood == m ? Palette.lilac : Palette.cardBorder, lineWidth: 2))
                            }
                            .accessibilityLabel(m.label)
                            .accessibilityAddTraits(mood == m ? .isSelected : [])
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Why?").font(.display(18)).foregroundStyle(Palette.text)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
                        ForEach(Reason.allCases, id: \.self) { r in
                            Button { reason = r; if r == .other { noteFocused = true }; send() } label: {
                                Text(r == .other ? "✏️ Other" : r.title).font(.ui(15, .semibold))
                                    .frame(maxWidth: .infinity, minHeight: 46)
                                    .foregroundStyle(reason == r ? Palette.ground : Palette.text)
                                    .background(reason == r ? Palette.lilac : Palette.card, in: .rect(cornerRadius: 14))
                                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(reason == r ? Palette.lilac : Palette.cardBorder, lineWidth: 2))
                            }
                            .accessibilityAddTraits(reason == r ? .isSelected : [])
                        }
                    }
                    if reason == .other {
                        TextField("Tell me…", text: $note)
                            .focused($noteFocused)
                            .font(.ui(16)).foregroundStyle(Palette.text)
                            .padding(14).background(Palette.card, in: .rect(cornerRadius: 14))
                            .submitLabel(.done)
                            .onSubmit(send)
                    }
                }

                VStack(spacing: 8) {
                    Button("Done · put me back down") { send(); done = true }
                        .buttonStyle(PrimaryButtonStyle())
                    Button("Skip (I'll notice)") { mood = nil; reason = nil; note = ""; controller.skip(); done = true }
                        .font(.ui(15)).foregroundStyle(Color(hex: 0xFFB199)).frame(minHeight: 44)
                    Button("End session") { controller.end() }
                        .buttonStyle(SecondaryButtonStyle())
                }
                .padding(.top, 8)
            }
            .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 20)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private func send() {
        controller.answer(mood: mood, reason: reason, note: reason == .other && !note.isEmpty ? note : nil)
    }
}
