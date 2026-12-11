# Feature gaps

Features BatteryBar does not have yet and may add later. Each one starts as a GitHub issue before any code.

BatteryBar has today: the percent inside a battery icon, the time left or the time to full on hover, and a menu with
the percent and state, the power source, cycle count, health and watts, plus links to Battery Settings and to hiding
the system battery icon.

## Notifications

- [ ] A notification at low levels the user picks, such as 20% and 10%, with a sound.
- [ ] A notification when the battery is fully charged, with a sound.
- [ ] A menu link to the app's notification settings in System Settings.

## Menu bar item

- [ ] Hide the item when the user wants it out of the way, such as while on power or once fully charged.
- [ ] Icon options: a second icon style, and the percent sign on or off, with a live preview.
- [ ] A mark on the icon while Low Power Mode is on.

## Menu details

- [ ] Battery condition in words (Good, Fair, Poor) beside the health percent.
- [ ] The power adapter's wattage while one is connected.
- [ ] Cycles, health, condition and watts behind the Option key, with a setting to always show them.

## Settings and automation

- [ ] A Settings window for the options above, ending with the standard credit line from `Signature.swift`.
- [ ] A Shortcuts action that returns the battery details: level, whether an adapter is connected, adapter wattage,
      power draw, time until full or empty, and condition.
