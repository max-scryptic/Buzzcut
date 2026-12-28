// swift-tools-version:6.0
import PackageDescription
let package = Package(
  name: "BuzzcutCore",
  platforms: [.macOS("26.0")],
  products: [.library(name: "BuzzcutCore", targets: ["BuzzcutCore"])],
  targets: [
    .target(name: "BuzzcutCore", swiftSettings: [.swiftLanguageMode(.v5)]),
    .executableTarget(name: "buzzcut", dependencies: ["BuzzcutCore"], swiftSettings: [.swiftLanguageMode(.v5)]),
    .testTarget(name: "BuzzcutCoreTests", dependencies: ["BuzzcutCore"], swiftSettings: [.swiftLanguageMode(.v5)]),
  ])
