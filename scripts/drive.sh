#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

usage() {
  cat <<'EOF'
usage: scripts/drive.sh icons <file.png> | settings <dir> | bubbles <dir> | sheet <dir> | menus | center | memory | read
Builds scripts/drive/main.swift with the app's own shell files and runs one check against fixed readings:
  icons     every icon state in a light and a dark menu bar, as one PNG
  settings  the Settings window in light and dark, as settings-light.png and settings-dark.png
  bubbles   the hover bubble for each kind of reading in light and dark
  sheet     the Reset to Defaults… confirmation in light and dark
  menus     the menu text for each reading, collapsed and expanded, and the notification texts
  center    exits 1 when the percent sits more than one pixel off center inside the outline at 1x, 2x or 3x
  read      the median time of one live PowerReader.read()
  memory    hover bubble, icon updates and menu opens repeated; exits 1 when the footprint grows 3 MB or more
EOF
}
case ${1:-} in icons | settings | bubbles | sheet | menus | center | memory | read) ;; *) usage >&2 && exit 2 ;; esac

out=.build/drive
mkdir -p "$out"
shell=()
for f in apps/app/Sources/BatteryBar/*.swift; do [ "$(basename "$f")" = main.swift ] || shell+=("$f"); done
approachable=(-enable-upcoming-feature NonisolatedNonsendingByDefault -enable-upcoming-feature InferIsolatedConformances)
if [ ! -x "$out/drive" ] || [ -n "$(find apps/app/Sources scripts/drive -name '*.swift' -newer "$out/drive")" ] \
  || [ scripts/drive.sh -nt "$out/drive" ]; then
  swiftc -O "${approachable[@]}" -parse-as-library -module-name BatteryBarCore -emit-library -static -emit-module \
    -emit-module-path "$out" -o "$out/libBatteryBarCore.a" apps/app/Sources/BatteryBarCore/*.swift
  swiftc -O "${approachable[@]}" -default-isolation MainActor -I "$out" -L "$out" -lBatteryBarCore \
    scripts/drive/main.swift "${shell[@]}" -o "$out/drive"
fi
"$out/drive" "$@"
