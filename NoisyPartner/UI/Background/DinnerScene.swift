import SwiftUI

/// A couple at a candlelit table, each on their own phone.
enum DinnerScene {
    static func draw(in ctx: inout GraphicsContext, space s: SceneSpace, t: Double) {
        ctx.drawLayer { c in
            c.addFilter(.blur(radius: 0.7))
            let fill = GraphicsContext.Shading.color(SceneBackground.vignette)
            for flip in [false, true] {
                var d = c
                if flip { d.translateBy(x: s.size.width, y: 0); d.scaleBy(x: -1, y: 1) }
                d.fill(Path(ellipseIn: s.r(102, 594, 20, 20)), with: fill)
                var torso = Path(); torso.move(to: s.p(97, 616)); torso.addQuadCurve(to: s.p(120, 618), control: s.p(110, 610))
                torso.addLine(to: s.p(122, 654)); torso.addLine(to: s.p(95, 654)); torso.closeSubpath()
                d.fill(torso, with: fill)
                d.fill(Path(roundedRect: s.r(92, 652, 44, 7), cornerRadius: 3), with: fill)
                d.fill(Path(roundedRect: s.r(94, 658, 6, 40), cornerRadius: 3), with: fill)
                d.fill(Path(roundedRect: s.r(128, 652, 7, 46), cornerRadius: 3), with: fill)
                var arm = Path(); arm.move(to: s.p(116, 626)); arm.addLine(to: s.p(128, 638))
                d.stroke(arm, with: fill, style: StrokeStyle(lineWidth: 7 * s.kx, lineCap: .round))
                d.fill(Path(ellipseIn: s.r(120, 625, 22, 22)), with: .color(SceneBackground.glow.opacity(0.2)))
                d.fill(Path(roundedRect: s.r(128, 630, 7, 11), cornerRadius: 2), with: .color(SceneBackground.glow))
            }
            c.fill(Path(roundedRect: s.r(140, 644, 110, 8), cornerRadius: 3), with: fill)
            c.fill(Path(s.r(152, 652, 6, 46)), with: fill)
            c.fill(Path(s.r(232, 652, 6, 46)), with: fill)
            let plate = GraphicsContext.Shading.color(Color(hex: 0x454A88))
            c.fill(Path(ellipseIn: s.r(155, 639, 26, 6)), with: plate)
            c.fill(Path(ellipseIn: s.r(209, 639, 26, 6)), with: plate)
            c.fill(Path(roundedRect: s.r(192, 624, 6, 18), cornerRadius: 2), with: plate)
            let flicker = 0.75 + 0.25 * sin(t * 10)
            c.fill(Path(ellipseIn: s.r(191, 610, 8, 14)), with: .color(Palette.coral.opacity(flicker)))
        }
    }
}
