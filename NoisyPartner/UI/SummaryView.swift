import NoisyPartnerKit
import SwiftUI

struct SummaryView: View {
    let summary: SessionSummary
    let session: Session
    let headline: String
    let closing: String
    let doneTitle: String
    let onDone: () -> Void
    /// Shown at the end of a session only; from History it would be circular.
    var onHistory: (() -> Void)? = nil
    /// Saves the after-session mood and note; the card is hidden when nil.
    var onAfterFeeling: ((Mood?, String?) -> Void)? = nil

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack(spacing: 16) {
                    PartnerFace(expression: face, size: 84)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(summary.mode.title) · \(formatMinutes(summary.duration)) · \(session.startedAt.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))").font(.ui(14)).foregroundStyle(Palette.muted)
                        Text(headline).font(.display(26)).foregroundStyle(Palette.text)
                            .accessibilityAddTraits(.isHeader)
                    }
                    Spacer(minLength: 0)
                }

                if let snr = SNR(session) {
                    SNRCard(snr: snr)
                    NoiseStrip(session: session)
                } else {
                    Text("Too short to score").font(.ui(15)).foregroundStyle(Palette.muted)
                        .frame(maxWidth: .infinity).padding(14).background(Palette.card, in: .rect(cornerRadius: 18))
                }

                if let onAfterFeeling { AfterFeelingCard(session: session, onChange: onAfterFeeling) }

                HStack(spacing: 12) {
                    StatTile(label: "Pickups", value: "\(summary.pickupCount)")
                    StatTile(label: "Longest streak", value: formatMinutes(summary.longestUntouched))
                }

                if summary.pickupCount > 0 {
                    BreakdownCard(title: "How you felt when you picked up", tint: Palette.lilac,
                                  rows: summary.moodCounts.map { ($0.0.emoji, $0.0.label, $0.1) },
                                  skipped: summary.skippedMood, total: summary.pickupCount)
                    BreakdownCard(title: "Why you picked up", tint: Palette.coral,
                                  rows: summary.reasonCounts.map { ($0.0.title, $0.0.title, $0.1) },
                                  skipped: summary.skippedReason, total: summary.pickupCount)
                }

                if !closing.isEmpty { QuotePanel(text: closing, size: 18) }

                HStack(spacing: 12) {
                    if let onHistory {
                        Button("History", action: onHistory).buttonStyle(SecondaryButtonStyle())
                    }
                    Button(doneTitle, action: onDone).buttonStyle(PrimaryButtonStyle())
                }
                .padding(.top, 8)
            }
            .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 20)
        }
    }

    private var face: PartnerExpression {
        if let snr = SNR(session) { return PartnerLines(seed: 0).expression(for: .sessionScored(signalPercent: snr.signalPercent)) }
        return summary.pickupCount <= 3 ? .proud : .content
    }
}

private struct BreakdownCard: View {
    let title: String
    let tint: Color
    let rows: [(label: String, spoken: String, count: Int)]
    let skipped: Int
    let total: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.display(17)).foregroundStyle(Palette.text)
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in bar(row.label, row.spoken, row.count) }
            if skipped > 0 { bar("Skipped", "Skipped", skipped, color: Palette.muted) }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card, in: .rect(cornerRadius: 18))
    }

    private func bar(_ label: String, _ spoken: String, _ count: Int, color: Color? = nil) -> some View {
        HStack(spacing: 12) {
            Text(label).font(label.count <= 2 ? .system(size: 22) : .ui(15)).foregroundStyle(Palette.text)
                .frame(width: label.count <= 2 ? 28 : 84, alignment: .leading)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Palette.cardBorder)
                    Capsule().fill(color ?? tint).frame(width: g.size.width * CGFloat(count) / CGFloat(max(total, 1)))
                }
            }
            .frame(height: 12)
            Text("\(count)").font(.ui(14)).foregroundStyle(Color(hex: 0xC9CBE6)).frame(width: 20, alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(spoken): \(count)")
    }
}
