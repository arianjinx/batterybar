import AppKit
import BatteryBarCore

/// The menubar image: a battery with the percent inside, a bolt while charging, a plug while on power but not
/// charging, and a dot while Low Power Mode is on. Template, so it follows light and dark.
enum BatteryIcon {
  /// The mark after the battery: none on battery, a bolt while charging, a plug while on power and not charging.
  enum Power: Equatable {
    case battery, charging, plugged
  }

  /// Everything the image depends on. Equal keys draw the same image, so the caller redraws only on a change.
  struct Key: Equatable {
    var label: String?
    var level: Int
    var power: Power
    var lowPower: Bool
    var style: IconStyle

    init(_ battery: Battery?, settings: Settings) {
      label = battery.map { Readout.iconText($0, percentSign: settings.percentSign) }
      level = battery?.percent ?? 0
      power = switch battery?.charge {
      case .charging: .charging
      case .full, .notCharging: .plugged
      case .discharging, nil: .battery
      }
      lowPower = battery?.lowPowerMode ?? false
      style = settings.iconStyle
    }
  }

  /// The battery body. The canvas is one point taller and even, so a menu bar of 22 or 24 points
  /// centers it on whole pixels even at 1x; `draw` snaps the body inside it.
  private static let height: CGFloat = 13
  private static let canvasHeight: CGFloat = 14
  private static let minBodyWidth: CGFloat = 25
  private static let padding: CGFloat = 3.5
  private static let nubWidth: CGFloat = 2
  private static let boltWidth: CGFloat = 8
  private static let plugWidth: CGFloat = 11
  /// The plug's cord starts at its left edge, so it sits further from the nub than the bolt to read as its own mark.
  private static let plugGap: CGFloat = 1.5
  private static let minFill: CGFloat = 3
  private static let markWidth: CGFloat = 6
  private static let fillInset: CGFloat = 2
  private static let besideGap: CGFloat = 3

  static func image(_ key: Key) -> NSImage {
    guard let label = key.label else { return plugOnly() }
    let string = label as NSString
    let filled = key.style == .filled
    let besideWidth = filled ? ceil(string.size(withAttributes: beside).width) + besideGap : 0
    let body = NSSize(
      width: filled ? minBodyWidth : max(minBodyWidth, ceil(string.size(withAttributes: inside).width) + padding * 2),
      height: height)
    let width = besideWidth + body.width + nubWidth + powerWidth(key.power) + (key.lowPower ? markWidth : 0)
    let image = NSImage(size: NSSize(width: width, height: canvasHeight), flipped: false) { rect in
      if filled { drawCentered(string, attributes: beside, x: 0, height: rect.height) }
      let lift = NSAffineTransform()
      lift.translateX(by: besideWidth, yBy: snap((canvasHeight - height) / 2))
      lift.concat()
      draw(filled ? nil : string, in: body, key: key)
      return true
    }
    image.isTemplate = true
    return image
  }

  /// A Mac with no battery shows only the plug.
  private static func plugOnly() -> NSImage {
    let image = NSImage(size: NSSize(width: plugWidth + 2, height: canvasHeight), flipped: false) { rect in
      plug(in: NSRect(x: 1, y: 0, width: plugWidth, height: rect.height))
      return true
    }
    image.isTemplate = true
    return image
  }

  private static func powerWidth(_ power: Power) -> CGFloat {
    switch power {
    case .battery: 0
    case .charging: boltWidth
    case .plugged: plugWidth
    }
  }

  private static var inside: [NSAttributedString.Key: Any] {
    [.font: NSFont.monospacedDigitSystemFont(ofSize: 10, weight: .semibold), .foregroundColor: NSColor.black]
  }

  /// The percent beside a filled battery, in the weight of the other menu bar text.
  private static var beside: [NSAttributedString.Key: Any] {
    [.font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium), .foregroundColor: NSColor.black]
  }

  /// Draws `string` at `x` with the ink of every digit and % centered in `height`, so it holds for any font and percent.
  private static func drawCentered(_ string: NSString, attributes: [NSAttributedString.Key: Any], x: CGFloat, height: CGFloat) {
    let ink = ("0123456789%" as NSString).boundingRect(with: .zero, options: [.usesDeviceMetrics], attributes: attributes)
    let width = string.size(withAttributes: attributes).width
    string.draw(
      with: NSRect(x: x, y: snap(height / 2 - ink.midY), width: width, height: ink.maxY), options: [], attributes: attributes)
  }

  /// Draws the body. With a string, the percent sits inside the outline; without one, the body fills to the level.
  private static func draw(_ string: NSString?, in body: NSSize, key: Key) {
    NSColor.black.setStroke()
    NSColor.black.setFill()
    let outline = NSRect(x: 0.5, y: 0.5, width: body.width - 1, height: body.height - 1)
    let path = NSBezierPath(roundedRect: outline, xRadius: 3.5, yRadius: 3.5)
    path.lineWidth = 1
    path.stroke()
    let nub = NSRect(x: body.width, y: body.height / 2 - 2, width: nubWidth - 0.5, height: 4)
    NSBezierPath(roundedRect: nub, xRadius: 1, yRadius: 1).fill()

    if let string {
      // Center the ink, not the line box, which adds descender room under the digits.
      let width = string.size(withAttributes: inside).width
      drawCentered(string, attributes: inside, x: (body.width - width) / 2, height: body.height)
    } else {
      // A fill of at least 3 points keeps its rounded ends, so a low battery still shows some charge; 0% shows none.
      let full = body.width - fillInset * 2
      if key.level > 0 {
        let width = max(minFill, (full * CGFloat(key.level) / 100).rounded())
        let level = NSRect(x: fillInset, y: fillInset, width: width, height: body.height - fillInset * 2)
        NSBezierPath(roundedRect: level, xRadius: 1.5, yRadius: 1.5).fill()
      }
    }

    var x = body.width + nubWidth + 1
    switch key.power {
    case .battery: break
    case .charging:
      bolt(in: NSRect(x: x, y: snap((body.height - 11) / 2), width: boltWidth - 1.5, height: 11)).fill()
      x += boltWidth
    case .plugged:
      plug(in: NSRect(x: x + plugGap, y: 0, width: plugWidth - plugGap, height: body.height))
      x += plugWidth
    }
    if key.lowPower { NSBezierPath(ovalIn: NSRect(x: x, y: snap(body.height / 2 - 2), width: 4, height: 4)).fill() }
  }

  /// The SF Symbols power plug, drawn black so the template tints it, centered in `rect`.
  private static func plug(in rect: NSRect) {
    let config = NSImage.SymbolConfiguration(pointSize: 9, weight: .semibold)
    guard let symbol = NSImage(systemSymbolName: "powerplug.fill", accessibilityDescription: nil)?
      .withSymbolConfiguration(config)
    else { return }
    let size = symbol.size
    let origin = NSPoint(x: rect.midX - size.width / 2, y: snap(rect.midY - size.height / 2))
    symbol.draw(in: NSRect(origin: origin, size: size))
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
