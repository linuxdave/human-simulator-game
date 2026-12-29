#!/bin/bash
# Everything in assets/unplace, from nothing: photographs and scans (CC0) are fetched, all forms are sculpted, and Godot packs them. About five minutes.
#   BLENDER=... GODOT=... tools/unplace/make.sh <folder for the downloads> [book things casts sky land pack]
# Needs Blender 5 (its Python brings numpy, OpenImageIO and OpenVDB) and Godot 4.8. Steps that do not depend on each other run side by side.
# Not in here: what one sees through a door that has not been opened yet (view_*.webp, tomorrow.webp). Those are photographs of the finished place, taken with
#   $GODOT --windowed --resolution 640x360 --path . res://tools/unplace/views.tscn -- --test-save [foyer wings sky herd tea choir bed woods tomorrow]
# and imported afterwards. The score and the noises have scripts of their own, score.py and sounds.py.
set -u; cd "$(dirname "$0")/../.."; from="${1:?where do the downloads go?}"; shift; todo="${*:-fetch book things casts sky land pack}"
B="${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}"; G="${GODOT:-godot}"; here=tools/unplace
b() { "$B" -b --factory-startup -P "$here/$1" -- "${@:2}" 2>&1 | grep -E "corners|KB|THING|LAND|SKY|Error|line [0-9]+, in"; }
want() { [[ " $todo " == *" $1 "* ]]; }
want fetch && python3 -I $here/fetch.py "$from" --note licenses/unplace-CC0.txt
want book && b book.py "$from"
want things && { for i in 0 1 2; do b things.py "$from" $i/3 & done; wait; }
want casts && { { b faces.py moon 0.0105 --cast; b faces.py usher,tuffet,paint,mask_a,mask_b,hem,haw,um 0.0125 --cast; } & b folk.py & b rocks.py & b props.py & wait; }
want sky && b sky.py "$from"
want land && b land.py
want pack && { ls .godot/unplace_build/*.bin | xargs -n1 basename | sed 's/\.bin$//' > .godot/unplace_build/list.txt; for i in 0 1 2; do "$G" --headless --path . --script $here/pack.gd -- $(awk "NR%3==$i" .godot/unplace_build/list.txt) 2>&1 | grep -E "PACKED|ERROR|error" & done; wait; }
exit 0
