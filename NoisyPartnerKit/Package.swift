// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NoisyPartnerKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "NoisyPartnerKit", targets: ["NoisyPartnerKit"])],
    targets: [
        .target(name: "NoisyPartnerKit"),
        .testTarget(name: "NoisyPartnerKitTests", dependencies: ["NoisyPartnerKit"]),
    ]
)
