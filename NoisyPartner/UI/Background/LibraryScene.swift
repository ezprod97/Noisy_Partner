import SwiftUI

/// A student sitting on a stack of books between shelves, scrolling.
enum LibraryScene {
    static func draw(in ctx: inout GraphicsContext, space s: SceneSpace, t: Double) {
        ctx.drawLayer { c in
            c.addFilter(.blur(radius: 0.7))
            let fill = GraphicsContext.Shading.color(SceneBackground.vignette)
            for (x0, width) in [(12.0, 110.0), (290.0, 88.0)] {
                for shelf in 0..<3 {
                    var x = x0
                    while x + 9 <= x0 + width {
                        let h = 30 + (Int(x) % 3 == 0 ? 4 : 0)
                        c.fill(Path(roundedRect: s.r(x, 594 + Double(shelf) * 38 + Double(34 - h), 9, Double(h)), cornerRadius: 1), with: fill)
                        x += 13
                    }
                }
            }
            for (x, y, w) in [(170.0, 688.0, 66.0), (176, 676, 56), (172, 664, 60)] {
                c.fill(Path(roundedRect: s.r(x, y, w, 12), cornerRadius: 2), with: fill)
            }
            c.fill(Path(ellipseIn: s.r(186, 600, 20, 20)), with: fill)
            var torso = Path(); torso.move(to: s.p(181, 622)); torso.addQuadCurve(to: s.p(204, 624), control: s.p(194, 616))
            torso.addLine(to: s.p(206, 664)); torso.addLine(to: s.p(179, 664)); torso.closeSubpath()
            c.fill(torso, with: fill)
            c.fill(Path(roundedRect: s.r(194, 656, 36, 8), cornerRadius: 4), with: fill)
            c.fill(Path(roundedRect: s.r(224, 656, 8, 30), cornerRadius: 4), with: fill)
            var arm = Path(); arm.move(to: s.p(200, 632)); arm.addLine(to: s.p(212, 642))
            c.stroke(arm, with: fill, style: StrokeStyle(lineWidth: 7 * s.kx, lineCap: .round))
            c.fill(Path(roundedRect: s.r(140, 693, 24, 5), cornerRadius: 1), with: fill)
            c.fill(Path(ellipseIn: s.r(204, 629, 22, 22)), with: .color(SceneBackground.glow.opacity(0.2)))
            c.fill(Path(roundedRect: s.r(212, 634, 7, 11), cornerRadius: 2), with: .color(SceneBackground.glow))
        }
    }
}
