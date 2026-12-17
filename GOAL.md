# Goal: BatteryBar shows exactly what macOS reports about the battery, comes back in the same menu bar spot after every login, and costs no more at idle than an empty status item

BatteryBar climbs a ladder with pstack's poteto-mode Hillclimb. Each rung has a number measured by `scripts/score` against what macOS itself reports on the same Mac. A rung counts only when `scripts/verify.sh` passes on the same commit.

| Rung | Law | Name | Score | Baseline | Frontier |
|---|---|---|---|---|---|
| R0 | All three | Gate | `scripts/verify.sh` passes: tests, an arm64 release build, no third-party package, and no secret, home path, hostname or agent in a commit | yes | yes |
| R1 | Never wrong | Same as macOS | fields of the live reading (percent, state, minutes left or to full) where `BatteryBar --print` matches `pmset -g batt`, higher is better | 3/3 | 3/3 |
| R2 | Never wrong | Menu bar order | of the four apps in `Signature.menuBarOrder`, those with a saved menu bar spot, counted only while every saved spot keeps the left-to-right order (`--device`), higher is better | 3/4 | 4/4 |
| R3 | Never slow | Idle wakeups | wakeups per second of the installed app at rest, over 10 seconds (`--device`), lower is better | 60.1/s | an empty AppKit status item over the same 10 seconds: 0.1/s |
| R4 | Never slow | Memory | physical footprint of the installed app in MB (`--device`), lower is better | 27.0 MB | the empty status item plus 2 MB: 13.0 MB |
| R6 | Never slow | Floor | physical footprint of the installed app in MB, the same reading as R4 (`--device`); it passes under 20 MB | 14.0 MB at 0eb4f51, fresh after install | under 20 MB, the floor every menu bar app holds |
| R5 | A person | Taste | the owner signs off on the icon, bubble and menu in a light and a dark menu bar | manual | the owner's yes |

The baseline ran on `3a1661a` with the scaffold on top, on Darwin arm64, Apple M4, 10 cores. Its R3 of 60.1/s was a meter bug: `top` without `-c d` prints the idle wakeups since the process started, and the meter divided that by 10. With `-c d` the same app, up 2 h 45 min, read 0.0/s, the same as the empty item. Memory did grow with uptime: 12.0 MB fresh, 25.0 MB after 2 h 45 min.

Every rung serves one of three laws: the code is never wrong, never leaks, and is never slow. The gate holds the leak law: gitleaks over every commit, no home path or hostname in a tracked file, and no third-party package, so there is no dependency to audit. The app reads only battery state, which is not personal data, and makes no network call. Framework, architecture and layout are free choices made for those laws.

Climb in order: a rung above an unmet one does not count. Speed rungs start after R1 and R2 reach their frontiers. Agents stop at R5 and hand the owner screenshots.

## Measuring

- R3, R4 and R6 measure the installed app. Run `bun run install:app` so it is this commit, wait 10 seconds, then `scripts/score --device`.
- A speed claim counts only as the median of at least 6 interleaved runs, old build and new build in turn, each beside its own empty status item, with both commits written down.
- To find a cause: for R1, the field that differs, the `Battery.parse` branch behind it, and `ioreg -rn AppleSmartBattery`. For R2, the score's `spots`. For R3, `sample <pid> 5` on the installed app. For R4, `footprint <pid>`.
- A parse or text bug gets a test in `apps/app/Tests/BatteryBarCoreTests`, built from the real dictionary that broke it.
- Never edit the meter so a miss disappears.

## Sources of truth

In order of trust:

1. What macOS reports on the same Mac at the same moment: `pmset -g batt`, and `ioreg -rn AppleSmartBattery` for cycles, health and watts.
2. Apple's IOKit power source keys (`IOPSKeys.h`).
3. The system battery icon in Control Center.

R2 reads each app's saved spot, `NSStatusItem Preferred Position <app>` in `me.arianpradana.<app>`. macOS 27 draws menu bar items in a system process, so the order on screen is confirmed by a person after a login, not by the score.

## Out of scope

- Macs without a battery, beyond showing "AC power".
- Intel builds: the app is arm64 only.
- The App Store: the app ships as a signed bundle the owner installs himself.

## Direction for the maker's menu bar apps

This app is one of the maker's menu bar apps, which share a signature, a brand and a Swift guideline. The owner set their direction on 17 December 2026:

- The next apps, in this order: a menu bar organizer, a window manager, a keep-awake app, and an audio device switcher that keeps the preferred microphone, speakers and alert-sound device selected when another device connects or takes over.
- Agents study a closed app with REA (morluto/rea) and may decompile it to learn how a feature works. They write every line themselves, copy no code or assets, and stop when the app's licence forbids looking inside it. An open-source app is read from its source instead.
- Every app, this one included, aims at two speed bars: it beats the app it replaces, side by side on the same Mac, and it starts in under 100 ms and idles under 20 MB with 0% CPU. A benchmark run stays quick.
- Every app ships free, signed and notarized, on GitHub Releases.
