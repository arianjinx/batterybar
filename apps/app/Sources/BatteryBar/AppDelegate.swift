import AppKit
import BatteryBarCore

/// Owns the status item, the reader, the alerts and the settings, and redraws only when IOKit reports a change.
final class AppDelegate: NSObject, NSApplicationDelegate {
  private static let settingsKey = "settings"

  private var settings = Settings.load(UserDefaults.standard.data(forKey: settingsKey))
  private lazy var status = StatusController { [weak self] in self?.showSettings() }
  private let notifier = Notifier()
  private var reader: PowerReader?
  private var alerts = Alerts()
  private var battery: Battery?
  private var settingsWindow: SettingsWindow?
  private var lowPowerObserver: NSObjectProtocol?

  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.mainMenu = Self.keyboardMenu()
    Signature.shared.enableLoginOnFirstRun()
    notifier.prepare(settings)
    reader = PowerReader { [weak self] in self?.refresh() }
    lowPowerObserver = NotificationCenter.default.addObserver(
      forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main
    ) { [weak self] _ in MainActor.assumeIsolated { self?.refresh() } }
    alerts = Alerts(seed: PowerReader.read())
    refresh()
  }

  /// A menu bar app shows no main menu, but AppKit finds key equivalents there. Without it, Copy, Paste,
  /// Select All and Undo do nothing in the thresholds field, and Command-W does not close Settings.
  private static func keyboardMenu() -> NSMenu {
    func menu(_ title: String, _ items: [(String, String, NSEvent.ModifierFlags, Selector)]) -> NSMenuItem {
      let submenu = NSMenu(title: title)
      for (name, key, modifiers, action) in items {
        submenu.addItem(withTitle: name, action: action, keyEquivalent: key).keyEquivalentModifierMask = modifiers
      }
      let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
      item.submenu = submenu
      return item
    }
    let main = NSMenu()
    main.addItem(menu("BatteryBar", [("Quit BatteryBar", "q", .command, #selector(NSApplication.terminate(_:)))]))
    main.addItem(menu("Edit", [
      ("Undo", "z", .command, Selector(("undo:"))), ("Redo", "z", [.command, .shift], Selector(("redo:"))),
      ("Cut", "x", .command, #selector(NSText.cut(_:))), ("Copy", "c", .command, #selector(NSText.copy(_:))),
      ("Paste", "v", .command, #selector(NSText.paste(_:))), ("Select All", "a", .command, #selector(NSText.selectAll(_:))),
    ]))
    main.addItem(menu("Window", [("Close", "w", .command, #selector(NSWindow.performClose(_:)))]))
    return main
  }

  /// Opening the app again from Finder shows Settings, the way back when the icon is hidden.
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    showSettings()
    return false
  }

  private func refresh() {
    battery = PowerReader.read()
    if let battery, let alert = alerts.next(battery, settings: settings) {
      notifier.post(alert, sound: settings.sound)
    }
    render()
  }

  private func render() {
    status.update(battery, settings: settings)
    settingsWindow?.preview(battery)
  }

  private func apply(_ changed: Settings) {
    guard changed != settings else { return }
    settings = changed
    UserDefaults.standard.set(changed.encoded(), forKey: Self.settingsKey)
    notifier.prepare(changed)
    render()
  }

  /// Every saved setting goes, and the icon, menu and alerts follow at once.
  private func resetToDefaults() -> Settings {
    ResetToDefaults.run()
    settings = Settings.load(UserDefaults.standard.data(forKey: Self.settingsKey))
    notifier.prepare(settings)
    render()
    return settings
  }

  private func showSettings() {
    let window = settingsWindow ?? SettingsWindow(
      settings: settings, onChange: { [weak self] in self?.apply($0) },
      onReset: { [unowned self] in resetToDefaults() }, onClose: { [weak self] in self?.settingsWindow = nil })
    settingsWindow = window
    window.preview(battery)
    window.show()
  }
}
