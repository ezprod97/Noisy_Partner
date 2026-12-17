import NoisyPartnerKit
import SwiftUI

/// "2:44" from seconds.
func formatClock(_ t: TimeInterval) -> String {
    let s = Int(t.rounded())
    return String(format: "%d:%02d", s / 60, s % 60)
}

/// "58 s" or "2 min 28 s".
func formatSpan(_ t: TimeInterval) -> String {
    let s = Int(t.rounded())
    if s < 60 { return "\(s) s" }
    return s % 60 == 0 ? "\(s / 60) min" : "\(s / 60) min \(s % 60) s"
}

/// The big S / N score, a split bar with the 80 % tick, and the maths in one line.
struct SNRCard: View {
    let snr: SNR

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Signal to noise").font(.ui(14)).foregroundStyle(Palette.muted)
                SNRInfoButton().padding(.vertical, -14)
                Spacer()
                Text("target 80 / 20").font(.ui(13)).foregroundStyle(Palette.muted)
            }
            (Text("\(snr.signalPercent)").foregroundStyle(Palette.lilac).font(.display(52))
             + Text(" / ").foregroundStyle(Palette.muted).font(.display(34))
             + Text("\(snr.noisePercent)").foregroundStyle(Palette.coral).font(.display(34)))
                .accessibilityLabel("Signal to noise \(snr.signalPercent) to \(snr.noisePercent), \(snr.onTarget ? "on target" : "below target")")
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    HStack(spacing: 0) {
                        Palette.lilac.frame(width: geo.size.width * Double(snr.signalPercent) / 100)
                        Palette.coral
                    }
                    .clipShape(.rect(cornerRadius: 7))
                    Palette.text.frame(width: 2, height: 20).offset(x: geo.size.width * 0.8 - 1)
                }
            }
            .frame(height: 14)
            .accessibilityHidden(true)
            Text(mathsLine).font(.ui(13)).foregroundStyle(Color(hex: 0xC9CBE6)).fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .background(Palette.card, in: .rect(cornerRadius: 18))
    }

    private var mathsLine: String {
        let n = snr.pickups
        if n == 0 { return "No pickups. Pure signal." }
        return "Noise = \(formatSpan(snr.inHand)) in your hand + 30 s refocus for each of \(n) pickup\(n == 1 ? "" : "s") = \(formatSpan(snr.noise))."
    }
}

/// The session as a strip, with a coral mark at each pickup.
struct NoiseStrip: View {
    let session: Session

    var body: some View {
        let marks = session.noiseMarks()
        let duration = session.duration(now: session.endedAt ?? .now)
        VStack(alignment: .leading, spacing: 10) {
            Text("Where the noise was").font(.display(17)).foregroundStyle(Palette.text)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Palette.lilac.opacity(0.35)
                    ForEach(Array(marks.enumerated()), id: \.offset) { _, m in
                        Palette.coral.frame(width: geo.size.width * (m.end - m.start)).offset(x: geo.size.width * m.start)
                    }
                }
                .clipShape(.rect(cornerRadius: 10))
            }
            .frame(height: 34)
            .accessibilityElement()
            .accessibilityLabel(stripLabel)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Text("0")
                    // First pickup's time under its mark, unless it would collide with the ends.
                    if let first = marks.first, first.start > 0.1, first.start < 0.78, let p = session.pickups.first {
                        Text(formatClock(p.at.timeIntervalSince(session.startedAt))).offset(x: geo.size.width * first.start)
                    }
                    Text(formatClock(duration)).frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .frame(height: 16)
            .font(.ui(12)).foregroundStyle(Palette.muted)
            .accessibilityHidden(true)
            if let s = session.longestStretch() {
                Text("Longest clean stretch: \(formatMinutes(s.to - s.from)), from \(formatClock(s.from)) to \(formatClock(s.to)).")
                    .font(.ui(13)).foregroundStyle(Color(hex: 0xC9CBE6))
            }
        }
        .padding(18)
        .background(Palette.card, in: .rect(cornerRadius: 18))
    }

    private var stripLabel: String {
        let times = session.pickups.map { formatClock($0.at.timeIntervalSince(session.startedAt)) }
        return times.isEmpty ? "Session timeline: no pickups" : "Session timeline: pickups at " + times.joined(separator: ", ")
    }
}
