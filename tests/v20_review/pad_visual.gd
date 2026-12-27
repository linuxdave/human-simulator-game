extends "res://tests/v20_review/base.gd"
## Are the painted landing pads above the roof they lie on? Compares the pad disc's top with the solid surface at the same spot.
func _ready() -> void:
	await boot("PADVISUAL"); var space := main.get_world_3d().direct_space_state; var hidden := []; var n := 0
	for g: Node3D in get_tree().get_nodes_in_group("helipad"):
		var top := g.global_position.y + 0.16; var h := []; for o in [Vector3(3, 0, 3), Vector3(-3, 0, 3), Vector3(3, 0, -3), Vector3(-3, 0, -3)]: var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(g.global_position + o + Vector3.UP * 0.9, g.global_position + o - Vector3.UP * 2.0, 1)); h.append(snappedf(r.position.y - top, 0.01) if not r.is_empty() else NAN)
		n += 1; if h.max() > 0.02: hidden.append(String(g.name))
		say(g.name, "pad paint top y %.2f; roof surface relative to it %s; visible in tree %s" % [top, h, g.is_visible_in_tree()])
	expect(hidden.is_empty(), "landing pads are drawn above the surface they lie on", "%d of %d are under the roof: %s" % [hidden.size(), n, hidden]); done()
