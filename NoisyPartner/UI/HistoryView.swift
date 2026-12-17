import NoisyPartnerKit
import SwiftUI

struct HistoryView: View {
    let store: SessionStore
    @Environment(\.dismiss) private var dismiss
    @State private var model: HistoryModel?
    @State private var opened: Session?

    var body: some View {
        NavigationStack {
            ZStack {
                Palette.ground.ignoresSafeArea()
                SceneBackground(phase: .idle)
                ScrollView {
                    if let model {
                        VStack(alignment: .leading, spacing: 16) {
                            Text(model.weekLine).font(.ui(15)).foregroundStyle(Color(hex: 0xC9CBE6))
                            MonthCalendarView(model: model)
                            SNRCurveView(curve: model.curve)
                            DaySessionsView(day: model.selectedDay, sessions: model.sessionsOnSelectedDay) { opened = $0 }
                        }
                        .padding(.horizontal, 24).padding(.bottom, 24)
                    }
                }
            }
            .navigationTitle("History")
            .toolbar { Button("Close") { dismiss() } }
            .sheet(item: $opened) { s in
                let sum = SessionSummary(s, now: s.endedAt ?? s.startedAt)
                var lines = PartnerLines(seed: PartnerLines.seed(for: s.id))
                let headline = SNR(s).map { lines.line(for: .sessionScored(signalPercent: $0.signalPercent)) }
                    ?? lines.line(for: .sessionEnd(sum, s.mode))
                SummaryView(summary: sum, session: s, headline: headline,
                            closing: lines.closingLine(for: sum), doneTitle: "Close", onDone: { opened = nil },
                            onAfterFeeling: { mood, note in
                                var edited = s
                                edited.setAfterFeeling(mood: mood, note: note)
                                try? store.save(edited)
                                model?.update(edited)
                            })
                    .background(Palette.ground)
            }
        }
        .task { model = HistoryModel(sessions: (try? store.all()) ?? [], today: .now, calendar: .current) }
        .preferredColorScheme(.dark)
    }
}
