// swift-tools-version:6.0
import PackageDescription
let package = Package(
  name: "BreathlessCore",
  platforms: [.macOS("26.0")],
  products: [.library(name: "BreathlessCore", targets: ["BreathlessCore"])],
  targets: [
    .target(name: "BreathlessCore", swiftSettings: [.swiftLanguageMode(.v5)]),
    .executableTarget(name: "breathless", dependencies: ["BreathlessCore"], swiftSettings: [.swiftLanguageMode(.v5)]),
    .testTarget(name: "BreathlessCoreTests", dependencies: ["BreathlessCore"], swiftSettings: [.swiftLanguageMode(.v5)]),
  ])
