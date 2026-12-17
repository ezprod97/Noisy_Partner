import NoisyPartnerKit
import SwiftUI

struct Walker: Sendable {
    enum Row: Sendable { case far, mid, near }
    enum Direction: Sendable { case left, right }
    var row: Row
    var direction: Direction
    /// Seconds to cross the screen.
    var speed: Double
    /// 0..<1 starting offset along the path.
    var phase: Double
    var scale: Double
}

/// Silhouette scenes behind every screen: crowd, dinner, library, phone close-up,
/// one at a time (6 s slots in a 24 s loop, ~1 s fades), dimmed and blurred by depth.
struct SceneBackground: View {
    nonisolated static let slot: Double = 6
    nonisolated static let sceneCount = 4
    nonisolated static let fade: Double = 1
    static let ink = [Color(hex: 0x202345), Color(hex: 0x262A53), Color(hex: 0x2C3060)]
    static let vignette = Color(hex: 0x373C76)
    static let glow = Palette.lilac

    var phase: SessionController.Phase = .idle
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let walkers = SceneBackground.walkers(seed: 7)

    nonisolated static func walkers(seed: UInt64) -> [Walker] {
        var rng = SplitMix64(seed: seed)
        let rows: [(Walker.Row, Int, ClosedRange<Double>, Double)] = [
            (.far, 20, 40...52, 0.42), (.mid, 18, 26...34, 0.68), (.near, 16, 18...24, 0.95),
        ]
        return rows.flatMap { row, count, speeds, scale in
            (0..<count).map { i in
                Walker(row: row, direction: i.isMultiple(of: 2) ? .right : .left,
                       speed: Double.random(in: speeds, using: &rng),
                       phase: (Double(i) + Double.random(in: 0..<1, using: &rng)) / Double(count),
                       scale: scale * Double.random(in: 0.92...1.08, using: &rng))
            }
        }
    }

    /// Frozen while the phone lies face down (screen is dark) and when Reduce Motion is on.
    nonisolated static func isPaused(phase: SessionController.Phase, reduceMotion: Bool) -> Bool {
        reduceMotion || phase == .faceDown   // screen is against the table then; nobody sees it
    }

    nonisolated static func sceneIndex(at t: TimeInterval) -> Int {
        Int(t.truncatingRemainder(dividingBy: slot * Double(sceneCount)) / slot)
    }

    nonisolated static func sceneOpacity(at t: TimeInterval) -> Double {
        let local = t.truncatingRemainder(dividingBy: slot)
        return min(1, local / fade, (slot - local) / fade)
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: Self.isPaused(phase: phase, reduceMotion: reduceMotion))) { context in
            let t = reduceMotion ? 3 : context.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                let index = Self.sceneIndex(at: t)
                ctx.opacity = Self.sceneOpacity(at: t)
                let space = SceneSpace(size: size)
                switch index {
                case 0: CrowdScene.draw(in: &ctx, space: space, walkers: walkers, t: t)
                case 1: DinnerScene.draw(in: &ctx, space: space, t: t)
                case 2: LibraryScene.draw(in: &ctx, space: space, t: t)
                default: PhoneScene.draw(in: &ctx, space: space, t: t)
                }
            }
        }
        .opacity(0.45)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .ignoresSafeArea()
    }
}

/// Maps the 390×844 design grid onto the real canvas.
struct SceneSpace {
    let size: CGSize
    var kx: CGFloat { size.width / 390 }
    var ky: CGFloat { size.height / 844 }
    func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * kx, y: y * ky) }
    func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect { CGRect(x: x * kx, y: y * ky, width: w * kx, height: h * ky) }
}

/// One standing/walking person, feet at `foot`, facing right unless `flip`.
enum Figure {
    static func draw(in ctx: inout GraphicsContext, at foot: CGPoint, scale s: CGFloat, flip: Bool, legSwing: Double, bob: CGFloat, color: Color) {
        var c = ctx
        c.translateBy(x: foot.x, y: foot.y + bob)
        c.scaleBy(x: flip ? -s : s, y: s)
        let fill = GraphicsContext.Shading.color(color)
        c.fill(Path(ellipseIn: CGRect(x: -5, y: -106, width: 20, height: 20)), with: fill)
        var torso = Path(); torso.move(to: CGPoint(x: -9, y: -84)); torso.addQuadCurve(to: CGPoint(x: 12, y: -81), control: CGPoint(x: 4, y: -90))
        torso.addLine(to: CGPoint(x: 15, y: -43)); torso.addLine(to: CGPoint(x: -12, y: -43)); torso.closeSubpath()
        c.fill(torso, with: fill)
        var arm = Path(); arm.move(to: CGPoint(x: 9, y: -78)); arm.addLine(to: CGPoint(x: 21, y: -62)); arm.addLine(to: CGPoint(x: 26, y: -66))
        c.stroke(arm, with: fill, style: StrokeStyle(lineWidth: 7, lineCap: .round))
        for (dx, sign) in [(-2.0, 1.0), (6.0, -1.0)] {
            var leg = c
            leg.translateBy(x: dx, y: -46)
            leg.rotate(by: .degrees(legSwing * sign))
            leg.fill(Path(roundedRect: CGRect(x: -4, y: 0, width: 8, height: 46), cornerRadius: 4), with: fill)
        }
        c.fill(Path(roundedRect: CGRect(x: 23, y: -72, width: 7, height: 11), cornerRadius: 2), with: .color(SceneBackground.glow))
    }
}
