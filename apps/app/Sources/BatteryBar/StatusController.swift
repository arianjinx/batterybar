import AppKit
import BatteryBarCore

/// The menubar item: icon, hover bubble and click menu. Everything shown comes from the `Battery` and `Settings` it is given.
final class StatusController: NSObject, NSMenuDelegate {
  private let item = Signature.shared.statusItem(length: NSStatusItem.variableLength)
  private let menu = NSMenu()
  private let bubble = Bubble()
  private let openSettings: () -> Void
  private var battery: Battery?
  private var settings = Settings()
  private var drawn: BatteryIcon.Key?

  init(openSettings: @escaping () -> Void) {
    self.openSettings = openSettings
    super.init()
    menu.delegate = self
    menu.autoenablesItems = false
    item.menu = menu
    if let button = item.button {
      let hover = HoverView(frame: button.bounds)
      hover.autoresizingMask = [.width, .height]
      hover.onEnter = { [weak self, weak button] in
        guard let self, let button, !self.bubble.isShown else { return }
        bubble.showSoon({ [weak self] in self?.bubbleText() ?? "" }, under: button)
      }
      hover.onExit = { [weak self] in self?.bubble.close() }
      button.addSubview(hover)
    }
  }

  func update(_ battery: Battery?, settings: Settings) {
    self.battery = battery
    self.settings = settings
    let key = BatteryIcon.Key(battery, settings: settings)
    if key != drawn {
      drawn = key
      item.button?.image = BatteryIcon.image(key)
    }
    item.button?.setAccessibilityLabel("Battery")
    item.button?.setAccessibilityValue(
      battery.map { Readout.details($0, expanded: false).joined(separator: ", ") } ?? Readout.noBattery)
    // Hiding shrinks the item to nothing. `isVisible = false` would delete its saved menu bar spot.
    let length = settings.isHidden(battery) ? 0 : NSStatusItem.variableLength
    if item.length != length {
      item.length = length
      item.button?.isHidden = length == 0
      if length == 0 { bubble.close() }
    }
    bubble.update(bubbleText())
  }

  func menuWillOpen(_ menu: NSMenu) {
    bubble.close()
    battery = PowerReader.read()
    let expanded = settings.alwaysShowDetails || NSEvent.modifierFlags.contains(.option)
    fill(menu, expanded: expanded)
  }

  private func bubbleText() -> String {
    battery.map(Readout.bubble) ?? Readout.noBattery
  }

  /// Fills `menu` with the reading's lines and the links, ending with the standard footer.
  func fill(_ menu: NSMenu, expanded: Bool) {
    menu.removeAllItems()
    let lines = battery.map { Readout.details($0, expanded: expanded) } ?? Readout.noBatteryDetails
    for line in lines {
      let entry = NSMenuItem(title: line, action: nil, keyEquivalent: "")
      entry.isEnabled = false
      menu.addItem(entry)
    }
    if battery != nil {
      menu.addItem(.separator())
      menu.addItem(link("Battery Settings…", #selector(openBatterySettings)))
      menu.addItem(link("Hide System Battery Icon…", #selector(openControlCenterSettings)))
    }
    let settingsItem = link("Settings…", #selector(showSettings))
    settingsItem.keyEquivalent = ","
    Signature.shared.menuFooter(settings: settingsItem).forEach(menu.addItem)
  }

  private func link(_ title: String, _ action: Selector) -> NSMenuItem {
    let entry = NSMenuItem(title: title, action: action, keyEquivalent: "")
    entry.target = self
    return entry
  }

  @objc private func showSettings() { openSettings() }

  @objc private func openBatterySettings() {
    open("x-apple.systempreferences:com.apple.Battery-Settings.extension")
  }

  @objc private func openControlCenterSettings() {
    open("x-apple.systempreferences:com.apple.ControlCenter-Settings.extension")
  }

  private func open(_ url: String) {
    if let url = URL(string: url) { NSWorkspace.shared.open(url) }
  }
}

/// Reports the pointer entering and leaving the status button. Clicks pass through to the button.
private final class HoverView: NSView {
  var onEnter: (() -> Void)?
  var onExit: (() -> Void)?

  override func hitTest(_ point: NSPoint) -> NSView? { nil }

  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    trackingAreas.forEach(removeTrackingArea)
    addTrackingArea(NSTrackingArea(
      rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self, userInfo: nil))
  }

  override func mouseEntered(with event: NSEvent) { onEnter?() }
  override func mouseExited(with event: NSEvent) { onExit?() }
}
