extends "res://tests/v20_review/base.gd"
## Does the baked map agree with the city that is really there? 4000 random points: real surface kind (by ray) against map colour.
func _ready() -> void:
	await boot("ATLAS"); var im: Image = main.ui.minimaps[0].atlas.get_image(); if im.is_compressed(): im.decompress()
	var c := MuseCityConfig.CENTER; var space := main.get_world_3d().direct_space_state; var rng := RandomNumberGenerator.new(); rng.seed = 20; var bags := {"road": [], "lot": [], "building": []}; var wrong := {"road": [], "lot": [], "building": []}; var over := 0
	# Houses are drawn in the colours of their walls, so a building counts as right when it is drawn neither as a road nor as ground, and ground when it has one of the colours of the ground (tests/map_bake.gd).
	var road := Color("555f67"); var ground := ["b9b8a6", "d8d1b6", "cbc5b0", "8f8c7c", "8d897b", "7f9b6c", "546d56", "d3c7a4", "d6c4a2", "c9b48f", "e6e0cd", "dcc288", "8a6d49", "6f8c5e", "567a4b", "3f5f3a"].map(func(h: String) -> Color: return Color(h))
	var same := func(p: Color, q: Color) -> bool: return Vector3(p.r - q.r, p.g - q.g, p.b - q.b).length() < 0.03
	var near := func(q: Color, k: String) -> bool: return same.call(q, road) if k == "road" else ground.any(func(g: Color) -> bool: return same.call(q, g))
	var lines := ["4a4842", "2f353e", "8f8c7c"]
	for i in 4000:
		var x := c.x + rng.randf_range(-236, 236); var z := c.z + rng.randf_range(-196, 196); var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 260, z), Vector3(x, -3, z), 1)); if r.is_empty(): continue
		var y: float = r.position.y; var kind := "road" if absf(y - 3.31) < 0.012 else "lot" if absf(y - 3.39) < 0.012 else "building" if y > 9.0 else ""; if kind == "": continue
		if kind == "building":		# a wide roof over open ground is ground on a street map
			var low := PhysicsRayQueryParameters3D.create(Vector3(x, 6.0, z), Vector3(x, 3.6, z), 1); low.hit_from_inside = true; if space.intersect_ray(low).is_empty(): over += 1; continue
		var px := Vector2i((Vector2(x, z) - HumanMinimap.ORIGIN) * 2.0); var q := im.get_pixelv(px)
		if kind != "building" and lines.has(q.to_html(false)):		# the thin line round a house and along a kerb lies half on one side and half on the other: there the next pixel counts
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var beside := im.get_pixelv(px + d); if near.call(beside, kind): q = beside; break
		bags[kind].append(q)
		if not (near.call(q, kind) if kind != "building" else not near.call(q, "road") and not near.call(q, "lot")): wrong[kind].append("%.0f,%.0f %s" % [x - c.x, z - c.z, q.to_html(false)])
	for k: String in bags:
		var good: int = bags[k].filter(func(q: Color) -> bool: return near.call(q, k) if k != "building" else not near.call(q, "road") and not near.call(q, "lot")).size(); var shades := {}; for q: Color in bags[k]: shades[q.to_html(false)] = shades.get(q.to_html(false), 0) + 1
		var top: Array = shades.keys(); top.sort_custom(func(x: String, y: String) -> bool: return shades[x] > shades[y]); expect(good > bags[k].size() * 0.97, "%s is drawn as %s" % [k, k], "%d of %d random points; commonest colours %s" % [good, bags[k].size(), top.slice(0, 5)])
	for k: String in wrong: say("wrong as " + k + " (from the middle of the city)", "  ".join(PackedStringArray(wrong[k].slice(0, 60))))
	say("points under an overhanging roof, left out", over); done()
