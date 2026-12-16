import CoreMotion
import Foundation
import NoisyPartnerKit

@MainActor protocol MotionSource: AnyObject {
    func start(_ handler: @escaping @MainActor (GravitySample) -> Void)
    func stop()
}

/// Core Motion device-motion at 10 Hz. Sample times are wall-clock seconds since 1970.
@MainActor final class LiveMotionSource: MotionSource {
    private let manager = CMMotionManager()

    func start(_ handler: @escaping @MainActor (GravitySample) -> Void) {
        guard manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 0.1
        manager.startDeviceMotionUpdates(to: .main) { motion, _ in
            guard let motion else { return }
            let sample = GravitySample(z: motion.gravity.z, time: Date().timeIntervalSince1970)
            MainActor.assumeIsolated { handler(sample) }
        }
    }

    func stop() { manager.stopDeviceMotionUpdates() }
}
