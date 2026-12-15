import Foundation

/// When the menu bar item steps out of the way.
public enum HidePolicy: String, Codable, CaseIterable, Sendable {
  case never
  case onPower
  case whenFull

  public var title: String {
    switch self {
    case .never: "Always Show"
    case .onPower: "Hide While on Power"
    case .whenFull: "Hide When Fully Charged"
    }
  }
}

/// How the battery is drawn.
public enum IconStyle: String, Codable, CaseIterable, Sendable {
  /// An outline with the percent inside.
  case outline
  /// A body filled to the charge level, with the percent beside it.
  case filled

  public var title: String {
    switch self {
    case .outline: "Outline"
    case .filled: "Filled"
    }
  }
}

/// Everything the user can set. Saved as JSON; a missing or invalid key keeps its default.
public struct Settings: Codable, Equatable, Sendable {
  public static let thresholdRange = 1...99
  public static let maxThresholds = 4

  public var lowAlerts = true
  /// Distinct values in `thresholdRange`, highest first, at most `maxThresholds`; past that the lowest, most urgent ones stay.
  public var lowThresholds = [20, 10] { didSet { lowThresholds = Self.clean(lowThresholds) } }
  public var fullAlert = true
  public var sound = true
  public var hide = HidePolicy.never
  public var iconStyle = IconStyle.outline
  public var percentSign = true
  public var alwaysShowDetails = false

  public init() {}

  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    let fallback = Settings()
    func value<T: Decodable>(_ key: CodingKeys, _ standard: T) -> T {
      (try? container.decodeIfPresent(T.self, forKey: key)) ?? standard
    }
    lowAlerts = value(.lowAlerts, fallback.lowAlerts)
    lowThresholds = Self.clean(value(.lowThresholds, fallback.lowThresholds))
    fullAlert = value(.fullAlert, fallback.fullAlert)
    sound = value(.sound, fallback.sound)
    hide = value(.hide, fallback.hide)
    iconStyle = value(.iconStyle, fallback.iconStyle)
    percentSign = value(.percentSign, fallback.percentSign)
    alwaysShowDetails = value(.alwaysShowDetails, fallback.alwaysShowDetails)
  }

  /// Reads saved settings, or the defaults when there are none or they do not parse.
  public static func load(_ data: Data?) -> Settings {
    data.flatMap { try? JSONDecoder().decode(Settings.self, from: $0) } ?? Settings()
  }

  /// The settings as JSON. Every field is a plain value, so encoding cannot fail.
  public func encoded() -> Data {
    do {
      return try JSONEncoder().encode(self)
    } catch {
      preconditionFailure("Settings failed to encode: \(error)")
    }
  }

  /// True when the item should be out of the menu bar for this reading. A Mac with no battery never hides it.
  public func isHidden(_ battery: Battery?) -> Bool {
    guard let battery else { return false }
    switch hide {
    case .never: return false
    case .onPower: return battery.charge.onPower
    case .whenFull: return battery.charge == .full
    }
  }

  /// The thresholds as typed in Settings, such as "20, 10".
  public var thresholdText: String { lowThresholds.map(String.init).joined(separator: ", ") }

  /// Reads typed thresholds: every run of digits is one value, and the rest is ignored.
  public static func thresholds(from text: String) -> [Int] {
    clean(text.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) })
  }

  private static func clean(_ values: [Int]) -> [Int] {
    Array(Set(values.filter(thresholdRange.contains)).sorted().prefix(maxThresholds).reversed())
  }
}
