#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

app=dist/BatteryBar.app
version=$(bun -e 'console.log(require("./package.json").version ?? "0.1.0")' 2>/dev/null || echo 0.1.0)

swift build -c release --arch arm64 --product BatteryBar
bin_dir=$(swift build -c release --arch arm64 --show-bin-path)

rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp assets/Assets.car "$app/Contents/Resources/Assets.car"
cp assets/AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cp "$bin_dir/BatteryBar" "$app/Contents/MacOS/BatteryBar"
strip -x "$app/Contents/MacOS/BatteryBar"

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

codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "built $app"

if [ "${1:-}" = "--install" ]; then
  pkill -f '/Applications/BatteryBar.app/Contents/MacOS/BatteryBar' || true
  rm -rf /Applications/BatteryBar.app
  ditto "$app" /Applications/BatteryBar.app
  open /Applications/BatteryBar.app
fi
