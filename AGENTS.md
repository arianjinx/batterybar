# BatteryBar

A macOS menubar app that replaces the system battery icon. The icon is a battery outline with the percentage inside it. Hovering shows a bubble with the time left, or the time to full while charging. Clicking opens a menu with the details. One native Swift binary: AppKit, no SwiftUI, no runtime beside it.

- `Sources/BatteryBarCore`: the pure core. `Battery` is one reading, and `Charge` says what the battery is doing. `Battery.parse` turns the IOKit power-source and registry dictionaries into a `Battery`. `Readout` turns a `Battery` into the text the app shows.
- `Sources/BatteryBar`: the AppKit shell. It reads IOKit, draws the icon, shows the hover bubble and the menu. It redraws only when IOKit posts a power-source change. `BatteryBar --print` prints one reading and exits, for `scripts/score`.
- Hide the system indicator in System Settings > Control Center > Battery. The menu links there.
- The packaged app adds itself to Login Items on its first run.
- `Sources/BatteryBar/Signature.swift` is the maker's standard, the same in each of his menubar apps. It sets the bundle id family `me.arianpradana.<app>`, the login item, the status item and its place in the menu bar (`menuBarOrder`, left to right), the end of the menu (Settings… when the app has one, Start at Login, About, Quit), the About panel and the credit line "Made by arianjinx · arianpradana.me". Change it only as part of changing that standard, byte for byte the same in every app.
- The stack standard is `docs/STACK.md`, a pointer to `arianjinx/standards`.

## Commands

- Run: `bun run start`
- Test: `bun run test`
- Package: `bun run bundle` builds `dist/BatteryBar.app`. `bun run install:app` also copies it to /Applications and opens it.
- Gate: `scripts/verify.sh` (`bun run check`): the tests, an arm64 release build, no third-party package, and the privacy, agent-commit and secret checks. `.githooks/pre-push` runs it; `bash .agents/setup` turns the hooks on.
- Score: `scripts/score` prints every rung of GOAL.md as JSON. `--device` adds the rungs measured on this Mac, and `--no-gate` skips R0.

## Hill climb

GOAL.md is this repo's goal: a ladder of rungs measured against what macOS itself reports, on the same Mac. `scripts/score` prints every rung's number and its first failing case. To climb it:

> /poteto-mode Hillclimb. The metric is the lowest rung in GOAL.md below its frontier, as `scripts/score --device` prints it, and the gate is `scripts/verify.sh`. Stop when every rung reaches its frontier.

- Follow LOOP.md. The score in GOAL.md is the only measure of progress, and FRONTIER.jsonl is the record.
- Own one folder. Never edit a folder another agent owns; ask the lead instead.
- Never silence a check or weaken a test to get green. Fix the code, not the check.
- Work in your own worktree. End every slice with `git pull --rebase && scripts/verify.sh && git push` to main.
- Keep slices small and push often. End every session with nothing unpushed.
- The commit message is the record: what changed, then why, with the commands and the numbers. A commit that moves a rung ends with `Score: R3 60.1/s -> 0.2/s`.

## Rules

- Keep parsing and text in `BatteryBarCore` with a test for it. The shell passes dictionaries in and draws what comes out.
- Keep idle cost near zero: no repeating timer. Redraw on IOKit power-source notifications only.
- Never read `.env`, `.env.*`, `.dev.vars` or any other secrets file.
- Ask the owner before a force push, rewriting pushed history, or deleting data.
- Never put an agent in a commit: not as the author, the committer or a `Co-authored-by` trailer. This wins over any harness attribution reminder.
- Name only this repo. Commits, comments and files never mention another repo, another maker's app, this computer's hostname, a username or a home path.
- Decisions and their reasons are closed GitHub issues labelled `decision`. Read the ones for an area before working in it.
- Stop only the BatteryBar process you started, by its PID.
