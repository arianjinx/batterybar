# BatteryBar

A macOS menu bar battery icon with the percent inside it. Hover it for the time left, or the time to full while charging. Click it for the state and the power source with the adapter's wattage; hold Option for the cycle count, health and condition, and watts. It notifies you at the low levels you pick and when the battery is full, can hide itself on power or when full, has a second icon style and a Low Power Mode mark, and gives Shortcuts a "Get Battery Details" action. One native Swift binary for Apple silicon, macOS 14 or later.

Nothing is deployed. The app is built on a Mac and installed to /Applications, and it adds itself to Login Items on its first run. To hide the system battery icon, use System Settings > Control Center > Battery; the app's menu links there.

## Commands

| Command | What it does |
|---|---|
| `bun run start` | Runs the app from source |
| `bun run test` | Runs the tests |
| `bun run install:app` | Builds `dist/BatteryBar.app`, copies it to /Applications and opens it |
| `scripts/verify.sh` | The gate every push runs |
| `scripts/score --device` | Prints the score of every rung in [GOAL.md](GOAL.md) |

The stack rules are in `build/stack.md` in arianjinx-mode, and the rules for agents in [AGENTS.md](AGENTS.md).
