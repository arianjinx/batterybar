/// A notification the app posts.
public enum Alert: Equatable, Sendable {
  /// The battery fell to `percent`, at or below `threshold`, while on battery.
  case low(threshold: Int, percent: Int)
  /// The battery reached full on power.
  case full
}

/// Decides when to notify, one reading at a time.
///
/// A low threshold is announced once when the battery falls to it while discharging, and re-arms only after the
/// percent rises above it. When one reading crosses several thresholds, one alert names the lowest. Full is
/// announced once per charge, and re-arms when the Mac goes back on battery.
public struct Alerts: Equatable, Sendable {
  public private(set) var announcedLow: Set<Int>
  public private(set) var announcedFull: Bool

  /// The state at launch. A battery already full at launch is not announced again.
  public init(seed: Battery? = nil) {
    announcedLow = []
    announcedFull = seed?.charge == .full
  }

  /// Folds in one reading and returns the alert to post now, if any.
  public mutating func next(_ battery: Battery, settings: Settings) -> Alert? {
    announcedLow = announcedLow.filter { battery.percent <= $0 }
    if battery.charge == .full {
      guard !announcedFull else { return nil }
      announcedFull = true
      return settings.fullAlert ? .full : nil
    }
    guard !battery.charge.onPower else { return nil }
    announcedFull = false
    let crossed = settings.lowThresholds.filter { battery.percent <= $0 && !announcedLow.contains($0) }
    guard let lowest = crossed.min() else { return nil }
    announcedLow.formUnion(crossed)
    return settings.lowAlerts ? .low(threshold: lowest, percent: battery.percent) : nil
  }
}
