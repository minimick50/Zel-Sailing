#!/usr/bin/env bash
# Exports Gale Isles for Windows, Linux and macOS into build/ and zips each one.
# Usage: GODOT=/path/to/godot4.3 ./build.sh
set -euo pipefail
cd "$(dirname "$0")"
GODOT="${GODOT:-godot}"
rm -rf build && mkdir -p build/windows build/linux build/macos build/dist
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Windows" build/windows/GaleIsles.exe
"$GODOT" --headless --path . --export-release "Linux" build/linux/GaleIsles.x86_64
"$GODOT" --headless --path . --export-release "macOS" build/macos/GaleIsles.zip
(cd build/windows && zip -q -r ../dist/GaleIsles-Windows.zip .)
(cd build/linux && zip -q -r ../dist/GaleIsles-Linux.zip .)
cp build/macos/GaleIsles.zip build/dist/GaleIsles-macOS.zip
python3 tools/split_mac.py build/dist/GaleIsles-macOS.zip
# Same files, packed tighter (apt install advancecomp).
if command -v advzip >/dev/null; then
	printf '%s\n' build/dist/*.zip | xargs -P 4 -n1 advzip -z -3 -q
fi
ls -la build/dist
