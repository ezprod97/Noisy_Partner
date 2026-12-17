import NoisyPartnerKit
import SwiftUI

/// The selected day's sessions; tapping one opens its summary.
struct DaySessionsView: View {
    let day: Date
    let sessions: [Session]
    let onOpen: (Session) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(day.formatted(.dateTime.weekday(.wide).day().month(.abbreviated))).font(.ui(13)).foregroundStyle(Palette.muted)
            if sessions.isEmpty {
                Text("Nothing on this day. The phone had it easy.")
                    .font(.ui(15)).foregroundStyle(Palette.muted)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(16)
                    .background(Palette.card, in: .rect(cornerRadius: 18))
            }
            ForEach(sessions) { s in row(s) }
        }
    }

    private func row(_ s: Session) -> some View {
        let end = s.endedAt ?? s.startedAt
        let snr = SNR(s)
        return Button { onOpen(s) } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(s.mode.title) · \(formatMinutes(s.duration(now: end)))").font(.ui(15, .semibold)).foregroundStyle(Palette.text)
                    Text("\(s.pickups.count) pickup\(s.pickups.count == 1 ? "" : "s") · longest \(formatMinutes(s.longestUntouched(now: end)))")
                        .font(.ui(13)).foregroundStyle(Palette.muted)
                    if s.afterMood != nil || s.afterNote != nil {
                        Text([s.afterMood?.emoji, s.afterNote].compactMap { $0 }.joined(separator: " "))
                            .font(.ui(13)).foregroundStyle(Palette.lilacText).lineLimit(2)
                    }
                }
                Spacer()
                Text(snr?.label ?? "—").font(.display(20))
                    .foregroundStyle(snr.map { $0.onTarget ? Palette.lilac : Palette.coral } ?? Palette.muted)
            }
            .padding(.horizontal, 16).padding(.vertical, 14)
            .frame(minHeight: 44)
            .background(Palette.card, in: .rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(s.mode.title), \(formatMinutes(s.duration(now: end))), \(s.pickups.count) pickups, \(snr.map { "SNR \($0.signalPercent)" } ?? "too short to score")")
    }
}
