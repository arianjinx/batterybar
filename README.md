<p><img src="docs/icon.png" width="96" height="96" alt="BatteryBar icon"></p>

# BatteryBar

macOS menu bar app that shows the battery percent inside its icon. One native Swift binary.

![BatteryBar's menu bar icon, hover bubble and Settings](docs/screenshot.png)

BatteryBar replaces the menu bar battery icon with one that shows the percent inside it. Hover over it to see the time left, or the time until full while charging. Click it to see the battery's state and the power source, with the adapter's wattage.

It can notify you at the low levels you pick and when the battery is full. It can hide itself while on power or when full.

## Install

1. Download `BatteryBar-<version>.dmg` from the [latest release](https://github.com/arianjinx/batterybar/releases/latest).
2. Open the DMG and drag BatteryBar onto the Applications folder.
3. Open BatteryBar from Applications. The battery icon appears in the menu bar.
4. To hide the macOS battery icon, open System Settings › Menu Bar and turn off Battery under Menu Bar Controls. On macOS 14 and 15, open System Settings › Control Center › Battery and turn off Show in Menu Bar. The BatteryBar menu links there.

BatteryBar needs macOS 14 or later on a Mac with Apple silicon and a battery. Each release is signed and notarized by Apple, so it opens with no warning. On its first run it adds itself to System Settings › General › Login Items & Extensions (Login Items on macOS 14), so it starts each time you log in. Turn that off with Start at Login in its menu.

## Use

Click the icon for the battery's state. Hold Option while you click to also see the cycle count, the battery's health and condition, and the power in watts.

Settings…, from the menu, sets the low and full alerts, when to hide the icon, and a second icon style. The icon marks Low Power Mode, and Shortcuts gets a Get Battery Details action.

## Permissions

| Permission | When it asks | Why |
| --- | --- | --- |
| Notifications | On launch, while the low or full alerts are on, as they are by default | To tell you when the battery reaches a low level you picked, or is full. Say no and BatteryBar still shows the battery. |

BatteryBar reads the battery from macOS and makes no network connections.

## Uninstall

1. Open the BatteryBar menu and turn off Start at Login.
2. Choose Quit from the same menu.
3. Drag BatteryBar from Applications to the Trash.
4. To show the macOS battery icon again, open System Settings › Menu Bar and turn on Battery under Menu Bar Controls. On macOS 14 and 15, open System Settings › Control Center › Battery and turn on Show in Menu Bar.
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

`bun run install:app` builds `dist/BatteryBar.app`, copies it to Applications and opens it. It needs a Developer ID or Apple Development certificate. Without one, run `scripts/bundle.sh` and open the app in `dist/`. `scripts/release.sh` builds the DMG for a release. [AGENTS.md](AGENTS.md) lists every command and how the code is laid out, and [GOAL.md](GOAL.md) holds the goals the project measures itself against.

## Contributing

This is a personal project. Open an issue before you send a pull request.

## License

[MIT](LICENSE), © 2026 Arian Pradana.

Made by [arianjinx](https://arianpradana.me).
