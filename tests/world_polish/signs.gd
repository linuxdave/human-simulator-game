extends "res://tests/v20_review/base.gd"
## Whatever is written in the world is painted on a board, and every board hangs or stands on something. In the running world this looks at
## every loose letter (Label3D is only for what talks to the player), and at every board: what holds it, whether anything stands in front of it or it in something else,
## whether the letters fit, whether its pictures are the ones of the table, with small copies for the distance, and whether everything that is ever said on a strip fits there.
## --list 1 prints them all, --shots <file> writes a list of viewpoints for pictures.
const TALK := ["speech", "mission", "prompt", "score"]		# what a Label3D may be for; it says so in its meta "for". A score is written on a board or a scale that is there, and changes while one plays: that cannot be painted beforehand
const Painter := preload("res://tools/paint_signs.gd")
var faces := {}				# of every mesh that was looked at, once
var drawn: Array[MeshInstance3D] = []
var seen := true
var lines := {}				# where the letters of each sign are, in metres from its lower left corner


func _ready() -> void:
	await boot("SIGNS"); await ticks(60); var labels: Array[Label3D] = []; var boards: Array[MeshInstance3D] = []; var walk: Array[Node] = [get_tree().root]
	while walk.size():
		var n: Node = walk.pop_back(); if n is CharacterBody3D or n is RigidBody3D or n is Person: for l in n.find_children("*", "Label3D", true, false): labels.append(l)
		if n is CharacterBody3D or n is RigidBody3D or n is Person: continue		# whoever walks past is not in the way for good
		walk.append_array(n.get_children()); if n is Label3D: labels.append(n)
		if n is MeshInstance3D and n.mesh: drawn.append(n); if n.has_meta("sign"): boards.append(n)
	for n: Node in main.find_children("Roof_*", "Node3D", true, false): var g := MeshInstance3D.new(); g.mesh = load("res://assets/city_dress/pieces/billboard.res"); g.name = "Steel"; n.add_child(g); drawn.append(g)		# the steel on the roofs of the city is a crowd, and without a screen nobody can look into a crowd: here each of them stands for itself
	letters(labels); painted(); strips(); await stand(boards)
	if arg("--shots", "") != "": shots(boards)
	done()


## ---- nothing loose
func letters(all: Array[Label3D]) -> void:
	var loose := []; var by := {}
	for l in all:
		var what := String(l.get_meta("for", "")); if not TALK.has(what): loose.append(l.text.left(30))
		var from := l.get_parent(); var script := ""; while from and script == "": script = from.get_script().resource_path.get_file() if from.get_script() else ""; from = from.get_parent()
		by[script] = int(by.get(script, 0)) + 1
		if arg("--list", "") != "": say("label", "%s | '%s' | at %s | for '%s'" % [script, l.text.replace("\n", "/").left(60), l.global_position.snappedf(0.1), what])
	say("labels by script", by); expect(all.size() > 0 and loose.is_empty(), "no lettering stands free in the world", "%d of %d labels do not say what they are for %s" % [loose.size(), all.size(), loose])
	# What is only made later (snowmen, pets, whoever sleeps on the sofa) says so where it is made.
	var makers := []; var todo := ["res://scripts", "res://expansions"]; var mute := []
	while todo.size():
		var d: String = todo.pop_back(); for q in DirAccess.get_directories_at(d): todo.append(d + "/" + q)
		for q in DirAccess.get_files_at(d):
			if not q.ends_with(".gd"): continue
			var text := FileAccess.get_file_as_string(d + "/" + q); if "TextMesh" in text: mute.append(q + ": TextMesh")
			var i := text.find("Label3D.new()")
			while i >= 0:
				makers.append(q); if not text.substr(i, 90).contains('set_meta("for"'): mute.append(q)
				i = text.find("Label3D.new()", i + 5)
	expect(makers.size() >= 5 and mute.is_empty(), "and whatever is made later says what it is for (%d places)" % makers.size(), mute)
	var solid := all.filter(func(l: Label3D) -> bool: return l.get_meta("for", "") == "speech" and (l.no_depth_test or l.billboard == BaseMaterial3D.BILLBOARD_DISABLED)); expect(solid.is_empty(), "speech always turns to whoever listens and hides behind walls", solid.size())
	var adrift := all.filter(func(l: Label3D) -> bool: return l.get_meta("for", "") == "score" and (l.no_depth_test or l.billboard != BaseMaterial3D.BILLBOARD_DISABLED)); expect(adrift.is_empty(), "a score stays on its board", adrift.size())
	var meshes := drawn.filter(func(g: MeshInstance3D) -> bool: return g.mesh is TextMesh); expect(meshes.is_empty(), "and there is no lettering made of solid letters", meshes.size())


## ---- the pictures
func painted() -> void:
	var p: Node = Painter.new(); p.begin(); var marks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Painter.DONE)); var stale := []; var tight := []; var tiny := []; var cross := []; var rough := []; var flat := []
	for id: String in Signs.ALL:
		var s: Dictionary = Signs.ALL[id]; var w: float = s.size[0] * 100.0; var h: float = s.size[1] * 100.0; if marks.get(id, "") != Painter.mark(id): stale.append(id)
		var d: Array = p._draw(id, s); var boxes: Array = d[2]; var most := minf(w, h); lines[id] = boxes.map(func(b: Rect2) -> Rect2: return Rect2(b.position.x * 0.01, (h - b.end.y) * 0.01, b.size.x * 0.01, b.size.y * 0.01))
		if s.has("strip"): lines[id].append(Rect2(w * 0.005 + s.strip[0] - s.strip[2] * 0.5, h * 0.005 + s.strip[1] - s.strip[3] * 0.5, s.strip[2], s.strip[3]))
		for i in boxes.size():
			var b: Rect2 = boxes[i]; var edge := minf(minf(b.position.x, w - b.end.x), minf(b.position.y, h - b.end.y)); if edge < most * 0.10 - 0.05: tight.append("%s %.1f cm of %.0f" % [id, edge, most])
			for j in range(i + 1, boxes.size()): if b.intersects(boxes[j]): cross.append("%s %d %d" % [id, i, j])
			if s.has("strip"): var q: Array = s.strip; var strip := Rect2(w * 0.5 + (q[0] - q[2] * 0.5) * 100.0, h * 0.5 - (q[1] + q[3] * 0.5) * 100.0, q[2] * 100.0, q[3] * 100.0); if b.intersects(strip): cross.append("%s %d strip" % [id, i])
			if s.has("shape") and (b.end.x > w - h * 0.5 if s.shape == "right" else b.position.x < h * 0.5): cross.append("%s letters in the point" % id)
		for v: float in d[3]: if v < 6.4: tiny.append("%s %.1f cm" % [id, v])
		for f: String in [id + ".webp", id + "_n.webp"]:
			var t := load(Signs.AT + f) as Texture2D; var im := t.get_image() if t else null; if im == null: flat.append(f + " missing"); continue
			if not im.has_mipmaps() or im.get_mipmap_count() < 6: flat.append("%s has %d small copies" % [f, im.get_mipmap_count()])
			var least := (180.0 if s.look == "paper" else 240.0) * (0.5 if f.ends_with("_n.webp") and Painter.lean(id) else 1.0)		# the big ones hang seven metres up, and nobody gets nearer than that
			var x := im.get_width() / (w / 100.0); var y := im.get_height() / (h / 100.0); if x < least or x > 560.0 or absf(x / y - 1.0) > 0.03: rough.append("%s %.0f x %.0f dots to the metre" % [f, x, y])
	var words := load(Signs.AT + "words.png") as Texture2D; if not words.get_image().has_mipmaps(): flat.append("words.png")
	if marks.get("words", "") != JSON.stringify([Signs.WORDS, Signs.PIECES]).md5_text(): stale.append("words")
	expect(stale.is_empty(), "every picture is painted from the table as it is now", stale); expect(tight.is_empty(), "every line keeps a margin of a tenth of the board", tight); expect(cross.is_empty(), "no line touches another, the strip or the point of an arrow", cross)
	expect(tiny.is_empty(), "no letters under 6.4 cm", tiny); expect(flat.is_empty(), "every picture has its small copies for the distance", flat); expect(rough.is_empty(), "240 to 560 dots to the metre (180 on the big boards beside the road), and square ones", rough); p.free()


## ---- everything that is ever said on a strip
func strips() -> void:
	var c := Color.WHITE; var all := {}; all["lift"] = []; all["cabin"] = []
	var stars := func(who: int, n: int, of: int) -> Array: return [["P%d" % (who + 1), c, 1.1]] + range(of).map(func(i: int) -> Array: return ["star_on" if i < n else "star_off", c, 0.30 if i == 0 else 0.14])
	for m: int in [0, 7, 88, 111, 208, 250]:
		for roof: bool in [false, true]:
			for now_: Array in [[["HERE", c]], [["COMING", c], [str(m), c], ["m", c, 0.2]], [["GONE DOWN" if roof else "GONE UP", c]]]: all.lift.append([[["LIFT", c], ["down" if roof else "up", c, 0.4], ["STREET" if roof else "ROOF", c, 0.4]], now_])
			all.cabin.append([[["up" if roof else "down", c], ["ROOF" if roof else "STREET", c, 0.4], [str(m), c], ["m", c, 0.2]]])
	for k: String in ["school", "letters", "skyline"]: all[k] = [[[["Press the button to start", c]]], [[["Done! Play it again?", c]]], [stars.call(0, 3, 6)], [stars.call(0, 6, 6) + stars.call(1, 0, 6)]]
	for need: Dictionary in [DumpJobs.NEED, NibbleJobs.NEED]:		# those on the dump and those in New Nibbling
		for job: String in need: var n: int = need[job]; all["job_" + job] = [DumpJobs.rows_for(n, [-1, -1], false), DumpJobs.rows_for(n, [-1, -1], true), DumpJobs.rows_for(n, [3, -1], false), DumpJobs.rows_for(n, [-1, 0], true), DumpJobs.rows_for(n, [n, 2], false)]
	all["dump_scale"] = [[[["0", c]]], [[["62", c]]], [[["1302", c]]], [[["88888", c]]]]
	for k: String in ["houses", "regatta", "post"]: all[k] = [[[["Take the parcels!" if k == "post" else "Go through the ring!", c]]]]; for t: float in [7.1, 43.2, 111.1, 888.8]: all[k].append([[["BEST", c], ["%.1f" % t, c], ["s", c, 0.2]]])
	all["shove"] = [[[["Stand in the ring, both of you.", c]]], [[["It takes two. Press 2.", c]]], [[["BLUE WINS!", c]]], [[["ORANGE WINS!", c]]], [[["BLUE", c], ["3", c], [":", c, 0.3], ["2", c, 0.3], ["ORANGE", c]]]]
	var none := Signs.ALL.keys().filter(func(id: String) -> bool: return Signs.ALL[id].has("strip") and not all.has(id)); var out := []; var lap := []; var small := 9.0; var which := ""; var many := 0
	for id: String in all:
		var b := Signs.board(id); var _keep := b.get_surface_override_material(0); var full := Signs.size(id); var q: Array = Signs.ALL[id].strip
		for rows: Array in all[id]:
			many += 1; Signs.say(b, rows); var m := b.get_surface_override_material(0) as ShaderMaterial; var spot: PackedVector4Array = m.get_shader_parameter("spot"); var n: int = m.get_shader_parameter("many"); if n != spot.size(): out.append("%s: %d pieces, %d shown" % [id, spot.size(), n])
			var want := 0; for r: Array in rows: for w: Array in r: want += 1 if not Signs._piece(w[0]).is_empty() else String(w[0]).length()
			if want != n: out.append("%s: %d of %d pieces" % [id, n, want])
			for i in n:
				var s := spot[i]; var high := (s.w - s.y) * full.y / 1.36; if high < small: small = high; which = "%s '%s'" % [id, b.get_meta("text")]		# the letters themselves: 1.36 times their height is cut out
				var l := (s.x - 0.5) * full.x; var r := (s.z - 0.5) * full.x; var top := (0.5 - s.y) * full.y - high * 0.18; var low := top - high; if l < q[0] - q[2] * 0.5 + 0.02 or r > q[0] + q[2] * 0.5 - 0.02 or top > q[1] + q[3] * 0.5 or low < q[1] - q[3] * 0.5: out.append("%s '%s' runs over" % [id, b.get_meta("text")])
				if i > 0 and absf(spot[i - 1].y - s.y) < 0.001 and s.x < spot[i - 1].z: lap.append("%s '%s'" % [id, b.get_meta("text")])
		b.free()
	expect(none.is_empty() and out.is_empty(), "all %d things that are ever said fit on their strips" % many, none + out.slice(0, 6)); expect(lap.is_empty(), "and no word runs into the next", lap.slice(0, 6)); expect(small >= 0.045, "the smallest of them is 4.5 cm high or more", "%.1f cm: %s" % [small * 100.0, which])


## ---- the boards themselves, where they are
func own(g: Node) -> Node3D:
	for n: Node in [g.get_parent(), g.get_parent().get_parent()]: if n.has_meta("holds"): return n as Node3D
	return null
## The triangles near a box, in the world, without those of the sign itself.
func near(box: AABB, but: Node) -> PackedVector3Array:
	var out := PackedVector3Array()
	for g in drawn:
		if not is_instance_valid(g) or g == but or but != null and but.is_ancestor_of(g) or seen and not g.is_visible_in_tree() or not (g.global_transform * g.get_aabb()).intersects(box): continue
		if not faces.has(g.mesh): faces[g.mesh] = g.mesh.get_faces()
		var f: PackedVector3Array = faces[g.mesh]; var inv := g.global_transform.affine_inverse(); var mine := inv * box; var at := g.global_transform
		for i in range(0, f.size(), 3):
			var a := f[i]; var b := f[i + 1]; var c := f[i + 2]; if maxf(a.x, maxf(b.x, c.x)) < mine.position.x or minf(a.x, minf(b.x, c.x)) > mine.end.x or maxf(a.y, maxf(b.y, c.y)) < mine.position.y or minf(a.y, minf(b.y, c.y)) > mine.end.y or maxf(a.z, maxf(b.z, c.z)) < mine.position.z or minf(a.z, minf(b.z, c.z)) > mine.end.z: continue
			out.append_array([at * a, at * b, at * c])
	return out
func hit(t: PackedVector3Array, from: Vector3, to: Vector3) -> float:
	var best := 9e9; for i in range(0, t.size(), 3): var p: Variant = Geometry3D.segment_intersects_triangle(from, to, t[i], t[i + 1], t[i + 2]); if p != null: best = minf(best, from.distance_to(p))
	return best
## How much of the letters of a face, and how much of all of it, is hidden behind these triangles when one looks at it from the direction `lean` (sideways and upwards per metre away from it),
## in squares of a centimetre and a half, so that not even a wire slips through: each triangle between the face and `reach` is pushed onto the face along that direction.
func cover(t: PackedVector3Array, at: Transform3D, id: String, side: float, deep: float, reach: float, lean := Vector2.ZERO) -> Vector2:
	var s := Signs.size(id)
	var inv := at.affine_inverse(); var nx := ceili(s.x / 0.015); var ny := ceili(s.y / 0.015); var step := Vector2(s.x / nx, s.y / ny); var got := PackedByteArray(); got.resize(nx * ny); var least := deep * 0.5 + 0.003
	for i in range(0, t.size(), 3):
		var p := PackedVector3Array([inv * t[i], inv * t[i + 1], inv * t[i + 2]]); p = Geometry3D.clip_polygon(p, Plane(Vector3(0, 0, -side), -least)); if p.size() < 3: continue
		p = Geometry3D.clip_polygon(p, Plane(Vector3(0, 0, side), reach)); if p.size() < 3: continue
		var q := PackedVector2Array(); var box := Rect2(); for v in p: var w := Vector2(v.x, v.y) - lean * (v.z * side - deep * 0.5) + s * 0.5; box = Rect2(w, Vector2.ZERO) if q.is_empty() else box.expand(w); q.append(w)
		for x in range(maxi(0, floori(box.position.x / step.x)), mini(nx, ceili(box.end.x / step.x))): for y in range(maxi(0, floori(box.position.y / step.y)), mini(ny, ceili(box.end.y / step.y))): if not got[y * nx + x] and Geometry2D.is_point_in_polygon((Vector2(x, y) + Vector2(0.5, 0.5)) * step, q): got[y * nx + x] = 1
	if got.count(1) == 0: return Vector2.ZERO
	var hidden := 0; var all := 0; for r: Rect2 in lines[id]:
		var x0 := r.position.x if side > 0.0 else s.x - r.end.x; for x in range(floori(x0 / step.x), mini(nx, ceili((x0 + r.size.x) / step.x))): for y in range(floori(r.position.y / step.y), mini(ny, ceili(r.end.y / step.y))): all += 1; hidden += got[y * nx + x]
	return Vector2(float(hidden) / maxi(1, all), float(got.count(1)) / got.size())


func stand(boards: Array[MeshInstance3D]) -> void:
	const FREE := 2.4; var space := main.world.get_world_3d().direct_space_state; var loose := []; var hidden := []; var into := []; var many := {}; var kinds := {}; var high := []
	for b in boards:
		var id: String = b.get_meta("sign"); var held: String = b.get_meta("held", "nothing"); var s := Signs.size(id); var at := b.global_transform; var deep: float = b.get_meta("deep"); many[id] = int(many.get(id, 0)) + 1; kinds[held] = int(kinds.get(held, 0)) + 1; var self_ := own(b); var name_ := "%s at %s" % [id, at.origin.snappedf(0.1)]
		var ground := func(p: Vector3) -> float: var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.3, p + Vector3.DOWN * 8.0, 1)); return h.position.y if h else -9e9
		seen = b.is_visible_in_tree()		# the drains and the whale are switched off while nobody is there; then everything in them counts
		match held:
			"wall":
				var t := near((at * AABB(Vector3(-s.x, -s.y, -0.8) * 0.5, Vector3(s.x, s.y, 0.5))).grow(0.2), self_); var bare := 0; if self_ == null: t = near((at * AABB(Vector3(-s.x, -s.y, -0.8) * 0.5, Vector3(s.x, s.y, 0.5))).grow(0.2), b)
				var k := 0.7 if Signs.ALL[id].look in ["round", "coin", "dial"] else 1.0; for x: float in [-0.46, 0.0, 0.46]: for y: float in [-0.42, 0.42]: var p := at * Vector3(x * s.x * k, y * s.y * k, -deep * 0.5 + 0.01); if hit(t, p, p - at.basis.z * 0.16) > 0.15: bare += 1
				if bare > 2: loose.append("%s: nothing behind %d of 6 places" % [name_, bare])
			"battens": var t := near((at * AABB(Vector3(-s.x, -s.y, -0.8) * 0.5, Vector3(s.x, s.y, 0.5))).grow(0.2), b); for x: float in [-1.0, 1.0]: var p := at * Vector3(x * float(b.get_meta("battens")), 0, -deep * 0.5 + 0.01); if hit(t, p, p - at.basis.z * 0.08) > 0.07: loose.append("%s: no post behind it" % name_)
			"posts":
				var foot: float = b.get_meta("foot"); var x: float = b.get_meta("feet"); var base := self_.global_transform; for side: float in [-1.0, 1.0]: var p := base * Vector3(side * x, 0, 0); var deepest := p.y - foot; var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + base.basis.x * side * 0.16 + Vector3.UP * 0.6, p + base.basis.x * side * 0.16 + Vector3.DOWN * (foot + 3.0), 1)); var y: float = h.position.y if h else -9e9; if y < deepest + 0.05 or y > p.y + 0.35: loose.append("%s: ground %.2f, foot from %.2f to %.2f" % [name_, y, p.y, deepest])
				var least: float = at.origin.y - s.y * 0.5 - float(ground.call(at.origin + at.basis.z * 0.5)); if id != "regatta" and least < 0.9: loose.append("%s: only %.2f m over the ground" % [name_, least])
			"stake": var base := self_.global_position; var y: float = ground.call(base + self_.global_basis.x * 0.3); if absf(y - base.y) > 0.3: loose.append("%s: ground %.2f, stake %.2f" % [name_, y, base.y])
			"legs": var base := self_.global_position; for x: float in [-0.7, 0.7]: for z: float in [-0.5, 0.5]: var y: float = ground.call(self_.global_transform * Vector3(x, 0, z)); if absf(y - base.y) > 0.06: loose.append("%s: ground %.2f, legs %.2f" % [name_, y, base.y])
			"arm": var p := self_.global_transform; var t := near((p * AABB(Vector3(-0.3, -0.4, -0.4), Vector3(0.6, 0.8, 0.5))).grow(0.1), self_); if hit(t, p * Vector3(0, -0.06, 0.05), p * Vector3(0, -0.06, -0.12)) > 0.12: loose.append("%s: no wall behind the arm" % name_)
			"post":		# one iron post at the kerb, the board beside it over the pavement
				var base := self_.global_position; var y: float = ground.call(base + self_.global_basis.z * 0.2); if absf(y - base.y) > 0.15: loose.append("%s: ground %.2f, post %.2f" % [name_, y, base.y])
				for x: float in [-0.5, 0.0, 0.5]: var room: float = at.origin.y - s.y * 0.5 - float(ground.call(at * Vector3(x, 0, 0.35))); if room < 2.3: high.append("%s: %.2f m" % [name_, room])
			"edge": var t := near((at * AABB(Vector3(-s.x, -s.y, -0.4) * 0.5, Vector3(s.x, s.y, 0.4))).grow(0.2), b); if hit(t, at * Vector3(0.6, -s.y * 0.5 + 0.03, 0), at * Vector3(0.6, -s.y * 0.5 - 0.06, 0)) > 0.08: loose.append("%s: nothing below it" % name_)
			"ceiling": var t := near((at * AABB(Vector3(-s.x, -s.y, -0.4) * 0.5, Vector3(s.x, s.y, 0.4))).grow(0.2), b); if hit(t, at * Vector3(0.3, s.y * 0.5 - 0.03, 0), at * Vector3(0.3, s.y * 0.5 + 0.06, 0)) > 0.08: loose.append("%s: does not reach the ceiling" % name_)
			"air": if not String(id) == "star": loose.append("%s: hangs in the air" % name_)
			_: loose.append("%s: nobody says what holds it" % name_)
		# Nothing in front of the letters, and the board in nothing else: straight on, at a slant from both sides, and from below if it hangs over people's heads, what holds it included.
		var both: bool = b.get_meta("both"); var reach: float = minf(FREE, maxf(s.x, s.y) * 1.8) if held != "ceiling" else 0.5
		for side: float in ([1.0, -1.0] if both else [1.0]):
			var zone := (at * AABB(Vector3(-s.x * 0.5 - 1.0, -s.y * 0.5 - 0.4, 0.0 if side > 0.0 else -reach), Vector3(s.x + 2.0, s.y + 0.8, reach))).grow(0.05); var t := near(zone, b); var shut := cover(t, at, id, side, deep, reach); var slant := Vector2.ZERO; var which := ""
			for lean: Vector2 in [Vector2(-0.68, 0), Vector2(0.68, 0)] + ([Vector2(0, -0.6)] if held in ["wall", "posts"] or held == "edge" and side > 0.0 else []): var c := cover(t, at, id, side, deep, minf(reach, 0.9), lean); if c.x > slant.x: slant = c; which = str(lean)
			if arg("--list", "") != "": say("hidden", "%s%s: letters %.2f %%, all %.2f %%; at a slant letters %.1f %%, all %.1f %% %s" % [name_, "" if side > 0.0 else " (back)", shut.x * 100.0, shut.y * 100.0, slant.x * 100.0, slant.y * 100.0, which])
			if shut.x > 0.002 or slant.x > 0.12:
				var by := []; for g in drawn:
					if not is_instance_valid(g) or g == b or self_ and self_.is_ancestor_of(g) or not (g.global_transform * g.get_aabb()).intersects(zone) or seen and not g.is_visible_in_tree(): continue
					var f: PackedVector3Array = faces[g.mesh]; var m := g.global_transform; var many_ := 0; for i in 11: for j in 5:
						var p := at * Vector3((i / 10.0 - 0.5) * s.x * 0.94, (j / 4.0 - 0.5) * s.y * 0.88, side * (deep * 0.5 + 0.004)); for k in range(0, f.size(), 3): if Geometry3D.segment_intersects_triangle(p, p + at.basis.z * side * reach, m * f[k], m * f[k + 1], m * f[k + 2]) != null: many_ += 1; break
					if many_: by.append("%s x%d %s" % [String(main.get_path_to(g)).right(46), many_, g.mesh.surface_get_material(0).resource_name if g.mesh.surface_get_material(0) else ""])
				hidden.append("%s%s: %.1f %% of the letters, %.1f %% at a slant %s; by: %s" % [name_, "" if side > 0.0 else " (back)", shut.x * 100.0, slant.x * 100.0, which, by.slice(0, 5)])
		for o in boards:		# and no two in each other
			if o == b or held == "post" and own(o) == self_ or o.global_position.distance_to(at.origin) > (s.length() + Signs.size(o.get_meta("sign")).length()) * 0.5 + 0.1: continue
			var inv := o.global_transform.affine_inverse(); var z := Signs.size(o.get_meta("sign")); for i in 13: for j in 7: var p := inv * (at * Vector3((i / 12.0 - 0.5) * s.x, (j / 6.0 - 0.5) * s.y, 0)); if absf(p.x) < z.x * 0.5 and absf(p.y) < z.y * 0.5 and absf(p.z) < 0.09: into.append("%s in %s" % [name_, o.get_meta("sign")]); break
		if arg("--list", "") != "": say("board", "%s | %s | %s" % [name_, held, b.get_meta("text", "")])
		if held in ["wall", "arm"] and id != "cabin": var y: float = at.origin.y - s.y * 0.5 - float(ground.call(at.origin + (at.basis.z if held == "wall" else -at.basis.x) * (2.6 if at.origin.y < 100.0 else 0.9))); if y < (1.0 if id in ["captain", "lost"] else 2.3): high.append("%s: %.2f m" % [name_, y])
		await get_tree().process_frame
	say("boards", many); say("held by", kinds); var none := Signs.ALL.keys().filter(func(id: String) -> bool: return not many.has(id)); expect(none.is_empty(), "every painted sign is somewhere in the world (%d boards)" % boards.size(), none)
	expect(loose.is_empty(), "every board hangs or stands on something", loose); expect(hidden.is_empty(), "nothing covers the letters", hidden); expect(into.is_empty(), "no two boards in each other", into); expect(high.is_empty(), "nobody bumps their head", high)


## A picture of each, from the front, from the side and, if it has one, from behind.
func shots(boards: Array[MeshInstance3D]) -> void:
	var out := []; var had := {}
	for b in boards:
		var id: String = b.get_meta("sign"); had[id] = int(had.get(id, 0)) + 1; if had[id] > (2 if id in ["lift", "school"] else 1): continue
		var s := Signs.size(id); var at := b.global_transform; var c := at.origin; var x := at.basis.x.normalized(); var z := at.basis.z.normalized(); if id == "star": x = Vector3.RIGHT; z = Vector3.BACK
		var d := maxf(s.x * 1.05, s.y * 2.0) + 0.7; if b.get_meta("held") == "ceiling": d = 1.1
		for q: Array in [["f", z], ["s", (z * 0.75 + x * 0.66).normalized()]] + ([["b", -z]] if b.get_meta("both") else []): var p: Vector3 = c + (q[1] as Vector3) * d + Vector3.UP * minf(0.2, d * 0.1); out.append(["%s_%d_%s" % [id, had[id], q[0]], [p.x, p.y, p.z], [c.x, c.y, c.z], 60])
	var f := FileAccess.open(arg("--shots", ""), FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close(); say("shots", out.size())
