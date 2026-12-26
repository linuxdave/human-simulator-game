#!/bin/bash
# Makes the game for 64-bit Windows out of this folder, on a Mac or on Linux, and packs it. On Windows, use Export.bat.
# It needs Godot 4.8 and its export templates (in Godot: Editor > Manage Export Templates > Download and Install).
#   GODOT=/path/to/godot tools/export_windows.sh
# Everything is written into the folder "build". Nothing is sent anywhere.
cd "$(dirname "$0")/.." || exit 1
. tools/find_godot.sh
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot); n="The Human Simulator $version for Windows"; mkdir -p build; touch build/.gdignore
stop() { echo; echo "That did not work: $1"; [ -n "$2" ] && tail -12 "$2"; echo "If it says that templates are missing: in Godot, Editor > Manage Export Templates > Download and Install."; exit 1; }
echo "$n ..."; rm -rf "build/$n" "build/$n.zip"; mkdir -p "build/$n"
"$found" --headless --path . --export-release "Windows (64-bit)" "$PWD/build/$n/Human Simulator.exe" > build/windows.log 2>&1
[ -s "build/$n/Human Simulator.exe" ] && [ -s "build/$n/Human Simulator.pck" ] || stop "the game" build/windows.log
cp ATTRIBUTION.md "build/$n/Who made what.txt"; cp -R licenses "build/$n/licenses"; rm -f "build/$n/licenses/.gdignore"; cp "tools/export/Check for flicker.bat" "build/$n/"
{ printf 'THE HUMAN SIMULATOR %s, for Windows (64-bit)\r\n' "$version"; cat tools/export/read_me_windows.txt; } > "build/$n/Read me first.txt"
if command -v 7z > /dev/null 2>&1; then ( cd build && 7z a -tzip -mm=Deflate -mx=9 -bd "$n.zip" "$n" > /dev/null && 7z t -bd "$n.zip" > /dev/null ) || stop "packing"		# the same kind of ZIP, a little smaller
else ( cd build && zip -qry -9 "$n.zip" "$n" && unzip -tqq "$n.zip" ) || stop "packing"; fi
if command -v shasum > /dev/null 2>&1; then ( cd build && shasum -a 256 "$n.zip" ); else ( cd build && sha256sum "$n.zip" ); fi | tee build/SHA256.txt; du -h "build/$n.zip"
