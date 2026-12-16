import Testing
@testable import NoisyPartnerKit

/// Feeds z values held over [from, to) at 10 Hz and returns non-nil events.
private func run(_ d: inout PickupDetector, _ spans: [(z: Double, from: Double, to: Double)]) -> [DetectorEvent] {
    var out: [DetectorEvent] = []
    for span in spans {
        var t = span.from
        while t < span.to - 1e-9 {
            if let e = d.ingest(GravitySample(z: span.z, time: t)) { out.append(e) }
            t = (t * 10 + 1).rounded() / 10
        }
    }
    return out
}

@Test func settleThenPickupThenPutBack() {
    var d = PickupDetector()
    let events = run(&d, [(1.0, 0, 2), (-0.2, 2, 5), (1.0, 5, 7)])
    #expect(events == [.settledFaceDown, .pickedUp(at: 2.0), .putBack(at: 5.0)])
}

@Test func bumpUnderOneSecondIsIgnored() {
    var d = PickupDetector()
    let events = run(&d, [(1.0, 0, 2), (0.3, 2, 2.6), (1.0, 2.6, 4)])
    #expect(events == [.settledFaceDown])
}

@Test func liftBeforeFirstSettleIsNotAPickup() {
    var d = PickupDetector()
    let events = run(&d, [(-1.0, 0, 3), (1.0, 3, 5)])
    #expect(events == [.settledFaceDown])
}

@Test func resetAfterBackgroundGivesNoPhantomPickup() {
    var d = PickupDetector()
    _ = run(&d, [(1.0, 0, 2), (0.0, 2, 2.4)])
    d.reset()
    let after = run(&d, [(-1.0, 10, 13)])
    #expect(after == [])
    #expect(d.isFaceDown == false)
}
