import AppKit

/// One panel, made once and shown in place: an NSPopover allocates a new window and view tree on every show,
/// and kept about 49 KB of each.
final class Bubble {
  private static let padding = NSSize(width: 10, height: 5)
  private static let gap: CGFloat = 4
  private static let hoverDelay: Duration = .milliseconds(500)
  private static let fadeIn: TimeInterval = 0.12
  private static let cornerRadius: CGFloat = 7

  private let panel = NSPanel(
    contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
  private let label = NSTextField(labelWithString: "")
  private weak var anchor: NSView?
  private var pending: Task<Void, Never>?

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
    background.layer?.cornerRadius = Self.cornerRadius
    background.layer?.masksToBounds = true
    label.font = .monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
    label.alignment = .center
    background.addSubview(label)
    panel.contentView = background
  }

  var isShown: Bool { panel.isVisible }

  func showAfterHoverDelay(_ text: @escaping () -> String, under button: NSView) {
    pending?.cancel()
    pending = Task { [weak self] in
      guard (try? await Task.sleep(for: Self.hoverDelay)) != nil else { return }
      self?.show(text(), under: button)
    }
  }

  func show(_ text: String, under button: NSView) {
    pending = nil
    anchor = button
    label.stringValue = text
    guard place() else { return }
    panel.alphaValue = 0
    panel.orderFrontRegardless()
    NSAnimationContext.runAnimationGroup { context in
      context.duration = Self.fadeIn
      context.timingFunction = CAMediaTimingFunction(name: .easeOut)
      panel.animator().alphaValue = 1
    }
  }

  func update(_ text: String) {
    guard isShown, label.stringValue != text else { return }
    label.stringValue = text
    place()
  }

  func close() {
    pending?.cancel()
    pending = nil
    panel.orderOut(nil)
  }

  @discardableResult private func place() -> Bool {
    guard let button = anchor, let window = button.window else { return false }
    label.sizeToFit()
    let size = NSSize(width: label.frame.width + Self.padding.width * 2, height: label.frame.height + Self.padding.height * 2)
    label.setFrameOrigin(NSPoint(x: Self.padding.width, y: Self.padding.height))
    let item = window.convertToScreen(button.convert(button.bounds, to: nil))
    var origin = NSPoint(x: item.midX - size.width / 2, y: item.minY - Self.gap - size.height)
    if let screen = window.screen?.visibleFrame {
      origin.x = min(max(origin.x, screen.minX + Self.gap), screen.maxX - Self.gap - size.width)
    }
    panel.setFrame(NSRect(origin: origin, size: size), display: true)
    panel.invalidateShadow()
    return true
  }
}
