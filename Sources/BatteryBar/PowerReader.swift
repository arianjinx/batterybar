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
    let adapter = IOPSCopyExternalPowerAdapterDetails()?.takeRetainedValue() as? [String: Any]
    for entry in list {
      guard let description = IOPSGetPowerSourceDescription(info, entry)?.takeUnretainedValue() as? [String: Any],
        var battery = Battery.parse(powerSource: description, registry: registry(), adapter: adapter)
      else { continue }
      battery.lowPowerMode = battery.lowPowerMode || ProcessInfo.processInfo.isLowPowerModeEnabled
      return battery
    }
    return nil
  }

  private static func registry() -> [String: Any]? {
    let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
    guard service != 0 else { return nil }
    defer { IOObjectRelease(service) }
    var properties: Unmanaged<CFMutableDictionary>?
    guard IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0) == KERN_SUCCESS else { return nil }
    return properties?.takeRetainedValue() as? [String: Any]
  }
}
