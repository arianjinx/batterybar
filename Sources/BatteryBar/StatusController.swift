import AppKit
import BatteryBarCore

/// The menubar item: icon, hover bubble and click menu. Everything shown comes from the `Battery` it is given.
final class StatusController: NSObject, NSMenuDelegate {
  private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  private let menu = NSMenu()
  private let popover = NSPopover()
  private let bubbleLabel = NSTextField(labelWithString: "")
  private var battery: Battery?

  override init() {
    super.init()
    configureBubble()
    menu.delegate = self
    item.menu = menu
    if let button = item.button {
      let hover = HoverView(frame: button.bounds)
      hover.autoresizingMask = [.width, .height]
      hover.onEnter = { [weak self] in self?.showBubble() }
      hover.onExit = { [weak self] in self?.popover.close() }
      button.addSubview(hover)
    }
  }

  func update(_ battery: Battery?) {
    self.battery = battery
    item.button?.image = BatteryIcon.image(for: battery)
    item.button?.setAccessibilityLabel(battery.map(Readout.iconText) ?? "AC power")
    if popover.isShown { bubbleLabel.stringValue = bubbleText() }
  }

  private func showBubble() {
    guard !popover.isShown, let button = item.button else { return }
    bubbleLabel.stringValue = bubbleText()
    bubbleLabel.sizeToFit()
    popover.contentSize = NSSize(width: bubbleLabel.frame.width + 40, height: bubbleLabel.frame.height + 28)
    popover.contentViewController?.view.frame.size = popover.contentSize
    popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
  }

  func menuWillOpen(_ menu: NSMenu) {
    popover.close()
    rebuildMenu()
  }

  private func bubbleText() -> String {
    battery.map(Readout.bubble) ?? "No battery"
  }

  private func configureBubble() {
    bubbleLabel.font = .monospacedDigitSystemFont(ofSize: 20, weight: .medium)
    bubbleLabel.alignment = .center
    bubbleLabel.sizeToFit()
    let content = NSView()
    bubbleLabel.translatesAutoresizingMaskIntoConstraints = false
    content.addSubview(bubbleLabel)
    NSLayoutConstraint.activate([
      bubbleLabel.centerXAnchor.constraint(equalTo: content.centerXAnchor),
      bubbleLabel.centerYAnchor.constraint(equalTo: content.centerYAnchor),
    ])
    let controller = NSViewController()
    controller.view = content
    popover.contentViewController = controller
    popover.behavior = .applicationDefined
    popover.animates = true
  }

  private func rebuildMenu() {
    menu.removeAllItems()
    menu.autoenablesItems = false
    let lines = battery.map(Readout.details) ?? ["No battery · on power adapter"]
    for line in lines {
      let entry = NSMenuItem(title: line, action: nil, keyEquivalent: "")
      entry.isEnabled = false
      menu.addItem(entry)
    }
    menu.addItem(.separator())
    menu.addItem(link("Battery Settings…", #selector(openBatterySettings)))
    menu.addItem(link("Hide System Battery Icon…", #selector(openControlCenterSettings)))
    menu.addItem(.separator())
    let quit = NSMenuItem(title: "Quit BatteryBar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    quit.target = NSApp
    menu.addItem(quit)
  }

  private func link(_ title: String, _ action: Selector) -> NSMenuItem {
    let entry = NSMenuItem(title: title, action: action, keyEquivalent: "")
    entry.target = self
    return entry
  }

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
