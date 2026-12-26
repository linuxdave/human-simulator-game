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
static func prism_awning(w: float, d: float, material: Material) -> MeshInstance3D:
    # Sloped awning as a rotated thin box - reads clearly at street level, cheap.
    var mi: MeshInstance3D = box(Vector3(w, 0.12, d), material)
    mi.rotation.x = -0.42
    return mi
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
static func add_collision(parent: Node3D, size: Vector3, pos: Vector3) -> void:
    var b := StaticBody3D.new()
    b.collision_layer = 1
    b.collision_mask = 0
    var s := CollisionShape3D.new()
    var sh := BoxShape3D.new()
    sh.size = size
    s.shape = sh
    s.position = pos
    b.add_child(s)
    parent.add_child(b)
