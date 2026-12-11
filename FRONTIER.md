# Frontier

The current score for each rung, then the evidence for every step, newest first. FRONTIER.jsonl holds the same steps as one JSON line each, including rejected attempts.

| Rung | Name | Score | Frontier | Commit |
|---|---|---|---|---|
| R0 | Gate | yes | yes | 3a1661a+scaffold |
| R1 | Same as macOS | 3/3 | 3/3 | 3a1661a+scaffold |
| R2 | Menu bar order | 3/4 | 4/4 | 3a1661a+scaffold |
| R3 | Idle wakeups | 60.1/s | 0.1/s | 3a1661a+scaffold |
| R4 | Memory | 27.0 MB | 13.0 MB | 3a1661a+scaffold |
| R5 | Taste | manual | the owner's yes | 3a1661a+scaffold |

## Evidence

### 2026-12-11 Baseline

`scripts/score --device` on `3a1661a` with the scaffold on top, Darwin arm64, Apple M4, 10 cores. R3 and R4 measured the app installed before the scaffold.

- **R0.** yes. `scripts/verify.sh` ran the 9 tests, the arm64 release build, the package check, the privacy, agent and gitleaks checks.
- **R1.** 3/3. `BatteryBar --print` read `29 discharging 63`, and `pmset -g batt` read 29%, discharging, 1:03 remaining.
- **R2.** 3/4. Dimmer 330, EyeBreak 320 and PrayerTime 310 had saved spots in order; BatteryBar had none until it ships the `Signature.statusItem` change.
- **R3.** 60.1 wakeups/s against 0.1/s for the empty status item over the same 10 seconds. Earlier samples that day: 28.4/s and 56.9/s. The CPU it costs is small, 0.02 s over 20 s, but the wakeups keep the CPU from idling.
- **R4.** 27.0 MB footprint against 11.0 MB for the empty status item.
