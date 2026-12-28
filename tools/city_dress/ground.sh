#!/bin/zsh
# The ground of the city, from the drawing to what the game loads: tools/city_dress/ground.sh [nosurvey]
cd "${0:a:h}/../.."; PY=(/Applications/Blender.app/Contents/Resources/*/python/bin/python3.*(N[1])); GODOT="${GODOT:-godot}"
[[ "$1" == nosurvey ]] || "$PY" tools/city_dress/survey.py .godot/city_build/survey.png || exit 1
"$PY" tools/city_dress/park.py .godot/city_build/park.png || exit 1
"$PY" tools/city_dress/greens.py .godot/city_build/greens.png || exit 1
"$PY" tools/city_dress/light.py &
/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P tools/city_dress/lay_greens.py 2>&1 | grep -v "^Blender\|^$\|Read prefs" &
/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P tools/city_dress/lay_park.py 2>&1 | grep -v "^Blender\|^$\|Read prefs" &
/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P tools/city_dress/lay_ground.py 2>&1 | grep -v "^Blender\|^$\|Read prefs"
wait; "$GODOT" --headless --path . --script tools/city_dress/pack_ground.gd 2>&1 | grep -v "^Godot\|^$"
