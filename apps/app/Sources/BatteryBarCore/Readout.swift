import Foundation

/// The text the app shows for a `Battery`.
public enum Readout {
  public static func iconText(_ battery: Battery, percentSign: Bool = true) -> String {
    percentSign ? "\(battery.percent)%" : "\(battery.percent)"
  }

  public static func bubble(_ battery: Battery) -> String {
    switch battery.charge {
    case .discharging(let minutes): minutes.map { "\(clock(minutes: $0)) left" } ?? "Calculating…"
    case .charging(let minutes): minutes.map { "\(clock(minutes: $0)) to full" } ?? "Charging"
    case .full: "Charged"
    case .notCharging: "Not charging"
    }
  }

  /// The hover text and menu lines when the Mac has no battery.
  public static let noBattery = "On power adapter"
  public static let noBatteryDetails = ["No Battery", "Power Source: Power Adapter"]

  /// "H:MM".
  public static func clock(minutes: Int) -> String {
    String(format: "%d:%02d", minutes / 60, minutes % 60)
  }

  /// Menu lines, top to bottom, labelled the way the macOS battery menu and System Settings label them.
  /// `expanded` adds the cycle count, maximum capacity and the power flowing in or out. An unknown value has no line.
  public static func details(_ battery: Battery, expanded: Bool = true) -> [String] {
    var lines = ["\(battery.percent)% · \(summary(battery.charge))", "Power Source: \(source(battery))"]
    if battery.lowPowerMode { lines.append("Low Power Mode: On") }
    guard expanded else { return lines }
    if let cycles = battery.cycleCount { lines.append("Cycle Count: \(cycles)") }
    if let health = battery.healthPercent { lines.append("Maximum Capacity: \(health)%") }
    if let watts = battery.watts {
      let label = if case .charging = battery.charge { "Charge Rate" } else { "Power Draw" }
      lines.append(String(format: "\(label): %.1f W", abs(watts)))
    }
    return lines
  }

  /// The notification for an alert: a title and a body.
  public static func notification(_ alert: Alert) -> (title: String, body: String) {
    switch alert {
    case .low(_, let percent): ("Battery at \(percent)%", "Connect a power adapter soon.")
    case .full: ("Battery Fully Charged", "You can unplug the power adapter.")
    }
  }

  /// What the Shortcuts action returns: one "name: value" line per detail.
  public static func shortcut(_ battery: Battery?) -> String {
    guard let battery else { return "No battery" }
    var lines = ["Level: \(battery.percent)%"]
    lines.append("Power adapter: " + (battery.charge.onPower ? battery.adapterWatts.map { "Connected, \($0) W" } ?? "Connected" : "Not connected"))
    if let watts = battery.watts { lines.append(String(format: "Power draw: %.1f W", abs(watts))) }
    switch battery.charge {
    case .discharging(let minutes): lines.append("Time to empty: " + (minutes.map(clock(minutes:)) ?? "Calculating"))
    case .charging(let minutes): lines.append("Time to full: " + (minutes.map(clock(minutes:)) ?? "Calculating"))
    case .full: lines.append("Time to full: Charged")
    case .notCharging: lines.append("Time to full: Not charging")
    }
    if let health = battery.healthPercent, let condition = battery.condition {
      lines.append("Condition: \(condition.rawValue) (\(health)%)")
    }
    return lines.joined(separator: "\n")
  }

  private static func source(_ battery: Battery) -> String {
    guard battery.charge.onPower else { return "Battery" }
    return battery.adapterWatts.map { "\($0) W Power Adapter" } ?? "Power Adapter"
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
