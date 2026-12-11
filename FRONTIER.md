# Frontier

The current score for each rung, then the evidence for every step, newest first. FRONTIER.jsonl holds the same steps as one JSON line each, including rejected attempts.

| Rung | Name | Score | Frontier | Commit |
|---|---|---|---|---|
| R0 | Gate | yes | yes | 3a1661a+scaffold |
| R1 | Same as macOS | 3/3 | 3/3 | 3a1661a+scaffold |
| R2 | Menu bar order | 4/4 | 4/4 | 9814f14 |
| R3 | Idle wakeups | 0.2/s, fresh launch | 0.1/s | 9814f14 |
| R4 | Memory | 12.0 MB, fresh launch | 13.0 MB | 9814f14 |
| R5 | Taste | manual | the owner's yes | 3a1661a+scaffold |

## Evidence

### 2026-12-11 The menu bar spot ships

`scripts/score --no-gate --device` on `9814f14`, installed with `bun run install:app`, 57 seconds after launch.

- **R2.** 3/4 -> 4/4. BatteryBar saved 300 on its first run; Dimmer 330, EyeBreak 320, PrayerTime 310, BatteryBar 300, left to right.
- **R3.** 0.2 wakeups/s against 0.3/s for the empty status item. No code changed for it: the 60.1/s baseline came from a process up since the morning. Whether wakeups grow with uptime is the next thing to measure, after a few hours.
- **R4.** 12.0 MB against 11.0 MB for the empty status item, also on a fresh launch; the 27.0 MB baseline was the long-running process.

### 2026-12-11 Baseline

`scripts/score --device` on `3a1661a` with the scaffold on top, Darwin arm64, Apple M4, 10 cores. R3 and R4 measured the app installed before the scaffold.

- **R0.** yes. `scripts/verify.sh` ran the 9 tests, the arm64 release build, the package check, the privacy, agent and gitleaks checks.
- **R1.** 3/3. `BatteryBar --print` read `29 discharging 63`, and `pmset -g batt` read 29%, discharging, 1:03 remaining.
- **R2.** 3/4. Dimmer 330, EyeBreak 320 and PrayerTime 310 had saved spots in order; BatteryBar had none until it ships the `Signature.statusItem` change.
- **R3.** 60.1 wakeups/s against 0.1/s for the empty status item over the same 10 seconds. Earlier samples that day: 28.4/s and 56.9/s. The CPU it costs is small, 0.02 s over 20 s, but the wakeups keep the CPU from idling.
- **R4.** 27.0 MB footprint against 11.0 MB for the empty status item.
