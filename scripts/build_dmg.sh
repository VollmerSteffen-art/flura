#!/bin/bash
# Packs build/Flura.app into build/Flura.dmg – the file people download.
# The name stays "Flura.dmg" for every version, so the website link never has to change.
set -euo pipefail
cd "$(dirname "$0")/.."

[ -d build/Flura.app ] || ./scripts/build_app.sh

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R build/Flura.app "$STAGE/"
ln -s /Applications "$STAGE/Programme"

rm -f build/Flura.dmg
hdiutil create -volname "Flura" -srcfolder "$STAGE" -ov -format UDZO build/Flura.dmg >/dev/null

echo "Fertig: build/Flura.dmg"
shasum -a 256 build/Flura.dmg
