import AppKit

/// The hover bubble under the status item: one panel made once and shown and hidden in place.
/// An NSPopover allocates a new window and view tree on every show, and kept about 49 KB of each.
final class Bubble {
  private static let padding = NSSize(width: 20, height: 14)
  private static let gap: CGFloat = 6

  private let panel = NSPanel(
    contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
  private let label = NSTextField(labelWithString: "")

  init() {
    panel.isOpaque = false
    panel.backgroundColor = .clear
    panel.hasShadow = true
    panel.level = .popUpMenu
    panel.ignoresMouseEvents = true
    panel.isReleasedWhenClosed = false
    panel.hidesOnDeactivate = false
    panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
    let background = NSVisualEffectView()
    background.material = .popover
    background.state = .active
    background.wantsLayer = true
    background.layer?.cornerRadius = 10
    background.layer?.masksToBounds = true
    label.font = .monospacedDigitSystemFont(ofSize: 20, weight: .medium)
    label.alignment = .center
    background.addSubview(label)
    panel.contentView = background
  }

  var isShown: Bool { panel.isVisible }

  func show(_ text: String, under button: NSView) {
    guard let window = button.window else { return }
    label.stringValue = text
    label.sizeToFit()
    let size = NSSize(width: label.frame.width + Self.padding.width * 2, height: label.frame.height + Self.padding.height * 2)
    label.setFrameOrigin(NSPoint(x: Self.padding.width, y: Self.padding.height))
    let anchor = window.convertToScreen(button.convert(button.bounds, to: nil))
    var origin = NSPoint(x: anchor.midX - size.width / 2, y: anchor.minY - Self.gap - size.height)
    if let screen = window.screen?.visibleFrame {
      origin.x = min(max(origin.x, screen.minX + Self.gap), screen.maxX - Self.gap - size.width)
    }
    panel.setFrame(NSRect(origin: origin, size: size), display: true)
    panel.invalidateShadow()
    panel.orderFrontRegardless()
  }

  func update(_ text: String) {
    guard isShown, label.stringValue != text else { return }
    label.stringValue = text
  }

  func close() { panel.orderOut(nil) }
}
