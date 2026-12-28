extends "res://tests/v20_review/base.gd"
## The view stays calm where it used to jump: on foot among the stalls and awnings of the city, and in the sea when the Enormouth comes for somebody. Needs no window.
## Whether anything flashes is measured by flash.gd, behind its grey cover. This one looks after the causes: where the camera is, and how it gets there.
##   Godot --headless --fixed-fps 60 --path . res://tests/world_polish/steady.tscn -- --test-save [--only walk|boxes|wear|sea] [--late 0..89]
const WALKS := { "harbour": [-691, -548, -649, -548, -649, -582, -691, -582], "market": [-391, -298, -349, -298, -349, -332, -391, -332], "university": [-631, -298, -589, -298, -589, -332, -631, -332] }		# once round a block
const FAR := 0.25				# a jump: so many metres in one picture more than in the one before


func _ready() -> void:
	await boot("STEADY"); await ticks(30)
	if arg("--only", "walk") == "walk":
		var hoods := main.find_children("Hoods", "StaticBody3D", true, false); expect(hoods.size() > 0 and hoods.all(func(b: StaticBody3D) -> bool: return b.collision_layer == CameraRig.SCREENS | CameraRig.EAVES and b.collision_mask == 0), "the round hoods over doors and windows stop cameras, and nobody else", "%d blocks have some" % hoods.size())
		var cloth := main.find_children("Bouncy1", "StaticBody3D", true, false).filter(func(b: Node) -> bool: return b.get_parent().get_parent() is MuseBlock); expect(cloth.size() > 30 and cloth.all(func(b: StaticBody3D) -> bool: return b.collision_layer == 1 | CameraRig.EAVES), "the camera knows where the awnings hang", "in %d blocks" % cloth.size())
		var late := arg("--late", ""); for place_: String in WALKS: await _walk(place_, int(late))
		main.duo.start(); await ticks(30)
		for l: int in ([int(late)] if late != "" else [0, 30, 45, 75]): for place_: String in WALKS: await _walk(place_, l)
	if arg("--only", "boxes") == "boxes": _boxes(); _yards()
	if arg("--only", "wear") == "wear":
		if main.duo.guest == null: main.duo.start(); await ticks(30)
		await _thin()
	if arg("--only", "sea") == "sea":
		if main.duo.guest == null: main.duo.start(); await ticks(30)
		await _sea(0, Vector3(0, 0, 6), false); await _sea(1, Vector3(1, 0, 0), true)
	done()


## Ten seconds at a run, with a jump every second and a half, as somebody plays who is in a hurry. The first one's view goes round all the time, the second one's follows by itself.
## late: at other moments. One rhythm is not enough: round the university the view was calm with one, and jumped four times a second with the next.
func _walk(place_: String, late := 0) -> void:
	var o: Array = WALKS[place_]; var way := range(0, o.size(), 2).map(func(i: int) -> Vector3: return Vector3(o[i], 0, o[i + 1])); var to := 1; var last := {}; var step := {}; var jumps := [[], []]; var leaps := 0; var furthest := 0.0; var blind := 0; var head := [0.0, 0.0]; var most := 0.0; var sudden := 0.0; var up := 0.0; var top := 0.0
	for h: Human in Human.all: h.put(main._floor(way[0].x + h.player * 2.0, way[0].z) + Vector3.UP * 0.1); still(h)
	await ticks(200)
	for h: Human in Human.all: h.camera.set_process(false); h.camera.snap()
	for i in 600:
		var d: Vector3 = way[to] - main.human.global_position; d.y = 0.0; if d.length() < 2.0: to = (to + 1) % way.size()
		for h: Human in Human.all: h.puppet = { "move": d.normalized(), "run": 1, "jump": 2 if (i + late) % 90 == 0 else 1 if (i + late) % 90 < 30 else 0 }
		main.camera.yaw += 0.02; main.camera._idle = 0.0
		await get_tree().process_frame
		for h: Human in Human.all:
			var rig: CameraRig = h.camera; rig._process(1.0 / 60.0); var at := rig.cam.global_position; var by: Vector3 = at - last.get(h.player, at); var was: Vector3 = step.get(h.player, by); last[h.player] = at; step[h.player] = by; var part := _head(h); if i > 3: sudden = maxf(sudden, absf(part - head[h.player])); most = maxf(most, part)
			head[h.player] = part; if i < 3: continue
			blind += int(_blind(h)); if (by - was).length() > FAR and by.length() > FAR: jumps[h.player].append(i); leaps += int(by.length() > 1.0); furthest = maxf(furthest, by.length())
			if i > 60 and rig.get("_low") == 1.0 and h.global_position.y < 6.2: up = maxf(up, rig._focus.y - rig._stood); top = maxf(top, at.y - rig._stood)
	for h: Human in Human.all: still(h); h.camera.set_process(true)
	var often := 0; for list: Array in jumps: var once := list.filter(func(a: int) -> bool: return not list.has(a - 1)); for a: int in once: often = maxi(often, once.filter(func(c: int) -> bool: return c >= a and c - a < 60).size())		# one that takes two pictures is one
	var who := "%s, %s, %d" % [place_, "two players" if Human.all.size() > 1 else "alone", late]; expect(often <= 2 and leaps <= 2, who + ": the camera does not jump about", "at most %d in a second, %d in all, %d over a metre, furthest %.2f m" % [often, jumps[0].size() + jumps[1].size(), leaps, furthest])
	expect(most < 0.2, who + ": nobody's own head fills the picture", "%.0f %% of it at most, %.0f %% more or less from one picture to the next" % [most * 100.0, sudden * 100.0]); expect(blind <= 3, who + ": and nothing else does, so close to it", "%d pictures" % blind)		# a quarter of it is what can flash
	expect(up < 0.75 and top < 1.0, who + ": beside the awnings the view stays below the cloth when they jump", "it goes up by %.2f m at most, the camera is %.2f m from the ground" % [up, CameraRig.HIGH + top])		# the lowest hems are 2.42 m up. A little it does go up: over a parked car, or somebody else's head


## The boxes that tell the engine what is hidden behind the houses have to begin where the camera cannot get. From inside one it drew nothing of what is outside: for as long as the camera stood in a doorway there was no street, no house and no player, only the sea.
## So: is there any place in one of them, up to the height of a jump, where the camera fits and where it can come from the street?
func _boxes() -> void:
	var space := main.human.get_world_3d().direct_space_state; var ball := SphereShape3D.new(); ball.radius = 0.2; var q := PhysicsShapeQueryParameters3D.new(); q.shape = ball; q.collision_mask = 1 | CameraRig.SCREENS; var boxes := 0; var open := 0; var bad := {}; var high := 0.0; var over := 0
	for g: OccluderInstance3D in main.find_children("Hides", "OccluderInstance3D", true, false):
		if not g.get_parent() is MuseBlock: continue
		var v := (g.occluder as ArrayOccluder3D).vertices
		for n in range(0, v.size(), 8):
			var b := AABB(v[n], Vector3.ZERO); boxes += 1; for c in range(1, 8): b = b.expand(v[n + c])
			var out := 0.0		# and out of the roof it must not stick either: with a wall round it, that is where the camera is when somebody up there looks up
			for i in 5: for j in 5:
				var top := g.global_transform * (b.position + b.size * Vector3(0.02 + 0.24 * i, 1.0, 0.02 + 0.24 * j)); var r := PhysicsRayQueryParameters3D.create(top + Vector3.UP * 40.0, top + Vector3.DOWN * 60.0, 1); r.hit_back_faces = false; var floor_ := space.intersect_ray(r); if not floor_.is_empty(): out = maxf(out, top.y - floor_.position.y)
			high = maxf(high, out); over += int(out > 0.05)
			for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				var along := side.cross(Vector3.UP).abs(); var wide := along.dot(b.size); var face := b.get_center() + side * (b.size * 0.5); face -= along * wide * 0.5; face.y = b.position.y
				for i in int(wide / 0.45) + 1: for y: float in [0.6, 1.3, 2.1, 2.9, 4.0]: for into: float in [0.02, 0.3, 0.6]:
					if y > b.size.y: continue
					var at := g.global_transform * (face + along * minf(i * 0.45 + 0.02, wide - 0.02) + Vector3.UP * y - side * into); q.transform = Transform3D(Basis(), at); q.motion = Vector3.ZERO; if space.intersect_shape(q, 1).size(): continue
					var from := at + g.global_transform.basis * side * (into + 2.4); q.transform.origin = from; if space.intersect_shape(q, 1).size(): continue
					q.motion = at - from; if space.cast_motion(q)[0] > 0.999: open += 1; bad["%s %d" % [g.get_parent().name, n / 8]] = at.snapped(Vector3.ONE * 0.1)
	expect(boxes > 700 and bad.is_empty(), "the camera cannot get into anything that hides the houses", "%d boxes, %d places in %d of them %s" % [boxes, open, bad.size(), str(bad).left(120)])
	expect(over == 0, "and none of it sticks out of a roof", "%d do, by %.2f m at most" % [over, high])


## The same for the old town, whose houses stand at all angles: whoever stands beside one and looks all the way round never has the camera in a box. All of them were turned the wrong way once and reached into the yards, and from there houses and trees were missing.
func _yards() -> void:
	var space := main.human.get_world_3d().direct_space_state; var body := CapsuleShape3D.new(); body.radius = 0.3; body.height = 1.4; var q := PhysicsShapeQueryParameters3D.new(); q.shape = body; q.collision_mask = 1; var boxes: Array[Array] = []; var been := {}; var stood := 0; var hits := 0; var bad := {}
	for g: OccluderInstance3D in main.find_children("Hides", "OccluderInstance3D", true, false):
		if g.get_parent() is MuseBlock or not "data" in g.get_parent(): continue
		var v := (g.occluder as ArrayOccluder3D).vertices; for n in range(0, v.size(), 8): boxes.append([g.global_transform * v[n], v[n + 1] - v[n], v[n + 2] - v[n], v[n + 4] - v[n]])
	for b in boxes:
		var o: Vector3 = b[0]; var x: Vector3 = b[1]; var z: Vector3 = b[3]; var spots: Array[Vector3] = []; var nx := int(x.length() / 1.6) + 1; var nz := int(z.length() / 1.6) + 1
		for off: float in [-1.0, 0.4, 1.2, 2.4, 3.8]:
			for i in nx + 1: spots.append(o + x * i / nx - z.normalized() * off); spots.append(o + x * i / nx + z + z.normalized() * off)
			for i in nz + 1: spots.append(o + z * i / nz - x.normalized() * off); spots.append(o + z * i / nz + x + x.normalized() * off)
		for p in spots:
			var key := Vector2i(roundi(p.x / 0.8), roundi(p.z / 0.8)); if been.has(key): continue
			been[key] = true; var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, 90, p.z), Vector3(p.x, -5, p.z), 1)); if hit.is_empty() or absf(hit.position.y - o.y) > 1.4: continue
			q.transform.origin = hit.position + Vector3.UP * 0.95; if space.intersect_shape(q, 1).size(): continue
			stood += 1; var from: Vector3 = hit.position + Vector3.UP * CameraRig.HIGH
			for a in 16:
				var way := Basis.from_euler(Vector3(-0.16, a * TAU / 16.0, 0.0)) * Vector3.BACK; var at := from + way * main.camera._free(from, way * CameraRig.FAR, null, 0.0, 0.0)
				for n in boxes.size():
					var d: Vector3 = at - boxes[n][0]; if [1, 2, 3].all(func(e: int) -> bool: var s: Vector3 = boxes[n][e]; var t := d.dot(s) / s.length_squared(); return t > 0.0 and t < 1.0): hits += 1; bad[n] = at.snapped(Vector3.ONE * 0.1)
	expect(boxes.size() > 40 and stood > 800 and hits == 0, "nor into anything that hides the houses of the old town", "%d boxes, looked round from %d places, %d looks from inside %d of them %s" % [boxes.size(), stood, hits, bad.size(), str(bad).left(120)])


## How much of the picture somebody's own head fills, as far as it is drawn so close to the lens.
func _head(h: Human) -> float:
	var r: HumanRig = h.rig; var c: Camera3D = h.camera.cam; var at: Vector3 = c.global_transform.affine_inverse() * (r.sk.global_transform * (r.pose[r.b.head] * (Vector3(0, 1.505, 0) - r.rest[r.b.head]))); if at.z > 0.3: return 0.0
	var tall := tan(deg_to_rad(c.fov) * 0.5); var wide := tall * (0.89 if Human.all.size() > 1 else 1.78); var thins: bool = r.face.shader.code.contains("too_near("); var sum := 0.0
	for y in 9: for x in 16:
		var way := Vector3((x - 7.5) / 8.0 * wide, (y - 4.0) / 4.5 * tall, -1.0).normalized(); var along := at.dot(way); var off := at.length_squared() - along * along; if off > 0.073: continue
		var near := along - sqrt(0.073 - off); if near > 0.06: sum += smoothstep(0.5, 1.0, near) if thins else 1.0		# from inside one does not see it
	return sum / 144.0


## The body and whatever can be worn has to thin out right in front of the lens: everything there is, one after the other. Leaves always did.
func _thin() -> void:
	var solid := {}; var tried := 0
	for id: String in Data.items:
		if not Data.items[id].has("slot"): continue
		tried += 1; Save.unlock(id); for h: Human in Human.all: Save.wear(Data.items[id].slot, id, h.player)
		await ticks(2)
		for h: Human in Human.all: Save.wear(Data.items[id].slot, id, h.player)
		for h: Human in Human.all: for g: MeshInstance3D in h.rig.find_children("*", "MeshInstance3D", true, false):
			if g.mesh and g.is_visible_in_tree(): for i in g.mesh.get_surface_count(): var m := g.get_active_material(i); if not (m is BaseMaterial3D and m.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER or m is ShaderMaterial and (m.shader.code.contains("too_near(") or m.shader.code.contains("#define WORN") or m.shader.resource_path.get_file() == "foliage.gdshader")): solid["%s: %s" % [id, m.shader.resource_path.get_file() if m is ShaderMaterial else m.resource_path if m else "nothing"]] = true
	for h: Human in Human.all: for slot: String in ["hat", "hair", "face", "extra", "hand", "shoes"]: Save.wear(slot, "", h.player)
	for h: Human in Human.all: Save.wear("top", "top_red", h.player); Save.wear("bottom", "bot_green", h.player)
	await ticks(4); expect(tried > 40 and solid.is_empty(), "the body and all there is to wear thin out in front of the lens", "%d things to wear, solid: %s" % [tried, solid.keys().slice(0, 12)])


## Whether something closer than half a metre fills most of the picture.
func _blind(h: Human) -> bool:
	var c: Camera3D = h.camera.cam; var n := 0; var tall := tan(deg_to_rad(c.fov) * 0.5); var q := PhysicsRayQueryParameters3D.new(); q.from = c.global_position; q.collision_mask = 1 | CameraRig.SCREENS; q.exclude = [h.get_rid()]
	for y in 5: for x in 7: q.to = c.global_position + c.global_basis * Vector3((x - 3) / 3.5 * tall * (0.89 if Human.all.size() > 1 else 1.78), (y - 2) / 2.5 * tall, -1.0).normalized() * 0.5; n += int(not h.get_world_3d().direct_space_state.intersect_ray(q).is_empty())
	return n > 21


## It comes for one of them. The other one swims close by, with their back to it.
func _sea(taken: int, beside: Vector3, again: bool) -> void:
	Save.state.settings.deep = "awake"; var at := Vector3(210, main.world.terrain.sea - 0.5, 120); var one: Human = Human.all[taken]; var two: Human = Human.all[1 - taken]
	for h: Human in Human.all: h.put(at + (Vector3.ZERO if h == one else beside)); h.state = Human.SWIM; h.last_safe = Vector3(76, 2, 12); still(h)
	await ticks(30); var q: Hunt = main.deep.hunt(one); if again: q.apply_state({ "version": 1, "swallowed": 1, "escaped": 0 })
	var away := two.global_position - one.global_position; two.camera.snap(); two.camera.yaw = atan2(-away.x, -away.z); two.camera._idle = 0.0; q._begin_omen(); q._set_dread(0.70); await get_tree().process_frame
	var yaw: float = two.camera.yaw; var film: Vector3 = one.camera.cam.global_position; var fast := 0.0; var turn := 0.0; var hurry := 0.0; var near := INF; var n := 0
	while not q.inside() and n < 1500:
		await get_tree().process_frame; n += 1; var p: Vector3 = one.camera.cam.global_position; if q.get_phase() == &"rise": hurry = maxf(hurry, film.distance_to(p) * 60.0)
		film = p; turn = maxf(turn, absf(wrapf(two.camera.yaw - yaw, -PI, PI)) * 60.0); yaw = two.camera.yaw; fast = maxf(fast, Vector2(two.velocity.x, two.velocity.z).length())
		if q._show and q._show.t > float(q._show._start.hang) * 0.8 or q.get_phase() == &"gulp": var d := two.global_position - q.site; near = minf(near, Vector2(d.x, d.z).length())
	var who := "%s visit, player %d is swallowed" % ["a short" if again else "the first", taken + 1]; expect(q.inside(), who, "%d pictures" % n); expect(near > 14.0, "the other one is out of reach of the foam by then", "%.1f m away" % near); expect(fast < 5.0, "and was not thrown there", "%.1f m/s" % fast)
	expect(turn < 1.2, "their view turns gently", "%.2f radians a second" % turn); expect(hurry < 30.0, "and the film camera does not race over the waves", "%.0f m/s" % hurry)
	main.deep.belly.burp(); var way := Vector3.ZERO; var swing := 0.0; var jolt := 0.0; var pace := 0.0; var spot: Vector3 = one.camera._focus; n = 0
	while (q.away() or one.state == Human.PREY) and n < 1500:
		await get_tree().process_frame; n += 1; var c: Camera3D = q._show.cam if q._show else null; var by: float = spot.distance_to(one.camera._focus) * 60.0; spot = one.camera._focus; if q.inside() and by < 200.0: jolt = maxf(jolt, by - pace)		# faster than that is the cut to the beach, behind the curtain
		pace = by
		if c == null or q.get_phase() != &"spit": way = Vector3.ZERO; continue
		if way != Vector3.ZERO: swing = maxf(swing, rad_to_deg(way.angle_to(c.global_basis.z)) * 60.0)
		way = c.global_basis.z
	expect(jolt > 0.0 and jolt < 4.0, "the burp takes the view along evenly, not all at once", "%.1f m/s faster from one picture to the next at most" % jolt); expect(swing > 1.0 and swing < 120.0, "and when it spits them out the view turns evenly, without a swing from the sky to the beach", "%.0f degrees a second at most" % swing); await ticks(60)
