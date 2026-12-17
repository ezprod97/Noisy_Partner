import SwiftUI

/// Close-up of a phone with the feed scrolling under a thumb.
enum PhoneScene {
    static func draw(in ctx: inout GraphicsContext, space s: SceneSpace, t: Double) {
        ctx.drawLayer { c in
            c.addFilter(.blur(radius: 0.7))
            c.fill(Path(roundedRect: s.r(292, 196, 74, 128), cornerRadius: 12), with: .color(SceneBackground.vignette))
            let screen = s.r(300, 208, 58, 104)
            c.fill(Path(roundedRect: screen, cornerRadius: 6), with: .color(Palette.card))
            var feed = c
            feed.clip(to: Path(roundedRect: screen, cornerRadius: 6))
            let offset = (t / 2.4).truncatingRemainder(dividingBy: 1) * 40
            for i in 0..<5 {
                let y = 214 + Double(i) * 40 - offset
                feed.fill(Path(roundedRect: s.r(306, y, 46, 26), cornerRadius: 4), with: .color(SceneBackground.glow.opacity(0.55)))
                feed.fill(Path(roundedRect: s.r(306, y + 30, Double(30 + (i % 2) * 6), 5), cornerRadius: 2), with: .color(SceneBackground.glow.opacity(0.4)))
            }
            let thumbY = 276 + sin(t * 4) * 3
            c.fill(Path(ellipseIn: s.r(338, thumbY, 24, 32)), with: .color(Color(hex: 0x454A88)))
        }
    }
}
