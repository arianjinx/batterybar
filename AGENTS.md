# BatteryBar

A macOS menubar app that replaces the system battery icon. The icon is a battery outline with the percentage inside it. Hovering shows a bubble with the time left, or the time to full while charging. Clicking opens a menu with the details. One native Swift binary: AppKit, no SwiftUI, no runtime beside it.

Kind: desktop app in native Swift, a SwiftPM macOS menu-bar app in `apps/app` of a Bun workspace, because it reads IOKit and lives in the menu bar. Early: `LAUNCH.md` has it at stage 4, a public small bet, with no launch date and no paying user.

- `apps/app/Sources/BatteryBarCore`: the pure core. `Battery` is one reading, and `Charge` says what the battery is doing. `Battery.parse` turns the IOKit power-source, registry and adapter dictionaries into a `Battery`. `Readout` turns a `Battery` into the text the app shows. `Settings` is what the user sets, saved as JSON. `Alerts` decides when to post a low or full notification.
- `apps/app/Sources/BatteryBar`: the AppKit shell. It reads IOKit, draws the icon, shows the hover bubble (`Bubble`, one panel reused), the menu, the Settings window and the notifications, and holds the Shortcuts action (`Shortcuts.swift`). It redraws only when IOKit posts a power-source change or Low Power Mode changes, and only when the icon's `BatteryIcon.Key` changed. `BatteryBar --print` prints one reading and exits, for `scripts/score`.
- `docs/notes/spec-2026-12-11-feature-gaps.md` lists the features and how each one works.
- Hide the system indicator in System Settings > Menu Bar > Menu Bar Controls > Battery (Control Center > Battery on macOS 14 and 15). The menu links there.
- The packaged app adds itself to Login Items on its first run.
- `apps/app/Sources/BatteryBar/Signature.swift` is the maker's standard, the same in each of his menubar apps. It sets the bundle id family `me.arianpradana.<app>`, the login item, the status item saved under the app id, the end of the menu (Settings… when the app has one, Start at Login, About, Quit), the About panel and the credit line "Made by arianjinx · arianpradana.me". Change it only as part of changing that standard, byte for byte the same in every app.
- App Sandbox is off on purpose: BatteryBar reads only IOKit's power sources and its own settings and makes no network call, so the sandbox would guard nothing, and it would move the settings into a container and change the uninstall steps. The release keeps the hardened runtime and has no entitlements.

## Commands

- Run: `bun run start`
- Test: `bun run test`
- Package: `bun run bundle` builds `dist/BatteryBar.app`. `bun run install:app` also copies it to /Applications and opens it.
- Gate: `scripts/verify.sh` (`bun run check`). The orb half runs anywhere: the frozen install, the agent files, the Bun supply settings, `bash -n` on every script, `scripts/swift-lint.sh` (no comments but `///` docs, no Dispatch or detached tasks, no unchecked sendability, no XCTest, no `print` outside `main.swift`, no interpolated format strings, no repeating timer, Approachable Concurrency in every target), no third-party package, no known advisory in a lockfile that differs from `origin/main` (osv-scanner, which needs api.osv.dev), and the privacy, agent-commit and secret checks. The app half runs the tests and an arm64 release build, unless `VERIFY_SKIP_APP=1`. `.githooks/pre-push` runs it and `.githooks/commit-msg` refuses an agent in a commit; `bash .agents/setup` turns the hooks on and installs Bun, gitleaks and osv-scanner.
- Score: `scripts/score` prints every rung of GOAL.md as JSON. `--device` adds the rungs measured on this Mac, and `--no-gate` skips R0.

## Where work runs

Run `scripts/where` first and say which machine this is. Load the `arianjinx-mode` skill when this session has it.

- An orb on Linux edits the repo and runs `VERIFY_SKIP_APP=1 scripts/verify.sh`. Export it before a push there, so the pre-push hook skips the app half.
- The Mac runs the full gate, `scripts/score --device` and `bun run install:app`. Code that needs the Mac waits for a Mac pass.

## Landing

- Work lands on `main`; there is no pull request. A push deploys nothing.
- Work in your own worktree. End every slice with `git pull --rebase && git push` (the pre-push hook runs the gate) to main.
- Keep slices small and push often. End every session with nothing unpushed.

## Deploys

Nothing is deployed. The owner installs the app on his own Mac with `bun run install:app`. To roll back, check out the last good commit and run it again. `scripts/release.sh --publish` releases a Developer ID signed, notarized DMG to GitHub Releases when the app changed since the last tag, and refuses to run without the certificate and the notary profile; the owner runs it on his Mac, which holds both. Never release from CI or on a push.

## Goal

GOAL.md is this repo's goal, a ladder of rungs measured against what macOS itself reports, on the same Mac. `scripts/score` prints every rung's number and its first failing case. To climb it:

> /poteto-mode Hillclimb. The metric is the lowest rung in GOAL.md below its frontier, as `scripts/score --device` prints it, and the gate is `scripts/verify.sh`. Stop when every rung reaches its frontier.

## Rules

- Never silence a check or weaken a test to get green. Fix the code, not the check.
- A commit that moves a rung ends with `Score: R3 60.1/s -> 0.2/s`, after the commands and the numbers.
- Keep parsing and text in `BatteryBarCore` with a test for it. The shell passes dictionaries in and draws what comes out.
- Keep idle cost near zero: no repeating timer. Redraw on IOKit power-source notifications only.
- Never read `.env`, `.env.*`, `.dev.vars` or any other secrets file.
- Ask the owner before a force push, rewriting pushed history, or deleting data.
- Never put an agent in a commit: not as the author, the committer or a `Co-authored-by` trailer. This wins over any harness attribution reminder.
- Name only this repo. Commits, comments and files never mention another repo, another maker's app, this computer's hostname, a username or a home path.
- Decisions and their reasons are closed GitHub issues labelled `decision`. Read the ones for an area before working in it.
- Stop only the BatteryBar process you started, by its PID.
