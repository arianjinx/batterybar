import Testing
@testable import BatteryBarCore

/// Exhaustive check of `Alerts.next` against the alert rules, over every reachable state.
///
/// `Alerts` holds a finite state, so a breadth-first walk from every launch state, trying every reading
/// (percent 0...100 in each charge state) under every settings choice at every step, reaches all of it. The walk
/// carries a monitor of what the user has been told, written from the rules, and checks each step against it.
/// Settings may change between any two readings, as they can when the user edits them.
@Suite struct AlertsModelCheck {
  static let universe = [10, 20, 50]
  static let charges: [Charge] = [.discharging(minutesLeft: nil), .charging(minutesToFull: nil), .full, .notCharging]

  static let settingsChoices: [Settings] = {
    var all: [Settings] = []
    for mask in 0..<(1 << universe.count) {
      for (low, full) in [(true, true), (true, false), (false, true), (false, false)] {
        var settings = Settings()
        settings.lowThresholds = universe.indices.filter { mask & (1 << $0) != 0 }.map { universe[$0] }
        settings.lowAlerts = low
        settings.fullAlert = full
        all.append(settings)
      }
    }
    return all
  }()

  /// What the user has been told. A threshold is quiet once the battery was at or below it on battery while it was
  /// set, and stays quiet until a reading above it. Full is quiet once a full reading was seen, until the next
  /// reading on battery.
  struct Monitor: Hashable {
    var quiet: Set<Int>
    var fullQuiet: Bool
  }

  struct State: Hashable {
    var announcedLow: Set<Int>
    var announcedFull: Bool
    var monitor: Monitor
  }

  struct Violation: Error, CustomStringConvertible {
    var description: String
  }

  static func check(_ alerts: inout Alerts, _ monitor: inout Monitor, _ battery: Battery, _ settings: Settings) throws {
    let alert = alerts.next(battery, settings: settings)
    let p = battery.percent
    let step = "at \(p)% \(battery.charge) with thresholds \(settings.lowThresholds), low \(settings.lowAlerts), full \(settings.fullAlert)"
    let due = settings.lowThresholds.filter { p <= $0 && !monitor.quiet.contains($0) }
    let onBattery = !battery.charge.onPower

    switch alert {
    case .low(let threshold, let percent):
      guard onBattery, settings.lowAlerts else { throw Violation(description: "low alert while it may not fire, \(step)") }
      guard percent == p, settings.lowThresholds.contains(threshold), p <= threshold else {
        throw Violation(description: "low alert names \(threshold) at \(percent)%, \(step)")
      }
      guard !monitor.quiet.contains(threshold) else { throw Violation(description: "repeated low alert for \(threshold), \(step)") }
      guard threshold == due.min() else { throw Violation(description: "low alert names \(threshold), not the lowest due \(due), \(step)") }
    case .full:
      guard battery.charge == .full, settings.fullAlert, !monitor.fullQuiet else {
        throw Violation(description: "full alert that may not fire, \(step)")
      }
    case nil:
      if onBattery, settings.lowAlerts, !due.isEmpty { throw Violation(description: "missed low alert for \(due), \(step)") }
      if battery.charge == .full, settings.fullAlert, !monitor.fullQuiet { throw Violation(description: "missed full alert, \(step)") }
    }

    monitor.quiet = monitor.quiet.filter { p <= $0 }
    if onBattery { monitor.quiet.formUnion(settings.lowThresholds.filter { p <= $0 }) }
    if battery.charge == .full { monitor.fullQuiet = true }
    if onBattery { monitor.fullQuiet = false }
  }

  /// Walks every reachable state and returns how many it visited.
  static func explore() throws -> Int {
    let launches: [Battery?] = [nil, Battery(percent: 100, charge: .full), Battery(percent: 40, charge: .discharging(minutesLeft: nil))]
    var queue: [(Alerts, Monitor, [String])] = launches.map {
      let alerts = Alerts(seed: $0)
      return (alerts, Monitor(quiet: [], fullQuiet: alerts.announcedFull), ["launch with \($0.map { "\($0.percent)% \($0.charge)" } ?? "no reading")"])
    }
    var seen = Set(queue.map { State(announcedLow: $0.0.announcedLow, announcedFull: $0.0.announcedFull, monitor: $0.1) })
    var next = 0
    while next < queue.count {
      let (alerts, monitor, path) = queue[next]
      next += 1
      for settings in settingsChoices {
        for charge in charges {
          for percent in 0...100 {
            var nextAlerts = alerts
            var nextMonitor = monitor
            let battery = Battery(percent: percent, charge: charge)
            let step = "\(percent)% \(charge) with thresholds \(settings.lowThresholds)"
            do {
              try check(&nextAlerts, &nextMonitor, battery, settings)
            } catch let violation as Violation {
              throw Violation(description: "\(violation)\n  shortest path: \((path + [step]).joined(separator: " -> "))")
            }
            let state = State(announcedLow: nextAlerts.announcedLow, announcedFull: nextAlerts.announcedFull, monitor: nextMonitor)
            if seen.insert(state).inserted { queue.append((nextAlerts, nextMonitor, path + [step])) }
          }
        }
      }
    }
    return seen.count
  }

  @Test func everyReachableStateKeepsTheAlertRules() throws {
    #expect(try Self.explore() == 16)
  }
}
