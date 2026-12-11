import AppKit
import BatteryBarCore

/// The menubar image: a battery outline with the percent inside, plus a bolt while charging. Template, so it follows light and dark.
enum BatteryIcon {
  private static let height: CGFloat = 13
  private static let minBodyWidth: CGFloat = 25
  private static let padding: CGFloat = 3.5
  private static let nubWidth: CGFloat = 2
  private static let boltWidth: CGFloat = 8

  static func image(for battery: Battery?) -> NSImage {
    guard let battery else { return text("AC") }
    var isCharging = false
    if case .charging = battery.charge { isCharging = true }
    let label = Readout.iconText(battery) as NSString
    let body = NSSize(width: max(minBodyWidth, ceil(label.size(withAttributes: inside).width) + padding * 2), height: height)
    let width = body.width + nubWidth + (isCharging ? boltWidth : 0)
    let image = NSImage(size: NSSize(width: width, height: height), flipped: false) { _ in
      draw(label, in: body, charging: isCharging)
      return true
    }
    image.isTemplate = true
    return image
  }

  private static func text(_ string: String) -> NSImage {
    let attributes: [NSAttributedString.Key: Any] = [.font: font(size: 13), .foregroundColor: NSColor.black]
    let size = (string as NSString).size(withAttributes: attributes)
    let image = NSImage(size: NSSize(width: ceil(size.width), height: height), flipped: false) { rect in
      (string as NSString).draw(at: NSPoint(x: 0, y: (rect.height - size.height) / 2), withAttributes: attributes)
      return true
    }
    image.isTemplate = true
    return image
  }

  private static func font(size: CGFloat) -> NSFont {
    .monospacedDigitSystemFont(ofSize: size, weight: .semibold)
  }

  private static var inside: [NSAttributedString.Key: Any] {
    [.font: font(size: 9.5), .foregroundColor: NSColor.black]
  }

  private static func draw(_ string: NSString, in body: NSSize, charging: Bool) {
    NSColor.black.setStroke()
    NSColor.black.setFill()
    let outline = NSRect(x: 0.5, y: 0.5, width: body.width - 1, height: body.height - 1)
    let path = NSBezierPath(roundedRect: outline, xRadius: 3.5, yRadius: 3.5)
    path.lineWidth = 1
    path.stroke()
    let nub = NSRect(x: body.width, y: body.height / 2 - 2, width: nubWidth - 0.5, height: 4)
    NSBezierPath(roundedRect: nub, xRadius: 1, yRadius: 1).fill()

    let attributes = inside
    let size = string.size(withAttributes: attributes)
    string.draw(
      at: NSPoint(x: (body.width - size.width) / 2, y: (body.height - size.height) / 2 + 0.5),
      withAttributes: attributes)

    if charging, let bolt = NSImage(systemSymbolName: "bolt.fill", accessibilityDescription: nil) {
      let config = NSImage.SymbolConfiguration(pointSize: 10, weight: .bold)
      let sized = bolt.withSymbolConfiguration(config) ?? bolt
      let x = body.width + nubWidth + 1
      sized.draw(in: NSRect(x: x, y: (body.height - 11) / 2, width: boltWidth - 2, height: 11))
    }
  }
}
