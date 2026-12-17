import NoisyPartnerKit
import SwiftUI

struct HistoryView: View {
    let store: SessionStore
    @Environment(\.dismiss) private var dismiss
    @State private var sessions: [Session] = []
    @State private var opened: Session?

    var body: some View {
        NavigationStack {
            List(sessions) { s in
                let sum = SessionSummary(s, now: s.endedAt ?? s.startedAt)
                Button { opened = s } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(s.mode.title) · \(s.startedAt.formatted(date: .abbreviated, time: .shortened))")
                            .font(.display(17)).foregroundStyle(Palette.text)
                        Text("\(sum.pickupCount) pickups · longest streak \(formatMinutes(sum.longestUntouched))")
                            .font(.ui(14)).foregroundStyle(Palette.muted)
                    }
                    .frame(minHeight: 44)
                }
                .listRowBackground(Palette.card)
            }
            .overlay { if sessions.isEmpty { Text("No sessions yet.").font(.ui(16)).foregroundStyle(Palette.muted) } }
            .scrollContentBackground(.hidden)
            .background(Palette.ground)
            .navigationTitle("Past sessions")
            .toolbar { Button("Close") { dismiss() } }
            .sheet(item: $opened) { s in
                let sum = SessionSummary(s, now: s.endedAt ?? s.startedAt)
                var lines = PartnerLines(seed: UInt64(abs(s.id.hashValue)))
                SummaryView(summary: sum, session: s, headline: lines.line(for: .sessionEnd(sum, s.mode)),
                            closing: lines.closingLine(for: sum), doneTitle: "Close") { opened = nil }
                    .background(Palette.ground)
            }
        }
        .task { sessions = (try? store.all()) ?? [] }
        .preferredColorScheme(.dark)
    }
}
