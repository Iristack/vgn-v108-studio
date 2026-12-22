#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../cache"
app="V108 Studio.app"
exe="$app/Contents/MacOS/V108Studio"
version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
[[ "$(lipo -archs "$exe")" == arm64 ]]
cmp ../Info.plist "$app/Contents/Info.plist"
codesign --verify --deep --strict "$app"

# Keep build caches, previews, simulated backups and stale bundle resources out.
files=(
  "$app/Contents/Info.plist"
  "$exe"
  "$app/Contents/Resources/Studio.icns"
  "$app/Contents/Resources/SideBarKit-LICENSE.txt"
  "$app/Contents/Resources/SideBarKit_SideBarKit.bundle/Info.plist"
  "$app/Contents/_CodeSignature/CodeResources"
)
for language in de en fr ja zh-hans; do
  strings="$app/Contents/Resources/SideBarKit_SideBarKit.bundle/$language.lproj/Connection.strings"
  plutil -lint "$strings"
  files+=("$strings")
done
export LC_ALL=C
diff -u <(printf '%s\n' "${files[@]}" | sort) <(find "$app" ! -type d | sort)
for file in "${files[@]}"; do
  [[ -f "$file" && ! -L "$file" ]]
done
base="V108-Studio-$version"
archive="$base-macOS-arm64.zip"
sums="$base-SHA256SUMS.txt"
stage=$(mktemp -d "$PWD/package.XXXXXX")
trap 'rm -rf "$stage"' EXIT
iconutil -c iconset "$app/Contents/Resources/Studio.icns" -o "$stage/Studio.iconset"
swift ../.github/check-icon.swift "$stage/Studio.iconset"
zip -X -q "$stage/$archive" "${files[@]}"
unzip -q "$stage/$archive" -d "$stage/check"
codesign --verify --deep --strict "$stage/check/$app"
"$stage/check/$exe" --preview --check "$stage/preview.png"
test -s "$stage/preview.png"
(
  cd "$stage"
  shasum -a 256 "$archive" > "$sums"
  shasum -a 256 -c "$sums"
)
mkdir dist
mv "$stage/$archive" "$stage/$sums" dist/
