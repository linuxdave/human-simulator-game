# V17 Adapter - exact glue snippets (v3)

## Human state: append HELICOPTER AFTER PREY (enum order is save data - never insert mid-enum)
```gdscript
enum State { WALK, RIDE, SWIM, FLOP, DRIVE, HELM, MOUNT, SLIDE, BEHIND, NAP, PREY, HELICOPTER }
var helicopter: MuseHelicopter = null
```

## Actor host for the real game (subclass the generic contract; module code never names Human)
```gdscript
class V17ActorHost extends MuseActorHost:
    func _init() -> void:
        held_fn = func(actor, a): return actor.held(a)          # real Human.held(action)
        pressed_fn = func(actor, a): return actor.pressed(a)
        steer3_fn = func(actor): return actor.steer()           # Vector3 world-space - NO cast, NO Vector2
        state_fn = func(actor): return "HELICOPTER" if actor.state == Human.State.HELICOPTER else ("WALK" if actor.state == Human.State.WALK else "OTHER")
        tongue_release_fn = func(actor): if actor.tongue != null: actor.tongue.let_go()
        seat_fn = func(actor, t):
            actor.helicopter_seated(t)  # see below
        unseat_fn = func(actor, pos):
            actor.state = Human.State.WALK
            actor.helicopter = null
            actor.put(pos, actor.heading)   # put() itself also releases (defence in depth)
```

## Human additions
```gdscript
# In Human._physics_process match: HELICOPTER: pass  # vehicle seats us; no gravity, no swim checks
func helicopter_seated(t: Transform3D) -> void:
    state = State.HELICOPTER
    collision_layer = 0
    set_collision_disabled(true)        # your existing helper / shape disabled flag
    global_transform = t
    velocity = Vector3.ZERO
    reset_physics_interpolation()
# In Human.put(spawn, heading) - FIRST LINE, before anything else:
    if helicopter != null: helicopter.release_actor(self)
# rescue() already goes through put() in V17 - if yours does not, add the same release line there.
```

## Main glue
```gdscript
# _offer: when a seated player is offered anything, or presses use on another usable:
    if h.helicopter != null and target != h.helicopter: h.helicopter.release_actor(h)
# _use for helicopters is just the group-'usable' protocol: can_use(h) (<=3m, WALK, PARKED/landed),
# use_text(), use(h). On successful board: h.helicopter = heli (seat_fn sets state on first seat frame,
# but set the ref immediately in _use so put() can release).
# Duo.stop() and Duo.beside() / guest disconnect:
    for h in Human.all:  # Human.all contains ONLY active humans
        if h.helicopter != null: h.helicopter.release_actor(h)
```

## Duo.LEASH = 75m exemption (proposed, safe)
The leash teleports the guest after 1.2s beyond 75m - that would yank a passenger/pilot mid-flight and
must never spawn anyone airborne. Patch the leash check:
```gdscript
# In Duo leash evaluation, skip the teleport when EITHER human is in a helicopter,
# or when both are in the city safe area (is_safe_land for both positions):
if a.helicopter != null or b.helicopter != null: leash_timer = 0.0; return
if MuseCityConfig.is_safe_land(a.global_position.x, a.global_position.z) and MuseCityConfig.is_safe_land(b.global_position.x, b.global_position.z):
    leash_timer = 0.0; return   # independent exploration: one in city, one in old region is also
                                # covered by the helicopter clause while flying; on foot across the
                                # bridge they re-enter leash range naturally via the corridor.
# If a leash teleport MUST happen for a human whose partner is flying: target the NEAREST PAD ground
# position (heli.home_pad or missions pad list), never the partner's airborne position.
```
Altitude: Belly.LOW = 600 in V17, helicopter MAX_ALT = 280 - no conflict.

## Missions -> real cosmetics (do NOT write saves from the module)
```gdscript
missions.mission_completed.connect(func(player, mission_id, reward_name):
    var cosmetic_id = {"Cap - Rotor Rookie": "cap_rotor_rookie", "Jacket - Air Mail": "jacket_air_mail", "Cap - Skyline Scout": "cap_skyline_scout"}[reward_name]
    Main.give(player, cosmetic_id)   # your existing give path owns persistence
)
# Module persistence is only missions.save_data() under the NEW save key "muse_city".
```

## Foundation / monster safety (recap)
City land: `MuseCityConfig.foundation_height_at` (city rect only). Bridge: `MuseCityConfig.is_bridge_safe`
(polyline <=8m) - feed BOTH into Deep.water/bed suppression; never use the city foundation for the bridge.
