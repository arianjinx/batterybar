#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

app=dist/BatteryBar.app
version=$(bun -e 'console.log(require("./package.json").version ?? "0.1.0")' 2>/dev/null || echo 0.1.0)

swift build --package-path apps/app -c release --arch arm64 --product BatteryBar
bin_dir=$(swift build --package-path apps/app -c release --arch arm64 --show-bin-path)

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp apps/app/assets/Assets.car "$app/Contents/Resources/Assets.car"
cp apps/app/assets/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cp "$bin_dir/BatteryBar" "$app/Contents/MacOS/BatteryBar"
strip -x "$app/Contents/MacOS/BatteryBar"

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

cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>BatteryBar</string>
  <key>CFBundleDisplayName</key><string>BatteryBar</string>
  <key>CFBundleIdentifier</key><string>me.arianpradana.batterybar</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleIconName</key><string>AppIcon</string>
  <key>CFBundleExecutable</key><string>BatteryBar</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>$version</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSUIElement</key><true/>
  <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
  <key>NSHumanReadableCopyright</key><string>© 2026 Arian Pradana · arianpradana.me</string>
  <key>NSHighResolutionCapable</key><true/>
</dict>
</plist>
PLIST

# The hardened runtime stops another process from loading code into the app, such as through DYLD_INSERT_LIBRARIES.
# A stable identity keeps privacy grants, such as Accessibility or Location, across rebuilds; an ad hoc
# signature changes the code identity on every build. Developer ID comes first, as the release builds use it.
ids=$(security find-identity -v -p codesigning 2>/dev/null || true)
identity=$(awk '/Developer ID Application/ { print $2; exit }' <<<"$ids")
[ -n "$identity" ] || identity=$(awk '/Apple Development/ { print $2; exit }' <<<"$ids")
codesign --force --options runtime --timestamp=none --sign "${identity:--}" "$app"
codesign --verify --strict "$app"
signature=$(codesign --display --verbose "$app" 2>&1)
grep -q '^CodeDirectory .*flags=.*runtime' <<<"$signature" \
  || { echo "bundle: $app is not signed with the hardened runtime" >&2; exit 1; }
echo "built $app"

if [ "${1:-}" = "--install" ]; then
  pkill -f '/Applications/BatteryBar.app/Contents/MacOS/BatteryBar' || true
  rm -rf /Applications/BatteryBar.app
  ditto "$app" /Applications/BatteryBar.app
  open /Applications/BatteryBar.app
fi
