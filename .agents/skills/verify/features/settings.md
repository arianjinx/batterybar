# Settings and hiding

## Sub-features

- Notifications: low levels as typed text ("20, 10"), full, sound, and a link to Notification Settings.
- Menu bar: hide never, while on power, or when fully charged; icon style; percent sign; a live preview in a light and a dark bar.
- Menu: always show the details.
- The credit line from `Signature.creditButton()` at the bottom.

## How to get to it (user POV)

Click the icon > Settings… (Command-comma). While the icon is hidden, open BatteryBar from Finder or Spotlight; the app answers with Settings.

## Driving it with scripts/drive.sh

`scripts/drive.sh settings .build/evidence` writes both appearances; look at them for clipped or overlapping controls and the preview tint (black on light, white on dark). Saved state: `defaults read me.arianpradana.batterybar settings` is the JSON as bytes. To test hiding on the installed app, stop the app you started, write `defaults write me.arianpradana.batterybar settings -data "$(printf '{"hide":"onPower"}' | xxd -p | tr -d '\n')"`, open it, and confirm `NSStatusItem Preferred Position batterybar` is still there. Delete the `settings` key afterwards to restore the defaults.

## Gotchas

- Hiding must shrink the item to zero width. `NSStatusItem.isVisible = false` deleted the saved spot on this Mac and wrote `NSStatusItem VisibleCC batterybar = 0`.
- Bad saved JSON or a bad key falls back to the default for that key; `SettingsModel` tests cover it.
