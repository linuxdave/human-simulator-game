class_name MuseCityConfig
extends RefCounted
## v2 PLACEMENT (corrected after V17 terrain inspection):
## Centre (-520,3,-490): X -760..-280, Z -690..-290 - entirely north of main terrain Z>=-250,
## so the old terrain's clamped northern edge (below -9.14m) cannot bury the city.
## City land is a fully independent solid foundation - never reads Terrain.land / Terrain.height_at.
const CENTER := Vector3(-520.0, 3.0, -490.0)
const SIZE := Vector2(480.0, 400.0)
const SEA_LEVEL := -2.6
const DECK_Y := 3.0
const CITY_VERSION := "3.1.0"
# Bridge corridor: promenade north end (25.4,0,-65) -> graded road x~=30, z -63..-280 -> west at z~=-285 -> NE entrance (-280,-290)
const PROMENADE := Vector3(25.4, 0.0, -65.0)
const CORRIDOR_X := 30.0
const CORRIDOR_TURN_Z := -285.0
const ENTRANCE := Vector3(-280.0, 3.0, -290.0)
const BRIDGE_DECK_Y := 4.2
static func in_bounds(p: Vector3, margin: float = 0.0) -> bool:
    var dx: float = absf(p.x - CENTER.x)
    var dz: float = absf(p.z - CENTER.z)
    return dx <= SIZE.x * 0.5 - margin and dz <= SIZE.y * 0.5 - margin
static func clamp_to_island(p: Vector3) -> Vector3:
    var q := p
    q.x = clampf(p.x, CENTER.x - SIZE.x * 0.5 + 2.0, CENTER.x + SIZE.x * 0.5 - 2.0)
    q.z = clampf(p.z, CENTER.z - SIZE.y * 0.5 + 2.0, CENTER.z + SIZE.y * 0.5 - 2.0)
    return q
## Foundation query for integration: use THIS instead of World.terrain.height_at() inside the city.
static func foundation_height_at(x: float, z: float) -> float:
    if in_bounds(Vector3(x, 0.0, z), 0.0):
        return DECK_Y
    return SEA_LEVEL
static func is_city_solid(x: float, z: float) -> bool:
    return in_bounds(Vector3(x, 0.0, z), 0.0)
## Bridge safe mask - SEPARATE from city foundation. Use for Deep.water / sea-monster suppression
## along the corridor only; foundation_height_at must NOT be used for the bridge (it is not city land).
static func is_bridge_safe(x: float, z: float) -> bool:
    return MuseBridge.distance_to_path(Vector3(x, 0.0, z)) <= 8.0 or (x >= 25.0 and x <= 63.0 and z >= -77.0 and z <= -53.0)
static func is_safe_land(x: float, z: float) -> bool:
    return is_city_solid(x, z) or is_bridge_safe(x, z)
