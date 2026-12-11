import Foundation

/// The text the app shows for a `Battery`.
public enum Readout {
  public static func iconText(_ battery: Battery) -> String {
    "\(battery.percent)%"
  }

  public static func bubble(_ battery: Battery) -> String {
    switch battery.charge {
    case .discharging(let minutes): minutes.map(clock(minutes:)) ?? "Calculating…"
    case .charging(let minutes): minutes.map { "\(clock(minutes: $0)) to full" } ?? "Charging"
    case .full: "Charged"
    case .notCharging: "Not charging"
    }
  }

  /// "H:MM".
  public static func clock(minutes: Int) -> String {
    String(format: "%d:%02d", minutes / 60, minutes % 60)
  }

  /// Menu lines, top to bottom. A value that is unknown has no line.
  public static func details(_ battery: Battery) -> [String] {
    var lines = ["\(battery.percent)% · \(summary(battery.charge))"]
    switch battery.charge {
    case .discharging: lines.append("Power source: Battery")
    case .charging, .full, .notCharging: lines.append("Power source: Power adapter")
    }
    if let cycles = battery.cycleCount { lines.append("Cycle count: \(cycles)") }
    if let health = battery.healthPercent { lines.append("Health: \(health)%") }
    if let watts = battery.watts { lines.append(String(format: "Power: %.1f W", abs(watts))) }
    return lines
  }

  private static func summary(_ charge: Charge) -> String {
    switch charge {
    case .discharging(let minutes): minutes.map { "\(clock(minutes: $0)) left" } ?? "Calculating…"
    case .charging(let minutes): minutes.map { "\(clock(minutes: $0)) to full" } ?? "Charging"
    case .full: "Charged"
    case .notCharging: "Not charging"
    }
  }
}
