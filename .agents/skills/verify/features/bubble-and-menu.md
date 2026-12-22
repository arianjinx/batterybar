# Hover bubble and menu

## Sub-features

- Hovering shows the time left, the time to full, "Charged" or "Not charging".
- Clicking opens the state and power source, with the adapter's wattage on power and "Low Power Mode: On" when it is.
- Holding Option while clicking, or the Settings option, adds the cycle count, health with its condition (Good, Fair, Poor) and the power draw.
- Links to Battery Settings, the app's Notification Settings and the Control Center page that hides the system icon, then Settings…, Start at Login, About and Quit.

## How to get to it (user POV)

Hover the icon, or click it. Option-click for the details.

## Driving it with scripts/drive.sh

The text is `Readout` in the core, so `swift test` proves every line from real IOKit dictionaries (`Details` and `Parsing` suites). `scripts/drive.sh memory` opens the bubble 500 times under a real status item button and rebuilds the menu 1,000 times through `StatusController.menuWillOpen`, and fails when either grows the footprint 3 MB or more.

## Gotchas

- The bubble is one `NSPanel` reused. An `NSPopover` here grew the footprint by about 80 MB over 500 hovers; `drive.sh memory` fails on it.
- The menu rereads IOKit when it opens, so the watts are fresh. The Option key is read at that moment.
- The Option menu on screen needs a person.
