import AppKit
import BatteryBarCore

/// The Settings window: alerts, the menu bar icon and the menu, with a live preview of the icon in a light
/// and a dark menu bar, Reset to Defaults and the standard credit line at the bottom. Made when opened, dropped when closed.
final class SettingsWindow: NSObject, NSWindowDelegate {
  private let window = NSWindow(
    contentRect: NSRect(x: 0, y: 0, width: 440, height: 10), styleMask: [.titled, .closable], backing: .buffered, defer: true)
  private var settings: Settings
  private var battery: Battery?
  private let onChange: (Settings) -> Void
  private let onReset: () -> Settings
  private let onClose: () -> Void

  private let lowAlerts = NSButton(checkboxWithTitle: "When the battery is low", target: nil, action: nil)
  private let thresholds = NSTextField()
  private let fullAlert = NSButton(checkboxWithTitle: "When the battery is fully charged", target: nil, action: nil)
  private let sound = NSButton(checkboxWithTitle: "Play a sound", target: nil, action: nil)
  private let hide = NSPopUpButton()
  private let style = NSPopUpButton()
  private let percentSign = NSButton(checkboxWithTitle: "Show the percent sign", target: nil, action: nil)
  private let details = NSButton(checkboxWithTitle: "Always show battery details", target: nil, action: nil)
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
    thresholds.widthAnchor.constraint(equalToConstant: 100).isActive = true
    window.title = "BatteryBar Settings"
    window.isReleasedWhenClosed = false
    window.delegate = self
    let content = layout()
    window.contentView = content
    sync()
    content.layoutSubtreeIfNeeded()
    window.setContentSize(content.fittingSize)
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
    let typed = Settings.thresholds(from: thresholds.stringValue)
    if !typed.isEmpty { settings.lowThresholds = typed }
    settings.fullAlert = fullAlert.state == .on
    settings.sound = sound.state == .on
    settings.hide = HidePolicy.allCases[max(0, hide.indexOfSelectedItem)]
    settings.iconStyle = IconStyle.allCases[max(0, style.indexOfSelectedItem)]
    settings.percentSign = percentSign.state == .on
    settings.alwaysShowDetails = details.state == .on
    sync()
    onChange(settings)
  }

  static func resetAlert() -> NSAlert {
    let alert = NSAlert()
    alert.messageText = "Reset BatteryBar to its defaults?"
    alert.informativeText =
      "Alerts, the icon and the menu go back to their defaults. Start at Login and the menu bar spot stay as they are."
    alert.addButton(withTitle: "Reset").hasDestructiveAction = true
    alert.addButton(withTitle: "Cancel")
    return alert
  }

  @objc private func confirmReset() {
    let alert = Self.resetAlert()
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
    sound.isEnabled = settings.lowAlerts || settings.fullAlert
    hide.selectItem(at: HidePolicy.allCases.firstIndex(of: settings.hide) ?? 0)
    style.selectItem(at: IconStyle.allCases.firstIndex(of: settings.iconStyle) ?? 0)
    percentSign.state = settings.percentSign ? .on : .off
    details.state = settings.alwaysShowDetails ? .on : .off
    preview(battery)
  }

  /// A classic Mac settings form: right-aligned labels name each group, every control starts on one edge,
  /// and help sits under the control it explains. Reset to Defaults and the credit line close it at the left.
  private func layout() -> NSView {
    let notificationSettings = NSButton(title: "Notification Settings…", target: self, action: #selector(openNotificationSettings))
    let reset = NSButton(title: "Reset to Defaults…", target: self, action: #selector(confirmReset))
    for popup in [hide, style] { popup.widthAnchor.constraint(equalToConstant: 170).isActive = true }
    let levels = NSStackView(views: [thresholds, NSTextField(labelWithString: "%")])
    levels.spacing = 4
    let previews = NSStackView(views: [bar(lightPreview, .aqua), bar(darkPreview, .darkAqua)])
    previews.spacing = 8
    let empty = NSGridCell.emptyContentView
    let grid = NSGridView(views: [
      [label("Notify me:"), lowAlerts],
      [empty, indented(levels)],
      [empty, indented(help("Up to four levels, separated by commas."))],
      [empty, fullAlert],
      [empty, sound],
      [empty, notificationSettings],
      [label("Icon style:"), style],
      [empty, percentSign],
      [empty, previews],
      [empty, help("Preview in a light and a dark menu bar.")],
      [label("Hide the icon:"), hide],
      [empty, help("To open Settings while the icon is hidden, open BatteryBar again.")],
      [label("Menu:"), details],
      [empty, indented(help("Cycle count, maximum capacity and power. Or hold Option when you open the menu."))],
    ])
    grid.column(at: 0).xPlacement = .trailing
    grid.column(at: 1).xPlacement = .leading
    grid.column(at: 1).width = Self.controlColumn
    grid.rowAlignment = .firstBaseline
    grid.columnSpacing = 8
    grid.rowSpacing = 8
    for (row, padding) in [(2, -4), (5, 4), (6, 20), (8, 4), (9, -2), (10, 12), (11, -4), (12, 20), (13, -4)] as [(Int, CGFloat)] {
      grid.row(at: row).topPadding = padding
    }
    grid.row(at: 8).yPlacement = .center
    let footer = NSStackView(views: [reset, Signature.shared.creditButton()])
    footer.orientation = .vertical
    footer.alignment = .leading
    footer.spacing = 6
    let stack = NSStackView(views: [grid, footer])
    stack.orientation = .vertical
    stack.alignment = .leading
    stack.spacing = 24
    stack.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
    return stack
  }

  private static let controlColumn: CGFloat = 280
  private static let indent: CGFloat = 20

  private func label(_ text: String) -> NSTextField { NSTextField(labelWithString: text) }

  /// Small secondary text that wraps inside the control column.
  private func help(_ text: String) -> NSTextField {
    let label = NSTextField(wrappingLabelWithString: text)
    label.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
    label.textColor = .secondaryLabelColor
    label.preferredMaxLayoutWidth = Self.controlColumn - Self.indent
    return label
  }

  /// Lines a view up with a checkbox's title, under the checkbox it depends on.
  private func indented(_ view: NSView) -> NSView {
    let stack = NSStackView(views: [view])
    stack.edgeInsets = NSEdgeInsets(top: 0, left: Self.indent, bottom: 0, right: 0)
    return stack
  }

  /// A strip of menu bar in one appearance, showing the icon as the menu bar would tint it.
  private func bar(_ imageView: NSImageView, _ appearance: NSAppearance.Name) -> NSView {
    let strip = NSView()
    strip.wantsLayer = true
    strip.layer?.cornerRadius = 5
    let dark = appearance == .darkAqua
    strip.layer?.backgroundColor = NSColor(white: dark ? 0.16 : 0.93, alpha: 1).cgColor
    strip.layer?.borderWidth = 1
    strip.layer?.borderColor = NSColor(white: dark ? 0.32 : 0.8, alpha: 1).cgColor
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
