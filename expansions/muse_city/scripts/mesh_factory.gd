class_name MuseMeshFactory
extends RefCounted
## Primitive helpers with shared meshes where possible. All meshes are engine primitives or
## simple ArrayMesh prisms - original geometry, no imported copyrighted models.
static func box(size: Vector3, material: Material) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var b := BoxMesh.new()
    b.size = size
    b.material = material
    mi.mesh = b
    return mi
static func cyl(radius: float, height: float, material: Material, segments: int = 20) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var c := CylinderMesh.new()
    c.top_radius = radius
    c.bottom_radius = radius
    c.height = height
    c.radial_segments = segments
    c.material = material
    mi.mesh = c
    return mi
static func sphere(radius: float, material: Material) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var s := SphereMesh.new()
    s.radius = radius
    s.height = radius * 2.0
    s.radial_segments = 20
    s.rings = 12
    s.material = material
    mi.mesh = s
    return mi
## How far an awning falls from the wall to its front edge.
const AWNING_FALL: float = 0.70
const CREAM: Color = Color(0.93, 0.89, 0.80)
## An awning of striped cloth: high at the wall, low over the pavement, with a scalloped edge hanging down in front. It has an underside and two sides, so it is a thing and not a sheet.
## The middle of its slope is at the origin; it runs from the wall at -d/2 to the front at +d/2.
static func prism_awning(w: float, d: float, cloth: Color) -> MeshInstance3D:
    var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var up: float = AWNING_FALL * 0.5
    var many: int = maxi(int(round(w / 0.42)) | 1, 5)                  # an odd number: it begins and ends with the same colour
    var each: float = w / float(many)
    var drop: float = 0.26
    var top := Vector3(0.0, d, AWNING_FALL).normalized()
    var quad := func(a: Vector3, b: Vector3, c: Vector3, e: Vector3, n: Vector3, tint: Color) -> void:
        for v: Vector3 in [a, b, c, a, c, e]: st.set_color(tint); st.set_normal(n); st.set_uv(Vector2(v.x, v.z)); st.add_vertex(v)
    for i in many:
        var x0: float = -w * 0.5 + each * float(i); var x1: float = x0 + each
        var tint: Color = cloth if i % 2 == 0 else CREAM
        quad.call(Vector3(x0, up, -d * 0.5), Vector3(x1, up, -d * 0.5), Vector3(x1, -up, d * 0.5), Vector3(x0, -up, d * 0.5), top, tint)
        # The underside, a little below, and what hangs down in front, rounded at the bottom: seen from outside and from under the awning.
        var low := Vector3(0.0, -0.045, 0.0)
        quad.call(Vector3(x0, -up, d * 0.5) + low, Vector3(x1, -up, d * 0.5) + low, Vector3(x1, up, -d * 0.5) + low, Vector3(x0, up, -d * 0.5) + low, -top, tint.darkened(0.25))
        var rim := PackedVector3Array(); for k in 9: var a: float = PI * float(k) / 8.0; rim.append(Vector3((x0 + x1) * 0.5 - cos(a) * each * 0.5, -up - drop * 0.62 - sin(a) * drop * 0.38, d * 0.5))
        for back in 2:
            var z: float = 0.0 if back == 0 else -0.03
            var n := Vector3(0.0, 0.0, 1.0 if back == 0 else -1.0)
            var shade: Color = tint if back == 0 else tint.darkened(0.25)
            var l := Vector3(x0, -up, d * 0.5 + z); var r := Vector3(x1, -up, d * 0.5 + z)
            for k in 9:
                var p: Vector3 = l if k == 0 else rim[k - 1] + Vector3(0.0, 0.0, z)
                var q: Vector3 = rim[k] + Vector3(0.0, 0.0, z)
                var tri: Array = [r, q, p] if back == 0 else [r, p, q]
                for v: Vector3 in tri: st.set_color(shade); st.set_normal(n); st.set_uv(Vector2(v.x, v.y)); st.add_vertex(v)
    # Two sides of plain cloth, drawn from outside and from inside.
    for side: float in [-1.0, 1.0]:
        var x: float = side * w * 0.5
        var tri: Array[Vector3] = [Vector3(x, up, -d * 0.5), Vector3(x, -up, d * 0.5), Vector3(x, -up, -d * 0.5)]
        for out: float in [1.0, -1.0]:
            var order: Array = [0, 1, 2] if side * out < 0.0 else [0, 2, 1]
            for k: int in order: st.set_color(cloth if out > 0.0 else cloth.darkened(0.25)); st.set_normal(Vector3(side * out, 0.0, 0.0)); st.set_uv(Vector2(tri[k].z, tri[k].y)); st.add_vertex(tri[k] - Vector3(side * 0.01 if out < 0.0 else 0.0, 0.0, 0.0))
    var m := MuseMaterialFactory.mat("awning", Color.WHITE, 0.88); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true
    st.set_material(m)
    var mi := MeshInstance3D.new(); mi.mesh = st.commit(); return mi
static func solid_box(parent: Node, size: Vector3, pos: Vector3, material: Material) -> StaticBody3D:
    var b := StaticBody3D.new()
    b.collision_layer = 1
    b.collision_mask = 0
    var s := CollisionShape3D.new()
    var sh := BoxShape3D.new()
    sh.size = size
    s.shape = sh
    b.add_child(s)
    b.position = pos
    parent.add_child(b)
    var mi: MeshInstance3D = box(size, material)
    b.add_child(mi)
    return b
## A trunk, a post or a drum: round, so that one slides past it.
static func add_post(parent: Node3D, radius: float, height: float, pos: Vector3) -> void:
    var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0
    var s := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = radius; sh.height = height; s.shape = sh
    b.position = pos; b.add_child(s); parent.add_child(b)
static func add_collision(parent: Node3D, size: Vector3, pos: Vector3, layer := 1) -> void:
    var b := StaticBody3D.new()
    b.collision_layer = layer
    b.collision_mask = 0
    var s := CollisionShape3D.new()
    var sh := BoxShape3D.new()
    sh.size = size
    s.shape = sh
    s.position = pos
    b.add_child(s)
    parent.add_child(b)
## A slab that falls from the wall (-Z) to the front (+Z) by `fall`, for whoever jumps against it from below or lands on top.
static func add_slope(parent: Node3D, size: Vector3, pos: Vector3, fall: float) -> void:
    var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0
    var s := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = Vector3(size.x, size.y, sqrt(size.z * size.z + fall * fall)); s.shape = sh
    b.position = pos; b.rotation.x = atan2(fall, size.z); b.add_child(s); parent.add_child(b)
