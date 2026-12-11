import AppKit
import BatteryBarCore

/// The Settings window: alerts, the menu bar item and the menu, with a live preview of the icon in a light
/// and a dark menu bar, and the standard credit line at the bottom. Made when opened, dropped when closed.
final class SettingsWindow: NSObject, NSWindowDelegate {
  private let window = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 440, height: 10), styleMask: [.titled, .closable], backing: .buffered, defer: true)
  private var settings: Settings
  private var battery: Battery?
  private let onChange: (Settings) -> Void
  private let onReset: () -> Settings
  private let onClose: () -> Void

  private let lowAlerts = NSButton(checkboxWithTitle: "Notify when the battery falls to", target: nil, action: nil)
  private let thresholds = NSTextField()
  private let fullAlert = NSButton(checkboxWithTitle: "Notify when the battery is fully charged", target: nil, action: nil)
  private let sound = NSButton(checkboxWithTitle: "Play a sound", target: nil, action: nil)
  private let hide = NSPopUpButton()
  private let style = NSPopUpButton()
  private let percentSign = NSButton(checkboxWithTitle: "Show the percent sign", target: nil, action: nil)
  private let details = NSButton(
    checkboxWithTitle: "Always show cycles, health and power (or hold Option)", target: nil, action: nil)
  private let lightPreview = NSImageView()
  private let darkPreview = NSImageView()

  init(
    settings: Settings, onChange: @escaping (Settings) -> Void, onReset: @escaping () -> Settings,
    onClose: @escaping () -> Void
  ) {
    self.settings = settings
    self.onChange = onChange
    self.onReset = onReset
    self.onClose = onClose
    super.init()
    for control in [lowAlerts, fullAlert, sound, percentSign, details, hide, style, thresholds] as [NSControl] {
      control.target = self
      control.action = #selector(changed)
    }
    hide.addItems(withTitles: HidePolicy.allCases.map(\.title))
    style.addItems(withTitles: IconStyle.allCases.map(\.title))
    thresholds.placeholderString = "20, 10"
    thresholds.widthAnchor.constraint(equalToConstant: 90).isActive = true
    window.title = "BatteryBar Settings"
    window.isReleasedWhenClosed = false
    window.delegate = self
    window.contentView = layout()
    sync()
    window.center()
  }

  func show() {
    NSApp.activate()
    window.makeKeyAndOrderFront(nil)
  }

  func preview(_ battery: Battery?) {
    self.battery = battery
    let image = BatteryIcon.image(BatteryIcon.Key(battery, settings: settings))
    lightPreview.image = image
    darkPreview.image = image
  }

  func windowWillClose(_ notification: Notification) { onClose() }

  @objc private func changed() {
    settings.lowAlerts = lowAlerts.state == .on
    settings.lowThresholds = Settings.thresholds(from: thresholds.stringValue)
    settings.fullAlert = fullAlert.state == .on
    settings.sound = sound.state == .on
    settings.hide = HidePolicy.allCases[max(0, hide.indexOfSelectedItem)]
    settings.iconStyle = IconStyle.allCases[max(0, style.indexOfSelectedItem)]
    settings.percentSign = percentSign.state == .on
    settings.alwaysShowDetails = details.state == .on
    sync()
    onChange(settings)
  }

  @objc private func confirmReset() {
    let alert = NSAlert()
    alert.messageText = "Reset BatteryBar to its defaults?"
    alert.informativeText =
      "Alerts, the icon and the menu go back to their defaults. Start at Login and the menu bar spot stay as they are."
    alert.addButton(withTitle: "Reset").hasDestructiveAction = true
    alert.addButton(withTitle: "Cancel")
    alert.beginSheetModal(for: window) { [unowned self] response in
      guard response == .alertFirstButtonReturn else { return }
      settings = onReset()
      sync()
    }
  }

  private func sync() {
    lowAlerts.state = settings.lowAlerts ? .on : .off
    thresholds.stringValue = settings.thresholdText
    thresholds.isEnabled = settings.lowAlerts
    fullAlert.state = settings.fullAlert ? .on : .off
    sound.state = settings.sound ? .on : .off
    hide.selectItem(at: HidePolicy.allCases.firstIndex(of: settings.hide) ?? 0)
    style.selectItem(at: IconStyle.allCases.firstIndex(of: settings.iconStyle) ?? 0)
    percentSign.state = settings.percentSign ? .on : .off
    details.state = settings.alwaysShowDetails ? .on : .off
    preview(battery)
  }

  private func layout() -> NSView {
    let notificationSettings = NSButton(title: "Notification Settings…", target: self, action: #selector(openNotificationSettings))
    let reset = NSButton(title: "Reset to Defaults…", target: self, action: #selector(confirmReset))
    let rows: [NSView] = [
      heading("Notifications"),
      row(lowAlerts, thresholds, NSTextField(labelWithString: "%")),
      fullAlert,
      sound,
      notificationSettings,
      heading("Menu bar"),
      row(NSTextField(labelWithString: "Hide the icon:"), hide),
      row(NSTextField(labelWithString: "Icon style:"), style),
      percentSign,
      row(NSTextField(labelWithString: "Preview:"), bar(lightPreview, .aqua), bar(darkPreview, .darkAqua)),
      heading("Menu"),
      details,
      reset,
      Signature.shared.creditButton(),
    ]
    let stack = NSStackView(views: rows)
    stack.orientation = .vertical
    stack.alignment = .leading
    stack.spacing = 10
    stack.edgeInsets = NSEdgeInsets(top: 20, left: 24, bottom: 20, right: 24)
    stack.setCustomSpacing(18, after: notificationSettings)
    stack.setCustomSpacing(18, after: rows[9])
    stack.setCustomSpacing(20, after: details)
    stack.setCustomSpacing(8, after: reset)
    return stack
  }

  private func heading(_ title: String) -> NSTextField {
    let label = NSTextField(labelWithString: title)
    label.font = .boldSystemFont(ofSize: NSFont.systemFontSize)
    return label
  }

  private func row(_ views: NSView...) -> NSStackView {
    let stack = NSStackView(views: views)
    stack.spacing = 6
    return stack
  }

  /// A strip of menu bar in one appearance, showing the icon as the menu bar would tint it.
  private func bar(_ imageView: NSImageView, _ appearance: NSAppearance.Name) -> NSView {
    let strip = NSView()
    strip.wantsLayer = true
    strip.layer?.cornerRadius = 5
    let dark = appearance == .darkAqua
    strip.layer?.backgroundColor = NSColor(white: dark ? 0.16 : 0.93, alpha: 1).cgColor
    imageView.contentTintColor = dark ? .white : .black
    imageView.imageScaling = .scaleNone
    imageView.translatesAutoresizingMaskIntoConstraints = false
    strip.addSubview(imageView)
    NSLayoutConstraint.activate([
      strip.widthAnchor.constraint(equalToConstant: 80), strip.heightAnchor.constraint(equalToConstant: 24),
      imageView.centerXAnchor.constraint(equalTo: strip.centerXAnchor),
      imageView.centerYAnchor.constraint(equalTo: strip.centerYAnchor),
    ])
    return strip
  }

  @objc private func openNotificationSettings() {
    let id = Bundle.main.bundleIdentifier.map { "?id=\($0)" } ?? ""
    if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension\(id)") {
      NSWorkspace.shared.open(url)
    }
  }
}
