# Shortcuts action

## Sub-features

- "Get Battery Details" returns text with the level, whether an adapter is connected and its wattage, the power draw, the time to full or empty, and the condition.
- The App Shortcut phrase "Get battery details from BatteryBar".

## How to get to it (user POV)

Shortcuts.app > the BatteryBar actions, or Spotlight and Siri with the phrase.

## Driving it with scripts/drive.sh

`scripts/bundle.sh` fails unless `Contents/Resources/Metadata.appintents/extract.actionsdata` names `GetBatteryDetails`. After `bun run install:app`, `log show --last 2m --predicate 'process == "linkd"' | grep batterybar` shows `linkd` auditing the bundle. The returned text is `Readout.shortcut`, tested in `Details.shortcutReturnsEveryDetail`.

## Gotchas

- The metadata comes from the `.swiftconstvalues` file `swift build` writes under `apps/app/.build/out/Intermediates.noindex/BatteryBar.build/Release/BatteryBar-p.build`. If SwiftPM moves it, `bundle.sh` stops with a clear error.
- Running the action in Shortcuts.app needs a person; the CLI cannot add an app action to a shortcut.
