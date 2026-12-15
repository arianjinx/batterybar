<p><img src="docs/icon.png" width="96" height="96" alt="BatteryBar icon"></p>

# BatteryBar

macOS menu bar battery: percent inside the icon, time left on hover. One native Swift binary.

<!-- Screenshot slot: save docs/screenshot.png, the BatteryBar icon and its menu in the menu bar, then put ![The BatteryBar icon and its menu in the menu bar](docs/screenshot.png) here. -->

BatteryBar replaces the menu bar battery icon with one that shows the percent inside it. Hover over it to see the time left, or the time until full while charging. Click it to see the battery's state and the power source, with the adapter's wattage. Hold Option while you click to also see the cycle count, the battery's health and condition, and the power in watts.

It can notify you at the low levels you pick and when the battery is full. It can hide itself while on power or when full. It has a second icon style, marks Low Power Mode, and gives Shortcuts a Get Battery Details action.

## Install

1. Download `BatteryBar-<version>.dmg` from the [latest release](https://github.com/arianjinx/batterybar/releases/latest).
2. Open the DMG and drag BatteryBar onto the Applications folder.
3. Open BatteryBar from Applications. The battery icon appears in the menu bar.
4. To hide the macOS battery icon, open System Settings › Control Center › Battery. The BatteryBar menu links there.

BatteryBar needs macOS 14 or later on a Mac with Apple silicon and a battery. On its first run it adds itself to Login Items, so it starts each time you log in. Turn that off with Start at Login in its menu.

> [!NOTE]
> If macOS says it could not verify that BatteryBar is free of malware, open System Settings › Privacy & Security, scroll down and select Open Anyway next to BatteryBar. Then open BatteryBar again. macOS asks this only once, and only for a build that Apple has not notarized.

## Permissions

| Permission | When it asks | Why |
| --- | --- | --- |
| Notifications | On launch, while the low or full alerts are on, as they are by default | To tell you when the battery reaches a low level you picked, or is full. Say no and BatteryBar still shows the battery. |

BatteryBar reads the battery from macOS and makes no network connections.

## Uninstall

1. Open the BatteryBar menu and turn off Start at Login.
2. Choose Quit from the same menu.
3. Drag BatteryBar from Applications to the Trash.
4. To show the macOS battery icon again, open System Settings › Control Center › Battery.
5. To remove its settings too, run:

   ```sh
   defaults delete me.arianpradana.batterybar
   ```

## Build from source

You need a Mac with Apple silicon, Xcode with Swift 6.2 or later, and [Bun](https://bun.sh).

```sh
bash .agents/setup
bun run install:app
```

`bun run install:app` builds `dist/BatteryBar.app`, copies it to Applications and opens it. `scripts/release.sh` builds the DMG for a release. [AGENTS.md](AGENTS.md) lists every command and how the code is laid out, and [GOAL.md](GOAL.md) holds the goals the project measures itself against.

## License

[MIT](LICENSE), © 2026 Arian Pradana.

Made by [arianjinx](https://arianpradana.me).
