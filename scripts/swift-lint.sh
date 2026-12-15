#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# The Swift guideline's rules a grep can hold, over the app's Swift files. Each message names the fix.
root=${1:-apps/app}
failures=0
ban() {
  local pattern=$1 fix=$2 hits
  shift 2
  if hits=$(grep -rnE "$pattern" --include='*.swift' "$@" "$root/Sources" "$root/Tests"); then
    printf '%s\n' "$hits" >&2
    printf 'swift-lint: %s\n' "$fix" >&2
    failures=$((failures + 1))
  fi
}

ban '^[[:space:]]*//([^/]|$)|[^:/"]//[[:space:]]' \
  "write no comments: name the thing so it needs none, or make it a /// doc comment on a public API"
ban 'DispatchQueue|Task\.detached' \
  "use a Task on the caller's actor and Task.sleep(for:), not Dispatch or a detached task"
ban '@unchecked Sendable|nonisolated\(unsafe\)' \
  "stop sharing the value, or isolate it to an actor; do not promise a safety the compiler cannot check"
ban 'import XCTest' "write tests with Swift Testing: @Test and #expect"
ban 'NSLog\(' "log with Logger from os"
ban '\bprint\(' "log with Logger from os; only main.swift prints, for --print" --exclude=main.swift
ban 'String\(format: "[^"]*\\\(' "interpolate outside the format string; a % in the value breaks it"
ban 'repeats: true|scheduledTimer' "no repeating timer: redraw on IOKit power-source notifications only"

targets=$(grep -cE '^\s*\.(target|executableTarget|testTarget)\(' "$root/Package.swift")
approachable=$(grep -cE '\.(target|executableTarget|testTarget)\(.*swiftSettings: approachableConcurrency|^\s*swiftSettings: approachableConcurrency' "$root/Package.swift" || true)
for feature in NonisolatedNonsendingByDefault InferIsolatedConformances; do
  grep -q "enableUpcomingFeature(\"$feature\")" "$root/Package.swift" || approachable=-1
done
if [ "$approachable" != "$targets" ]; then
  printf 'swift-lint: every target in %s/Package.swift takes swiftSettings: approachableConcurrency (Approachable Concurrency)\n' "$root" >&2
  failures=$((failures + 1))
fi

[ "$failures" -eq 0 ] || exit 1
echo "swift-lint: clean"
