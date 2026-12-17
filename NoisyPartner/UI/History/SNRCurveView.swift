import Charts
import NoisyPartnerKit
import SwiftUI

/// Signal % per day over the last 14 days, with the 80 / 20 target line. The line breaks over days with no score.
struct SNRCurveView: View {
    let curve: [(day: Date, percent: Int?)]

    private struct Point: Identifiable {
        let day: Date, percent: Int, run: Int
        var id: Date { day }
    }

    private var points: [Point] {
        var run = 0, result: [Point] = [], lastWasNil = false
        for entry in curve {
            guard let p = entry.percent else { lastWasNil = true; continue }
            if lastWasNil && !result.isEmpty { run += 1 }
            lastWasNil = false
            result.append(Point(day: entry.day, percent: p, run: run))
        }
        return result
    }

    var body: some View {
        let pts = points
        let lowest = pts.map(\.percent).min() ?? 40
        let lower = min(40, lowest / 10 * 10)
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("Signal, last 14 days").font(.display(17)).foregroundStyle(Palette.text)
                SNRInfoButton().padding(.vertical, -14).padding(.leading, -10)
                Spacer()
                Text("% of time phone down").font(.ui(12)).foregroundStyle(Palette.muted)
            }
            Chart {
                RuleMark(y: .value("Target", SNR.target))
                    .foregroundStyle(Palette.text.opacity(0.45))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
                    .annotation(position: .bottom, alignment: .trailing) {
                        Text("80 / 20 target").font(.ui(11)).foregroundStyle(Color(hex: 0xC9CBE6))
                    }
                ForEach(pts) { p in
                    LineMark(x: .value("Day", p.day, unit: .day), y: .value("Signal", p.percent), series: .value("Run", p.run))
                        .foregroundStyle(Palette.lilac)
                        .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    PointMark(x: .value("Day", p.day, unit: .day), y: .value("Signal", p.percent))
                        .foregroundStyle(p.percent >= SNR.target ? Palette.lilac : Palette.coral)
                        .symbolSize(p.day == curve.last?.day ? 90 : 45)
                }
            }
            .chartYScale(domain: lower...100)
            .chartXScale(domain: (curve.first?.day ?? .now)...(curve.last?.day ?? .now), range: .plotDimension(padding: 10))
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 3)) { _ in
                    AxisValueLabel(format: .dateTime.day()).foregroundStyle(Palette.muted)
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: [lower, 100]) { _ in
                    AxisValueLabel().foregroundStyle(Palette.muted)
                }
            }
            .frame(height: 150)
            .overlay { if pts.isEmpty { Text("No scores in the last 14 days.").font(.ui(14)).foregroundStyle(Palette.muted) } }
            .accessibilityElement()
            .accessibilityLabel(summary(pts))
        }
        .padding(.horizontal, 18).padding(.vertical, 14)
        .background(Palette.card, in: .rect(cornerRadius: 18))
    }

    private func summary(_ pts: [Point]) -> String {
        guard !pts.isEmpty else { return "Signal chart, last 14 days: no scores yet." }
        let on = pts.filter { $0.percent >= SNR.target }.count
        let latest = pts.last!.percent
        return "Signal chart, last 14 days: \(pts.count) days scored, \(on) on target. Latest \(latest) percent."
    }
}
