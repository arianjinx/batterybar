import Foundation
import Testing
import BatteryBarCore

@Test func `a reset leaves only the defaults, the menu bar spot and the login record`() throws {
  let domain = "me.arianpradana.batterybar.reset-test-\(UUID().uuidString)"
  let defaults = try #require(UserDefaults(suiteName: domain))
  defer { defaults.removePersistentDomain(forName: domain) }
  var changed = Settings()
  changed.lowThresholds = [30]
  changed.hide = .whenFull
  changed.iconStyle = .filled
  changed.sound = false
  defaults.setPersistentDomain([
    "settings": changed.encoded(),
    "NSWindow Frame BatteryBar Settings": "10 10 420 270",
    "NSStatusItem Visible batterybar": false,
    "NSStatusItem Preferred Position batterybar": 300.0, "loginItemConfigured": true,
  ], forName: domain)

  ResetToDefaults.run(defaults, domain: domain)

  let left = try #require(defaults.persistentDomain(forName: domain))
  #expect(left.keys.sorted() == ["NSStatusItem Preferred Position batterybar", "loginItemConfigured"])
  #expect(defaults.double(forKey: "NSStatusItem Preferred Position batterybar") == 300)
  #expect(Settings.load(defaults.data(forKey: "settings")) == Settings())
}
