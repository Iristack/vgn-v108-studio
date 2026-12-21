#!/bin/bash
set -eu
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=14.0
mkdir -p cache
clang -Wall -c Device.c -o cache/Device.o
compiler=(swiftc -swift-version 5 -module-cache-path "$PWD/cache" -import-objc-header Device.h Layout.swift Board.swift MacLayout.swift Battery.swift cache/Device.o -framework IOKit -framework CoreFoundation)
if [[ "${1:-}" = test ]]; then
 "${compiler[@]}" Tests.swift -o cache/tests
 cache/tests
 exit
fi
app="${1:-$PWD/cache/V108 Studio.app}"
# Never re-sign a previous build with stale keymaps or personal backups.
if compgen -G "$app/Contents/Resources/*.bin" >/dev/null; then
 echo "The destination contains keymap files. Build to a new app path." >&2
 exit 1
fi
mkdir -p "$app/Contents/"{MacOS,Resources}
cp Info.plist "$app/Contents/"
if [[ -f Studio.icns ]]; then cp Studio.icns "$app/Contents/Resources/"; fi
"${compiler[@]}" -parse-as-library Model.swift Desktop.swift BatteryUI.swift UI.swift Studio.swift -framework UserNotifications -o "$app/Contents/MacOS/V108Studio"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
