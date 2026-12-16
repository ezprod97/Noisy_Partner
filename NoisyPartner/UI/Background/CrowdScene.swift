import SwiftUI

enum CrowdScene {
    static func draw(in ctx: inout GraphicsContext, space: SceneSpace, walkers: [Walker], t: Double) {
        let rows: [(Walker.Row, CGFloat, CGFloat, Double)] = [(.far, 342, 2.6, 0.7), (.mid, 652, 1.2, 0.85), (.near, 704, 0, 1)]
        for (i, (row, ground, blur, alpha)) in rows.enumerated() {
            ctx.drawLayer { layer in
                if blur > 0 { layer.addFilter(.blur(radius: blur)) }
                layer.opacity = alpha
                for w in walkers where w.row == row {
                    let progress = (t / w.speed + w.phase).truncatingRemainder(dividingBy: 1)
                    let x = w.direction == .right ? -40 + 470 * progress : 430 - 470 * progress
                    let stride = t * 4 + w.phase * 10
                    Figure.draw(in: &layer, at: space.p(x, ground), scale: w.scale * space.kx,
                                flip: w.direction == .left, legSwing: sin(stride * .pi) * 20,
                                bob: -abs(sin(stride * .pi)) * 2 * space.ky, color: SceneBackground.ink[i])
                }
            }
        }
    }
}
