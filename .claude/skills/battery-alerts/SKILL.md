---
name: battery-alerts
description: Model-check BatteryBar's low and full battery notifications. Use before committing any change to apps/app/Sources/BatteryBarCore/Alerts.swift, to Charge.onPower in Battery.swift, to Settings.lowThresholds or its cleaning in Settings.swift, or to how AppDelegate seeds and feeds Alerts; and when an alert fired twice, fired on power, or did not fire.
---

# Battery alerts model check

**Property.** On battery, each low threshold the user set notifies exactly once each time the battery falls to it, again only after the percent has risen above it, and one reading that crosses several thresholds posts one alert naming the lowest. A full alert fires once per charge, never at launch, and never on battery. Nothing notifies while the alert is switched off.

**Harm if broken.** A missed low alert lets the Mac die with unsaved work. A repeated one trains the user to ignore it.

## Run it

```sh
swift test --package-path apps/app --filter AlertsModelCheck
```

About 1 s on an M4, and `scripts/verify.sh` runs it with every test. No tool to install: it is a Swift Testing test.

## How it works

`apps/app/Tests/BatteryBarCoreTests/AlertsModelCheck.swift` calls the real `Alerts.next`, not a copy. `Alerts` holds a finite state (`announcedLow` and `announcedFull`), so a breadth-first walk reaches all of it:

- Launch states: `Alerts(seed:)` with no reading, a full battery, and 40% on battery.
- Every step tries every reading: percent 0 to 100 in each `Charge` (discharging, charging, full, not charging), under every settings choice: each subset of the thresholds {10, 20, 50}, with low and full alerts each on or off. Settings may change between any two readings.
- A `Monitor`, written from the property above, tracks which thresholds are quiet and whether full is quiet, and `check` compares each alert, or its absence, with it.
- The walk visits 16 states and the test pins that number. In every one, the code's state equals the monitor's.

## Reading a failure

A failure prints the rule that broke and the shortest path of readings that reaches it, such as:

```
missed low alert for [10], at 0% discharging with thresholds [10]
  shortest path: launch with no reading -> 0% discharging with thresholds [10] -> 11% discharging with thresholds [] -> 0% discharging with thresholds [10]
```

Read it as: on battery at 0%, rise to 11%, fall back to 0%, and the 10% alert never fires again.

- If the path is something a user can do and the rule is the one you want, the code is wrong. Fix `Alerts.next`.
- If you changed the rule on purpose, such as alerting again every 5% below a threshold, change the `Monitor` and `check` to the new rule in the same commit, update the property above, and say why in the commit.
- If the state count changed, `Alerts` gained or lost state. Confirm the walk still covers it, then update the pinned number.

## Scope

Covered: `Alerts.next` and `Alerts.init(seed:)` in `apps/app/Sources/BatteryBarCore/Alerts.swift`, `Charge.onPower` in `apps/app/Sources/BatteryBarCore/Battery.swift`, and threshold cleaning in `apps/app/Sources/BatteryBarCore/Settings.swift`.

Assumed, not checked: `AppDelegate` seeds `Alerts` with the reading at launch and passes every later reading to `next` once, in order, on the main thread; `Notifier` posts what `next` returns. Threshold values outside {10, 20, 50} behave the same, because `next` only compares the percent with each threshold. Whether macOS shows the notification is not covered.

Each broken variant below made the check fail with a counterexample at the sync commit:

| Broken variant | Failure |
|---|---|
| drop the re-arm filter at the top of `next` | missed low alert for [10] |
| `crossed.max()` in place of `crossed.min()` | low alert names 20, not the lowest due [20, 10] |
| drop `guard !battery.charge.onPower` | low alert while it may not fire, charging |
| drop `announcedFull = false` | missed full alert |

## Sync

Last confirmed to describe the code at commit `58bb2a0`. When `git log 58bb2a0..HEAD -- apps/app/Sources/BatteryBarCore/Alerts.swift apps/app/Sources/BatteryBarCore/Battery.swift apps/app/Sources/BatteryBarCore/Settings.swift apps/app/Sources/BatteryBar/AppDelegate.swift` shows a commit, reread those files against this page, rerun the check, and move the commit here forward only once both still hold.
