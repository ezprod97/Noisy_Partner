import NoisyPartnerKit
import SwiftUI

/// Monday-first month grid with an SNR dot per scored day.
struct MonthCalendarView: View {
    let model: HistoryModel
    private let columns = Array(repeating: GridItem(.flexible(minimum: 0), spacing: 2), count: 7)

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Button { model.previousMonth() } label: { Image(systemName: "chevron.left").frame(width: 44, height: 44) }
                    .disabled(!model.canGoBack).accessibilityLabel("Previous month")
                Spacer()
                Text(model.grid.monthStart.formatted(.dateTime.month(.wide).year())).font(.display(17)).foregroundStyle(Palette.text)
                Spacer()
                Button { model.nextMonth() } label: { Image(systemName: "chevron.right").frame(width: 44, height: 44) }
                    .disabled(!model.canGoForward).accessibilityLabel("Next month")
            }
            .foregroundStyle(Color(hex: 0xC9CBE6))

            LazyVGrid(columns: columns, spacing: 2) {
                ForEach(Array(["M", "T", "W", "T", "F", "S", "S"].enumerated()), id: \.offset) { _, w in
                    Text(w).font(.ui(12)).foregroundStyle(Palette.muted).accessibilityHidden(true)
                }
                ForEach(Array(model.grid.cells.enumerated()), id: \.offset) { _, day in
                    if let day { cell(day) } else { Color.clear.frame(height: 38) }
                }
            }

            HStack(spacing: 16) {
                key(Palette.lilac, "80 / 20 or better")
                key(Palette.coral, "Below target")
            }
            .font(.ui(12)).foregroundStyle(Palette.muted)
        }
        .padding(14)
        .background(Palette.card, in: .rect(cornerRadius: 18))
    }

    private func cell(_ day: Date) -> some View {
        let score = model.dayScores[day]
        let future = model.isFuture(day)
        let selected = day == model.selectedDay
        return Button { model.select(day) } label: {
            VStack(spacing: 3) {
                Text(day.formatted(.dateTime.day())).font(.ui(14, model.isToday(day) ? .semibold : .regular))
                Circle().fill(score.map { $0.onTarget ? Palette.lilac : Palette.coral } ?? .clear).frame(width: 6, height: 6)
            }
            .frame(maxWidth: .infinity, minHeight: 38)
            .foregroundStyle(future ? Color(hex: 0x8C8FB3) : Palette.text)
            .background(model.isToday(day) ? Palette.cardBorder : .clear, in: .rect(cornerRadius: 12))
            .overlay { if selected { RoundedRectangle(cornerRadius: 12).stroke(Palette.lilac, lineWidth: 1.5) } }
        }
        .buttonStyle(.plain)
        .disabled(future)
        .accessibilityLabel(label(day, score))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func label(_ day: Date, _ score: DayScore?) -> String {
        let date = day.formatted(.dateTime.day().month(.wide))
        guard let score else { return "\(date), no session" }
        return "\(date), SNR \(score.signalPercent), \(score.onTarget ? "on target" : "below target")"
    }

    private func key(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 6) { Circle().fill(color).frame(width: 8, height: 8); Text(text) }
    }
}
