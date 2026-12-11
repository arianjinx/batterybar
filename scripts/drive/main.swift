// The verification driver. scripts/drive.sh compiles it with the app's own shell files, so every render and
// stress run goes through the real BatteryIcon, Bubble, StatusController and SettingsWindow, fed fixed readings.
import AppKit
import BatteryBarCore

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

func footprintMB() -> Double {
  var info = task_vm_info_data_t()
  var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
  _ = withUnsafeMutablePointer(to: &info) {
    $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
  }
  return Double(info.phys_footprint) / 1_048_576
}

func pump() { RunLoop.main.run(until: Date().addingTimeInterval(0.001)) }

func write(_ rep: NSBitmapImageRep, _ path: String) {
  try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
  print("wrote \(path)")
}

func settings(_ change: (inout Settings) -> Void) -> Settings {
  var settings = Settings()
  change(&settings)
  return settings
}

let iconScenes: [(String, Battery?, Settings)] = [
  ("53% outline", Battery(percent: 53, charge: .discharging(minutesLeft: 88)), Settings()),
  ("99% charging", Battery(percent: 99, charge: .charging(minutesToFull: 1)), Settings()),
  ("100% charged, plugged in", Battery(percent: 100, charge: .full), Settings()),
  ("80% on hold, plugged in", Battery(percent: 80, charge: .notCharging), Settings()),
  ("8% low power", Battery(percent: 8, charge: .discharging(minutesLeft: 9), lowPowerMode: true), Settings()),
  ("64% charging, low power", Battery(percent: 64, charge: .charging(minutesToFull: 30), lowPowerMode: true), Settings()),
  ("53% no sign", Battery(percent: 53, charge: .discharging(minutesLeft: 88)), settings { $0.percentSign = false }),
  ("53% filled", Battery(percent: 53, charge: .discharging(minutesLeft: 88)), settings { $0.iconStyle = .filled }),
  ("8% filled", Battery(percent: 8, charge: .discharging(minutesLeft: 9)), settings { $0.iconStyle = .filled }),
  ("100% filled, plugged in", Battery(percent: 100, charge: .full), settings { $0.iconStyle = .filled }),
  ("0% filled", Battery(percent: 0, charge: .discharging(minutesLeft: 1)), settings { $0.iconStyle = .filled }),
  ("77 filled, charging", Battery(percent: 77, charge: .charging(minutesToFull: 30)),
   settings { $0.iconStyle = .filled; $0.percentSign = false }),
  ("no battery", nil, Settings()),
]

/// Every icon scene in a light and a dark menu bar, tinted the way the menu bar tints a template image.
func icons(_ path: String) {
  let scale: CGFloat = 2, rowHeight: CGFloat = 30, width: CGFloat = 420
  let height = rowHeight * CGFloat(iconScenes.count)
  let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale), bitsPerSample: 8,
    samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  rep.size = NSSize(width: width, height: height)
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  for (row, (name, battery, settings)) in iconScenes.enumerated() {
    let y = height - rowHeight * CGFloat(row + 1)
    NSColor(white: 0.93, alpha: 1).setFill()
    NSRect(x: 0, y: y, width: 260, height: rowHeight).fill()
    NSColor(white: 0.16, alpha: 1).setFill()
    NSRect(x: 260, y: y, width: 160, height: rowHeight).fill()
    (name as NSString).draw(at: NSPoint(x: 8, y: y + 8), withAttributes: [.font: NSFont.systemFont(ofSize: 11)])
    let image = BatteryIcon.image(BatteryIcon.Key(battery, settings: settings))
    for (x, color) in [(CGFloat(150), NSColor.black), (CGFloat(300), NSColor.white)] {
      let tinted = NSImage(size: image.size, flipped: false) { rect in
        image.draw(in: rect)
        color.set()
        rect.fill(using: .sourceAtop)
        return true
      }
      tinted.draw(at: NSPoint(x: x, y: y + (rowHeight - image.size.height) / 2), from: .zero, operation: .sourceOver, fraction: 1)
    }
  }
  NSGraphicsContext.restoreGraphicsState()
  write(rep, path)
}

/// The Settings window in light with the defaults and in dark with every option changed, without showing it.
func settingsWindow(_ directory: String) {
  let scenes: [(String, NSAppearance.Name, Settings)] = [
    ("light", .aqua, Settings()),
    ("dark", .darkAqua, settings { $0.iconStyle = .filled; $0.hide = .whenFull; $0.lowThresholds = [30, 15, 5]; $0.sound = false }),
  ]
  for (name, look, settings) in scenes {
    let controller = SettingsWindow(settings: settings, onChange: { _ in }, onReset: { Settings() }, onClose: {})
    controller.preview(Battery(percent: 64, charge: .charging(minutesToFull: 40)))
    guard let window = NSApp.windows.last(where: { $0.title == "BatteryBar Settings" }), let view = window.contentView else {
      fatalError("the Settings window was not created")
    }
    window.appearance = NSAppearance(named: look)
    view.layoutSubtreeIfNeeded()
    window.setContentSize(view.fittingSize)
    view.layoutSubtreeIfNeeded()
    view.wantsLayer = true
    NSAppearance(named: look)!.performAsCurrentDrawingAppearance {
      view.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
    }
    let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
    NSAppearance(named: look)!.performAsCurrentDrawingAppearance { view.cacheDisplay(in: view.bounds, to: rep) }
    write(rep, "\(directory)/settings-\(name).png")
    window.close()
  }
}

func snapshot(_ view: NSView, _ look: NSAppearance.Name, _ path: String, background: Bool = false) {
  view.appearance = NSAppearance(named: look)
  view.layoutSubtreeIfNeeded()
  if background {
    view.wantsLayer = true
    NSAppearance(named: look)!.performAsCurrentDrawingAppearance {
      view.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
    }
  }
  let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
  NSAppearance(named: look)!.performAsCurrentDrawingAppearance { view.cacheDisplay(in: view.bounds, to: rep) }
  write(rep, path)
}

/// The hover bubble for each kind of reading, in light and dark, drawn from its own panel without showing it.
func bubbles(_ directory: String) {
  let anchorItem = NSStatusBar.system.statusItem(withLength: 24)
  defer { NSStatusBar.system.removeStatusItem(anchorItem) }
  guard let anchor = anchorItem.button else { fatalError("no status item button to anchor the bubble") }
  let readings: [(String, Battery?)] = [
    ("left", Battery(percent: 53, charge: .discharging(minutesLeft: 88))),
    ("tofull", Battery(percent: 64, charge: .charging(minutesToFull: 40))),
    ("calculating", Battery(percent: 53, charge: .discharging(minutesLeft: nil))),
    ("charged", Battery(percent: 100, charge: .full)),
  ]
  for look in [NSAppearance.Name.aqua, .darkAqua] {
    for (name, battery) in readings {
      let bubble = Bubble()
      bubble.show(battery.map(Readout.bubble) ?? "No battery", under: anchor)
      guard let panel = NSApp.windows.last(where: { $0 is NSPanel && $0.isVisible }), let view = panel.contentView else {
        fatalError("the bubble panel was not shown")
      }
      snapshot(view, look, "\(directory)/bubble-\(name)-\(look == .aqua ? "light" : "dark").png")
      bubble.close()
    }
  }
}

/// The Reset to Defaults… confirmation, laid out and drawn from its own window.
func sheet(_ directory: String) {
  let alert = SettingsWindow.resetAlert()
  alert.layout()
  guard let view = alert.window.contentView else { fatalError("the reset alert has no view") }
  for look in [NSAppearance.Name.aqua, .darkAqua] {
    snapshot(view, look, "\(directory)/reset-\(look == .aqua ? "light" : "dark").png", background: true)
  }
}

/// The menu for each kind of reading, collapsed and with Option held, and the notification texts.
func menus() {
  let readings: [(String, Battery?)] = [
    ("discharging", Battery(percent: 53, charge: .discharging(minutesLeft: 88), cycleCount: 212, healthPercent: 91, watts: -7.4)),
    ("charging, low power", Battery(percent: 64, charge: .charging(minutesToFull: 40), watts: 31.2, adapterWatts: 96, lowPowerMode: true)),
    ("charged", Battery(percent: 100, charge: .full, adapterWatts: 96)),
    ("no battery", nil),
  ]
  for (name, battery) in readings {
    for expanded in [false, true] {
      let status = StatusController(openSettings: {})
      status.update(battery, settings: settings { $0.alwaysShowDetails = expanded })
      let menu = NSMenu()
      status.fill(menu, expanded: expanded)
      print("menu \(name)\(expanded ? ", expanded" : ""):")
      for item in menu.items where !item.isHidden {
        print(item.isSeparatorItem ? "  ----" : "  \(item.title)\(item.keyEquivalent.isEmpty ? "" : "  ⌘\(item.keyEquivalent.uppercased())")\(item.isEnabled ? "" : "  (dim)")")
      }
    }
  }
  for alert in [Alert.low(threshold: 20, percent: 20), .full] {
    let text = Readout.notification(alert)
    print("notification: \(text.title) | \(text.body)")
  }
}

/// For every percent and both label forms, at 1x, 2x and 3x, the pixel rows of empty space above and below
/// the percent's ink inside the outline. Exits 1 when they differ by more than one device pixel.
func center() -> Bool {
  var worst: (Int, String) = (0, "")
  for scale in [1, 2, 3] {
    for percentSign in [true, false] {
      for percent in [0, 1, 7, 10, 42, 53, 88, 99, 100] {
        let key = BatteryIcon.Key(Battery(percent: percent, charge: .discharging(minutesLeft: 60)), settings: settings { $0.percentSign = percentSign })
        let image = BatteryIcon.image(key)
        let w = Int(image.size.width) * scale, h = Int(image.size.height) * scale
        let rep = NSBitmapImageRep(
          bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
          isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        rep.size = image.size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        image.draw(in: NSRect(origin: .zero, size: image.size))
        NSGraphicsContext.restoreGraphicsState()
        func ink(_ x: Int, _ y: Int) -> Bool { (rep.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.35 }
        let body = Double(w) - 2 * Double(scale)
        let band = Int(body * 0.3)..<Int(body * 0.7)
        let inked = (0..<h).map { y in band.contains { ink($0, y) } }
        var runs: [ClosedRange<Int>] = []
        for (y, on) in inked.enumerated() where on {
          if let last = runs.last, last.upperBound == y - 1 { runs[runs.count - 1] = last.lowerBound...y } else { runs.append(y...y) }
        }
        guard runs.count >= 3 else { print("center: FAIL, \(percent) at \(scale)x has \(runs.count) ink runs"); return false }
        let above = runs[1].lowerBound - runs[0].upperBound - 1
        let below = runs[runs.count - 1].lowerBound - runs[runs.count - 2].upperBound - 1
        let off = abs(above - below)
        if off > worst.0 { worst = (off, "\(percent)\(percentSign ? "%" : "") at \(scale)x: \(above) px above, \(below) px below") }
      }
    }
    print("center \(scale)x: checked")
  }
  print(worst.0 <= 1 ? "center: ok, worst \(worst.0) px \(worst.1)" : "center: FAIL, \(worst.1)")
  return worst.0 <= 1
}

/// Repeats one user action many times and fails when the footprint grows past a budget.
/// Before the bubble became one reused panel, 500 hover shows as an NSPopover grew it by 80 MB.
func memory() -> Bool {
  let anchorItem = NSStatusBar.system.statusItem(withLength: 24)
  defer { NSStatusBar.system.removeStatusItem(anchorItem) }
  guard let anchor = anchorItem.button else { fatalError("no status item button to anchor the bubble") }
  let bubble = Bubble()
  let status = StatusController(openSettings: {})
  var current = Settings()
  let budgetMB = 3.0
  let warmUp = 10
  let runs: [(String, Int, (Int) -> Void)] = [
    ("hover bubble", 500, { i in
      bubble.show("\(i % 300):00", under: anchor)
      pump()
      bubble.close()
    }),
    ("icon update", 3000, { i in
      current.iconStyle = i % 2 == 0 ? .outline : .filled
      let charge: Charge = i % 3 == 0 ? .charging(minutesToFull: i % 200) : .discharging(minutesLeft: i % 300)
      status.update(Battery(percent: i % 101, charge: charge, lowPowerMode: i % 5 == 0), settings: current)
    }),
    ("menu open", 1000, { _ in status.menuWillOpen(NSMenu()) }),
  ]
  func repeatAction(_ action: (Int) -> Void, _ range: Range<Int>) {
    for i in range {
      autoreleasepool {
        action(i)
        if i % 10 == 0 { pump() }
      }
    }
    for _ in 0..<100 { pump() }
  }
  var passed = true
  for (name, count, action) in runs {
    repeatAction(action, 0..<warmUp)
    let start = footprintMB()
    repeatAction(action, warmUp..<warmUp + count)
    let growth = footprintMB() - start
    let ok = growth < budgetMB
    passed = passed && ok
    print(String(
      format: "%@ %@ x%d: %.1f -> %.1f MB (+%.1f, budget %.0f)", ok ? "ok  " : "FAIL", name, count, start, start + growth,
      growth, budgetMB))
  }
  return passed
}

/// The median time of one live `PowerReader.read()`, the work behind every refresh and menu open.
func read() {
  let rounds = 9, perRound = 300
  var medians: [Double] = []
  for _ in 0..<rounds {
    let start = DispatchTime.now().uptimeNanoseconds
    for _ in 0..<perRound { autoreleasepool { _ = PowerReader.read() } }
    medians.append(Double(DispatchTime.now().uptimeNanoseconds - start) / Double(perRound) / 1000)
  }
  let sorted = medians.sorted()
  let on = PowerReader.read()?.charge.onPower == true ? "on power" : "on battery"
  print(String(format: "read: median %.1f us per reading over %d rounds of %d (min %.1f, max %.1f), %@",
    sorted[rounds / 2], rounds, perRound, sorted[0], sorted[rounds - 1], on))
}

let arguments = Array(CommandLine.arguments.dropFirst())
switch arguments.first {
case "icons" where arguments.count == 2: icons(arguments[1])
case "settings" where arguments.count == 2: settingsWindow(arguments[1])
case "bubbles" where arguments.count == 2: bubbles(arguments[1])
case "sheet" where arguments.count == 2: sheet(arguments[1])
case "menus": menus()
case "center": exit(center() ? 0 : 1)
case "memory": exit(memory() ? 0 : 1)
case "read": read()
default:
  FileHandle.standardError.write(Data("usage: drive icons <file.png> | settings <dir> | memory | read\n".utf8))
  exit(2)
}
