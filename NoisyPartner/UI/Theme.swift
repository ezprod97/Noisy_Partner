import SwiftUI

enum Palette {
    static let ground = Color(hex: 0x15172B)
    static let night = Color(hex: 0x0E0F1E)
    static let coral = Color(hex: 0xFF7A59)
    static let coralLight = Color(hex: 0xFF9B80)
    static let blush = Color(hex: 0xFF5F8A)
    static let lilac = Color(hex: 0xB9A7FF)
    static let lilacText = Color(hex: 0xD9CFFF)
    static let text = Color(hex: 0xF4F2FF)
    static let muted = Color(hex: 0xB4B7D6)
    static let card = Color(hex: 0x1D2040)
    static let cardBorder = Color(hex: 0x2E3160)
    static let pill = Color(hex: 0x23264A)
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

extension Font {
    /// Fredoka: headings and the partner's lines.
    static func display(_ size: CGFloat, _ weight: Font.Weight = .semibold, relativeTo style: Font.TextStyle = .title3) -> Font {
        .custom("Fredoka", size: size, relativeTo: style).weight(weight)
    }
    /// Inter: body text.
    static func ui(_ size: CGFloat, _ weight: Font.Weight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("Inter", size: size, relativeTo: style).weight(weight)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.display(19))
            .foregroundStyle(Palette.ground)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(Palette.coral.opacity(configuration.isPressed ? 0.8 : 1), in: .rect(cornerRadius: 18))
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.display(18))
            .foregroundStyle(Palette.text)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Palette.pill.opacity(configuration.isPressed ? 0.7 : 1), in: .rect(cornerRadius: 18))
    }
}

/// Partner quotes always sit on a panel so they stay readable over the background.
struct QuotePanel: View {
    let text: String
    var size: CGFloat = 20
    var body: some View {
        Text(text)
            .font(.display(size, .medium))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 20).padding(.vertical, 14)
            .background(.ultraThinMaterial.opacity(0.6), in: .rect(cornerRadius: 18))
            .background(Palette.night.opacity(0.85), in: .rect(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(Palette.cardBorder))
    }
}

struct Pill: View {
    let text: String
    var body: some View {
        Text(text).font(.ui(14, .semibold)).foregroundStyle(Palette.lilacText)
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(Palette.pill, in: .capsule)
    }
}

struct StatTile: View {
    let label: String
    let value: String
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.ui(13)).foregroundStyle(Palette.muted)
            Text(value).font(.display(32)).foregroundStyle(Palette.text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Palette.card, in: .rect(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }
}

func formatMinutes(_ t: TimeInterval) -> String {
    let m = Int(t / 60)
    return m >= 60 ? "\(m / 60) h \(m % 60) min" : "\(m) min"
}
