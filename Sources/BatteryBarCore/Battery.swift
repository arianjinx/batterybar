/// What the battery is doing right now. One case per state the menubar draws differently.
public enum Charge: Equatable, Sendable {
  /// On battery. `minutesLeft` is nil while macOS is still estimating.
  case discharging(minutesLeft: Int?)
  /// On power and filling. `minutesToFull` is nil while macOS is still estimating.
  case charging(minutesToFull: Int?)
  /// On power and full.
  case full
  /// On power but held below full, such as by Optimized Battery Charging.
  case notCharging
}

/// One reading of the internal battery, parsed from IOKit at the boundary.
public struct Battery: Equatable, Sendable {
  /// 0...100.
  public var percent: Int
  public var charge: Charge
  public var cycleCount: Int?
  /// Full-charge capacity as a percentage of design capacity.
  public var healthPercent: Int?
  /// Power through the battery in watts: positive while charging, negative while discharging.
  public var watts: Double?

  public init(percent: Int, charge: Charge, cycleCount: Int? = nil, healthPercent: Int? = nil, watts: Double? = nil) {
    self.percent = percent
    self.charge = charge
    self.cycleCount = cycleCount
    self.healthPercent = healthPercent
    self.watts = watts
  }
}
