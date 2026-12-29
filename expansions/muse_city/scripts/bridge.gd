class_name MuseBridge
extends RefCounted
## v4 corridor: ONE continuous polyline from the promenade pavement to the city's quay.
## - Flush: first point IS the pavement (25.4, 0.1, -65); deck tops form a continuous ramp, no step slab.
## - Curve, not a right angle: the west turn is a 5-point arc. The spans are mitred there: neighbours share one edge, so a
##   bend has neither open water in it nor a lip across a lane.
## - Rails sit OUTSIDE the deck edges, so they can never block travel across the deck. They run wherever there is water beside
##   it: from the beach and the helipad of the old town right up to the quay.
## - Every segment is a layer-1 solid; piers every ~35m. Steps lead up from the water at those in deep water (see quay.gd): the rail
##   is open there, with a yellow kerb across that people step over and cars do not.
## - Its last span lies on the quay, level with the asphalt of Bridge Street (DressGround), which leads on to the roundabout.
const PATH: Array[Vector3] = [
    Vector3(25.4, 0.1, -65.0), Vector3(29.0, 0.55, -105.0), Vector3(30.0, 1.2, -160.0),
    Vector3(30.0, 2.0, -215.0), Vector3(29.0, 2.9, -255.0), Vector3(22.0, 3.6, -276.0),
    Vector3(2.0, 4.05, -285.0), Vector3(-45.0, 4.2, -289.0), Vector3(-120.0, 4.2, -290.0),
    Vector3(-195.0, 4.05, -290.0), Vector3(-248.0, 3.55, -290.0), Vector3(-266.0, 3.40, -293.0),
    Vector3(-284.0, 3.26, -296.0)]
const WIDTH: float = 12.0
const THICK: float = 0.55
const DRAW: int = 7               # this span has two leaves that go up for ships (expansions/drive/scripts/drawbridge.gd),
const LEAF: float = 14.0          # so long each of them, from its hinge to the middle
const Quay := preload("res://expansions/muse_city/scripts/quay.gd")

## The left (-1, west and south) or right (+1, east and north) edge of the deck at one point of the path, `half` metres out.
static func edge(i: int, side: float, half: float = WIDTH * 0.5) -> Vector3:
    if i == PATH.size() - 1: return PATH[i] + Vector3(0.0, 0.0, -side * half)      # the last one lies square on the quay
    var u: Vector3 = PATH[i + 1] - PATH[i] if i == 0 else PATH[i] - PATH[i - 1]
    var v: Vector3 = PATH[i + 1] - PATH[i]
    u.y = 0.0; v.y = 0.0; u = u.normalized(); v = v.normalized()
    var n := Vector3(-(u.z + v.z), 0.0, u.x + v.x).normalized()
    return PATH[i] + n * side * half / maxf(n.dot(Vector3(-u.z, 0.0, u.x)), 0.5)

## A slab with these four corners on top, in the order left, right, right, left. In a bend they do not lie in one plane, so it is solid as two triangles; what is drawn there lies on the same two (tools/drive/dress.py).
static func slab(parent: Node3D, top: Array[Vector3], thick: float = THICK) -> StaticBody3D:
    var down := Vector3(0.0, -thick, 0.0)
    var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; parent.add_child(body)
    for half: Array in [[top[0], top[1], top[2]], [top[0], top[2], top[3]]]:
        var points := PackedVector3Array()
        for t: Vector3 in half: points.append(t); points.append(t + down)
        var hull := ConvexPolygonShape3D.new(); hull.points = points
        var shape := CollisionShape3D.new(); shape.shape = hull; body.add_child(shape)
    return body

## Only what is solid. What one sees of it - road, railings, girders, piers, lamps, and the leaves of the span that opens - is the work of expansions/drive.
static func build(parent: Node3D) -> void:
    for i in range(PATH.size() - 1):
        var a: Vector3 = PATH[i]
        var b: Vector3 = PATH[i + 1]
        var mid: Vector3 = (a + b) * 0.5
        # In two halves, so that the line down the middle is an edge of both and the paint on it lies flat, in the bends as well.
        var whole: Array[StaticBody3D] = [slab(parent, [edge(i, -1.0), a, b, edge(i + 1, -1.0)] as Array[Vector3]), slab(parent, [a, edge(i, 1.0), edge(i + 1, 1.0), b] as Array[Vector3])]
        for side: float in [-1.0, 1.0]: whole.append_array(_rail(parent, i, side))
        if i == DRAW: _two_ends(parent, i, whole)
        if i % 2 == 0:
            var pier_top: float = mid.y - 0.57
            var pier_bottom: float = -16.5
            _solid(parent, Vector3(2.6, pier_top - pier_bottom, 9.0), Vector3(mid.x, (pier_top + pier_bottom) * 0.5, mid.z))
    MuseStreetFurniture.street_sign(parent, Vector3(35.0, 0.07, -70.0), "bridge")      # beside the first span, past the lamp at the corner of the promenade

static func _solid(parent: Node3D, size: Vector3, at: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; body.position = at; parent.add_child(body)
    var box := BoxShape3D.new(); box.size = size
    var shape := CollisionShape3D.new(); shape.shape = box; body.add_child(shape)
    return body

## The span that opens is solid in one piece while it is shut, like every other. For the time it is open it lies there a second time without its middle: the leaves are solid themselves (Drawbridge).
static func _two_ends(parent: Node3D, i: int, whole: Array[StaticBody3D]) -> void:
    var ends: Array[StaticBody3D] = []
    var cut: float = LEAF / PATH[i].distance_to(PATH[i + 1])
    for f: Vector2 in [Vector2(0.0, 0.5 - cut), Vector2(0.5 + cut, 1.0)]:
        for side: float in [-1.0, 1.0]:
            var q: Array[Vector3] = []
            for k: Vector2 in [Vector2(0.0, f.x), Vector2(side, f.x), Vector2(side, f.y), Vector2(0.0, f.y)]: q.append(PATH[i].lerp(PATH[i + 1], k.y) if k.x == 0.0 else edge(i, k.x).lerp(edge(i + 1, k.x), k.y))
            if side < 0.0: q = [q[1], q[0], q[3], q[2]]
            ends.append(slab(parent, q)); ends.append_array(_rail(parent, i, side, f.x, f.y))
    for b in ends: b.collision_layer = 0
    draw = { "shut": whole, "open": ends }
static var draw := {}

## A steel parapet beside one span or a part of it, from where the ground of the old town falls away to where the quay begins.
static func _rail(parent: Node3D, i: int, side: float, part_from: float = 0.0, part_to: float = 1.0) -> Array[StaticBody3D]:
    var from: Vector3 = edge(i, side, WIDTH * 0.5 + 0.35)
    var to: Vector3 = edge(i + 1, side, WIDTH * 0.5 + 0.35)
    if i == 0: from = from.lerp(to, inverse_lerp(from.z, to.z, -70.0 if side < 0.0 else -78.6))
    if i == PATH.size() - 2: to = from.lerp(to, inverse_lerp(from.x, to.x, -283.4 if side < 0.0 else -280.2))
    var whole: Array = [from, to]; from = (whole[0] as Vector3).lerp(whole[1], part_from); to = (whole[0] as Vector3).lerp(whole[1], part_to)
    var d: Vector3 = to - from
    var rail := Node3D.new()
    rail.position = (from + to) * 0.5
    rail.rotation.y = atan2(d.x, d.z) + PI * 0.5
    rail.rotation.z = -atan2(d.y, Vector2(d.x, d.z).length())
    parent.add_child(rail)
    var long: float = d.length() + 0.12
    if not i in Quay.PIERS: return [_solid(rail, Vector3(long, 1.5, 0.18), Vector3(0.0, 0.47, 0.0))]
    var part: float = (long - Quay.GAP) * 0.5
    var out: Array[StaticBody3D] = []
    for m: float in [-1.0, 1.0]: out.append(_solid(rail, Vector3(part, 1.5, 0.18), Vector3(m * (Quay.GAP + part) * 0.5, 0.47, 0.0)))
    out.append(_solid(rail, Vector3(Quay.GAP, 0.52, 0.18), Vector3(0.0, -0.02, 0.0)))      # what marks a way down to the water: people step over it, a car stays on the road
    return out

## The point of its centre line that is nearest to a place, seen from above.
static func closest(p: Vector3) -> Vector3:
    var best := PATH[0]
    var least: float = INF
    for i in range(PATH.size() - 1):
        var a: Vector3 = PATH[i]
        var ab: Vector3 = PATH[i + 1] - a
        var t: float = clampf(((p.x - a.x) * ab.x + (p.z - a.z) * ab.z) / (ab.x * ab.x + ab.z * ab.z), 0.0, 1.0)
        var q: Vector3 = a + ab * t
        var d: float = Vector2(p.x - q.x, p.z - q.z).length_squared()
        if d < least:
            least = d
            best = q
    return best
static func distance_to_path(p: Vector3) -> float:
    var q: Vector3 = closest(p)
    return Vector2(p.x - q.x, p.z - q.z).length()
static func deck_height_at(p: Vector3) -> float:
    return closest(p).y
