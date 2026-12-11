import AppKit

/// Owns the status item and the power reader, and redraws only when IOKit reports a change.
final class AppDelegate: NSObject, NSApplicationDelegate {
  private lazy var status = StatusController()
  private var reader: PowerReader?

  func applicationDidFinishLaunching(_ notification: Notification) {
    Signature.shared.enableLoginOnFirstRun()
    let reader = PowerReader { [weak self] in self?.refresh() }
    self.reader = reader
    refresh()
  }

  private func refresh() {
    status.update(reader?.read())
  }
}
