// swift-tools-version: 6.2
import PackageDescription

let approachableConcurrency: [SwiftSetting] = [
  .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
  .enableUpcomingFeature("InferIsolatedConformances"),
]

let package = Package(
  name: "BatteryBar",
  platforms: [.macOS(.v14)],
  targets: [
    .target(name: "BatteryBarCore", swiftSettings: approachableConcurrency),
    .executableTarget(
      name: "BatteryBar",
      dependencies: ["BatteryBarCore"],
      swiftSettings: approachableConcurrency + [.defaultIsolation(MainActor.self)]
    ),
    .testTarget(name: "BatteryBarCoreTests", dependencies: ["BatteryBarCore"], swiftSettings: approachableConcurrency),
  ]
)
