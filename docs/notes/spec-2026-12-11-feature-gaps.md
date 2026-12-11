# Feature gaps

Features BatteryBar did not have on 2026-12-11. Every one below has shipped; a new gap starts as a GitHub issue
before any code.

## Notifications

- [x] A notification at low levels the user picks, such as 20% and 10%, with a sound.
- [x] A notification when the battery is fully charged, with a sound.
- [x] A menu link to the app's notification settings in System Settings.

## Menu bar item

- [x] Hide the item when the user wants it out of the way, such as while on power or once fully charged.
- [x] Icon options: a second icon style, and the percent sign on or off, with a live preview.
- [x] A mark on the icon while Low Power Mode is on.

## Menu details

- [x] Battery condition in words (Good, Fair, Poor) beside the health percent.
- [x] The power adapter's wattage while one is connected.
- [x] Cycles, health, condition and watts behind the Option key, with a setting to always show them.

## Settings and automation

- [x] A Settings window for the options above, ending with the standard credit line from `Signature.swift`.
- [x] A Shortcuts action that returns the battery details: level, whether an adapter is connected, adapter wattage,
      power draw, time until full or empty, and condition.

## How each one works

- Alerts: `Alerts.next` in the core decides, one reading at a time. A low threshold fires once when the battery
  falls to it on battery and re-arms only after the percent rises above it; one jump across two thresholds posts one
  alert naming the lowest. Full fires once per charge, never at launch, and re-arms on battery.
  `AlertsModelCheck` checks these rules over every reachable state.
- Hiding shrinks the item to zero width instead of setting `isVisible`, which would delete the saved menu bar spot.
  Opening the app from Finder while it is hidden shows Settings.
- The second icon style is a battery filled to the level with the percent beside it. Low Power Mode adds a dot after
  the battery.
- Condition: Good from 80% health, Fair from 60%, Poor below.
- The Shortcuts action "Get Battery Details" returns one `name: value` line per detail. `scripts/bundle.sh` writes its
  `Metadata.appintents` with Xcode's `appintentsmetadataprocessor`.
