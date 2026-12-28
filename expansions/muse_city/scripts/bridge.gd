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
const Quay := preload("res://expansions/muse_city/scripts/quay.gd")

## The left (-1, west and south) or right (+1, east and north) edge of the deck at one point of the path, `half` metres out.
static func edge(i: int, side: float, half: float = WIDTH * 0.5) -> Vector3:
    if i == PATH.size() - 1: return PATH[i] + Vector3(0.0, 0.0, -side * half)      # the last one lies square on the quay
    var u: Vector3 = PATH[i + 1] - PATH[i] if i == 0 else PATH[i] - PATH[i - 1]
    var v: Vector3 = PATH[i + 1] - PATH[i]
    u.y = 0.0; v.y = 0.0; u = u.normalized(); v = v.normalized()
    var n := Vector3(-(u.z + v.z), 0.0, u.x + v.x).normalized()
    return PATH[i] + n * side * half / maxf(n.dot(Vector3(-u.z, 0.0, u.x)), 0.5)

## A slab with these four corners on top, in the order left, right, right, left. In a bend they do not lie in one plane, so it is solid as the same two triangles that are drawn.
static func slab(parent: Node3D, top: Array[Vector3], thick: float, material: Material) -> void:
    var down := Vector3(0.0, -thick, 0.0)
    var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_material(material)
    var faces: Array = [[top[0], top[1], top[2], top[3]], [top[3] + down, top[2] + down, top[1] + down, top[0] + down]]
    for k in 4: faces.append([top[k] + down, top[(k + 1) % 4] + down, top[(k + 1) % 4], top[k]])
    for q: Array in faces:
        var normal: Vector3 = ((q[1] as Vector3) - q[0]).cross((q[2] as Vector3) - q[0]).normalized()
        for k: int in [0, 2, 1, 0, 3, 2]:
            st.set_normal(normal); st.set_uv(Vector2(q[k].x, q[k].z) * 0.1); st.add_vertex(q[k])
    st.generate_tangents()
    var body := StaticBody3D.new(); body.collision_layer = 1; body.collision_mask = 0; parent.add_child(body)
    for half: Array in [[top[0], top[1], top[2]], [top[0], top[2], top[3]]]:
        var points := PackedVector3Array()
        for t: Vector3 in half: points.append(t); points.append(t + down)
        var hull := ConvexPolygonShape3D.new(); hull.points = points
        var shape := CollisionShape3D.new(); shape.shape = hull; body.add_child(shape)
    var mesh := MeshInstance3D.new(); mesh.mesh = st.commit(); body.add_child(mesh)

static func build(parent: Node3D) -> void:
    var deck_mat: Material = MuseMaterialFactory.asphalt()
    for i in range(PATH.size() - 1):
        var a: Vector3 = PATH[i]
        var b: Vector3 = PATH[i + 1]
        var dir: Vector3 = b - a
        var length: float = dir.length()
        var mid: Vector3 = (a + b) * 0.5
        # In two halves, so that the line down the middle is an edge of both and the paint on it lies flat, in the bends as well.
        slab(parent, [edge(i, -1.0), a, b, edge(i + 1, -1.0)] as Array[Vector3], THICK, deck_mat)
        slab(parent, [a, edge(i, 1.0), edge(i + 1, 1.0), b] as Array[Vector3], THICK, deck_mat)
        var dash: MeshInstance3D = MuseMeshFactory.box(Vector3(length * 0.5, 0.05, 0.28), MuseMaterialFactory.mat("lanemark", Color(0.95, 0.85, 0.3), 0.7))
        dash.position = mid + Vector3(0.0, 0.01, 0.0)
        dash.rotation.y = atan2(dir.x, dir.z) + PI * 0.5
        dash.rotation.z = -atan2(dir.y, Vector2(dir.x, dir.z).length())
        parent.add_child(dash)
        for side: float in [-1.0, 1.0]:
            _rail(parent, i, side)
        if i % 2 == 0:
            var pier_top: float = mid.y - 0.57
            var pier_bottom: float = -16.5
            MuseMeshFactory.solid_box(parent, Vector3(2.6, pier_top - pier_bottom, 9.0), Vector3(mid.x, (pier_top + pier_bottom) * 0.5, mid.z), MuseMaterialFactory.quay())
    MuseStreetFurniture.street_sign(parent, Vector3(35.0, 0.07, -70.0), "bridge")      # beside the first span, past the lamp at the corner of the promenade

## A steel parapet beside one span, from where the ground of the old town falls away to where the quay begins.
static func _rail(parent: Node3D, i: int, side: float) -> void:
    var from: Vector3 = edge(i, side, WIDTH * 0.5 + 0.35)
    var to: Vector3 = edge(i + 1, side, WIDTH * 0.5 + 0.35)
    if i == 0: from = from.lerp(to, inverse_lerp(from.z, to.z, -70.0 if side < 0.0 else -78.6))
    if i == PATH.size() - 2: to = from.lerp(to, inverse_lerp(from.x, to.x, -283.4 if side < 0.0 else -280.2))
    var d: Vector3 = to - from
    var rail := Node3D.new()
    rail.position = (from + to) * 0.5
    rail.rotation.y = atan2(d.x, d.z) + PI * 0.5
    rail.rotation.z = -atan2(d.y, Vector2(d.x, d.z).length())
    parent.add_child(rail)
    var long: float = d.length() + 0.12
    if not i in Quay.PIERS:
        MuseMeshFactory.solid_box(rail, Vector3(long, 1.5, 0.18), Vector3(0.0, 0.47, 0.0), MuseMaterialFactory.metal(1))
        return
    var part: float = (long - Quay.GAP) * 0.5
    for m: float in [-1.0, 1.0]:
        MuseMeshFactory.solid_box(rail, Vector3(part, 1.5, 0.18), Vector3(m * (Quay.GAP + part) * 0.5, 0.47, 0.0), MuseMaterialFactory.metal(1))
    MuseMeshFactory.solid_box(rail, Vector3(Quay.GAP, 0.52, 0.18), Vector3(0.0, -0.02, 0.0), _step_over())

## What marks a way down to the water: people step over it, a car stays on the road.
static func _step_over() -> Material:
    return MuseMaterialFactory.mat("quay_edge", Color(0.98, 0.80, 0.16), 0.6, 0.0, 0.12)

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
