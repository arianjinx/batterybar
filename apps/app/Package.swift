// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "BatteryBar",
  platforms: [.macOS(.v14)],
  targets: [
    .target(name: "BatteryBarCore"),
    .executableTarget(
      name: "BatteryBar",
      dependencies: ["BatteryBarCore"],
      swiftSettings: [.defaultIsolation(MainActor.self)]
    ),
    .testTarget(name: "BatteryBarCoreTests", dependencies: ["BatteryBarCore"]),
  ]
)
