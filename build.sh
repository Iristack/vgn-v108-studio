#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=14.0
mkdir -p cache
sidebar=${SIDEBARKIT_ENABLED:-1}
if [[ "$sidebar" != 0 && "$sidebar" != 1 ]]; then
 echo "SIDEBARKIT_ENABLED must be 0 or 1" >&2
 exit 1
fi
if [[ "${1:-}" = test || "$sidebar" = 0 ]]; then
 clang -Wall -c Device.c -o cache/Device.o
 compiler=(swiftc -swift-version 5 -module-cache-path "$PWD/cache" -import-objc-header Device.h Layout.swift Board.swift MacLayout.swift Battery.swift cache/Device.o -framework IOKit -framework CoreFoundation)
 if [[ "${1:-}" = test ]]; then
  "${compiler[@]}" Tests.swift -o cache/tests
  cache/tests
  exit
 fi
fi
app="${1:-$PWD/cache/V108 Studio.app}"
resources="$app/Contents/Resources"
bundle=SideBarKit_SideBarKit.bundle
# Never re-sign a previous build with stale keymaps or personal backups.
if compgen -G "$resources/*.bin" >/dev/null; then
 echo "The destination contains keymap files. Build to a new app path." >&2
 exit 1
fi
if [[ "$sidebar" = 0 && -e "$resources/$bundle" ]]; then
 echo "Use a separate destination for a standalone build." >&2
 exit 1
fi
mkdir -p "$app/Contents/"{MacOS,Resources}
cp Info.plist "$app/Contents/"
if [[ -f Studio.icns ]]; then cp Studio.icns "$resources/"; fi
exe="$app/Contents/MacOS/V108Studio"
if [[ "$sidebar" = 1 ]]; then
 spm=(swift build --scratch-path cache/spm -c release --disable-build-manifest-caching --only-use-versions-from-resolved-file)
 "${spm[@]}" --product V108Studio
 bin=$("${spm[@]}" --show-bin-path)
 cp "$bin/V108Studio" "$exe"
 cp -Rf "$bin/$bundle" "$resources/"
 cp -f cache/spm/checkouts/SideBarKit/LICENSE "$resources/SideBarKit-LICENSE.txt"
else
 "${compiler[@]}" -parse-as-library Model.swift Desktop.swift BatteryUI.swift SideBarIntegration.swift UI.swift Studio.swift -framework UserNotifications -o "$exe"
fi
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
