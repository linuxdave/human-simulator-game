# The Human Simulator v0.18.0 — Giants Expansion (`res://expansions/giants/`)

A self-contained, family-friendly additive Godot 4.8 (Forward+, Windows x64 / RTX 3090 target) expansion module adding two independent giant encounters with authored 3D GLB creatures, 1024×1024 PBR textures, custom shaders, procedural 3D audio, opt-out & per-encounter toggles, cooldown safeguards, split-screen per-player isolation, friend-NPC protection, live symptoms telemetry, a playable standalone demo, and a deterministic automated test suite.

- **Zero shared-file patches**: drop `res://expansions/giants/` directly into your project.
- **Zero autoloads & zero `class_name` globals**: will never collide with existing scripts.
- **Zero third-party network calls & zero copyrighted assets**: 100% original procedural models, PBR maps, shaders, and WAV audio.
- **Existing `Deep` / `Hunt` Enormouth ocean module untouched**: host maps its reserved lane to an allowed zone and controls `busy()` so encounters never overlap.

---

## Offline Asset Regeneration (Source-Only Package)

If you downloaded the **compact source-only ZIP** (which excludes binary `.glb`, `.png`, `.wav`, `.godot/`, and `.import` files), recreate all binary assets offline in one command using Python 3 + `numpy` + `Pillow`.

### 1. Install Python dependencies (one-time)
**Windows (PowerShell or Command Prompt):**
```powershell
py -3 -m pip install numpy pillow
```
*(Once `numpy` and `Pillow` are installed, asset generation is 100% offline with zero network calls.)*

### 2. Generate all binary assets offline
From the extracted source-only package root (where `project.godot` and `tools/generate_giants_assets.py` live):

**Windows (PowerShell / CMD):**
```powershell
py -3 tools\generate_giants_assets.py --output-dir expansions\giants\assets
```

**Linux / macOS:**
```bash
python3 tools/generate_giants_assets.py --output-dir expansions/giants/assets
```

*(If you run it from the full workspace layout where `project/expansions/giants/` is a subfolder, omitting `--output-dir` writes directly to `../project/expansions/giants/assets`.)*

This deterministically generates:
- `expansions/giants/assets/models/pelagic_leviathan.glb` (~84.9m Tidecrown)
- `expansions/giants/assets/models/forest_guardian.glb` (~17.9m Briarstride)
- `expansions/giants/assets/textures/*.png` (1024×1024 PBR maps + `spray_mist.png`, `foam_ring.png`, `spore_glow.png`, `leaf_particle.png`)
- `expansions/giants/assets/audio/*.wav` (4 procedural 16-bit PCM WAV SFX)

---

## Encounters Overview

### 1. Pelagic Baleen Leviathan — *"Tidecrown"* (~85m Colossal Ocean Creature)
Visually distinct from the 33m Enormouth: an ancient ~85m bioluminescent baleen whale-leviathan with sculpted pleated belly grooves, three towering cathedral dorsal fin sails, twin sweeping hydrofoil pectorals, glowing amber brow eyes, and a vaulted baleen jaw.
- **Tuned for 11.4m Max Terrain Depth & Mainland Southeast Reserved Lane**:
  - Default `min_ocean_depth` is **`8.5m`** (comfortable ~2.9m margin below 11.4m max terrain depth, while still rejecting genuinely shallow water < 8.5m and land at 0m).
  - Default `min_offshore_distance` is **`55.0m`** (works seamlessly at **115m offshore** inside a **245m radius** mainland southeast lane while rejecting shore/beach).
  - Default `ocean_zones` includes `"deep"`, `"abyss"`, `"open_ocean"`, `"pelagic"`, `"ocean"`, `"giants_lane"`, `"se_lane"`, and `"southeast_lane"` (or override per-player via `bind_host`).
  - **Seabed-aware clearance**: Tidecrown's keel (`ocean_hull_draft_m = 5.5`), breach arc, horizontal glide-away retreat, and player/companion/prop positions are all clamped above `seabed_y + ocean_seabed_clearance_m` (`1.2m`) so nothing clips into an 11.4m seabed.
- **Progression**: `DISTANT_SILHOUETTE` → `SWELL_AND_APPROACH` (meaningful retreat window) → `GULP_BREACH` (non-graphic shimmering water scoop + soft `spray_mist.png` sea spray) → `SPIT_RELEASE` (safe placement at `safe_transform("ocean_release")`, clamped above seabed) → `COOLDOWN`.
- **No flashing**: it keeps its heading and never comes closer than `ocean_gulp_start_dist_m` (`62m`, its snout is 35m ahead of its middle) while the player's own camera is in use. Spray and vortex are not drawn right in front of a camera, and it fades out instead of vanishing. A camera that follows the player still ends up inside the mouth, so a host should take these three optional callbacks:
  - `show_scene(stage, seconds, t, info)`: once per physics tick with `"gulp"`, `"spit"`, then `"end"` or `"cancel"`. Show the scene from a quiet place, or cover the picture.
  - `spit_origin(landing, mouth) -> Vector3`: where the player comes flying from (a place near the beach, not the mouth 100m away). `ocean_spit_flight` says during which part of the spit.
  - `may_start(kind) -> bool`: `false` keeps another giant away for now.
- **In The Human Simulator it is locked** (`GiantsHost.TIDECROWN_CHECKED`) until `res://tests/world_polish/flash.tscn -- --test-save --what tide --wake-tidecrown` has passed on the Windows PC. That test never shows the picture: the window stays grey. It refuses to start unless it is told what to look at, and Tidecrown has to be named twice.

### 2. Night Forest Guardian — *"Briarstride"* (~17.9m Woodland Spirit)
A towering gnarled cedar-bark & emerald-moss stag-treant with a carved wooden stag mask, glowing amber lantern eyes, branching antler crown, hanging firefly-lantern hands, drifting golden spores, and foliage disruption leaf bursts.
- **Strict Night-Only & Dry Woodland Clearings**:
  - **ONLY emerges when `is_night() == true`**, `in_woods(pos) == true`, and `is_swimming() == false`.
  - **Dry woodland clearings**: works seamlessly in dry woodland clearings inside your host-reserved forest guardian area — simply have the host's `in_woods(at)` callback return `true` throughout that reserved area (including its dry clearings).
- **Progression**: `LURK_SILHOUETTE` → `STALK_APPROACH` (meaningful retreat window; dawn/leaving woods/vehicle/busy triggers clean `RETREAT`) → `PLAYFUL_TUMBLE` → `TELEPORT_CLEAR_GROUND` (safe placement at `safe_transform("forest_clear")`) → `COOLDOWN`.

---

## Integration Guide (*The Human Simulator v0.18.0*)

1. Copy `expansions/giants/` into your project at `res://expansions/giants/` (no shared-file patches needed).
2. Instantiate one `giants_player_controller.gd` per player — or attach one `giants_director.gd` node and bind each player in `Human.all`:

```gdscript
const GiantsDirectorScript := preload("res://expansions/giants/scripts/giants_director.gd")

var _giants_director: Node3D

# Example host-side reserved zones (no shared-file patches required)
const SE_LANE_CENTER := Vector3(420.0, 0.0, -310.0) # your mainland southeast lane center
const SE_LANE_RADIUS := 245.0

func _ready() -> void:
	_giants_director = GiantsDirectorScript.new()
	_giants_director.name = "GiantsDirector"
	add_child(_giants_director)

	for human in Human.all:
		_bind_human_to_giants(human)

func _ocean_zone_for_giants(at: Vector3) -> String:
	# Map your host-reserved mainland southeast lane (radius 245m, offshore ~115m, max depth ~11.4m)
	# to an allowed zone name while keeping Enormouth's Deep/Hunt area completely separate.
	var dx := at.x - SE_LANE_CENTER.x
	var dz := at.z - SE_LANE_CENTER.z
	if (dx * dx + dz * dz) <= (SE_LANE_RADIUS * SE_LANE_RADIUS):
		return "se_lane"
	return "enormouth" # disallowed by default so Tidecrown never enters Enormouth territory

func _in_reserved_woods_or_clearing(at: Vector3) -> bool:
	# Return true across the host-reserved forest guardian area, including dry woodland clearings.
	return is_in_forest_guardian_reserved_area(at)

func _bind_human_to_giants(human) -> void:
	var host := {
		"player_id": str(human.player_index),
		"player": human, # Node3D / CharacterBody3D
		"water": func(at: Vector3) -> Dictionary:
			return {
				"zone": _ocean_zone_for_giants(at), # "se_lane" inside reserved lane
				"depth": ocean_depth_at(at),        # ~11.4m max terrain depth works out of the box
				"level": ocean_surface_y(),         # float (world Y)
				"offshore": offshore_distance(at),  # ~115m in reserved lane (>= 55m default)
			},
		"is_swimming": func() -> bool: return human.is_swimming(),
		"is_night": func() -> bool: return Mood.night,
		"in_woods": func(at: Vector3) -> bool: return _in_reserved_woods_or_clearing(at),
		"busy": func() -> bool:
			# Return true when Deep/Hunt Enormouth, menu, cutscene, or another monster owns this player
			return human.is_in_menu() or Deep.is_targeting(human) or Hunt.is_active_for(human),
		"vehicle": func() -> Variant: return human.current_vehicle,
		"height_at": func(x: float, z: float) -> float: return terrain.height_at(x, z),
		"safe_transform": func(kind: String) -> Transform3D:
			if kind == "ocean_release":
				return find_safe_water_or_shore_transform(human.global_position)
			return find_safe_clearing_transform(human.global_position),
		"set_locked": func(on: bool) -> void: human.set_input_locked(on),
		"release_grab": func() -> Node3D: return human.release_held_prop(),
		"companions": func() -> Array: return human.get_owned_pets(), # pets only; friend NPCs are also auto-excluded
		"place_player": func(at: Transform3D) -> void: human.global_transform = at,
		"camera_snap": func() -> void: human.snap_camera_immediately(),
		"camera": func() -> Camera3D: return human.player_camera,
	}
	var ctrl := _giants_director.bind_player(human.player_index, host)
	# Optional: independent per-player encounter toggles
	ctrl.ocean_enabled = true
	ctrl.forest_enabled = true
```

---

## Per-Player `ocean_enabled` & `forest_enabled` Toggles

Each player controller exposes independent toggles for both encounters:
- Properties: `ctrl.ocean_enabled = false` / `ctrl.forest_enabled = false`
- Methods: `ctrl.set_ocean_enabled(bool)`, `ctrl.is_ocean_enabled()`, `ctrl.set_forest_enabled(bool)`, `ctrl.is_forest_enabled()`
- Director helpers: `director.set_player_ocean_enabled(player_key, bool)`, `director.set_player_forest_enabled(player_key, bool)`
- Host/config keys: `"ocean_enabled"`, `"forest_enabled"` (also mirrored to `"enable_ocean"` / `"enable_forest"`)

Disabling `ocean_enabled` immediately and safely cancels an active ocean encounter (restoring player, pet, prop, and camera offsets) while leaving any active forest encounter and all other split-screen players untouched — and vice versa for `forest_enabled`.

---

## Friend NPC Protection & Explicit Companion Opt-In

Neither encounter scans the scene tree for bystanders — encounters only ever act on the bound target player, that player's own pet/companion, and their held prop. As an additional safeguard in `giants_host_adapter.gd` (applied to **both** ocean and forest encounters):

1. **Automatic Friend NPC Exclusion** (always active):
   - Any node with metadata `is_friend_npc = true`, `giants_exclude = true`, `giants_ignore = true`, or `role` / `entity_type` / `npc_type` in `["friend", "friend_npc", "friendly_npc", "npc", "human_npc", "villager"]` is **never** captured.
   - Any node with script properties `is_friend_npc == true` or `giants_exclude == true` is **never** captured.
   - Any node in groups `"giants_exclude"`, `"friend_npc"`, `"friend_npcs"`, `"friendly_npc"`, `"friendly_npcs"`, or `"friends"` is **never** captured.
   - Any node in groups `"npc"` / `"npcs"` or with `is_npc = true` is excluded unless explicitly marked as a pet/companion.
   - Any companion with metadata `owner_id` or `owner_player` belonging to a different player is **never** captured.
2. **Explicit Opt-In Mode** (optional, strongest guarantee):
   - Set `ctrl.set_config({"require_companion_opt_in": true})` so **only** nodes explicitly marked with metadata `giants_companion = true` or `is_pet = true` (or in groups `"giants_companion"`, `"pet"`, `"pets"`) can be captured.
3. **Custom Host Filter Callback** (optional):
   - Provide `"is_capturable_companion": func(node: Node3D) -> bool` in the `bind_host` dictionary for full host-side control.

---

## Symptoms Telemetry & Test Hooks

Call `ctrl.get_symptoms()` at any time to drive HUD indicators, ambient audio, or debug overlays:

| Key | Type | Meaning |
|---|---|---|
| `active_encounter` | `String` | `"none"`, `"ocean"`, or `"forest"` |
| `state` | `String` | Current state machine stage |
| `warning_level` | `float` | `0.0..1.0` approaching danger/anticipation level |
| `distance_m` | `float` | Distance in meters to creature |
| `retreat_direction` | `Vector3` | Suggested safe direction away from approach |
| `swell_intensity` | `float` | Ocean water swell strength (`0.0..1.0`) |
| `footstep_pulse` | `float` | Forest Guardian footstep thud impulse (`0.0..1.0`) |
| `foliage_disruption` | `float` | Forest rustling/leaf burst intensity (`0.0..1.0`) |
| `cooldown_remaining` | `float` | Seconds remaining on active cooldown |
| `ocean_enabled` / `forest_enabled` | `bool` | Independent per-player encounter toggles |
| `opted_out` / `enabled` / `host_valid` | `bool` | Safeguard flags |

### Control & Test Hooks
- `ctrl.set_opt_out(bool)` / `ctrl.set_enabled(bool)` / `ctrl.set_ocean_enabled(bool)` / `ctrl.set_forest_enabled(bool)` — immediately cancels and restores all entity states if the disabled encounter is active.
- `ctrl.cancel_encounter(reason)` — safe mid-encounter abort restoring player, pet, prop, and camera offsets.
- `ctrl.set_seed(int)` + `ctrl.auto_process = false` + `ctrl.step(delta)` — 100% deterministic stepping.
- `ctrl.check_ocean_eligibility()` / `ctrl.check_forest_eligibility()` — returns `{"eligible": bool, "reason": String}`.
- `ctrl.trigger_encounter(kind, respect_eligibility)` / `ctrl.clear_cooldowns()` / `ctrl.get_debug_snapshot()`.

---

## Running the Standalone Demo & Automated Tests

After generating assets (if using the source-only package), open `project.godot` at the extracted root in Godot 4.8 (Forward+), or run from CLI inside the extracted folder:

```bash
# Run the deterministic automated test suite (168 assertions). Only without a window: it lets every giant do everything
godot --headless --path . res://expansions/giants/tests/test_giants_suite.tscn

# Run the playable 3D sandbox demo. Tidecrown stays asleep in it: from the player's own camera its gulp flashes
godot --path . res://expansions/giants/demo/giants_demo.tscn
```
