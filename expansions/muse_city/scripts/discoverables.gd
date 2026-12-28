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
    # The glazed front is solid, with a wide way in. People used to walk through the pane.
    for part in [[Vector3(6.6, 5.5, 0.25), Vector3(-5.7, 2.75, 6.5)], [Vector3(6.6, 5.5, 0.25), Vector3(5.7, 2.75, 6.5)], [Vector3(4.8, 2.4, 0.25), Vector3(0.0, 4.3, 6.5)]]:
        MuseTowers.bare(MuseMeshFactory.solid_box(parent, part[0] as Vector3, at + (part[1] as Vector3), MuseMaterialFactory.skyglass(1)))        # what one sees there is laid by MuseSquare
    MuseMeshFactory.solid_box(parent, Vector3(5.0, 1.1, 1.2), at + Vector3(-3.0, 0.85, -3.0), MuseMaterialFactory.brick(0))
    MuseStreetFurniture.planter(parent, at + Vector3(5.0, 0.3, -4.0))
    MuseStreetFurniture.bench(parent, at + Vector3(4.0, 0.3, 2.0), 0.0)
    # Its name over the way in; and inside, over the same way, where the lift is: outside, on the left of whoever goes out.
    Signs.on_wall(parent, "lobby", Transform3D(Basis(), at + Vector3(0.0, 3.85, 6.635)), 3)
    Signs.on_wall(parent, "lift_way", Transform3D(Basis(Vector3.UP, PI), at + Vector3(0.0, 3.75, 6.365)))
    var el := MuseElevator.new()
    el.position = at + Vector3(6.5, 1.6, 9.0)
    parent.add_child(el)
    el.setup(at + Vector3(6.5, 0.3, 9.0), roof_pos, "Skyglass Lobby", at.z + 6.5 - roof_pos.z)
    return el
