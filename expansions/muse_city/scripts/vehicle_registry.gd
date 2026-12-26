class_name MuseVehicleRegistry
extends RefCounted
## Single source of truth for actor<->vehicle ownership. Prevents one actor occupying two
## vehicles (even at the same player index on a different craft) and vice versa.
static var _by_actor: Dictionary = {}   # actor instance id -> MuseHelicopter
static var _by_player: Dictionary = {} # player int -> MuseHelicopter
static func claim(actor: Object, player: int, heli: MuseHelicopter) -> bool:
    var aid: int = actor.get_instance_id()
    if _by_actor.has(aid) and (_by_actor[aid] as Object) != heli: return false
    if _by_player.has(player) and (_by_player[player] as Object) != heli: return false
    _by_actor[aid] = heli; _by_player[player] = heli
    return true
static func release(actor: Object, player: int) -> void:
    _by_actor.erase(actor.get_instance_id()); _by_player.erase(player)
static func vehicle_of(actor: Object) -> MuseHelicopter:
    var v: Variant = _by_actor.get(actor.get_instance_id(), null)
    return v as MuseHelicopter if v != null else null
static func clear_all() -> void: _by_actor.clear(); _by_player.clear()
