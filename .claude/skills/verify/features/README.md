# BatteryBar feature map

One file per thing a user touches. Each says how to reach it, how the driver checks it, and what needs a person.

| Feature | File | Driver check |
|---|---|---|
| Menu bar icon | [icon.md](icon.md) | `scripts/drive.sh icons`, R1 |
| Hover bubble and menu | [bubble-and-menu.md](bubble-and-menu.md) | `scripts/drive.sh memory`, core tests |
| Low and full alerts | [alerts.md](alerts.md) | `swift test --package-path apps/app --filter AlertsModelCheck` |
| Settings and hiding | [settings.md](settings.md) | `scripts/drive.sh settings`, `defaults read` |
| Shortcuts action | [shortcuts.md](shortcuts.md) | `Metadata.appintents` in the bundle, `linkd` log |
