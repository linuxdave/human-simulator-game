# Looks for Godot 4.8 on this computer and puts its path into $found. Used by export_windows.sh, on a Mac or on Linux.
found=""
try() { if [ -z "$found" ] && [ -n "$1" ] && [ -x "$1" ]; then case "$("$1" --version 2>/dev/null | tail -1)" in 4.8*) found="$1";; esac; fi; }
try "$GODOT"
for g in /Applications/Godot*.app "$HOME"/Applications/Godot*.app "$HOME"/Downloads/Godot*.app "$HOME"/Desktop/Godot*.app; do try "$g/Contents/MacOS/Godot"; done
try "$(command -v godot 2>/dev/null)"
if [ -z "$found" ] && command -v mdfind >/dev/null 2>&1; then		# ask Spotlight
	while IFS= read -r g; do try "$g/Contents/MacOS/Godot"; done < <(mdfind "kMDItemCFBundleIdentifier == 'org.godotengine.godot'" 2>/dev/null)
fi
if [ -z "$found" ]; then
	echo "Godot 4.8 was not found. Put Godot.app into the Applications folder and try again."
	echo "If it is somewhere else:   GODOT=/path/to/Godot.app/Contents/MacOS/Godot $0"
	read -r -p "Press Return to close. " _; exit 1
fi
version=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
if [ ! -e ".godot/ready-$version" ]; then
	echo "The first time, Godot gets all pictures and models ready. That takes a few minutes. Please wait."
	"$found" --headless --path . --import && touch ".godot/ready-$version"
fi
