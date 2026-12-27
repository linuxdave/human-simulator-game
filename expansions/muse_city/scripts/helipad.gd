class_name MuseHelipad
extends RefCounted
static func make(parent: Node3D, local_pos: Vector3, pad_name: String) -> Dictionary:
    var g := Node3D.new()
    g.name = "Helipad_" + pad_name
    g.position = local_pos
    g.add_to_group("helipad")
    parent.add_child(g)
    var disc: MeshInstance3D = MuseMeshFactory.cyl(7.0, 0.12, MuseMaterialFactory.mat("pad", Color(0.16, 0.17, 0.19), 0.95), 28)
    disc.position.y = 0.0
    g.add_child(disc)
    MuseMeshFactory.add_post(g, 7.0, 0.5, Vector3(0.0, 0.06 - 0.25, 0.0))
    var ring: MeshInstance3D = MuseMeshFactory.cyl(7.15, 0.05, MuseMaterialFactory.mat("padring", Color(0.95, 0.8, 0.2), 0.7, 0.0, 0.2), 28)
    ring.position.y = -0.03
    g.add_child(ring)
    var hmat: Material = MuseMaterialFactory.mat("padmark", Color(0.98, 0.85, 0.2), 0.7, 0.0, 0.25)
    for cfg in [[Vector3(0.7, 0.06, 3.6), Vector3(-1.1, 0.1, 0.0)], [Vector3(0.7, 0.06, 3.6), Vector3(1.1, 0.1, 0.0)], [Vector3(1.6, 0.06, 0.7), Vector3(0.0, 0.1, 0.0)]]:
        var b: MeshInstance3D = MuseMeshFactory.box(cfg[0] as Vector3, hmat)
        b.position = cfg[1] as Vector3
        g.add_child(b)
    # 4 low edge markers, emissive only - the ONE OmniLight is budgeted and off by day
    for a in range(4):
        var ang: float = float(a) * PI * 0.5 + PI * 0.25
        var mk: MeshInstance3D = MuseMeshFactory.box(Vector3(0.3, 0.22, 0.3), MuseMaterialFactory.mat("padedge", Color(0.3, 0.95, 0.5), 0.5, 0.0, 0.4))
        mk.position = Vector3(cos(ang) * 6.6, 0.12, sin(ang) * 6.6)
        g.add_child(mk)
    var light := OmniLight3D.new()
    light.light_color = Color(1.0, 0.85, 0.4)
    light.omni_range = 9.0
    light.light_energy = 0.0
    light.name = "PadLight"
    g.add_child(light)
    return {"node": g, "light": light, "name": pad_name}
