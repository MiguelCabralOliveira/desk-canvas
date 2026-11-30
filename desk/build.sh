#!/bin/zsh
# Compile Desk Canvas and its calendar helper with Apple's Command Line Tools.
set -eu
root=${0:A:h}
cd "$root"
app=${1:-$root/build/Desk Canvas.app}
app=${app:a}
if [[ -e $app ]]; then
  print -u2 -r -- "Destination already exists: $app"
  exit 1
fi
mkdir -p "${app:h}"
staging=$(mktemp -d "${app:h}/.desk-canvas.XXXXXX")
trap 'rm -rf -- "$staging"' EXIT
bundle=$staging/DeskCanvas.app
bin=$bundle/Contents/Resources/bin
mkdir -p "$bundle/Contents/MacOS" "$bin"
target="$(uname -m)-apple-macos26.0"
/usr/bin/swiftc -O -target "$target" -swift-version 5 main.swift App/*.swift Shared/*.swift Widgets/*/*.swift -o "$bundle/Contents/MacOS/DeskCanvas"
/usr/bin/swiftc -O -target "$target" Helpers/Calendar/main.swift -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist -Xlinker "$root/Helpers/Calendar/Info.plist" -o "$bin/desk-agenda"
cp Collectors/desk-* "$bin/"
cp Widgets/Spradley/collect "$bin/desk-spradley"
chmod +x "$bin"/desk-*
cp Info.plist "$bundle/Contents/Info.plist"
/usr/bin/codesign --force --sign - "$bin/desk-agenda"
/usr/bin/codesign --force --sign - "$bundle"
/usr/bin/codesign --verify --strict "$bundle"
mv "$bundle" "$app"
printf '%s\n' "$app"
