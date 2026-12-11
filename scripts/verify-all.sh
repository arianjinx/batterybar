#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

usage() {
  cat <<'EOF'
usage: scripts/verify-all.sh [evidence-dir]
The whole verification run on this Mac, in about 2 minutes:
  1. scripts/verify.sh: the gate, with the tests and the alerts model check
  2. scripts/drive.sh memory: the bubble, icon and menu memory budgets
  3. scripts/drive.sh icons and settings: renders to the evidence dir (default .build/evidence)
  4. bun run install:app, 10 s at rest, then scripts/score --no-gate --device: R1 to R4 on the installed app
Prints each step's time and fails on the first red step. Installing replaces the running /Applications/BatteryBar.app.
EOF
}
case ${1:-} in -h | --help) usage && exit 0 ;; esac
evidence=${1:-.build/evidence}
mkdir -p "$evidence"

started=$SECONDS
step() {
  local name=$1 at=$SECONDS
  shift
  printf '== %s\n' "$name"
  "$@"
  printf '== %s: %ds\n' "$name" $((SECONDS - at))
}

step gate scripts/verify.sh
step memory scripts/drive.sh memory
step icons scripts/drive.sh icons "$evidence/icons.png"
step settings scripts/drive.sh settings "$evidence"
step install bun run install:app
sleep 10
step score sh -c "scripts/score --no-gate --device | tee '$evidence/score.json' | jq -e '
  .R1.first_fail == null and .R2.first_fail == null and .R3.first_fail == null and .R4.first_fail == null' >/dev/null"
jq -c '{R1: .R1.score, R2: .R2.score, R3: .R3.score, R4: .R4.score, R4_floor: .R4.floor}' "$evidence/score.json"
printf 'verify-all: green in %ds; evidence in %s\n' $((SECONDS - started)) "$evidence"
