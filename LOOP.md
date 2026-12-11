# LOOP: one hill-climb iteration

Repeat until every rung in GOAL.md is at its frontier, or what is left waits for the owner.

1. **Measure.** `git pull --rebase`, then `bun run install:app` so the installed app is this commit, wait 10 seconds,
   and run `scripts/score --device > /tmp/score.json`. Compare it with the last lines of FRONTIER.jsonl.
2. **Pick the lowest rung below its frontier.** Work on the case its `first_fail` names. Skip anything FRONTIER.jsonl
   already rejected, unless you have a new reason.
3. **Find the cause, not the symptom.** For R1, read the field that differs and the `Battery.parse` branch behind it,
   then `ioreg -rn AppleSmartBattery`. For R2, read the saved spots in the score's `spots`. For R3, run
   `sample <pid> 5` on the installed app and read what wakes the main run loop. For R4, read `footprint <pid>`.
   Do not guess.
4. **Prove it with a check that fails before and passes after.** A parse or text bug gets a test in
   `Tests/BatteryBarCoreTests` built from the real dictionary that broke it.
5. **Gate.** `scripts/verify.sh` passes. Never silence a check, weaken a test, or edit the meter so a miss disappears.
6. **Prove it went up.** Reinstall and score again. If any rung went down, revert. A speed claim counts only as the
   median of at least 6 interleaved runs (old build, new build, new, old, and so on), each beside its own empty
   status item, with the commands and both commits written down.
7. **Record and push.** Append one line to FRONTIER.jsonl and update the table in FRONTIER.md. Commit what changed and
   why, with the numbers, ending with `Score: R<n> <old> -> <new>`. Then
   `git pull --rebase && scripts/verify.sh && git push` to main.

Log a rejected attempt too, with `"accepted": false` and the numbers, so no one retries it.
