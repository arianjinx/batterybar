#!/usr/bin/env bash
# scripts/bundle.sh runs this before it signs the app: $1 is the app.
set -euo pipefail
app=$1

# The Shortcuts action: swift build writes the compile-time values of BatteryBar's App Intents, and Xcode's
# processor turns them into Metadata.appintents, which macOS reads to list the action.
meta=apps/app/.build/appintents
rm -rf "$meta" && mkdir -p "$meta"
find "$PWD/apps/app/Sources/BatteryBar" -name '*.swift' >"$meta/sources.txt"
find "$PWD/apps/app/.build" -path '*Release/BatteryBar-p.build/*' -name '*.swiftconstvalues' >"$meta/constvalues.txt"
[ -s "$meta/constvalues.txt" ] || { echo "bundle: swift build wrote no .swiftconstvalues for BatteryBar" >&2; exit 1; }
: >"$meta/metadata.txt"
: >"$meta/static.txt"
xcrun appintentsmetadataprocessor \
  --toolchain-dir "$(xcode-select -p)/Toolchains/XcodeDefault.xctoolchain" --module-name BatteryBar \
  --sdk-root "$(xcrun --sdk macosx --show-sdk-path)" --xcode-version "$(xcodebuild -version | awk '/Build version/ { print $3 }')" \
  --platform-family macOS --deployment-target 14.0 --target-triple arm64-apple-macos14.0 \
  --source-file-list "$meta/sources.txt" --swift-const-vals-list "$meta/constvalues.txt" \
  --metadata-file-list "$meta/metadata.txt" --static-metadata-file-list "$meta/static.txt" \
  --dependency-file "$meta/deps.dat" --stringsdata-file "$meta/ExtractedAppShortcutsMetadata.stringsdata" \
  --deployment-aware-processing --force --output "$app/Contents/Resources" >"$meta/log.txt" 2>&1 \
  || { cat "$meta/log.txt" >&2; exit 1; }
grep -q GetBatteryDetails "$app/Contents/Resources/Metadata.appintents/extract.actionsdata" \
  || { echo "bundle: Metadata.appintents does not list GetBatteryDetails" >&2; exit 1; }
