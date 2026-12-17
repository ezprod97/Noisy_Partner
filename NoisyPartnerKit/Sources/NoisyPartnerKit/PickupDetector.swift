import Foundation

/// One Core Motion gravity reading. `z` ≈ +1 face down, ≈ −1 face up.
public struct GravitySample: Sendable {
    public var z: Double
    public var time: TimeInterval
    public init(z: Double, time: TimeInterval) { self.z = z; self.time = time }
}

public enum DetectorEvent: Equatable, Sendable {
    case settledFaceDown
    /// `at` is when the phone first left face-down, not when the hold elapsed.
    case pickedUp(at: TimeInterval)
    /// `at` is when the phone first returned face down.
    case putBack(at: TimeInterval)
}

/// Turns gravity samples into face-down / pickup / put-back events, ignoring
/// tilts shorter than `pickupHold` (table bumps).
public struct PickupDetector: Sendable {
    private enum State: Sendable { case waitingForFirstSettle, faceDown, lifted }

    public let faceDownZ: Double
    public let liftedZ: Double
    public let pickupHold: TimeInterval
    public let settleHold: TimeInterval

    private var state: State = .waitingForFirstSettle
    private var faceDownSince: TimeInterval?
    private var liftedSince: TimeInterval?

    public init(faceDownZ: Double = 0.8, liftedZ: Double = 0.5,
                pickupHold: TimeInterval = 1.0, settleHold: TimeInterval = 0.5) {
        self.faceDownZ = faceDownZ
        self.liftedZ = liftedZ
        self.pickupHold = pickupHold
        self.settleHold = settleHold
    }

    public var isFaceDown: Bool { state == .faceDown }

    public mutating func reset() {
        state = .waitingForFirstSettle
        faceDownSince = nil
        liftedSince = nil
    }

    public mutating func ingest(_ s: GravitySample) -> DetectorEvent? {
        // Track how long the phone has continuously been face down / lifted.
        if s.z >= faceDownZ { faceDownSince = faceDownSince ?? s.time } else { faceDownSince = nil }
        if s.z < liftedZ { liftedSince = liftedSince ?? s.time } else { liftedSince = nil }

        switch state {
        case .waitingForFirstSettle:
            if let since = faceDownSince, s.time - since >= settleHold - 1e-9 {
                state = .faceDown
                return .settledFaceDown
            }
        case .faceDown:
            if let since = liftedSince, s.time - since >= pickupHold - 1e-9 {
                state = .lifted
                return .pickedUp(at: since)
            }
        case .lifted:
            if let since = faceDownSince, s.time - since >= settleHold - 1e-9 {
                state = .faceDown
                return .putBack(at: since)
            }
        }
        return nil
    }
}
