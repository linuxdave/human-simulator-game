#!/bin/bash
# V20 city review probes. A FAIL line is a reproduced defect of 0.20.0, not a broken probe; after a fix it should turn into PASS.
#   tests/v20_review/run_probes.sh              every probe (a few minutes, six at a time)
#   tests/v20_review/run_probes.sh water lift   only the runs whose name contains one of these words
#   GODOT=/path/to/Godot  JOBS=6  LIMIT=150     other binary, other parallelism, seconds per run
# quay_climb.tscn (pressing against the bare quay wall) is run by hand only: since 0.21 there are steps beside it, which water_up_* swims to.
# Every run gets its own throwaway HOME, so user:// (saves, logs, shader cache) never reaches a real HumanSimulatorNative folder.
cd "$(dirname "$0")/../.." || exit 9
JOBS=${JOBS:-6}; LIMIT=${LIMIT:-150}; ROOT="$PWD"
# Without GODOT= it takes the official 4.8 from the nearest tools/godot-4.8, in this folder or one above it.
up="$ROOT"; while [ -z "$GODOT" ] && [ "$up" != / ]; do g="$up/tools/godot-4.8/Godot.app/Contents/MacOS/Godot"; [ -x "$g" ] && GODOT="$g"; up="$(dirname "$up")"; done
command -v "$GODOT" > /dev/null || { echo "Godot 4.8 was not found. Say where it is: GODOT=/path/to/Godot tests/v20_review/run_probes.sh"; exit 9; }
T="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/v20_review.XXXXXX")" && pwd -P)"		# the real path: with a link in it Godot lists the wrong folder for user://
mkdir -p "$T/log" "$T/home"
# name | probe | arguments | arguments of a second start with the same saves
RUNS='water_ways|water_all||
water_two|water||
water_restart|water_save|--stage 1|--stage 2
water_up_south|ways_up|--side 0 --seed 1|
water_up_north|ways_up|--side 1 --seed 2|
water_up_east|ways_up|--side 2 --seed 3|
water_up_west|ways_up|--side 3 --seed 4|
water_swim_town|swim_out|--seconds 120|
water_swim_asleep|swim_out|--deep asleep --seconds 120|
water_swim_west|swim_out|--west --seconds 150|
way_out_sea|way_out|--case sea|
way_out_lift_cabin|way_out|--case cabin|
way_out_lift_ground|way_out|--case ground|
lift_panel_08|lift_panel|--stop 0.8|
lift_panel_14|lift_panel|--stop 1.4|
lift_panel_20|lift_panel|--stop 2.0|
lift_crush|lift_crush||
lift_crush_out|crush_out|--stop 0.8|
lift_crush_restart|crush_save|--stage 1|--stage 2
lift_trap|lift_trap||
lift_bodies|lift_bodies||
lift_calls|lift_calls||
lift_join|join_ride|--mode lift|
lift_reach|reach||
lift_skyglass|skyglass||
bridge_0|bridge_drive|--lane 0|
bridge_m2|bridge_drive|--lane -2|
bridge_m4|bridge_drive|--lane -4|
bridge_p2|bridge_drive|--lane 2|
bridge_p4|bridge_drive|--lane 4|
bridge_back_0|bridge_drive|--back --lane 0|
bridge_back_m3|bridge_drive|--back --lane -3|
bridge_back_p3|bridge_drive|--back --lane 3|
bridge_holes|bridge_holes||
bridge_lips|bridge_lips||
road_entry|city_entry||
road_trip|full_trip||
road_town_edges|town_end||
road_on_foot|walk_in||
road_pavement|pavement||
car_chair|car_hits|--what chair|
car_scooter|car_hits|--what scooter|
car_p2|car_hits|--what p2|
car_kerb_15|car_trench|--angle 15|
car_kerb_35|car_trench|--angle 35|
car_kerb_90|car_trench|--angle 90|
car_join|join_ride|--mode car|
car_empty_in_air|join_ride|--mode stop|
car_passenger|passenger||
car_company|company||
car_tongue|tongue_car||
car_ring|ring||
traffic_pedestrian_00|ai_hit|--off 0|
traffic_pedestrian_07|ai_hit|--off 0.7|
traffic_pedestrian_11|ai_hit|--off 1.1|
traffic_gridlock|gridlock||
traffic_seen|view||
props_solid|furniture||
pads_paint|pad_visual||
pads_ramps|pads_clear||
pads_landing|heli_pads||
boards|boards||
names_markers|misc||
map_atlas|atlas||
input_pads|pads||
input_keys|keys||
input_stuck|stuck_stick||
save_versions|SAVES||
save_full_disk|FULLDISK||'
start() { # home-name log scene args...
	local home="$T/home/$1" log="$2" scene="$3"; shift 3; mkdir -p "$home"
	HOME="$home" "$GODOT" --headless --fixed-fps 60 --path "$ROOT" "res://tests/v20_review/$scene.tscn" -- --test-save "$@" >> "$log" 2>&1 & local pid=$! t=0
	while kill -0 $pid 2>/dev/null; do sleep 1; t=$((t+1)); if grep -qm1 "Parse Error\|Failed to load script" "$log" || [ $t -ge "$LIMIT" ]; then echo "STOPPED | no result after $t s, or a script error" >> "$log"; kill $pid 2>/dev/null; break; fi; done; wait $pid 2>/dev/null
}
versions() { # a played save of this version; then the same game as the next small and the next bigger version, from a folder of links with only project.godot copied
	local log="$1" home="$T/home/save_versions" copy="$T/versions"; mkdir -p "$home" "$copy"
	local a b c; IFS=. read -r a b c <<< "$(sed -n 's/^config\/version="\(.*\)"/\1/p' "$ROOT/project.godot")"
	for scene in save_seed save_report; do HOME="$home" "$GODOT" --headless --path "$ROOT" "res://tests/v20_review/$scene.tscn" >> "$log" 2>&1; done
	for f in "$ROOT"/* "$ROOT"/.godot; do [ "$(basename "$f")" = project.godot ] || ln -s "$f" "$copy/"; done
	for v in "$a.$b.$((c+1))" "$a.$((b+1)).0"; do sed "s/^config\/version=.*/config\/version=\"$v\"/" "$ROOT/project.godot" > "$copy/project.godot"; HOME="$home" "$GODOT" --headless --path "$copy" res://tests/v20_review/save_report.tscn >> "$log" 2>&1; done
	local items; items=$(grep -c "starts with | items 30, pets 1" "$log"); [ "$items" = 3 ] && echo "SAVEREPORT | PASS | a later version keeps the player's progress |" >> "$log" || echo "SAVEREPORT | FAIL | a later version keeps the player's progress | only $items of 3 versions start with all 30 items" >> "$log"
}
full_disk() { # no file may grow beyond 4096 bytes, so a save that has grown is cut off half way
	local home="$T/home/save_full_disk"; mkdir -p "$home"; ( trap '' XFSZ; ulimit -f 4; HOME="$home" exec "$GODOT" --headless --path "$ROOT" res://tests/v20_review/full_disk.tscn -- --test-save ) 2>&1 | cat >> "$1"
}
one() { IFS='|' read -r name probe a b <<< "$1"; local log="$T/log/$name.txt"; : > "$log"; if [ "$probe" = SAVES ]; then versions "$log"; elif [ "$probe" = FULLDISK ]; then full_disk "$log"; else start "$name" "$log" "$probe" $a; [ -n "$b" ] && start "$name" "$log" "$probe" $b; fi; }
chosen=(); while IFS= read -r line; do if [ $# -eq 0 ]; then chosen+=("$line"); else for w in "$@"; do case "${line%%|*}" in *"$w"*) chosen+=("$line"); break;; esac; done; fi; done <<< "$RUNS"
for line in "${chosen[@]}"; do one "$line" & while [ "$(jobs -r | wc -l)" -ge "$JOBS" ]; do sleep 0.3; done; done; wait
for line in "${chosen[@]}"; do name="${line%%|*}"; echo; echo "=== $name"; grep "^[A-Z0-9]* | " "$T/log/$name.txt" | grep -v "| DONE" | cut -c1-600; grep -m2 "SCRIPT ERROR" "$T/log/$name.txt"; done
echo; echo "TOTAL: ${#chosen[@]} runs, $(cat "$T"/log/*.txt | grep -c '| PASS |') expectations met, $(cat "$T"/log/*.txt | grep -c '| FAIL |') defects reproduced, $(grep -l 'STOPPED\|SCRIPT ERROR' "$T"/log/*.txt | wc -l | tr -d ' ') runs without a result. Logs: $T/log"
