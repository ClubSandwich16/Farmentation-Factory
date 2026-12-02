#!/usr/bin/env bash
# Builds the Windows and Mac versions into build/ (needs Godot 4.7.2 and its
# export templates installed: Editor > Manage Export Templates).
#   tools/export.sh            release builds
#   GODOT=/path/to/godot tools/export.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
mkdir -p build/windows build/mac
"$GODOT" --headless --import
"$GODOT" --headless --export-release "Windows" build/windows/FarmentationFactory.exe
"$GODOT" --headless --export-release "macOS" build/mac/FarmentationFactory.zip
(cd build/windows && rm -f ../FarmentationFactory-windows.zip && zip -q ../FarmentationFactory-windows.zip FarmentationFactory.exe)
cp build/mac/FarmentationFactory.zip build/FarmentationFactory-mac.zip
ls -lh build/*.zip
