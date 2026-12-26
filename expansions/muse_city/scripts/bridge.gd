class_name MuseBridge
extends RefCounted
## v3 corridor: ONE continuous polyline from the promenade pavement to the island entrance.
## - Flush: first point IS the pavement (25.4, 0.1, -65); deck tops form a continuous ramp, no step slab.
## - Curve, not a right angle: the west turn is a 5-point arc.
## - Rails sit OUTSIDE the deck edges (+-6.3m on a 12m deck) on posts, so they can never block
##   travel across the deck or across inside corners. No rails at all on the first/last 8m (town join / city entry).
## - Every segment is a layer-1 solid; piers every ~35m.
const PATH: Array[Vector3] = [
    Vector3(25.4, 0.1, -65.0), Vector3(29.0, 0.55, -105.0), Vector3(30.0, 1.2, -160.0),
    Vector3(30.0, 2.0, -215.0), Vector3(29.0, 2.9, -255.0), Vector3(22.0, 3.6, -276.0),
    Vector3(2.0, 4.05, -285.0), Vector3(-45.0, 4.2, -289.0), Vector3(-120.0, 4.2, -290.0),
    Vector3(-195.0, 4.05, -290.0), Vector3(-248.0, 3.55, -290.0), Vector3(-272.0, 3.12, -290.0),
    Vector3(-290.0, 3.02, -298.0)]
const WIDTH: float = 12.0
static func build(parent: Node3D) -> void:
    var deck_mat: Material = MuseMaterialFactory.asphalt()
    var rail_mat: Material = MuseMaterialFactory.metal(1)
    var total: float = 0.0
    for i in range(PATH.size() - 1):
        var a: Vector3 = PATH[i]
        var b: Vector3 = PATH[i + 1]
        var dir: Vector3 = b - a
        var length: float = dir.length()
        total += length
        var mid: Vector3 = (a + b) * 0.5
        var holder := Node3D.new()
        holder.position = mid - Vector3(0.0, 0.28, 0.0)
        holder.rotation.y = atan2(dir.x, dir.z) + PI * 0.5
        holder.rotation.z = -atan2(dir.y, Vector2(dir.x, dir.z).length())
        parent.add_child(holder)
        MuseMeshFactory.solid_box(holder, Vector3(length + 0.5, 0.55, WIDTH), Vector3.ZERO, deck_mat)
        var dash: MeshInstance3D = MuseMeshFactory.box(Vector3(length * 0.5, 0.05, 0.28), MuseMaterialFactory.mat("lanemark", Color(0.95, 0.85, 0.3), 0.7))
        dash.position = Vector3(0.0, 0.3, 0.0)
        holder.add_child(dash)
        var no_rail: bool = i == 0 or i >= PATH.size() - 3
        if not no_rail:
            for side in [-1.0, 1.0]:
                var rail: MeshInstance3D = MuseMeshFactory.box(Vector3(length + 0.3, 0.14, 0.14), rail_mat)
                rail.position = Vector3(0.0, 1.35, side * (WIDTH * 0.5 + 0.35))
                holder.add_child(rail)
                var rail2: MeshInstance3D = MuseMeshFactory.box(Vector3(length + 0.3, 0.1, 0.1), rail_mat)
                rail2.position = Vector3(0.0, 0.75, side * (WIDTH * 0.5 + 0.35))
                holder.add_child(rail2)
                # Rail collision is a thin solid OUTSIDE the deck edge - guards falls, never blocks the deck
                MuseMeshFactory.solid_box(holder, Vector3(length + 0.3, 1.5, 0.18), Vector3(0.0, 0.75, side * (WIDTH * 0.5 + 0.35)), rail_mat)
                for px in [-length * 0.32, length * 0.32]:
                    var post: MeshInstance3D = MuseMeshFactory.cyl(0.07, 1.4, rail_mat, 8)
                    post.position = Vector3(px, 0.7, side * (WIDTH * 0.5 + 0.35))
                    holder.add_child(post)
        if i % 2 == 0:
            var pier_top: float = mid.y - 0.57
            var pier_bottom: float = -16.5
            MuseMeshFactory.solid_box(parent, Vector3(2.6, pier_top - pier_bottom, 9.0), Vector3(mid.x, (pier_top + pier_bottom) * 0.5, mid.z), MuseMaterialFactory.quay())
    MuseStreetFurniture.street_sign(parent, Vector3(16.0, 0.1, -72.0), "MUSE CITY BRIDGE")
static func distance_to_path(p: Vector3) -> float:
    var best: float = 1.0e9
    for i in range(PATH.size() - 1):
        var a: Vector3 = PATH[i]; var b: Vector3 = PATH[i + 1]
        var ab: Vector3 = b - a
        var tt: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
        var closest: Vector3 = a + ab * tt
        best = minf(best, Vector2(p.x - closest.x, p.z - closest.z).length())
    return best
static func deck_height_at(p: Vector3) -> float:
    # Deck TOP height along the corridor (for tests / safe spawning)
    var best: float = 1.0e9; var h: float = 0.0
    for i in range(PATH.size() - 1):
        var a: Vector3 = PATH[i]; var b: Vector3 = PATH[i + 1]
        var ab: Vector3 = b - a
        var tt: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
        var closest: Vector3 = a + ab * tt
        var d: float = Vector2(p.x - closest.x, p.z - closest.z).length()
        if d < best: best = d; h = lerpf(a.y, b.y, tt)
    return h
