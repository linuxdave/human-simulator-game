extends "res://tests/v20_review/base.gd"
## What comes right in front of a camera thins out (DressLens): only the few things around it, and each of them is back in its crowd afterwards. No picture is needed.
##   Godot --headless --fixed-fps 60 --path . res://tests/city_v24/lens.tscn -- --test-save
func _ready() -> void:
	await boot("LENS"); var lens: DressLens = main.muse_city.gen.cells.lens; var p := main.human; var all := lens._what.size(); var cannot := {}
	for w: Array in lens._what: for i in (w[0] as Mesh).get_surface_count(): var m := (w[0] as Mesh).surface_get_material(i); if DressLens.thin(m) == m: cannot[m.resource_name if m.resource_name else m.resource_path.get_file()] = int(cannot.get(m.resource_name, 0)) + 1
	expect(all > 9000, "it knows what stands about in the city", "%d things; surfaces that stay as they are: %s" % [all, cannot])
	var r := RandomNumberGenerator.new(); r.seed = 24; var most := 0; var seen := 0; var wrong := []; var film := Camera3D.new(); add_child(film); var rig := p.camera; var old := rig.cam
	await place(p, Vector3(-489, 3.6, -432)); rig.set_process(false); rig.set_physics_process(false)
	for n in 60:
		var w: Array = lens._what[r.randi() % all]; var b: AABB = w[5]; old.global_position = b.get_center() + Vector3(b.size.x * 0.5 + 0.8, 0.2, 0.0); for i in 2: await get_tree().process_frame		# it looks once in every picture, not in every tick
		var i := lens._what.find(w); most = maxi(most, lens._out.size()); if not lens._out.has(i): wrong.append("%s stays in its crowd" % w[4].origin.snappedf(0.1)); continue
		seen += 1; var g: MeshInstance3D = lens._out[i]; if g.mesh != w[0] or not g.global_transform.is_equal_approx(w[4]) or not g.visible: wrong.append("%s is not where it was" % w[4].origin.snappedf(0.1))
	expect(wrong.is_empty() and seen == 60, "whatever comes near the lens steps out of its crowd, at the same spot", wrong if wrong else "%d of 60, at most %d at a time" % [seen, most])
	old.global_position = Vector3(-900, 200, -900); for i in 2: await get_tree().process_frame
	expect(lens._out.is_empty() and lens._spare.size() == lens.get_child_count() and lens._spare.all(func(g: MeshInstance3D) -> bool: return not g.visible), "and steps back in when the camera has gone on", "%d of them take turns" % lens._spare.size())
	rig.set_process(true); rig.set_physics_process(true); main.duo.start(); await ticks(30); main.duo.stay = true; var h := main.duo.guest; await place(p, Vector3(-489, 3.6, -432)); await place(h, Vector3(-338.0, 3.6, -362.0)); await ticks(60)
	expect(Human.all.size() == 2 and h.camera and lens._out.size() < 40, "with two players it minds both cameras", "%d things out" % lens._out.size()); done()
