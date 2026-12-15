import BatteryBarCore
import Foundation
import os
import UserNotifications

/// Only the packaged app has a bundle id, and only it may use Notification Center.
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
  private static let log = Logger(subsystem: Signature.bundlePrefix + Signature.appID, category: "notifications")
  private var asked = false

  /// Asks macOS for permission once, the first time any alert is on.
  func prepare(_ settings: Settings) {
    guard Signature.isPackaged, !asked, settings.lowAlerts || settings.fullAlert else { return }
    asked = true
    let center = UNUserNotificationCenter.current()
    center.delegate = self
    Task {
      do {
        _ = try await center.requestAuthorization(options: [.alert, .sound])
      } catch {
        Self.log.error("permission request failed: \(error.localizedDescription, privacy: .public)")
      }
    }
  }

  func post(_ alert: Alert, sound: Bool) {
    guard Signature.isPackaged else { return }
    let text = Readout.notification(alert)
    let content = UNMutableNotificationContent()
    content.title = text.title
    content.body = text.body
    if sound { content.sound = .default }
    let id = if case .full = alert { "battery-full" } else { "battery-low" }
    let request = UNNotificationRequest(identifier: id, content: content, trigger: nil)
    Task {
      do {
        try await UNUserNotificationCenter.current().add(request)
      } catch {
        Self.log.error("posting \(id, privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
      }
    }
  }

  nonisolated func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification
  ) async -> UNNotificationPresentationOptions {
    [.banner, .sound]
  }
}
