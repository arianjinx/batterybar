import Foundation
import ServiceManagement

enum LoginItem {
  private static let doneKey = "loginItemConfigured"

  /// Adds the packaged app to Login Items once. Runs from `swift run` do nothing.
  static func registerOnFirstRun(_ defaults: UserDefaults = .standard) {
    guard Bundle.main.bundleIdentifier == "app.batterybar", !defaults.bool(forKey: doneKey) else { return }
    do {
      try SMAppService.mainApp.register()
      defaults.set(true, forKey: doneKey)
    } catch {
      FileHandle.standardError.write(Data("batterybar: login item: \(error)\n".utf8))
    }
  }
}
