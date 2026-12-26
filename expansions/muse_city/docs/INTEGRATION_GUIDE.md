# Muse City v3 - Integration Guide (see also V17_ADAPTER.md for the exact v3 glue) (The Human Simulator v0.17.0, Godot 4.8)

## Placement v2 (supersedes v1)
Centre (-520,3,-490), 480x400m -> X -760..-280, Z -690..-290. Entirely north of the old terrain's
Z>=-250 extent, so the clamped northern terrain edge (below -9.14m) and the ~30m-high west edge at
z=-170 from v1 cannot bury or block it. City land is a fully independent solid foundation; expansion
code never reads Terrain.land / Terrain.height_at.

## Foundation query (use this in the city, not World.terrain)
```gdscript
MuseCityConfig.foundation_height_at(x, z) -> float  # 3.0 on island, SEA_LEVEL (-2.6) elsewhere
MuseCityConfig.is_city_solid(x, z) -> bool
```
Recommended World glue (explicit patch, do not assume class_name tricks):
- In `World.height_at(x,z)`-style queries and swim/bed checks, FIRST test `MuseCityConfig.is_city_solid(x,z)`
  and return the foundation height / treat bed as solid land there. This prevents accidental swim state
  and sea-monster PREY triggers on city land and on the bridge corridor.
- Deep.water / bed: add a safe mask rectangle for the island (X -760..-280, Z -690..-290) plus the bridge
  corridor polyline (25.4,-65) -> (30,-280) -> (-280,-290) with 10m half-width: inside the mask, water depth
  is treated as 0 and monster triggers are suppressed. Outside the mask the original ocean shader and
  Deep.water behaviour are unchanged.
- HOMES: do not add the city to HOMES/home respawn lists unless intentionally changing spawn logic; `Human.put` to a city pad or
  roof is already safe because foundation collision is layer 1.

## Bridge corridor (built by MuseBridge, no host work needed)
Promenade north end (25.4,0,-65) join slab -> graded leg x~=30, z -63..-280 (deck y 1.2 -> 4.2, ~1.4%
grade, piers to the sea bed) -> west leg z~=-285, x 30..-268 at y 4.2 -> 12m ramp down to island DECK_Y
3.0, flush at the NE entrance (-280,-290). Decks and both rails are layer-1 solids; centre dashes are
visual only. Ground under the corridor falls to -14m by z=-250, so the supported deck (y 3-5) is the
only safe crossing - that is intentional and railed.

## Aircraft state release - REQUIRED explicit glue (never assumed)
Existing main must call `heli.release_player(player)` in ALL of these places:
1. `Main._offer` / `Main._use` when a seated player uses anything else or is re-offered.
2. Every `Human.put(...)` call site for a player who may be seated (rescue, respawn, teleport, elevator
   is fine - the elevator itself is only usable on foot).
3. Duo disconnect / player drop / character reset.
4. Before setting any other Human state (SWIM, DRIVE, HELM, MOUNT, SLIDE, NAP). Never set PREY from air.
On entering (helicopter `use(h)` wrapper in Main): `h.tongue.let_go()` if attached, clear MOUNT/SLIDE
targets, set `h.last_safe` to the pad, set state to the new HELICOPTER value appended at the END of the
State enum (never insert mid-enum - old saves keep their meaning), store `h.helicopter = heli`.
On exit (landed only, or after crash respawn): `h.put(heli.exit_position(), h.heading)`,
`h.reset_physics_interpolation()`, state back to WALK, `h.helicopter = null`, then `heli.release_player(p)`.
Pilot exit promotes the passenger automatically inside release_player; the other player's inputs are
never read by a helicopter they do not pilot (inputs arrive only via held_fn/steer_fn keyed by player).

## Per-player UI / camera / controls
- HUD: MuseCityMissions emits `hud_updated(player, text)` and `mission_completed(player, id, reward)`.
  Draw one HUD label per split-screen viewport keyed by player. Unlocks are wearable names; apply via
  your existing wearable system in the mission_completed handler, or show as badges.
- Controls (per player, via Human.held/steer, never global Input in the module): ascend = jump,
  descend = flop, steer = steer(), exit = use (landed only), yaw is vehicle-stabilised.
- Camera: while HELICOPTER, follow `heli.seat_transform(player)`; restore the player's camera on exit.

## Missions wiring (already wired in-module)
Landing School / Air Mail advance from the helicopter `landed_on_pad` signal via
`missions.connect_helicopter(heli)`. Scavenger tokens are Area3D triggers (mask 2|8) with
body_entered -> player lookup. Elevators are group `usable` with can_use/use_text/use, so the existing
`Main._find_use` prompt finds them unchanged.

## Persistence
`missions.save_data()` -> {progress, unlocks}; store under a NEW save key `muse_city`. Missing key =
empty defaults (backward compatible). No existing save fields are read or written.

## Performance budget (enforced in code, asserted in tests)
Real OmniLights: <=14 street lamps (every 6th lamp) + 1 per helipad (energy 0 by day; drive from
`world.mood.lamp_power` if you want night lighting). Window detail is texture + bands + fins, not
per-window meshes. Lane dashes and bulk trees use MultiMesh. Buildings are chunked by 60m blocks with
visibility-friendly shared materials. Do not lower global rendering quality for this expansion.

## API verification notes (Godot 4.8)
- Environment tonemapper enum is `Environment.TONE_MAPPER_ACES` (v1's TONE_MAP_ACES was wrong - fixed).
- All Variant-prone locals are explicitly typed; absf/clampf/minf used instead of untyped abs/clamp.
- Tests are a scene-based runner (test_runner.tscn) that quits with an exit code - no SceneTree._init.
