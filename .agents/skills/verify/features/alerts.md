# Low and full alerts

## Sub-features

- A notification when the battery falls to a level the user set (default 20% and 10%), on battery only.
- A notification when the battery is fully charged, once per charge, never at launch.
- An optional sound for both.

## How to get to it (user POV)

Settings… > Notifications. The first launch with an alert on asks macOS for permission. Notification Settings… opens the app's page in System Settings.

## Driving it with scripts/drive.sh

The rules live in `Alerts.next`. The `battery-alerts` skill model-checks them over every reachable state: `swift test --package-path apps/app --filter AlertsModelCheck`. `AlertRules` in the tests covers named drains, such as 25 → 9 on battery.

## Gotchas

- Only the packaged app (bundle id `me.arianpradana.batterybar`) posts; `bun run start` stays silent on purpose.
- A banner on screen needs a person: unplug, then wait for 20%, or set a threshold above the current percent in Settings while on battery, which fires on the next reading.
