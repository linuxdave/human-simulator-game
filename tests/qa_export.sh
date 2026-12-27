#!/bin/bash
# Makes two Windows builds out of this folder: the game as it is released, and a QA build, which is the same game with the tests in it, starting at tests/qa_start.tscn and with a save folder of its own.
# Then it compares the two, file by file (tests/qa_compare.py): apart from the tests and those two settings there must be no difference.
#   GODOT=/path/to/Godot tests/qa_export.sh [folder for the two builds, otherwise build/qa]
# It works on copies. This folder is only read, nothing is installed, and nothing is sent anywhere. It needs Godot 4.8 with its export templates, and Python 3.
set -e
here="$(cd "$(dirname "$0")/.." && pwd)"; out="${1:-$here/build/qa}"; mkdir -p "$out"; out="$(cd "$out" && pwd)"; touch "$out/.gdignore"; work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
stop() { echo "That did not work: $1"; if [ -n "$2" ]; then tail -20 "$2"; fi; exit 1; }
if [ -e "$out/production" ] || [ -e "$out/qa" ]; then stop "there are builds in $out already. Take another folder, or put them away first."; fi
clone() { cp -c -R "$1" "$2" 2>/dev/null || cp -R "$1" "$2"; }		# on a Mac that takes no room and no time
once() { [ "$(grep -cF -- "$2" "$1")" = 1 ] || stop "there should be exactly one line with $2 in $1"; }
export_() { mkdir "$out/$1"; echo "$2 ..."; godot --export-release "Windows (64-bit)" "$out/$1/$2.exe" > "$work/$1.log" 2>&1 || stop "exporting" "$work/$1.log"; [ -s "$out/$1/$2.exe" ] && [ -s "$out/$1/$2.pck" ] || stop "exporting" "$work/$1.log"; }

# the game as it is released, from a copy. Nothing is changed in it, except that the save folder gets its real name back if this folder is set up for tests
cd "$here"; once project.godot 'config/custom_user_dir_name="'; once project.godot 'run/main_scene="res://scenes/main.tscn"'; once export_presets.cfg 'include_filter="data/'; once export_presets.cfg 'exclude_filter="tests/*,'; once export_presets.cfg 'debug/export_console_wrapper=0'
mkdir "$work/production"; for f in "$here"/* "$here"/.godot "$here"/.gitattributes; do case "$(basename "$f")" in build|adaptive-music-renders) ;; *) if [ -e "$f" ]; then clone "$f" "$work/production/"; fi;; esac; done
cd "$work/production"; if ! grep -qxF 'config/custom_user_dir_name="HumanSimulatorNative"' project.godot; then
	echo "This folder is set up for tests ($(grep '^config/custom_user_dir_name=' project.godot)). In the copy the save folder has its real name again."; sed -i.old 's|^config/custom_user_dir_name=.*$|config/custom_user_dir_name="HumanSimulatorNative"|' project.godot; rm project.godot.old
fi
mkdir -p .godot; touch ".godot/ready-$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)"; . tools/find_godot.sh
# Godot puts a folder beside the real saves even when it only exports. So it gets a home of its own, where there is nothing but the export templates.
home="$work/home"; mkdir -p "$home/Library/Application Support/Godot" "$home/.local/share/godot"; ln -s "$HOME/Library/Application Support/Godot/export_templates" "$home/Library/Application Support/Godot/export_templates"; ln -s "${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates" "$home/.local/share/godot/export_templates"
godot() { env -u XDG_DATA_HOME -u XDG_CONFIG_HOME -u XDG_CACHE_HOME HOME="$home" "$found" --headless --path . "$@"; }
echo "importing ..."; godot --import > "$work/import.log" 2>&1 || stop "importing" "$work/import.log"
export_ production "Human Simulator"

# the QA build, from a copy of that copy: so it gets the same scenes to the last byte (Godot numbers some of them at random every time it converts them)
clone "$work/production" "$work/qa"; cd "$work/qa"
sed -i.old -e 's|^config/custom_user_dir_name="HumanSimulatorNative"$|config/custom_user_dir_name="HumanSimulatorNativeAdaptiveQA"|' -e 's|^run/main_scene="res://scenes/main.tscn"$|run/main_scene="res://tests/qa_start.tscn"|' project.godot
sed -i.old -e 's|^include_filter="data/|include_filter="tests/fixtures/*,data/|' -e 's|^exclude_filter="tests/\*,|exclude_filter="|' -e 's|^debug/export_console_wrapper=0$|debug/export_console_wrapper=2|' export_presets.cfg
rm project.godot.old export_presets.cfg.old; diff "$work/production/project.godot" project.godot || true; diff "$work/production/export_presets.cfg" export_presets.cfg || true
export_ qa "Human Simulator QA"; awk '{ printf "%s\r\n", $0 }' "$here/tests/qa_windows.cmd" > "$out/qa/Run the music tests.cmd"

cmp "$out/production/Human Simulator.exe" "$out/qa/Human Simulator QA.exe" || stop "the program itself is not the same in both builds"
echo "the program itself: the same in both"
python3 -I "$here/tests/qa_compare.py" "$out/production/Human Simulator.pck" "$out/qa/Human Simulator QA.pck" | tee "$out/compared.txt"; [ "${PIPESTATUS[0]}" = 0 ] || stop "the two builds differ in more than the tests"
cd "$out"; find production qa -type f | LC_ALL=C sort | while IFS= read -r f; do if command -v shasum > /dev/null; then shasum -a 256 "$f"; else sha256sum "$f"; fi; done | tee SHA256.txt
