# BatteryBar

A macOS menu bar battery icon with the percent inside it. Hover it for the time left, or the time to full while charging. Click it for the details: state, power source, cycle count, health and watts. One native Swift binary for Apple silicon, macOS 14 or later.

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
