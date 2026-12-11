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
    Signature.shared.enableLoginOnFirstRun()
    notifier.prepare(settings)
    reader = PowerReader { [weak self] in self?.refresh() }
    lowPowerObserver = NotificationCenter.default.addObserver(
      forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main
    ) { [weak self] _ in MainActor.assumeIsolated { self?.refresh() } }
    alerts = Alerts(seed: PowerReader.read())
    refresh()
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
