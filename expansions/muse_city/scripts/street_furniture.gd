class_name MuseStreetFurniture
extends RefCounted
## Trees (trunk + 3-canopy spheres), street lights (pole+arm+emissive head; only every 6th gets a real
## OmniLight - total budgeted), benches, planters, hydrant, bike rack, bus shelter, signs.
## Trees/lamps also scattered via MultiMesh in the generator for the bulk count.
static func tree(parent: Node3D, pos: Vector3, scale_f: float = 1.0) -> void:
    var t := Node3D.new(); t.position = pos; parent.add_child(t)
    var trunk: MeshInstance3D = MuseMeshFactory.cyl(0.22 * scale_f, 3.2 * scale_f, MuseMaterialFactory.mat("bark", Color(0.4, 0.3, 0.22), 0.95), 10)
    trunk.position.y = 1.6 * scale_f; t.add_child(trunk)
    MuseMeshFactory.add_post(t, 0.24 * scale_f, 3.2 * scale_f, trunk.position)
    var leaf: Material = MuseMaterialFactory.mat("leaf", Color(0.28, 0.52, 0.27), 0.95)
    var leaf2: Material = MuseMaterialFactory.mat("leaf2", Color(0.35, 0.6, 0.3), 0.95)
    var c1: MeshInstance3D = MuseMeshFactory.sphere(2.1 * scale_f, leaf); c1.position.y = 4.4 * scale_f; c1.scale.y = 0.82; t.add_child(c1)
    var c2: MeshInstance3D = MuseMeshFactory.sphere(1.5 * scale_f, leaf2); c2.position = Vector3(1.2 * scale_f, 3.7 * scale_f, 0.5 * scale_f); t.add_child(c2)
    var c3: MeshInstance3D = MuseMeshFactory.sphere(1.3 * scale_f, leaf2); c3.position = Vector3(-1.1 * scale_f, 3.9 * scale_f, -0.6 * scale_f); t.add_child(c3)

static func street_light(parent: Node3D, pos: Vector3, rot_y: float, with_light: bool) -> OmniLight3D:
    var g := Node3D.new(); g.position = pos; g.rotation.y = rot_y; parent.add_child(g)
    var pole: MeshInstance3D = MuseMeshFactory.cyl(0.09, 6.5, MuseMaterialFactory.metal(0), 10); pole.position.y = 3.25; g.add_child(pole)
    MuseMeshFactory.add_post(g, 0.11, 6.5, pole.position)
    var arm: MeshInstance3D = MuseMeshFactory.box(Vector3(0.14, 0.14, 1.9), MuseMaterialFactory.metal(0)); arm.position = Vector3(0.0, 6.4, 0.85); g.add_child(arm)
    var head: MeshInstance3D = MuseMeshFactory.box(Vector3(0.5, 0.14, 0.9), MuseMaterialFactory.mat("lamphead", Color(1.0, 0.92, 0.7), 0.4, 0.2, 0.45)); head.position = Vector3(0.0, 6.32, 1.7); g.add_child(head)
    if with_light:
        var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.9, 0.72); l.omni_range = 13.0; l.light_energy = 0.0; l.position = Vector3(0.0, 6.1, 1.7); g.add_child(l)
        return l
    return null

static func bench(parent: Node3D, pos: Vector3, rot_y: float) -> void:
    var g := Node3D.new(); g.position = pos; g.rotation.y = rot_y; parent.add_child(g)
    var seat: MeshInstance3D = MuseMeshFactory.box(Vector3(2.0, 0.12, 0.55), MuseMaterialFactory.mat("benchwood", Color(0.55, 0.38, 0.24), 0.85)); seat.position.y = 0.48; g.add_child(seat)
    var back: MeshInstance3D = MuseMeshFactory.box(Vector3(2.0, 0.55, 0.1), MuseMaterialFactory.mat("benchwood", Color(0.55, 0.38, 0.24), 0.85)); back.position = Vector3(0.0, 0.85, -0.26); g.add_child(back)
    for x: float in [-0.78, 0.78]:        # it stands on two iron frames that carry the back as well
        for part: Array in [[Vector3(0.07, 0.42, 0.07), Vector3(x, 0.21, 0.20)], [Vector3(0.07, 1.02, 0.07), Vector3(x, 0.51, -0.345)], [Vector3(0.07, 0.07, 0.60), Vector3(x, 0.385, -0.06)]]:
            var leg: MeshInstance3D = MuseMeshFactory.box(part[0], MuseMaterialFactory.mat("benchiron", Color(0.09, 0.10, 0.11), 0.7)); leg.position = part[1]; g.add_child(leg)
    MuseMeshFactory.add_collision(g, Vector3(2.0, 0.9, 0.6), Vector3(0.0, 0.45, 0.0))

static func bus_shelter(parent: Node3D, pos: Vector3, rot_y: float) -> void:
    var g := Node3D.new(); g.position = pos; g.rotation.y = rot_y; parent.add_child(g)
    var roof: MeshInstance3D = MuseMeshFactory.box(Vector3(4.2, 0.14, 1.6), MuseMaterialFactory.metal(1)); roof.position.y = 2.5; g.add_child(roof)
    var glass: MeshInstance3D = MuseMeshFactory.box(Vector3(4.2, 1.9, 0.08), MuseMaterialFactory.skyglass(3)); glass.position = Vector3(0.0, 1.25, -0.7); g.add_child(glass)
    var seat: MeshInstance3D = MuseMeshFactory.box(Vector3(3.6, 0.1, 0.4), MuseMaterialFactory.metal(2)); seat.position = Vector3(0.0, 0.6, -0.5); g.add_child(seat)
    # Four posts carry the roof, the pane hangs between the two at the back, and the seat has legs.
    for x: float in [-2.0, 2.0]:
        for z: float in [-0.7, 0.68]:
            var post: MeshInstance3D = MuseMeshFactory.cyl(0.05, 2.45, MuseMaterialFactory.metal(0), 10); post.position = Vector3(x, 1.225, z); g.add_child(post); MuseMeshFactory.add_post(g, 0.06, 2.45, post.position)
    for x: float in [-1.5, 0.0, 1.5]:
        var leg: MeshInstance3D = MuseMeshFactory.box(Vector3(0.06, 0.56, 0.30), MuseMaterialFactory.metal(0)); leg.position = Vector3(x, 0.28, -0.5); g.add_child(leg)
    MuseMeshFactory.add_collision(g, Vector3(4.2, 0.14, 1.6), roof.position)
    MuseMeshFactory.add_collision(g, Vector3(4.2, 1.9, 0.12), glass.position)
    MuseMeshFactory.add_collision(g, Vector3(3.6, 0.62, 0.4), Vector3(0.0, 0.34, -0.5))
    # Its name stands on the front edge of the roof. Two short stays behind it keep it from falling over; they are lower than the letters on its back.
    var sign_: MeshInstance3D = Signs.board("bus", true, 0.05); sign_.position = Vector3(0.0, 2.57 + 0.25, 0.70); sign_.set_meta("held", "edge"); g.add_child(sign_)
    MuseMeshFactory.add_collision(g, Vector3(3.2, 0.5, 0.06), sign_.position)
    for x: float in [-1.35, 1.35]:
        var stay: MeshInstance3D = MuseMeshFactory.box(Vector3(0.05, 0.05, 0.40), MuseMaterialFactory.metal(0)); stay.position = Vector3(x, 2.61, 0.50); stay.rotation.x = -0.20; g.add_child(stay)

## A name on two posts at the roadside, painted on both sides (see Signs).
static func street_sign(parent: Node3D, pos: Vector3, id: String, turn := 0.0, low := 2.3) -> void: Signs.on_posts(parent, id, pos, turn, low)

static func planter(parent: Node3D, pos: Vector3) -> void:
    var boxm: MeshInstance3D = MuseMeshFactory.box(Vector3(1.8, 0.6, 0.7), MuseMaterialFactory.concrete(0)); boxm.position = pos + Vector3(0.0, 0.3, 0.0); parent.add_child(boxm)
    MuseMeshFactory.add_collision(parent, Vector3(1.8, 0.6, 0.7), boxm.position)
    var bush: MeshInstance3D = MuseMeshFactory.sphere(0.55, MuseMaterialFactory.mat("leaf", Color(0.28, 0.52, 0.27), 0.95)); bush.position = pos + Vector3(0.0, 0.85, 0.0); bush.scale = Vector3(1.5, 0.7, 0.6); parent.add_child(bush)
