// The floor for the speed rungs: an AppKit status item that draws one word and does nothing else.
// scripts/score --device builds it, runs it beside BatteryBar and measures both the same way.
import AppKit

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
item.button?.title = "floor"
DispatchQueue.main.asyncAfter(deadline: .now() + 60) { exit(0) }
app.run()
