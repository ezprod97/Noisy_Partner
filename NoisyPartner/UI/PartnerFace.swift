import NoisyPartnerKit
import SwiftUI

/// The partner: a coral round face drawn on a 148-point grid, scaled to `size`.
struct PartnerFace: View {
    let expression: PartnerExpression
    var size: CGFloat = 148

    var body: some View {
        Canvas { ctx, canvas in
            let k = canvas.width / 148
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * k, y: y * k) }
            let ink = GraphicsContext.Shading.color(Palette.ground)
            let stroke = StrokeStyle(lineWidth: 5 * k, lineCap: .round)
            func curve(_ a: CGPoint, _ c: CGPoint, _ b: CGPoint) -> Path {
                var path = Path(); path.move(to: a); path.addQuadCurve(to: b, control: c); return path
            }
            func line(_ a: CGPoint, _ b: CGPoint) -> Path { var path = Path(); path.move(to: a); path.addLine(to: b); return path }

            ctx.fill(Path(ellipseIn: CGRect(x: 12 * k, y: 22 * k, width: 124 * k, height: 116 * k)), with: .color(Palette.coral))
            ctx.fill(Path(ellipseIn: CGRect(x: 38 * k, y: 49 * k, width: 32 * k, height: 18 * k)), with: .color(Palette.coralLight))

            switch expression {
            case .content, .happy:
                ctx.stroke(curve(p(48, 76), p(56, 67), p(64, 76)), with: ink, style: stroke)
                ctx.stroke(curve(p(84, 76), p(92, 67), p(100, 76)), with: ink, style: stroke)
                ctx.stroke(curve(p(62, 96), p(74, 108), p(86, 96)), with: ink, style: stroke)
                ctx.fill(Path(ellipseIn: CGRect(x: 38 * k, y: 86 * k, width: 12 * k, height: 12 * k)), with: .color(Palette.blush.opacity(0.6)))
                ctx.fill(Path(ellipseIn: CGRect(x: 98 * k, y: 86 * k, width: 12 * k, height: 12 * k)), with: .color(Palette.blush.opacity(0.6)))
            case .asleep:
                ctx.stroke(curve(p(48, 78), p(56, 85), p(64, 78)), with: ink, style: stroke)
                ctx.stroke(curve(p(84, 78), p(92, 85), p(100, 78)), with: ink, style: stroke)
                ctx.stroke(curve(p(66, 98), p(74, 104), p(82, 98)), with: ink, style: stroke)
                ctx.draw(Text("z").font(.display(18 * k)).foregroundStyle(Palette.lilac), at: p(116, 34))
                ctx.draw(Text("z").font(.display(13 * k)).foregroundStyle(Palette.lilac), at: p(128, 20))
            case .annoyed:
                ctx.stroke(line(p(44, 62), p(64, 69)), with: ink, style: stroke)
                ctx.stroke(line(p(104, 62), p(84, 69)), with: ink, style: stroke)
                ctx.fill(Path(ellipseIn: CGRect(x: 50 * k, y: 74 * k, width: 12 * k, height: 12 * k)), with: ink)
                ctx.fill(Path(ellipseIn: CGRect(x: 86 * k, y: 74 * k, width: 12 * k, height: 12 * k)), with: ink)
                ctx.stroke(curve(p(60, 106), p(74, 96), p(88, 106)), with: ink, style: stroke)
            case .proud:
                ctx.stroke(curve(p(48, 76), p(56, 67), p(64, 76)), with: ink, style: stroke)
                ctx.stroke(curve(p(84, 76), p(92, 67), p(100, 76)), with: ink, style: stroke)
                var mouth = Path(); mouth.move(to: p(56, 92)); mouth.addQuadCurve(to: p(92, 92), control: p(74, 114)); mouth.closeSubpath()
                ctx.fill(mouth, with: ink)
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement()
        .accessibilityLabel("Partner, \(label)")
    }

    private var label: String {
        switch expression {
        case .content: "content"
        case .asleep: "calm, eyes closed"
        case .annoyed: "annoyed"
        case .happy: "happy"
        case .proud: "proud"
        }
    }
}

#Preview {
    HStack { ForEach(Array([PartnerExpression.content, .asleep, .annoyed, .proud].enumerated()), id: \.offset) { PartnerFace(expression: $0.element, size: 80) } }
        .padding().background(Palette.ground)
}
