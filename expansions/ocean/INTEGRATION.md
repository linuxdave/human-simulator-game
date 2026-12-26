# Deep Ocean Encounter: integration

Swim far enough out over deep water and something 33 metres long notices. A light in the deep, a fin with a lifebuoy round
it, then silence, and a shape coming straight at you. Turn back in time and it sighs and leaves. Keep going and it comes
up underneath, swallows you, does not like the taste, turns green and spits you back onto the beach.

Nobody is hurt, nothing is lost, and everything the module takes it gives back.

## 1. Install

1. Copy the folder `expansions/ocean` to `res://expansions/ocean/`. The path must stay the same.
2. Open the project once so that Godot imports the files.
3. Bind it to the game (section 2).

There is no autoload, no global class, no input action, no project setting and no save file. Nothing of the game is replaced. At run time
the node adds itself to the group `ocean_encounter`, so that two copies never take the same player.
To remove the module, delete the folder and the binding code.

Requirements: Godot 4.8, Forward+. Physics: tested on Jolt. For Apple Silicon see section 9.

## 2. Bind

The game hands over a Dictionary of functions. This is the smallest complete host:

```gdscript
extends Node3D

const OceanEncounter := preload("res://expansions/ocean/OceanEncounter.tscn")

@export var player: CharacterBody3D
@export var beach: Marker3D
var sea_level := 0.0
var held: Node3D
var controls_on := true


func _ready() -> void:
	var ocean := OceanEncounter.instantiate()
	add_child(ocean)
	var problems: PackedStringArray = ocean.bind_host({
		"player": player,
		"water": _water,
		"is_swimming": func() -> bool: return player.global_position.y < sea_level - 0.5,
		"safe_transform": func() -> Transform3D: return beach.global_transform,
		"set_locked": func(on: bool) -> void: controls_on = not on,
		"release_grab": _release_grab,
	})
	if not problems.is_empty():
		push_warning(str(problems))


func _water(at: Vector3) -> Dictionary:
	var depth := sea_level - _ground_height(at)
	return {
		"zone": "land" if depth <= 0.0 else ("shallow" if depth < 5.0 else "deep"),
		"level": sea_level,
		"depth": depth,
	}


func _ground_height(_at: Vector3) -> float:
	return -20.0          # ask your terrain


func _release_grab() -> Node3D:
	var was := held
	held = null
	return was
```

`bind_host` returns a list of problems. Empty means everything is in order. A missing or wrong required key is an error and
the module stays off; an unknown key is only a note.

## 3. The contract

Required:

| Key | Type | Meaning |
|---|---|---|
| `player` | `Node3D` | What gets swallowed. Any Node3D works, CharacterBody3D and RigidBody3D are handled properly. Origin at the feet. |
| `water` | `func(at: Vector3) -> Dictionary` | `zone`: `"deep"`, `"shallow"` or `"land"`. `level`: height of the surface. Optional `depth` and `offshore`, both in metres. Without `offshore` the module measures from the last spot that was not deep. |
| `is_swimming` | `func() -> bool` | True only while the player swims without help. |
| `safe_transform` | `func() -> Transform3D` or `Array` of them | Where to wash up: on the ground, facing where the player should look. From a list the first usable one is taken. A dock over deep water is fine if there is something solid under the point. |
| `set_locked` | `func(on: bool) -> void` | Lock and unlock player control. Always called in pairs; `false` is always the last call. |
| `release_grab` | `func() -> Node3D` | Let go of whatever is being held and return it, or null. |

Optional:

| Key | Type | Meaning |
|---|---|---|
| `vehicle` | `func() -> Variant` | Anything that is not null or false while riding, driving or on a ferry. Then nothing happens, ever. |
| `busy` | `func() -> bool` | Menu, dialogue, another scripted scene. |
| `held` | `func() -> Node3D` | The held thing, if `release_grab` cannot return it. |
| `companions` | `func() -> Array` | Pets and friends that travel along and come back too. |
| `place_player` | `func(at: Transform3D) -> void` | The game's own teleport. Called once at the end, after the module has put the player there itself, so that the game can reset its own state (swim to walk, heading, velocity). |
| `pose` | `func(id: StringName) -> void` | Play a fitting animation: `startled`, `ride`, `stuck`, `fly`, `flop`, and `""` when it is over. |
| `camera_snap` | `func() -> void` | Bring the game's camera to the player without gliding. |
| `camera` | `func() -> Camera3D` | Only if it is not the current camera of the player's viewport. |
| `prepare_destination` | `func(at: Transform3D) -> bool` | For worlds that stream: load the place, return true when ready. Asked on every physics tick while the picture is closed, for `destination_timeout` seconds at most. |

What the module does to the player, and undoes: collision layer and mask to 0, physics interpolation off, `PROCESS_MODE_DISABLED`
(only with `freeze_player`), RigidBody3D frozen, transform, visibility. Companions get the same treatment.

## 4. For Human Simulator

Taken from the notes of the main project, **not tested against it**. Check the names before use.

```gdscript
extends Node
## Lives in the main project, for example res://scripts/ocean_adapter.gd

const OceanEncounter := preload("res://expansions/ocean/OceanEncounter.tscn")

var ocean: Node3D


func connect_ocean(world: Node3D, human: CharacterBody3D, beach: Marker3D, pets: Callable) -> void:
	ocean = OceanEncounter.instantiate()
	world.add_child(ocean)
	ocean.player_faces = 1                     # Human looks along +Z at heading 0
	ocean.water_color = Color(0.02, 0.11, 0.15) # match the game's deep sea
	var problems: PackedStringArray = ocean.bind_host({
		"player": human,
		"water": func(at: Vector3) -> Dictionary:
			var depth: float = world.terrain.sea - world.terrain.height_at(at.x, at.z)
			return {"zone": "land" if depth <= 0.0 else ("shallow" if depth < 5.0 else "deep"), "level": world.terrain.sea, "depth": depth},
		"is_swimming": func() -> bool: return human.state == human.SWIM,
		"vehicle": func() -> bool: return human.state == human.RIDE or human.state == human.DRIVE,
		"safe_transform": func() -> Transform3D: return beach.global_transform,
		"set_locked": func(on: bool) -> void: human.asleep = on,
		"release_grab": func() -> Node3D:
			var was: Variant = human.tongue.get("held")
			human.tongue.let_go()
			return was,
		"companions": pets,
		"place_player": func(at: Transform3D) -> void: human.put(at.origin, at.basis.get_euler().y),
		"camera_snap": func() -> void: human.camera.snap(),
	})
	assert(problems.is_empty(), str(problems))
```

- The mainland's sea pushes the player back 175 m from (40, 10). The encounter needs deep water at least `min_offshore` (45 m) out
  **inside** that circle, and it needs about 20 s of swimming there. If the push-back starts earlier on some coast, lower
  `min_offshore`.
- `obstacle_mask` must contain the layer of the ferry, the docks and the rocks, and must not contain the water itself.
- The farm and the jungle need nothing. Their ferries count as `vehicle`.

## 5. Settings

Exported properties, editable in the Inspector or by code. Defaults:

| Property | Default | Meaning |
|---|---|---|
| `enabled` | true | Off: signs end at once, nothing starts. |
| `min_depth` | 7 | Metres of water under the swimmer. |
| `min_offshore` | 45 | Metres from the shore. |
| `settle_seconds` | 4 | How long all conditions must hold before the first sign. |
| `omen_seconds` | 16 | First sign to point of no return, for somebody who keeps going or treads water. |
| `retreat_distance` | 8 | Swimming this far back towards the shore ends it. |
| `clear_radius` | 17 | Deep, empty water needed all round. |
| `obstacle_mask` | layer 1 | What it must not come up through. |
| `cooldown_seconds` | 150 | Peace after an encounter. |
| `retreat_cooldown` | 10 | Peace after somebody got away. |
| `must_touch_shore` | true | No second time without a visit to the shore. |
| `creature_scale` | 1 | 1 is 33 metres. 0.6 to 1.6. |
| `quick_repeats` | true | From the second time on the show is shorter (about 8 s instead of 11 s). |
| `use_own_camera` | true | Off: the game's camera is never touched. |
| `freeze_player` | true | Off: the player's own scripts and animations keep running. Use it when `set_locked` already stops all movement. |
| `player_height` | 1.7 | Metres. |
| `player_faces` | -Z | Which way the model looks when it is not turned. |
| `wash_prop_ashore` | true | Off: the released thing stays where `release_grab` left it. |
| `camera_shake` | 0.6 | 0 to 1. |
| `destination_timeout` | 6 | Seconds. |
| `quality` | High | Low, Medium, High, Ultra: number of spray sprites, fineness of the water disc, level of detail and shadows of the creature. |
| `water_color`, `foam_color` | | Match them to the game's sea. |

## 6. Signals and silent hooks

| Signal | When |
|---|---|
| `phase_changed(phase)` | `off`, `calm`, `glimmer`, `fin`, `hush`, `rise`, `gulp`, `dark`, `spit`, `ashore`, `rest` |
| `dread_changed(amount)` | 0 to 1 while the signs grow. For music, rumble or a HUD. |
| `cue(id, at, strength)` | 18 moments that could have a sound: `ocean.cue.fin`, `ocean.cue.breach`, `ocean.cue.gulp`, `ocean.cue.spit` ... |
| `committed(player)` | Point of no return. The player is locked from here on. |
| `swallowed(player)`, `washed_ashore(player, at)` | |
| `finished(result)` | Once per committed encounter, after everything has been given back. `outcome`: `washed_ashore`, `skipped` or `aborted`; also `reason`, `first_time`, `count`, `seconds`, `at`. |
| `cancelled(reason)` | The signs ended without an encounter: `retreated`, `left_water`, `blocked`, `disabled`, `host`. |

The module contains no sound and plays none. `manifest/ocean.json` lists every cue with a caption in words, for subtitles now and
for sounds later:

```gdscript
extends Node
## Example: captions for every cue.

func listen(ocean: Node3D, label: Label) -> void:
	var words := {}
	for c: Dictionary in ocean.get_manifest().cues:
		words[c.id] = c.caption
	ocean.cue.connect(func(id: StringName, _at: Vector3, _strength: float) -> void: label.text = words.get(String(id), ""))
```

## 7. Methods

| Method | |
|---|---|
| `bind_host(contract) -> PackedStringArray` | Connect. Binding again replaces the old host properly. |
| `unbind_host()` | Disconnect. A running show is ended and everything given back. |
| `check_contract(contract) -> PackedStringArray` | Static. Look for problems without binding. |
| `explain() -> PackedStringArray` | Why nothing is happening right now: `not_swimming`, `not_deep`, `too_shallow`, `too_close_to_shore`, `in_vehicle`, `busy`, `cooldown`, `needs_shore_visit`, `disabled`. The first thing to look at when it does not start. |
| `skip()` | Put it on any button: the player is ashore about a second later. |
| `cancel(reason)` | Ends signs, show or farewell at once. |
| `start_now(ignore_rules) -> bool` | For tests and scripted moments. |
| `get_phase()`, `get_dread()`, `is_showing()`, `is_bound()`, `get_cooldown_left()` | |
| `set_quality(0..3)` | |
| `get_state()`, `apply_state(d)`, `reset_state()` | Two counters, `swallowed` and `escaped`. The game may keep them; the module writes nothing to disk. |
| `warm_up()` | Draws everything once in a tiny hidden picture. Call it behind a loading screen, so that the first breach does not stutter while shaders are built. |
| `get_manifest()` | `manifest/ocean.json` as a Dictionary. |

## 8. What is guaranteed

- Before the point of no return nothing is asked of the player and nothing is changed.
- After it, everything goes back through one function, whatever happens: normal end, `skip()`, `cancel()`, `enabled` off, module removed,
  player removed, host rebound, time limit (45 s plus `destination_timeout`).
- Never in shallow water, near the shore, on a vehicle or where a ferry, dock, rock or sand bank is in the way.
- No safe place, no encounter.
- Pausing the tree pauses the show.
- Unlocks, items and saves are never touched. The module does not know about them.

## 9. Export

- Apple Silicon: `rendering/textures/vram_compression/import_etc2_astc=true` in the project settings before importing.
- `manifest/ocean.json` is preloaded by the script and therefore exported by itself. `module.json` is only read by the test beach.
  If the game reads it, for example for a version label, add `*.json` to the preset's include filter.
- There are no other files that are read at run time.

## 10. Limits

- The water effects are a disc laid over the game's own sea. Tested with waves of 20 cm; much higher waves will cut into it.
- The camera of the show expects open air above the water: no cave, no roof.
- For the farewell the creature needs open deep water 36 to 92 m from the safe place, in any direction. Without it the player is still
  spat out and lands, but the creature itself is not shown there.
- "Enormouth" is a working name. It appears in file names and in `manifest/ocean.json`, never on screen.
