import Foundation
import Testing
@testable import BatteryBarCore

func source(
  capacity: Int = 53, state: String = "Battery Power", charging: Bool = false, charged: Bool = false,
  empty: Int? = 88, full: Int? = nil, type: String = "InternalBattery"
) -> [String: Any] {
  var dict: [String: Any] = [
    "Type": type, "Current Capacity": capacity, "Max Capacity": 100,
    "Power Source State": state, "Is Charging": charging, "Is Charged": charged,
  ]
  if let empty { dict["Time to Empty"] = empty }
  if let full { dict["Time to Full Charge"] = full }
  return dict
}

func realRegistry() -> [String: Any] { [
  "CycleCount": 138, "Voltage": 11272, "Amperage": UInt64(18446744073709548701),
  "BatteryData": ["AppleRawMaxCapacity": 5348, "DesignCapacity": 6249],
] }

@Suite struct Parsing {
  @Test func realReading() throws {
    let battery = try #require(Battery.parse(powerSource: source(), registry: realRegistry()))
    #expect(battery.percent == 53)
    #expect(battery.charge == .discharging(minutesLeft: 88))
    #expect(battery.cycleCount == 138)
    #expect(battery.healthPercent == 86)
    #expect(abs(try #require(battery.watts) - (-32.86)) < 0.01)
    #expect(Readout.bubble(battery) == "1:28 left")
    #expect(Readout.iconText(battery) == "53%")
    #expect(Readout.details(battery) == [
      "53% · 1:28 left", "Power Source: Battery", "Cycle Count: 138", "Maximum Capacity: 86%", "Power Draw: 32.9 W",
    ])
  }

  @Test func healthReadsTopLevelKeysAndClamps() throws {
    let registry: [String: Any] = ["AppleRawMaxCapacity": 7000, "DesignCapacity": 6249]
    let battery = try #require(Battery.parse(powerSource: source(), registry: registry))
    #expect(battery.healthPercent == 100)
    #expect(battery.watts == nil)
  }

  @Test(arguments: [-1, 65535])
  func unknownTimeMeansCalculating(minutes: Int) throws {
    let battery = try #require(Battery.parse(powerSource: source(empty: minutes), registry: nil))
    #expect(Readout.bubble(battery) == "Calculating…")
    #expect(Readout.details(battery) == ["53% · Calculating…", "Power Source: Battery"])
  }

  @Test func missingTimeMeansCalculating() throws {
    let battery = try #require(Battery.parse(powerSource: source(empty: nil), registry: nil))
    #expect(battery.charge == .discharging(minutesLeft: nil))
  }

  @Test func charging() throws {
    let dict = source(state: "AC Power", charging: true, empty: nil, full: 45)
    let battery = try #require(Battery.parse(powerSource: dict, registry: nil))
    #expect(battery.charge == .charging(minutesToFull: 45))
    #expect(Readout.bubble(battery) == "0:45 to full")
    let estimating = try #require(Battery.parse(powerSource: source(state: "AC Power", charging: true, empty: nil, full: -1), registry: nil))
    #expect(Readout.bubble(estimating) == "Charging")
  }

  @Test func full() throws {
    let charged = try #require(Battery.parse(powerSource: source(capacity: 98, state: "AC Power", charged: true, empty: nil), registry: nil))
    #expect(Readout.bubble(charged) == "Charged")
    let hundred = try #require(Battery.parse(powerSource: source(capacity: 100, state: "AC Power", empty: nil), registry: nil))
    #expect(hundred.charge == .full)
  }

  @Test func heldBelowFull() throws {
    let battery = try #require(Battery.parse(powerSource: source(capacity: 80, state: "AC Power", empty: nil), registry: nil))
    #expect(Readout.bubble(battery) == "Not charging")
  }

  @Test func rejectsOtherSourcesAndMissingCapacity() {
    #expect(Battery.parse(powerSource: source(type: "UPS"), registry: nil) == nil)
    #expect(Battery.parse(powerSource: ["Type": "InternalBattery"], registry: nil) == nil)
  }

  @Test func aPercentOutside0To100StopsTheProgram() async {
    await #expect(processExitsWith: .failure) { _ = Battery(percent: 101, charge: .full) }
    await #expect(processExitsWith: .failure) { _ = Battery(percent: -1, charge: .full) }
  }

  @Test func clockFormatsHoursAndMinutes() {
    #expect(Readout.clock(minutes: 5) == "0:05")
    #expect(Readout.clock(minutes: 130) == "2:10")
  }
}
