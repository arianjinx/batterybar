import Foundation
import Testing
@testable import BatteryBarCore

func realAdapter() -> [String: Any] { [
  "AdapterVoltage": 20000, "Current": 3390, "Description": "pd charger", "IsWireless": 0,
  "Name": "70W USB-C Power Adapter ", "Watts": 68,
] }

func reading(_ percent: Int, _ charge: Charge) -> Battery { Battery(percent: percent, charge: charge) }

@Suite struct Details {
  @Test func adapterWattsOnlyOnPower() throws {
    let charged = source(capacity: 100, state: "AC Power", charged: true, empty: 0, full: 0)
    let onPower = try #require(Battery.parse(powerSource: charged, registry: realRegistry(), adapter: realAdapter))
    #expect(onPower.adapterWatts == 68)
    #expect(Readout.details(onPower, expanded: false) == ["100% · Charged", "Power Source: 68 W Power Adapter"])
    let onBattery = try #require(Battery.parse(powerSource: source(), registry: nil, adapter: realAdapter))
    #expect(onBattery.adapterWatts == nil)
    let zero = try #require(Battery.parse(powerSource: charged, registry: nil, adapter: { ["Watts": 0] }))
    #expect(Readout.details(zero, expanded: false)[1] == "Power Source: Power Adapter")
  }

  @Test func registryKeysAreEnoughToParse() throws {
    var full = realRegistry()
    full["ExternalConnected"] = true
    full["FullyCharged"] = false
    full["ChargerData"] = ["NotChargingReason": 4_194_305, "IsCharging": 0]
    full["AdapterDetails"] = realAdapter()
    full["AppleRawMaxCapacity"] = 5396
    full["DesignCapacity"] = 6249
    let kept = full.filter { Battery.registryKeys.contains($0.key) }
    #expect(kept.count < full.count)
    #expect(Battery.parse(powerSource: source(), registry: kept) == Battery.parse(powerSource: source(), registry: full))
  }

  @Test func adapterIsReadOnlyOnPower() throws {
    var asked = 0
    let adapter: () -> [String: Any]? = { asked += 1; return realAdapter() }
    _ = Battery.parse(powerSource: source(), registry: nil, adapter: adapter)
    #expect(asked == 0)
    _ = Battery.parse(powerSource: source(state: "AC Power", charging: true, empty: nil, full: 30), registry: nil, adapter: adapter)
    #expect(asked == 1)
  }

  @Test(arguments: [(86, "Good"), (80, "Good"), (79, "Fair"), (60, "Fair"), (59, "Poor")])
  func conditionInWords(health: Int, words: String) {
    #expect(Condition(healthPercent: health).rawValue == words)
  }

  @Test func expandedAddsCyclesHealthAndPower() throws {
    let battery = try #require(Battery.parse(powerSource: source(), registry: realRegistry()))
    #expect(Readout.details(battery, expanded: false) == ["53% · 1:28 left", "Power Source: Battery"])
    #expect(Readout.details(battery) == [
      "53% · 1:28 left", "Power Source: Battery", "Cycle Count: 138", "Maximum Capacity: 86%", "Power Draw: 32.9 W",
    ])
  }

  @Test func lowPowerModeFromTheRealKey() throws {
    var dict = source()
    dict["LPM Active"] = 1
    let battery = try #require(Battery.parse(powerSource: dict, registry: nil))
    #expect(battery.lowPowerMode)
    #expect(Readout.details(battery, expanded: false).last == "Low Power Mode: On")
    #expect(try #require(Battery.parse(powerSource: source(), registry: nil)).lowPowerMode == false)
  }

  @Test func shortcutReturnsEveryDetail() throws {
    let charged = source(capacity: 100, state: "AC Power", charged: true, empty: 0, full: 0)
    let onPower = try #require(Battery.parse(powerSource: charged, registry: realRegistry(), adapter: realAdapter))
    #expect(Readout.shortcut(onPower) == """
      Level: 100%
      Power adapter: Connected, 68 W
      Power draw: 32.9 W
      Time to full: Charged
      Condition: Good (86%)
      """)
    let draining = try #require(Battery.parse(powerSource: source(empty: -1), registry: nil))
    #expect(Readout.shortcut(draining) == "Level: 53%\nPower adapter: Not connected\nTime to empty: Calculating")
    #expect(Readout.shortcut(nil) == "No battery")
  }

  @Test func percentSignToggle() {
    #expect(Readout.iconText(reading(7, .full), percentSign: false) == "7")
    #expect(Readout.iconText(reading(7, .full)) == "7%")
  }
}

@Suite struct AlertRules {
  let settings = Settings()

  @Test func lowFiresOncePerThresholdAndReArmsAboveIt() {
    var alerts = Alerts()
    let drain = [25, 21, 20, 19, 20, 21, 20, 15, 10, 9]
    let fired = drain.map { alerts.next(reading($0, .discharging(minutesLeft: 30)), settings: settings) }
    #expect(fired == [nil, nil, .low(threshold: 20, percent: 20), nil, nil, nil, .low(threshold: 20, percent: 20),
      nil, .low(threshold: 10, percent: 10), nil])
  }

  @Test func oneJumpAcrossTwoThresholdsIsOneAlertForTheLowest() {
    var alerts = Alerts()
    #expect(alerts.next(reading(30, .discharging(minutesLeft: nil)), settings: settings) == nil)
    #expect(alerts.next(reading(8, .discharging(minutesLeft: nil)), settings: settings) == .low(threshold: 10, percent: 8))
    #expect(alerts.next(reading(7, .discharging(minutesLeft: nil)), settings: settings) == nil)
  }

  @Test func neverLowOnPower() {
    var alerts = Alerts()
    #expect(alerts.next(reading(5, .charging(minutesToFull: 90)), settings: settings) == nil)
    #expect(alerts.next(reading(5, .notCharging), settings: settings) == nil)
  }

  @Test func fullOncePerChargeAndNotAtLaunch() {
    var launch = Alerts(seed: reading(100, .full))
    #expect(launch.next(reading(100, .full), settings: settings) == nil)
    var alerts = Alerts(seed: reading(90, .charging(minutesToFull: 10)))
    #expect(alerts.next(reading(100, .full), settings: settings) == .full)
    #expect(alerts.next(reading(100, .full), settings: settings) == nil)
    #expect(alerts.next(reading(99, .notCharging), settings: settings) == nil)
    #expect(alerts.next(reading(100, .full), settings: settings) == nil)
    #expect(alerts.next(reading(99, .discharging(minutesLeft: nil)), settings: settings) == nil)
    #expect(alerts.next(reading(100, .full), settings: settings) == .full)
  }

  @Test func switchedOffAlertsStaySilent() {
    var off = Settings()
    off.lowAlerts = false
    off.fullAlert = false
    var alerts = Alerts()
    #expect(alerts.next(reading(10, .discharging(minutesLeft: nil)), settings: off) == nil)
    #expect(alerts.next(reading(100, .full), settings: off) == nil)
  }

  @Test func notificationText() {
    #expect(Readout.notification(.low(threshold: 20, percent: 19)) == ("Battery at 19%", "Connect a power adapter soon."))
    #expect(Readout.notification(.full).title == "Battery Fully Charged")
  }
}

@Suite struct SettingsModel {
  @Test func defaultsWhenNothingIsSavedOrItIsGarbage() {
    #expect(Settings.load(nil) == Settings())
    #expect(Settings.load(Data("not json".utf8)) == Settings())
  }

  @Test func roundTripsAndKeepsDefaultsForBadKeys() {
    var changed = Settings()
    changed.hide = .whenFull
    changed.iconStyle = .filled
    changed.percentSign = false
    #expect(Settings.load(changed.encoded()) == changed)
    let partial = Settings.load(Data(#"{"hide":"sideways","sound":false,"lowThresholds":[5,150,5,0,30,40,50,60]}"#.utf8))
    #expect(partial.hide == .never)
    #expect(partial.sound == false)
    #expect(partial.lowThresholds == [50, 40, 30, 5])
  }

  @Test func thresholdsStayCleanWhenSet() {
    var settings = Settings()
    settings.lowThresholds = [10, 10, 100, 15]
    #expect(settings.lowThresholds == [15, 10])
    #expect(settings.thresholdText == "15, 10")
  }

  @Test func typedThresholds() {
    #expect(Settings.thresholds(from: "10,20 5%") == [20, 10, 5])
    #expect(Settings.thresholds(from: "abc, 0, 100") == [])
    #expect(Settings.thresholds(from: " 30 ;30; 7 ") == [30, 7])
    #expect(Settings.thresholds(from: "5, 10, 15, 20, 25") == [20, 15, 10, 5])
  }

  @Test func hidePolicy() {
    var settings = Settings()
    settings.hide = .onPower
    #expect(settings.isHidden(reading(50, .notCharging)))
    #expect(!settings.isHidden(reading(50, .discharging(minutesLeft: nil))))
    #expect(!settings.isHidden(nil))
    settings.hide = .whenFull
    #expect(settings.isHidden(reading(100, .full)))
    #expect(!settings.isHidden(reading(99, .charging(minutesToFull: 5))))
  }
}
