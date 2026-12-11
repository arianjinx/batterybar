import BatteryBarCore
import Foundation
import IOKit
import IOKit.ps

/// Reads IOKit and calls `onChange` on the main run loop whenever the power source changes. No timer.
final class PowerReader {
  private let onChange: () -> Void
  private var source: CFRunLoopSource?

  init(onChange: @escaping () -> Void) {
    self.onChange = onChange
    let context = Unmanaged.passUnretained(self).toOpaque()
    let callback: IOPowerSourceCallbackType = { context in
      guard let context else { return }
      let reader = Unmanaged<PowerReader>.fromOpaque(context).takeUnretainedValue()
      MainActor.assumeIsolated { reader.onChange() }
    }
    source = IOPSNotificationCreateRunLoopSource(callback, context)?.takeRetainedValue()
    if let source { CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes) }
  }

  /// The internal battery now, or nil on a Mac without one.
  static func read() -> Battery? {
    guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
      let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
    else { return nil }
    for entry in list {
      guard let description = IOPSGetPowerSourceDescription(info, entry)?.takeUnretainedValue() as? [String: Any],
        var battery = Battery.parse(
          powerSource: description, registry: registry(),
          adapter: { IOPSCopyExternalPowerAdapterDetails()?.takeRetainedValue() as? [String: Any] })
      else { continue }
      battery.lowPowerMode = battery.lowPowerMode || ProcessInfo.processInfo.isLowPowerModeEnabled
      return battery
    }
    return nil
  }

  /// The battery's registry entry, looked up once and kept for the life of the app.
  private static let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))

  private static func registry() -> [String: Any]? {
    guard service != 0 else { return nil }
    var properties: [String: Any] = [:]
    for key in Battery.registryKeys {
      if let value = IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() {
        properties[key] = value
      }
    }
    return properties
  }
}
