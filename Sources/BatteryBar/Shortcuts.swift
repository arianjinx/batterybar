import AppIntents
import BatteryBarCore

/// The Shortcuts action: the battery's level, adapter, power draw, time left or to full, and condition, as text.
nonisolated struct GetBatteryDetails: AppIntent {
  static let title: LocalizedStringResource = "Get Battery Details"
  static let description = IntentDescription(
    "Returns the battery level, whether a power adapter is connected and its wattage, the power draw, the time until full or empty, and the battery's condition.")

  @MainActor
  func perform() async throws -> some IntentResult & ReturnsValue<String> {
    .result(value: Readout.shortcut(PowerReader.read()))
  }
}

nonisolated struct BatteryBarShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: GetBatteryDetails(), phrases: ["Get battery details from \(.applicationName)"],
      shortTitle: "Battery Details", systemImageName: "battery.100")
  }
}
