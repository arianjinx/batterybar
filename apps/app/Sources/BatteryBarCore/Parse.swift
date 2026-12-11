import Foundation

extension Battery {
  /// The AppleSmartBattery registry properties `parse` reads. Reading only these costs a tenth of copying them all.
  public static let registryKeys = ["CycleCount", "Voltage", "Amperage", "AppleRawMaxCapacity", "DesignCapacity", "BatteryData"]

  /// Builds a reading from one IOPS description dictionary, the AppleSmartBattery registry properties and
  /// `IOPSCopyExternalPowerAdapterDetails`, which `adapter` returns and `parse` calls only while on power.
  /// Returns nil for anything that is not the internal battery or lacks capacity keys.
  public static func parse(
    powerSource: [String: Any], registry: [String: Any]?, adapter: () -> [String: Any]? = { nil }
  ) -> Battery? {
    guard powerSource["Type"] as? String == "InternalBattery",
      let current = int(powerSource["Current Capacity"]),
      let max = int(powerSource["Max Capacity"]), max > 0
    else { return nil }

    let percent = Swift.min(100, Swift.max(0, Int((Double(current) / Double(max) * 100).rounded())))
    let onAC = powerSource["Power Source State"] as? String == "AC Power"
    let charge: Charge
    if !onAC {
      charge = .discharging(minutesLeft: minutes(powerSource["Time to Empty"]))
    } else if bool(powerSource["Is Charged"]) || percent == 100 {
      charge = .full
    } else if bool(powerSource["Is Charging"]) {
      charge = .charging(minutesToFull: minutes(powerSource["Time to Full Charge"]))
    } else {
      charge = .notCharging
    }

    return Battery(
      percent: percent,
      charge: charge,
      cycleCount: registry.flatMap { int($0["CycleCount"]) },
      healthPercent: registry.flatMap(health),
      watts: registry.flatMap(watts),
      adapterWatts: onAC ? adapter().flatMap { int($0["Watts"]) }.flatMap { $0 > 0 ? $0 : nil } : nil,
      lowPowerMode: bool(powerSource["LPM Active"])
    )
  }

  private static func health(_ registry: [String: Any]) -> Int? {
    let data = registry["BatteryData"] as? [String: Any]
    guard let raw = int(registry["AppleRawMaxCapacity"]) ?? int(data?["AppleRawMaxCapacity"]),
      let design = int(registry["DesignCapacity"]) ?? int(data?["DesignCapacity"]), design > 0
    else { return nil }
    return Swift.min(100, Swift.max(0, Int((Double(raw) / Double(design) * 100).rounded())))
  }

  private static func watts(_ registry: [String: Any]) -> Double? {
    guard let millivolts = int(registry["Voltage"]), let milliamps = int(registry["Amperage"]) else { return nil }
    return Double(millivolts) * Double(milliamps) / 1e6
  }

  /// IOKit hands signed values as unsigned 64-bit wraparounds, so read every integer by bit pattern.
  private static func int(_ value: Any?) -> Int? {
    guard let number = value as? NSNumber else { return nil }
    return Int(Int64(bitPattern: number.uint64Value))
  }

  private static func bool(_ value: Any?) -> Bool {
    (value as? NSNumber)?.boolValue ?? false
  }

  /// -1, 65535 and a missing key all mean macOS is still estimating.
  private static func minutes(_ value: Any?) -> Int? {
    guard let minutes = int(value), minutes >= 0, minutes != 65535 else { return nil }
    return minutes
  }
}
