#!/bin/bash
# Downloads the official Typst program (Apple Silicon + Intel) from github.com/typst/typst,
# checks the SHA-256 checksums and puts one universal binary into vendor/typst.
# Run once before ./scripts/build_app.sh. Typst is Apache-2.0 licensed, see THIRD_PARTY_NOTICES.md.
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="v0.15.1"
# Checksums as published by GitHub for the release assets of $VERSION.
SHA_ARM="48f62ed034aa3a7978309579ac6ca00045e2ef0da73114e8af27cfd8e74dc05a"
SHA_X86="7f9fdd9584866245de9a79e0add8f9236fae6f40a8a45e2c4771ccc14db4e0fa"

BASE="https://github.com/typst/typst/releases/download/$VERSION"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fetch() { # $1 = target name, $2 = expected sha256
    local file="typst-$1.tar.xz"
    echo "Lade $file ..."
    curl -fL --silent --show-error -o "$TMP/$file" "$BASE/$file"
    echo "$2  $TMP/$file" | shasum -a 256 -c - >/dev/null || { echo "Prüfsumme falsch: $file"; exit 1; }
    tar -xf "$TMP/$file" -C "$TMP"
}

fetch aarch64-apple-darwin "$SHA_ARM"
fetch x86_64-apple-darwin "$SHA_X86"

mkdir -p vendor
lipo -create "$TMP/typst-aarch64-apple-darwin/typst" "$TMP/typst-x86_64-apple-darwin/typst" -output vendor/typst
chmod +x vendor/typst
cp "$TMP/typst-aarch64-apple-darwin/LICENSE" vendor/typst-LICENSE
cp "$TMP/typst-aarch64-apple-darwin/NOTICE" vendor/typst-NOTICE

echo "Fertig: $(vendor/typst --version) in vendor/typst"
