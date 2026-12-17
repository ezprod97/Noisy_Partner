import NoisyPartnerKit
import SwiftUI

/// "How do you feel now?": an optional mood and a one-line note, saved as you type.
struct AfterFeelingCard: View {
    let session: Session
    let onChange: (Mood?, String?) -> Void
    @State private var mood: Mood?
    @State private var note: String

    init(session: Session, onChange: @escaping (Mood?, String?) -> Void) {
        self.session = session
        self.onChange = onChange
        _mood = State(initialValue: session.afterMood)
        _note = State(initialValue: session.afterNote ?? "")
    }

    /// Same reply for the same session and mood, so it doesn't flicker while typing.
    static func reply(for s: Session) -> String {
        guard s.afterMood != nil || s.afterNote != nil else { return "" }
        var lines = PartnerLines(seed: PartnerLines.seed(for: s.id))
        return lines.line(for: .afterFeeling(s.afterMood))
    }

    private var current: Session {
        var s = session
        s.setAfterFeeling(mood: mood, note: note)
        return s
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How do you feel now?").font(.display(17)).foregroundStyle(Palette.text)
            HStack(spacing: 8) {
                ForEach(Mood.allCases, id: \.self) { m in
                    Button { mood = (mood == m ? nil : m); onChange(mood, note) } label: {
                        Text(m.emoji).font(.system(size: 26))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(mood == m ? Palette.cardBorder : .clear, in: .rect(cornerRadius: 12))
                            .overlay { if mood == m { RoundedRectangle(cornerRadius: 12).stroke(Palette.lilac, lineWidth: 1.5) } }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(m.label)
                    .accessibilityAddTraits(mood == m ? .isSelected : [])
                }
            }
            TextField("", text: $note, prompt: Text("A few words…").foregroundStyle(Palette.muted))
                .font(.ui(16)).foregroundStyle(Palette.text)
                .padding(12)
                .background(Palette.pill, in: .rect(cornerRadius: 12))
                .submitLabel(.done)
                .onChange(of: note) { _, new in
                    if new.count > Session.afterNoteLimit { note = String(new.prefix(Session.afterNoteLimit)) }
                    onChange(mood, note)
                }
                .accessibilityLabel("A few words about how you feel")
            let reply = Self.reply(for: current)
            if !reply.isEmpty {
                Text(reply).font(.display(15)).foregroundStyle(Palette.lilacText)
            }
        }
        .padding(18)
        .background(Palette.card, in: .rect(cornerRadius: 18))
    }
}
