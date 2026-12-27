extends "res://tests/v20_review/base.gd"
## Does the baked map agree with the city that is really there? 4000 random points: real surface kind (by ray) against map colour.
func _ready() -> void:
	await boot("ATLAS"); var im: Image = main.ui.minimaps[0].atlas.get_image(); if im.is_compressed(): im.decompress()
	var c := MuseCityConfig.CENTER; var space := main.get_world_3d().direct_space_state; var rng := RandomNumberGenerator.new(); rng.seed = 20; var bags := {"road": [], "lot": [], "building": []}; var over := 0
	for i in 4000:
		var x := c.x + rng.randf_range(-228, 228); var z := c.z + rng.randf_range(-188, 188); var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 260, z), Vector3(x, -3, z), 1)); if r.is_empty(): continue
		var y: float = r.position.y; var kind := "road" if absf(y - 3.31) < 0.012 else "lot" if absf(y - 3.39) < 0.012 else "building" if y > 9.0 else ""; if kind == "": continue
		if kind == "building":		# a wide roof over open ground is ground on a street map
			var low := PhysicsRayQueryParameters3D.create(Vector3(x, 6.0, z), Vector3(x, 3.6, z), 1); low.hit_from_inside = true; if space.intersect_ray(low).is_empty(): over += 1; continue
		var px := (Vector2(x, z) - HumanMinimap.ORIGIN) * 2.0; bags[kind].append(im.get_pixelv(Vector2i(px)))
	# Towers have several roof colours on the map, so a building counts as right when it is neither the road colour nor the lot colour.
	var mid := {}; for k: String in ["road", "lot"]: var r: Array = bags[k].map(func(q: Color) -> float: return q.r); var g: Array = bags[k].map(func(q: Color) -> float: return q.g); var b: Array = bags[k].map(func(q: Color) -> float: return q.b); r.sort(); g.sort(); b.sort(); mid[k] = Color(r[r.size() / 2], g[g.size() / 2], b[b.size() / 2])
	var near := func(q: Color, k: String) -> bool: return Vector3(q.r - mid[k].r, q.g - mid[k].g, q.b - mid[k].b).length() < 0.03
	for k: String in bags:
		var good: int = bags[k].filter(func(q: Color) -> bool: return near.call(q, k) if k != "building" else not near.call(q, "road") and not near.call(q, "lot")).size(); var shades := {}; for q: Color in bags[k]: shades[q.to_html(false)] = shades.get(q.to_html(false), 0) + 1
		var top: Array = shades.keys(); top.sort_custom(func(x: String, y: String) -> bool: return shades[x] > shades[y]); expect(good > bags[k].size() * 0.97, "%s is drawn as %s" % [k, k], "%d of %d random points; commonest colours %s" % [good, bags[k].size(), top.slice(0, 5)])
	say("points under an overhanging roof, left out", over); done()
