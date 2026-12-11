import AppKit
import BatteryBarCore

/// The menubar image: a battery outline with the percent inside, plus a bolt while charging. Template, so it follows light and dark.
enum BatteryIcon {
  /// The battery body. The canvas is one point taller and even, so a menu bar of 22 or 24 points
  /// centers it on whole pixels even at 1x; `draw` snaps the body inside it.
  private static let height: CGFloat = 13
  private static let canvasHeight: CGFloat = 14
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
    let image = NSImage(size: NSSize(width: width, height: canvasHeight), flipped: false) { _ in
      let lift = NSAffineTransform()
      lift.translateX(by: 0, yBy: snap((canvasHeight - height) / 2))
      lift.concat()
      draw(label, in: body, charging: isCharging)
      return true
    }
    image.isTemplate = true
    return image
  }

  private static func text(_ string: String) -> NSImage {
    let attributes: [NSAttributedString.Key: Any] = [.font: font(size: 13), .foregroundColor: NSColor.black]
    let size = (string as NSString).size(withAttributes: attributes)
    let image = NSImage(size: NSSize(width: ceil(size.width), height: canvasHeight), flipped: false) { rect in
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

    // Center the ink, not the line box, which adds descender room under the digits.
    // The ink of every digit and % sets the baseline, so it holds for any font and any percent.
    let attributes = inside
    let ink = ("0123456789%" as NSString).boundingRect(with: .zero, options: [.usesDeviceMetrics], attributes: attributes)
    let width = string.size(withAttributes: attributes).width
    let baseline = snap(body.height / 2 - ink.midY)
    string.draw(with: NSRect(x: (body.width - width) / 2, y: baseline, width: width, height: ink.maxY), options: [], attributes: attributes)

    if charging { bolt(in: NSRect(x: body.width + nubWidth + 1, y: snap((body.height - 11) / 2), width: boltWidth - 1.5, height: 11)).fill() }
  }

  /// A lightning bolt whose ink fills `rect` exactly, so centering the rect centers the bolt.
  private static func bolt(in rect: NSRect) -> NSBezierPath {
    let points: [(CGFloat, CGFloat)] = [(0.65, 1), (0.05, 0.44), (0.47, 0.44), (0.35, 0), (0.95, 0.56), (0.53, 0.56)]
    let path = NSBezierPath()
    for (i, (x, y)) in points.enumerated() {
      let point = NSPoint(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height)
      if i == 0 { path.move(to: point) } else { path.line(to: point) }
    }
    path.close()
    return path
  }

  /// Moves a y onto the pixel grid of the context being drawn, so 1x, 2x and 3x each land on whole pixels.
  private static func snap(_ y: CGFloat) -> CGFloat {
    guard let context = NSGraphicsContext.current?.cgContext else { return y.rounded() }
    let device = context.convertToDeviceSpace(CGPoint(x: 0, y: y))
    return context.convertToUserSpace(CGPoint(x: device.x, y: device.y.rounded())).y
  }
}
