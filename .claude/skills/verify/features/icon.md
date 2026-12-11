# Menu bar icon

## Sub-features

- The percent inside a battery outline, centered on any Mac.
- A bolt after the battery while charging, and a dot while Low Power Mode is on.
- The filled style: the battery filled to the level, the percent beside it.
- The percent sign on or off.
- "AC" on a Mac without a battery.

## How to get to it (user POV)

It sits in the menu bar at the saved spot, right of the other menubar apps in `Signature.menuBarOrder`. Settings… > Menu bar changes its style and percent sign.

## Driving it with scripts/drive.sh

`scripts/drive.sh icons .build/evidence/icons.png`, then look at the PNG: ten rows, each in a light and a dark bar. The ink of the digits sits centered inside the outline, the bolt and dot sit after the nub, and the filled level matches the percent. `scripts/score --no-gate --device` R1 proves the number is the one `pmset -g batt` reports.

## Gotchas

- The icon is a template image. The render tints it black and white the way the menu bar does; colors in the drawing code are ignored on screen.
- `StatusController` redraws only when `BatteryIcon.Key` changes. A new input to the drawing must join the key, or the icon goes stale.
