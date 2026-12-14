#!/bin/bash
# Builds the Steam Deck zip: native Linux export + installer + icon.
# Usage (from the repo root): bash tools/steamdeck/package.sh
# Output: build/Formless-steamdeck-<commit>.zip
set -e
cd "$(dirname "$0")/../.."
SHA="$(git rev-parse --short HEAD)"
OUT="build/steamdeck/Formless"
rm -rf build/steamdeck && mkdir -p "$OUT"
godot --headless --export-release "Linux" "$OUT/Formless.x86_64"
cp tools/steamdeck/install.sh tools/steamdeck/formless.png "$OUT/"
chmod +x "$OUT/Formless.x86_64" "$OUT/install.sh"
(cd build/steamdeck && zip -qr "../Formless-steamdeck-$SHA.zip" Formless)
echo "build/Formless-steamdeck-$SHA.zip"
