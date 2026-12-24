---
name: verify
description: Drive and prove BatteryBar, the macOS menu bar battery app, on this Mac. Use to check the one thing a change touched, such as a render of the icon or the Settings window. Run the whole run, with memory budgets, the install and the score against pmset, only when the owner asks. Covers the icon, hover bubble, menu, Settings, alerts, hiding and the Shortcuts action.
---

# Verify BatteryBar

BatteryBar has no window of its own until Settings opens, and macOS 27 draws the menu bar in a system process. On this runner Accessibility is not trusted and screen capture is denied, so the driver does not click the real menu bar. It compiles the app's own shell files (`BatteryIcon`, `Bubble`, `StatusController`, `SettingsWindow`) with `scripts/drive/main.swift` and feeds them fixed readings. The installed app is then checked against what macOS reports.

## The whole run

```sh
scripts/verify-all.sh [evidence-dir]
```

It runs the gate (tests and the `battery-alerts` model check), the memory budgets, the renders, `bun run install:app`, and `scripts/score --no-gate --device`, prints each step's time, and stops at the first red step. Evidence goes to `.build/evidence` by default. On an M4 it took 55 s with a warm `.build` and 65 s from an empty one.

## Launch

- From source, for a quick look: `bun run start`. It runs without a bundle id, so it never touches Login Items or Notification Center.
- Installed, for anything the score measures: `bun run install:app`. That rebuilds `dist/BatteryBar.app`, replaces `/Applications/BatteryBar.app`, and opens it. Ready means a PID for `^/Applications/BatteryBar.app/Contents/MacOS/BatteryBar$` and 10 seconds at rest before scoring.

## Doctor

```sh
pgrep -f '^/Applications/BatteryBar.app/Contents/MacOS/BatteryBar$' \
  && codesign --verify --strict /Applications/BatteryBar.app \
  && ls /Applications/BatteryBar.app/Contents/Resources/Metadata.appintents \
  && defaults read me.arianpradana.batterybar "NSStatusItem Preferred Position batterybar"
```

A missing PID means the app is not running. A missing `Metadata.appintents` means the bundle skipped the Shortcuts step. A missing preferred position means something deleted the saved menu bar spot, and R2 will fail.

## Drive

`scripts/drive.sh` builds once into `.build/drive` and rebuilds only when a Swift file changed.

| Command | What it proves |
|---|---|
| `scripts/drive.sh icons <file.png>` | every icon state in a light and a dark bar: outline, charging bolt, Low Power dot, no percent sign, filled style, no battery |
| `scripts/drive.sh settings <dir>` | `settings-light.png` with defaults and `settings-dark.png` with every option changed, rendered without showing the window |
| `scripts/drive.sh read` | the median time of one live `PowerReader.read()`; 137 µs on power on an M4 |
| `scripts/drive.sh memory` | 500 hover bubbles, 3,000 icon updates and 1,000 menu opens each grow the footprint less than 3 MB; exits 1 otherwise |
| `scripts/score --no-gate --device` | R1 the reading matches `pmset -g batt`, R2 the saved menu bar spots keep their order, R3 idle wakeups, R4 footprint against an empty status item |
| `apps/app/.build/release/BatteryBar --print` | one live reading as `<percent> <state> <minutes or ->` |

`drive.sh memory` adds a blank status item to the menu bar for about 15 seconds and flashes the bubble under it. It never touches the installed app.

## Evidence

- Open every PNG the run wrote with an image viewer and look at it. A render that compiled proves nothing until someone saw it.
- Keep `score.json` from the evidence dir; its `ours` and `pmset` fields are the side-by-side reading.
- For a behavior that writes state, read the state: `defaults read me.arianpradana.batterybar` shows `settings` (JSON bytes) and the preferred position.

## Cleanup

`scripts/verify-all.sh` leaves the newly installed app running; that is the owner's app and stays. `drive.sh` exits on its own and removes its status item. `scripts/score` stops the empty status item it started. Never kill BatteryBar by name; stop only a PID you started. The evidence dir is under `.build`, which `git clean` keeps unless asked; copy what you report.

## What waits for a person

Seeing a notification banner, running "Get Battery Details" in Shortcuts.app, the hidden icon on screen, and the Option-key menu need the owner's eyes. List each as `device` in a report, never as a pass. The feature map in `features/` says how to check each one by hand.
