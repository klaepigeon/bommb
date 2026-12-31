#!/bin/sh
# Builds the PC releases into ../dist: PutASockInIt-Windows.zip (x86_64, .exe + .pck) and
# PutASockInIt-Linux.zip (x86_64), then boots the Linux build headless to check it starts and
# loads the title and the first level without a script error. Needs Godot 4.7 with its export
# templates installed (GODOT=path/to/godot to use another binary).
set -e
cd "$(dirname "$0")/.."
G="${GODOT:-$HOME/godot/godot}"
B=../build
rm -rf "$B"; mkdir -p "$B/windows" "$B/linux" ../dist
"$G" --headless --path . --import >/dev/null 2>&1 || true
"$G" --headless --path . --export-release "Windows Desktop" "$B/windows/PutASockInIt.exe"
"$G" --headless --path . --export-release "Linux" "$B/linux/PutASockInIt.x86_64"
# Windows: one self-contained .exe (the game's data embedded); Linux: binary + .pck
test -s "$B/windows/PutASockInIt.exe" || { echo "no exe for windows"; exit 1; }
test ! -e "$B/windows/PutASockInIt.pck" || { echo "windows pck should be embedded"; exit 1; }
test -s "$B/linux/PutASockInIt.pck" || { echo "no pck for linux"; exit 1; }
# the release must boot: title, then a new game into Flat 47, and quit on its own
OUT=$(timeout 180 "$B/linux/PutASockInIt.x86_64" --headless -- --smoke 2>&1) || true
echo "$OUT" | tail -5
echo "$OUT" | grep -q "SMOKE OK" || { echo "Linux build failed its boot check"; exit 1; }
if echo "$OUT" | grep -q "SCRIPT ERROR"; then echo "script errors at boot"; exit 1; fi
cp docs/PC_README.txt "$B/windows/README.txt" 2>/dev/null || true
cp docs/PC_README.txt "$B/linux/README.txt" 2>/dev/null || true
rm -f ../dist/PutASockInIt-Windows.zip ../dist/PutASockInIt-Linux.zip
(cd "$B/windows" && zip -q -9 -r ../../dist/PutASockInIt-Windows.zip .)
(cd "$B/linux" && zip -q -9 -r ../../dist/PutASockInIt-Linux.zip .)
ls -la ../dist/PutASockInIt-Windows.zip ../dist/PutASockInIt-Linux.zip
