class_name MuseActorHost
extends RefCounted
## Generic actor host contract. The module NEVER names the game's Human class.
## Host supplies callables; the harness implements them for MockHuman, the V17 adapter
## (docs/V17_ADAPTER.md) implements them for the real Human.
var held_fn: Callable      # (actor, action:String) -> bool
var pressed_fn: Callable   # (actor, action:String) -> bool
var steer3_fn: Callable    # (actor) -> Vector3  WORLD-SPACE wish direction, length<=1 (matches real Human.steer())
var state_fn: Callable     # (actor) -> String  e.g. "WALK","HELICOPTER","SWIM"
var seat_fn: Callable      # (actor, seat_global_transform:Transform3D) -> void  (also disables actor collision)
var unseat_fn: Callable    # (actor, exit_global_pos:Vector3) -> void  (restores collision, put(), reset interpolation)
var tongue_release_fn: Callable  # (actor) -> void
func held(actor: Object, a: String) -> bool: return held_fn.is_valid() and bool(held_fn.call(actor, a))
func pressed(actor: Object, a: String) -> bool: return pressed_fn.is_valid() and bool(pressed_fn.call(actor, a))
func steer3(actor: Object) -> Vector3:
    if steer3_fn.is_valid():
        var v: Variant = steer3_fn.call(actor)
        if v is Vector3: return v as Vector3
    return Vector3.ZERO
func actor_state(actor: Object) -> String: return String(state_fn.call(actor)) if state_fn.is_valid() else "WALK"
func seat(actor: Object, t: Transform3D) -> void:
    if seat_fn.is_valid(): seat_fn.call(actor, t)
func unseat(actor: Object, pos: Vector3) -> void:
    if unseat_fn.is_valid(): unseat_fn.call(actor, pos)
func release_tongue(actor: Object) -> void:
    if tongue_release_fn.is_valid(): tongue_release_fn.call(actor)
