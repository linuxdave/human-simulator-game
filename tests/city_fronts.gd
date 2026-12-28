extends Node
## Every front that stands in the city, once: whoever looks at it from the street, straight or aslant, sees the front, a shop or a room behind the glass, but never past it into the
## house and out on the other side. And nowhere in the city, down to what lies in the shop windows, do two surfaces of different looks lie in the same place, where they would shimmer.
## It needs neither the game nor a window. --show 12
const AIMS := [Vector2(0, 0), Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(-1.2, 0), Vector2(1.2, 0), Vector2(-0.35, 0.3), Vector2(0.35, 0.3), Vector2(-0.8, -0.2), Vector2(0.8, -0.2)]		# how far a look goes to the side and up for every metre it goes in
const ACROSS := 0.11
const UP := 0.19
const HAND := 0.04
const SAME := 0.0012				# closer together than this, the picture cannot tell which of the two is in front
const SPOT := 0.0060				# and this much of it, in square metres, is enough to be seen
var total := 0
var bad := 0
var jobs: Array[Dictionary] = []
var kits: Array[Dictionary] = []


func check(ok: bool, what: String, detail: Variant = "") -> void: total += 1; bad += int(not ok); print("CITY_FRONTS %s %s%s" % ["PASS" if ok else "FAIL", what, "" if str(detail) == "" else " (%s)" % str(detail).left(1500)])


func _ready() -> void:
	var args := OS.get_cmdline_user_args(); var most := int(args[args.find("--show") + 1]) if args.has("--show") else 12; var seen := {}; var turns := {}; var houses := 0; var made: Array[MuseBlock] = []; var city := MuseCityGenerator.new(); var rng := RandomNumberGenerator.new(); rng.seed = MuseCityGenerator.SEED
	for b: Dictionary in MuseCityPlan.blocks(rng, city._district_at):
		var m := MuseBlock.make(b, turns)
		for f in m.fronts():
			houses += 1
			for key: Array in [f.shop, f.upper]:
				for far: bool in [false, true]:
					var k := key.duplicate(); if k[0] == "shop": k[5] = ""		# cloth hides nothing that ought to be there
					k.append(far); if seen.has(k): continue
					seen[k] = true; jobs.append({ "key": k, "far": far, "holes": [], "looks": 0 })
		made.append(m)
	for b: Dictionary in MuseCityPlan.open_plots(): made.append(MuseBlock.make(b, turns))
	city.free(); MuseBlock.stock(made)
	var job := WorkerThreadPool.add_group_task(_look, jobs.size(), -1, true, "fronts"); while not WorkerThreadPool.is_group_task_completed(job): await get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(job); var looks := 0; for j in jobs: looks += j.looks
	print("CITY_FRONTS fronts %d, kinds %d, looks %d" % [houses, jobs.size(), looks]); check(jobs.size() > 100 and looks > 100000, "there is something to look at", jobs.size())
	for far: bool in [false, true]:
		for sort: String in ["shop", "upper"]:
			var all := jobs.filter(func(j: Dictionary) -> bool: return j.far == far and j.key[0] == sort); var open := all.filter(func(j: Dictionary) -> bool: return not j.holes.is_empty()); open.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.holes.size() > q.holes.size())
			check(open.is_empty(), "%s, %s: nobody sees through any of the %d" % [{ "shop": "ground floors", "upper": "upper floors" }[sort], "from far off" if far else "near by", all.size()], "" if open.is_empty() else "%d open, " % open.size() + str(open.slice(0, most).map(func(j: Dictionary) -> String: return "%s: %d at %s" % [j.key, j.holes.size(), j.holes[j.holes.size() / 2]])))
	for k: Array in MuseBlock._store: kits.append({ "name": str(k), "kit": MuseBlock._store[k].kit, "at": [] })
	for m in made:
		for part: String in ["ground", "things", "tower", "goods"]: if m.get(part): kits.append({ "name": "%s of %s" % [part, m.plan.id], "kit": m.get(part), "at": [] })
	job = WorkerThreadPool.add_group_task(_double, kits.size(), -1, true, "surfaces"); while not WorkerThreadPool.is_group_task_completed(job): await get_tree().process_frame
	WorkerThreadPool.wait_for_group_task_completion(job); var twice := kits.filter(func(k: Dictionary) -> bool: return not k.at.is_empty()); twice.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.at.size() > q.at.size())
	for k in twice.slice(0, most): k.at.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0]); print("CITY_FRONTS twice | %s | %d | %s" % [k.name, k.at.size(), str(k.at.slice(0, 5 if most < 100 else 400))])
	check(kits.size() > 400 and twice.is_empty(), "nowhere do two surfaces lie in the same place: %d pieces of the city" % kits.size(), "" if twice.is_empty() else "%d with such places" % twice.size())
	for m in made: m.free()
	MuseBlock.forget(); print("CITY_FRONTS_DONE %d / %d passed" % [total - bad, total]); get_tree().quit(0 if bad == 0 else 1)


## One front. A hole is where a look meets nothing that is drawn, and those a hand's breadth beside it do not either. The backs of things are not drawn: one looks through them at what comes next.
func _look(i: int) -> void:
	var j := jobs[i]; var k: Array = j.key; var shop: bool = k[0] == "shop"; var kit := MuseShops.lay(k[1], k[2], k[3], k[4], "", j.far) if shop else MuseFronts.lay(k[1], k[2], k[3], k[4], j.far)
	var faces := PackedVector3Array(); for q in kit.idx: faces.append(kit.v[q])
	var body := TriangleMesh.new(); body.create_from_faces(faces); var w: float = k[2]; var low := 0.10 if shop else MuseFronts.HALL + 0.10; var high: float = MuseFronts.HALL - 0.10 if shop else MuseFronts.HALL + MuseFronts.DESIGNS[k[1]].fh * k[3] - 0.10
	var x := -w * 0.5 + 0.06
	while x < w * 0.5 - 0.05:
		var y := low
		while y < high:
			for a: Vector2 in AIMS:
				j.looks += 1; var dir := Vector3(a.x, a.y, -1.0).normalized(); if not _open(body, faces, Vector3(x, y, 0.0), dir): continue
				if [Vector3(HAND, 0, 0), Vector3(-HAND, 0, 0), Vector3(0, HAND, 0), Vector3(0, -HAND, 0)].all(func(o: Vector3) -> bool: return _open(body, faces, Vector3(x, y, 0.0) + o, dir)): j.holes.append("(%.2f, %.2f) %s" % [x, y, a])
			y += UP
		x += ACROSS


func _open(body: TriangleMesh, faces: PackedVector3Array, at: Vector3, dir: Vector3) -> bool:
	var from := at - dir * 2.4 / absf(dir.z)
	for n in 24:
		var hit := body.intersect_ray(from, dir); if hit.is_empty(): return true
		var f: int = hit.face_index * 3; if (faces[f + 2] - faces[f]).cross(faces[f + 1] - faces[f]).dot(dir) <= 0.0: return false
		from = hit.position + dir * 0.001
	return false


## Two triangles that face the same way in the same plane, share a spot, and do not look the same.
func _double(i: int) -> void:
	var k: MuseKit = kits[i].kit; var at := {}; var tri: Array[Array] = []
	for t in range(0, k.idx.size(), 3):
		var a := k.v[k.idx[t]]; var b := k.v[k.idx[t + 1]]; var c := k.v[k.idx[t + 2]]; var n := (c - a).cross(b - a); if n.length() < SPOT: continue
		n = n.normalized(); var box := AABB(a, Vector3.ZERO).expand(b).expand(c); var d := n.dot(a); var key := [roundi(n.x * 200.0), roundi(n.y * 200.0), roundi(n.z * 200.0), floori((d + 0.0037) / 0.02)]; at.get_or_add(key, []).append(tri.size()); tri.append([a, b, c, n, d, box.grow(0.0001), k.uv2[k.idx[t]], k.col[k.idx[t]]])
	for key: Array in at:
		var here: Array = at[key]; here.sort_custom(func(p: int, q: int) -> bool: return tri[p][5].position.x < tri[q][5].position.x)
		for x in here.size():
			var p := tri[here[x]]; var far: float = p[5].end.x
			for y in range(x + 1, here.size()):
				var q := tri[here[y]]; if q[5].position.x > far: break
				if absf(p[4] - q[4]) > SAME or not p[5].intersects(q[5]) or p[6] == q[6] and _like(p[7], q[7]): continue
				var u: Vector3 = (p[1] - p[0]).normalized(); var w: Vector3 = (p[3] as Vector3).cross(u); var one := PackedVector2Array(); var two := PackedVector2Array()
				for e in 3: one.append(Vector2(u.dot(p[e]), w.dot(p[e]))); two.append(Vector2(u.dot(q[e]), w.dot(q[e])))
				var spot := 0.0; var mid := Vector3.ZERO
				for part in Geometry2D.intersect_polygons(one, two): spot += _area(part); var m := Vector2.ZERO; for z in part: m += z / part.size(); mid = u * m.x + w * m.y + (p[3] as Vector3) * float(p[4])
				if spot > SPOT: kits[i].at.append([snappedf(spot, 0.001), mid.snappedf(0.01), (p[3] as Vector3).snappedf(0.01), p[6], q[6], (p[7] as Color).to_html(false), (q[7] as Color).to_html(false)])


func _like(p: Color, q: Color) -> bool: return absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) < 0.2
func _area(p: PackedVector2Array) -> float:
	var sum := 0.0; for i in p.size(): sum += p[i].cross(p[(i + 1) % p.size()])
	return absf(sum) * 0.5
