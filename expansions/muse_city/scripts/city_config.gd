class_name MuseCityConfig
extends RefCounted
## Where New Nibbling lies, and what of it is land. Its island is no box any more: the survey (tools/city_dress/survey.py) has measured for every metre how far it is to the kerb, to the line of the houses and to the sea,
## and whoever wants to know anything about a spot asks here. The city still stands on a quay of its own: Terrain.land and Terrain.height_at know nothing of it.
const CENTER := Vector3(-520.0, 3.0, -490.0)
const SIZE := Vector2(560.0, 480.0)        # the box round all of it, islets and jetties too
const SEA_LEVEL := -2.6
const DECK_Y := 3.0
const STREET_Y := 3.31        # what cars drive on
const WALK_Y := 3.39        # what people walk on
const CITY_VERSION := "4.0.0"
# The way there: promenade north end (25.4,0,-65) -> x~=30, z -63..-280 -> west at z~=-285 -> Bridge Street (-284,-296)
const PROMENADE := Vector3(25.4, 0.0, -65.0)
const CORRIDOR_X := 30.0
const CORRIDOR_TURN_Z := -285.0
const ENTRANCE := Vector3(-280.0, 3.0, -293.0)
const BRIDGE_DECK_Y := 4.2
enum { KERB, WALL, SHORE }        # to the kerb: more than nothing on a pavement. To the line of the houses: more than nothing behind it. To the sea: more than nothing on land
const FROM := Vector2(-820.0, -752.0)        # the corner of the measured map, a metre from point to point
static var _map := PackedByteArray()
static var _wide := 0
static var _high := 0


static func forget() -> void: _map = PackedByteArray()


## So many metres; -300 where nothing has been measured.
static func field(which: int, x: float, z: float) -> float:
    if _map.is_empty():
        _map = FileAccess.get_file_as_bytes("res://data/city_dress/fields.i16"); _wide = _map.decode_s32(0); _high = _map.decode_s32(4)
    var u: float = x - FROM.x; var v: float = z - FROM.y
    if u < 0.0 or v < 0.0 or u >= _wide - 1.001 or v >= _high - 1.001: return -300.0
    var i := int(u); var j := int(v); var at := 8 + 2 * ((which * _high + j) * _wide + i); u -= i; v -= j
    return ((_map.decode_s16(at) * (1.0 - u) + _map.decode_s16(at + 2) * u) * (1.0 - v) + (_map.decode_s16(at + 2 * _wide) * (1.0 - u) + _map.decode_s16(at + 2 * _wide + 2) * u) * v) * 0.01
static func kerb(p: Vector3) -> float: return field(KERB, p.x, p.z)
static func wall(p: Vector3) -> float: return field(WALL, p.x, p.z)
static func shore(p: Vector3) -> float: return field(SHORE, p.x, p.z)
## Which way it gets more, on the level.
static func uphill(which: int, p: Vector3) -> Vector3:
    var g := Vector3(field(which, p.x + 1.0, p.z) - field(which, p.x - 1.0, p.z), 0.0, field(which, p.x, p.z + 1.0) - field(which, p.x, p.z - 1.0))
    return g.normalized() if g.length_squared() > 1e-6 else Vector3.ZERO
## The nearest spot from there where a field has at least so much.
static func climb(which: int, p: Vector3, least: float) -> Vector3:
    var q := p
    for n in 60:
        var f := field(which, q.x, q.z)
        if f >= least: break
        var d := uphill(which, q)
        if d == Vector3.ZERO: d = (CENTER - q); d.y = 0.0; d = d.normalized()
        q += d * clampf(least - f + 0.02, 0.05, 12.0)
    return q


## Where a lift ends or a helicopter lands, up on the roofs too: from there one gets down again. Before the gate of a lift one stands a metre higher than on the roof.
static var landings: Array[Vector3] = []
static func landing(p: Vector3) -> bool: return landings.any(func(q: Vector3) -> bool: return absf(q.y - p.y) < 1.3 and Vector2(q.x - p.x, q.z - p.z).length() < 16.0)
## In a yard behind the houses, or up on one of them where neither lift nor helicopter goes: there one has not got away yet, however far one has come. See WayOut.
static func behind_houses(p: Vector3) -> bool: return field(WALL, p.x, p.z) > 0.5 and field(SHORE, p.x, p.z) > 0.0 and DressPark.inside(p.x, p.z) <= 0.0 and (p.y < 6.0 or not landing(p))


static func in_bounds(p: Vector3, margin: float = 0.0) -> bool: return field(SHORE, p.x, p.z) >= margin
static func clamp_to_island(p: Vector3) -> Vector3: return climb(SHORE, p, 2.0)
## What one walks on there: the hills of the park, the lawns on the squares and along the shore, or the pavement.
static func ground(x: float, z: float) -> float: return DressPark.height(x, z) if DressPark.inside(x, z) > 0.0 else DressGreens.height(x, z)
## Foundation query for integration: use THIS instead of World.terrain.height_at() inside the city.
static func foundation_height_at(x: float, z: float) -> float: return DECK_Y if field(SHORE, x, z) >= 0.0 else SEA_LEVEL
static func is_city_solid(x: float, z: float) -> bool: return field(SHORE, x, z) >= 0.0
## Bridge safe mask - SEPARATE from city foundation. Use for Deep.water / sea-monster suppression
## along the corridor only; foundation_height_at must NOT be used for the bridge (it is not city land).
static func is_bridge_safe(x: float, z: float) -> bool:
    return MuseBridge.distance_to_path(Vector3(x, 0.0, z)) <= 8.0 or (x >= 25.0 and x <= 63.0 and z >= -77.0 and z <= -53.0)
static func is_safe_land(x: float, z: float) -> bool: return is_city_solid(x, z) or is_bridge_safe(x, z) or on_jetty(x, z)
## The four round platforms out in the water, with the gangways to them.
static func on_jetty(x: float, z: float) -> bool:
    var p := Vector2(x, z)
    for q: Dictionary in MuseCityPlan.read().piers:
        var at := Vector2(q.at[0], q.at[1]); var from := Vector2(q.from[0], q.from[1])
        if p.distance_squared_to(at) < 144.0 or Geometry2D.get_closest_point_to_segment(p, from, at).distance_squared_to(p) < 4.0: return true
    return false
