# BatteryBar

A macOS menubar app that replaces the system battery icon. The icon is a battery outline with the percentage inside it. Hovering shows a bubble with the time left, or the time to full while charging. Clicking opens a menu with the details. One native Swift binary: AppKit, no SwiftUI, no runtime beside it.

- `Sources/BatteryBarCore`: the pure core. `Battery` is one reading, and `Charge` says what the battery is doing. `Battery.parse` turns the IOKit power-source and registry dictionaries into a `Battery`. `Readout` turns a `Battery` into the text the app shows.
- `Sources/BatteryBar`: the AppKit shell. It reads IOKit, draws the icon, shows the hover bubble and the menu. It redraws only when IOKit posts a power-source change.
- Hide the system indicator in System Settings > Control Center > Battery. The menu links there.
- The packaged app adds itself to Login Items on its first run.
- `Sources/BatteryBar/Signature.swift` is the maker's standard, the same in each of his menubar apps. It sets the bundle id family `me.arianpradana.<app>`, the login item, the end of the menu (Settings… when the app has one, Start at Login, About, Quit), the About panel and the credit line "Made by arianjinx · arianpradana.me". Change it only as part of changing that standard.

## Commands

- Run: `bun run start`
- Test: `bun run test`
- Package: `bun run bundle` builds `dist/BatteryBar.app`. `bun run install:app` also copies it to /Applications and opens it.
- Gate: `bun run check` runs `scripts/verify.sh`: the tests, an arm64 release build, and the privacy, agent-commit and secret checks.

## Rules

- Keep parsing and text in `BatteryBarCore` with a test for it. The shell passes dictionaries in and draws what comes out.
- Keep idle cost near zero: no repeating timer. Redraw on IOKit power-source notifications only.
- Never put an agent in a commit: not as the author, the committer or a `Co-authored-by` trailer.
- Name only this repo. Commits, comments and files never mention another repo, this computer's hostname, a username or a home path.
- Stop only the BatteryBar process you started, by its PID.
