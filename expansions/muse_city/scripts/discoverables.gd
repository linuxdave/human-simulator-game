class_name MuseDiscoverables
extends RefCounted
## Walk-in Skyglass lobby: floor, 3 solid walls (collision), open glazed front, desk, planters,
## elevator shaft visual + MuseElevator trigger, signage. Called by the generator for one hero building.
static func build_lobby(parent: Node3D, at: Vector3, roof_pos: Vector3) -> MuseElevator:
    var wall_mat: Material = MuseMaterialFactory.stone(0)
    MuseMeshFactory.solid_box(parent, Vector3(18.0, 0.3, 13.0), at + Vector3(0.0, 0.15, 0.0), wall_mat)
    for cfg in [[Vector3(18.0, 5.5, 0.4), Vector3(0.0, 2.75, -6.5)], [Vector3(0.4, 5.5, 13.0), Vector3(-9.0, 2.75, 0.0)], [Vector3(0.4, 5.5, 13.0), Vector3(9.0, 2.75, 0.0)]]:
        MuseMeshFactory.solid_box(parent, cfg[0] as Vector3, at + (cfg[1] as Vector3), wall_mat)
    MuseMeshFactory.solid_box(parent, Vector3(18.0, 0.3, 13.0), at + Vector3(0.0, 5.65, 0.0), wall_mat)
    var glass: MeshInstance3D = MuseMeshFactory.box(Vector3(18.0, 5.5, 0.25), MuseMaterialFactory.skyglass(1))
    glass.position = at + Vector3(0.0, 2.75, 6.5)
    parent.add_child(glass)
    var desk: MeshInstance3D = MuseMeshFactory.box(Vector3(5.0, 1.1, 1.2), MuseMaterialFactory.brick(0))
    desk.position = at + Vector3(-3.0, 0.85, -3.0)
    parent.add_child(desk)
    MuseStreetFurniture.planter(parent, at + Vector3(5.0, 0.3, -4.0))
    MuseStreetFurniture.bench(parent, at + Vector3(4.0, 0.3, 2.0), 0.0)
    var sign := Label3D.new()
    sign.text = "SKYGLASS LOBBY - LIFT OUTSIDE"
    sign.font_size = 64; sign.pixel_size = 0.02; sign.position = at + Vector3(0.0, 4.4, -6.1)
    parent.add_child(sign)
    var el := MuseElevator.new()
    el.position = at + Vector3(6.5, 1.6, 9.0)
    parent.add_child(el)
    el.setup(at + Vector3(6.5, 0.3, 9.0), roof_pos, "Skyglass Lobby")
    return el
