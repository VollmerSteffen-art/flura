#!/bin/bash
# Builds build/Flura.app (Apple Silicon + Intel) from the source code.
# Needs: Xcode (free in the Mac App Store) and vendor/typst (./scripts/fetch_typst.sh).
set -euo pipefail
cd "$(dirname "$0")/.."

[ -x vendor/typst ] || { echo "vendor/typst fehlt. Zuerst ausführen: ./scripts/fetch_typst.sh"; exit 1; }

# SwiftUI needs the full Xcode, the Command Line Tools alone are not enough.
if [ -z "${DEVELOPER_DIR:-}" ] && [ -d /Applications/Xcode.app ]; then
    export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

echo "Übersetze Flura ..."
swift build -c release --arch arm64 --arch x86_64
BIN_DIR="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)"

APP=build/Flura.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "$BIN_DIR/Flura"            "$APP/Contents/MacOS/Flura"
cp Resources/Info.plist        "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns      "$APP/Contents/Resources/AppIcon.icns"
cp -R Resources/Templates      "$APP/Contents/Resources/Templates"
cp -R Resources/Library        "$APP/Contents/Resources/Library"
cp vendor/typst                "$APP/Contents/Resources/typst"
cp LICENSE THIRD_PARTY_NOTICES.md "$APP/Contents/Resources/"
cp vendor/typst-LICENSE vendor/typst-NOTICE "$APP/Contents/Resources/"

# Ad-hoc signature ("-"): required on Apple Silicon. No paid Apple Developer account involved,
# therefore macOS asks once before the first start (see README, "Erster Start").
codesign --force --sign - "$APP/Contents/Resources/typst"
codesign --force --sign - "$APP"
codesign --verify --strict "$APP"

echo "Fertig: $APP (Version $(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' Resources/Info.plist))"
