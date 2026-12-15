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

  /// True while a power adapter feeds the Mac.
  public var onPower: Bool {
    if case .discharging = self { return false }
    return true
  }
}

/// The battery's condition in words, from its health percent.
public enum Condition: String, Equatable, Sendable, CaseIterable {
  case good = "Good"
  case fair = "Fair"
  case poor = "Poor"

  /// Good from 80% of design capacity, Fair from 60%, Poor below.
  public init(healthPercent: Int) {
    self = healthPercent >= 80 ? .good : healthPercent >= 60 ? .fair : .poor
  }
}

/// One reading of the internal battery, parsed from IOKit at the boundary.
public struct Battery: Equatable, Sendable {
  /// The charge in 0...100. `init` stops the program on any other value.
  public let percent: Int
  public var charge: Charge
  public var cycleCount: Int?
  /// Full-charge capacity as a percentage of design capacity.
  public var healthPercent: Int?
  /// Power through the battery in watts: positive while charging, negative while discharging.
  public var watts: Double?
  /// The connected power adapter's rating in watts, nil when none is connected or macOS does not say.
  public var adapterWatts: Int?
  /// True while Low Power Mode is on.
  public var lowPowerMode: Bool

  public init(
    percent: Int, charge: Charge, cycleCount: Int? = nil, healthPercent: Int? = nil, watts: Double? = nil,
    adapterWatts: Int? = nil, lowPowerMode: Bool = false
  ) {
    precondition((0...100).contains(percent), "a battery percent is 0...100, not \(percent)")
    self.percent = percent
    self.charge = charge
    self.cycleCount = cycleCount
    self.healthPercent = healthPercent
    self.watts = watts
    self.adapterWatts = adapterWatts
    self.lowPowerMode = lowPowerMode
  }

  public var condition: Condition? { healthPercent.map(Condition.init(healthPercent:)) }
}
