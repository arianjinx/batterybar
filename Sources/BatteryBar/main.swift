import AppKit
import BatteryBarCore

// `--print` prints one reading as `<percent> <state> <minutes or ->` and exits, so scripts/score can
// compare it with `pmset -g batt`.
if CommandLine.arguments.dropFirst().first == "--print" {
  guard let battery = PowerReader(onChange: {}).read() else {
    print("none")
    exit(0)
  }
  let (state, minutes): (String, Int?) =
    switch battery.charge {
    case .discharging(let left): ("discharging", left)
    case .charging(let toFull): ("charging", toFull)
    case .full: ("charged", nil)
    case .notCharging: ("not-charging", nil)
    }
  print("\(battery.percent) \(state) \(minutes.map(String.init) ?? "-")")
  exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
