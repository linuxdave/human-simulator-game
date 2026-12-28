extends "res://tests/v20_review/base.gd"
## Where can one get in and not out again? A flood over every floor of a piece of the world with the Human's own size, step, jump and slope,
## then the same thing backwards. What is only in the first one is a trap.
## --rect x0,z0,x1,z1  --step 1.0  --climb 2.0  --home x,y,z  --out <file prefix>  --from <highest y looked at> --to <lowest>
## Also for what is not under the sky: --drains, and --belly <how far the lake has come up>, whose rooms lie far above the town.
## --all 3.0: it begins not only at home but on every floor of that grid, so that it finds the yards as well into which there is no way on foot.
## --over: a jump also goes over a wall that is thinner than the grid, such as the low one round a roof, with whatever fall there is behind it.
## --saves: and every game saved on the old island of the city must go on at a place with a way home.
const Town := preload("res://tests/city_v24/town.gd")
const SLOPE := 0.6157		# cos 52 degrees, Human.floor_max_angle
var step := 1.0; var climb := 2.0; var x0 := 0.0; var z0 := 0.0; var nx := 0; var nz := 0
var space: PhysicsDirectSpaceState3D
var cap := CapsuleShape3D.new()
var cells := {}				# cell -> node numbers
var pos := PackedVector3Array(); var steep := PackedByteArray(); var wet := PackedByteArray(); var cell_of := PackedInt32Array(); var rest := PackedFloat32Array()		# how far above the floor the round foot of the capsule touches nothing: a cast that starts inside something does not see it
var out_edges: Array[PackedInt32Array] = []
var top := 90.0; var foot := -14.0; var sea := 0.0; var over_ := false; var dry := false		# dry: whoever gets there has to get back without swimming
var parent := {}
func v3(s: String) -> Vector3: var a := s.split_floats(","); return Vector3(a[0], a[1], a[2])
func _ready() -> void:
	await boot("TRAPS"); await ticks(20); var r := arg("--rect", "60,-20,170,200").split_floats(","); step = float(arg("--step", "1.0")); climb = float(arg("--climb", "2.0")); x0 = r[0]; z0 = r[1]; nx = int((r[2] - r[0]) / step) + 1; nz = int((r[3] - r[1]) / step) + 1
	space = main.get_world_3d().direct_space_state; cap.radius = 0.25; cap.height = 1.5; dry = flag("--dry"); over_ = flag("--over"); top = float(arg("--from", "90")); foot = float(arg("--to", "-14")); main.human.put(Vector3(103, 300, 60)); main.human.collision_layer = 0
	if flag("--drains"): main.world.drains._see(true)
	if arg("--belly", "") != "": var b: Belly = main.world.deep.belly; b._open(true); b._tidy(); await ticks(30); b.level = Belly.AT.y + float(arg("--belly", "0")); await ticks(120); b.set_physics_process(false); say("the wreck", b.wreck.global_position)
	var home := v3(arg("--home", "96.8,14.5,50.6")); sea = main.world.surface(home); get_tree().paused = true
	var t0 := Time.get_ticks_msec(); var start := near(home); if start < 0: say("no floor at home", home); done(); return
	say("start", "%s; next to it %s" % [pos[start], str(Array(edges(start)).map(func(b: int) -> Vector3: return pos[b]))]); if flag("--debug"):
		for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]: var c := cell_of[start]; for b in floors(c % nx + d.x, c / nx + d.y): say("neighbour", "%s steep %d wet %d rise %.2f up %s across %s" % [pos[b], steep[b], wet[b], pos[b].y - pos[start].y, way(pos[start] + Vector3.UP * 0.12, Vector3.UP * 0.13), way(pos[start] + Vector3.UP * 0.24, Vector3(d.x, 0, d.y) * step)])
	var queue := PackedInt32Array([start]); var seen := {start: true}; var q := 0; var top_ms := float(arg("--limit", "100")) * 1000.0
	var all := roundi(float(arg("--all", "0")) / step)
	if all > 0:
		for j in range(0, nz, all): for i in range(0, nx, all): for k in floors(i, j): if not steep[k] and not wet[k] and not seen.has(k): seen[k] = true; queue.append(k)
		say("begins at", "%d places" % queue.size())
	while q < queue.size():
		var a := queue[q]; q += 1
		for b in edges(a): if not seen.has(b): seen[b] = true; queue.append(b); parent[b] = a
		if q % 4000 == 0 and Time.get_ticks_msec() - t0 > top_ms: say("OUT OF TIME", "%d places looked at, %d waiting" % [q, queue.size() - q]); break
	var back: Array[PackedInt32Array] = []; back.resize(pos.size())
	for a in out_edges.size(): for b in out_edges[a]: back[b].append(a)
	var safe := {start: true}; var st := PackedInt32Array([start]); var onward := {}; var s_ := 0
	while s_ < st.size():
		var a := st[s_]; s_ += 1
		for b in back[a]: if not safe.has(b): safe[b] = true; onward[b] = a; st.append(b)
	var bad := {}; for a: int in seen: if not safe.has(a): bad[a] = true		# floors, and also steep places that lead nowhere: whoever slides into a notch between two walls stands on nothing and cannot jump
	var under := []; for a: int in safe: if body(a).y < main.world.terrain.height_at(pos[a].x, pos[a].z) - 1.2: under.append(body(a).snappedf(0.1))
	say("below the ground", "%d of the places one gets to and away from are more than 1.2 m under the terrain, %s" % [under.size(), under.slice(0, 8)])
	# joined into pockets
	var pockets := []; var used := {}
	for s: int in bad:
		if used.has(s): continue
		var p := [s]; used[s] = true; var i := 0
		while i < p.size():
			var a: int = p[i]; i += 1
			for l: PackedInt32Array in [out_edges[a], back[a]]: for b in l: if not used.has(b) and not safe.has(b): used[b] = true; p.append(b)
		pockets.append(p)
	pockets.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	say("places", "%d reachable on %d cells, %d safe, %d in %d pockets without a way out (%d of them level enough to stand on), %.1f s" % [seen.size(), cells.size(), safe.size(), bad.size(), pockets.size(), bad.keys().filter(func(k: int) -> bool: return steep[k] == 0).size(), (Time.get_ticks_msec() - t0) / 1000.0])
	var list := []
	for p: Array in pockets:
		var box := AABB(pos[p[0]], Vector3.ZERO); var mid := Vector3.ZERO; for k: int in p: box = box.expand(pos[k]); mid += pos[k]
		mid /= p.size(); var best := p[0] as int; for k: int in p: if pos[k].distance_to(mid) < pos[best].distance_to(mid): best = k
		var at := body(best)
		var above := main.world.terrain.height_at(pos[best].x, pos[best].z) - pos[best].y; var roof := space.intersect_ray(PhysicsRayQueryParameters3D.create(pos[best] + Vector3.UP * 0.5, pos[best] + Vector3.UP * 40.0, 1)); var over := "open sky" if roof.is_empty() else "roof %.1f m up" % (roof.position.y - pos[best].y)
		list.append({"n": p.size(), "at": [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)], "level": p.any(func(k: int) -> bool: return steep[k] == 0), "spots": range(0, p.size(), maxi(p.size() / 12, 1)).map(func(i: int) -> Array: return [snappedf(body(p[i]).x, 0.01), snappedf(body(p[i]).y, 0.01), snappedf(body(p[i]).z, 0.01)]), "box": [snappedf(box.position.x, 0.1), snappedf(box.position.y, 0.1), snappedf(box.position.z, 0.1), snappedf(box.end.x, 0.1), snappedf(box.end.y, 0.1), snappedf(box.end.z, 0.1)], "wet": wet[best], "over": over, "way_in": way_in(p, safe)})
		if list.size() <= int(arg("--show", "40")): say("pocket %d" % list.size(), "%d places round %s, %s x %s m, %s%s%s, %d to stand on" % [p.size(), pos[best].snappedf(0.1), snappedf(box.size.x + step, 0.1), snappedf(box.size.z + step, 0.1), over, ", in water" if wet[best] else "", ", %.1f m under the ground" % above if above > 0.5 else "", p.filter(func(k: int) -> bool: return steep[k] == 0).size()])
	if arg("--route", "") != "":		# the way there from home, a few corners of it
		var goal := near(v3(arg("--route", ""))); var chain := []; var a := goal
		while parent.has(a): chain.append(pos[a]); a = parent[a]
		chain.reverse(); var jump := 0.0; for i in range(1, chain.size()): jump = maxf(jump, chain[i].y - chain[i - 1].y)
		var home_ := []; a = goal; while onward.has(a): home_.append(pos[a]); a = onward[a]
		say("route back", "%s, %d places, %s" % ["found" if safe.has(goal) else "NONE", home_.size(), " ".join(range(0, home_.size(), 6).map(func(i: int) -> String: return "%.1f,%.1f,%.1f" % [home_[i].x, home_[i].y, home_[i].z]))])
		say("route", "%s, %d places, highest step %.2f m, %s" % ["found" if seen.has(goal) else "NONE", chain.size(), jump, " ".join(range(0, chain.size(), 8).map(func(i: int) -> String: return "%.1f,%.1f,%.1f" % [chain[i].x, chain[i].y, chain[i].z]))])
	if flag("--saves"):
		var old := Town.old_spots(); var lost := []; var far := 0.0; var furthest := ""; var moved := 0; var high := 0; var t1 := Time.get_ticks_msec()
		for p in old:
			var to: Vector3 = main.muse_city.safe_start(p); var told := "%s -> %s" % [p.snappedf(0.1), to.snappedf(0.1)]; var d := Vector2(p.x - to.x, p.z - to.z).length(); moved += int(d > 0.3); if d > far: far = d; furthest = told
			if home_from(to, safe): continue
			if MuseCityConfig.landing(to): high += 1; continue		# up there where a lift ends or a helicopter lands
			to = main.human.way_out.good(to); told += " -> %s" % to.snappedf(0.1)		# the game asks once more before it puts anybody there
			if not home_from(to, safe) and not main.human.way_out.has_one(to): lost.append("%s%s" % ["" if to.y > 6.0 else "yard " if MuseCityConfig.wall(to) > 0.3 else "sea " if MuseCityConfig.shore(to) < 0.0 else "street ", told] if to.y <= 6.0 else "roof " + told)
		expect(old.size() > 40000 and lost.is_empty(), "from every place where a game was saved on the old island there is a way home on foot", "%d places, %d of them moved, %.0f m at most: %s; %d on the roof of a tower with a lift or a landing; %.1f s; without: %d %s" % [old.size(), moved, far, furthest, high, (Time.get_ticks_msec() - t1) / 1000.0, lost.size(), lost.slice(0, 40)])
		if arg("--out", "") != "": var l := FileAccess.open(arg("--out", "") + ".lost", FileAccess.WRITE); l.store_string("\n".join(lost)); l.close()
	if flag("--verify"): await verify(list, safe)
	if arg("--out", "") != "":
		var f := FileAccess.open(arg("--out", "") + ".json", FileAccess.WRITE); f.store_string(JSON.stringify(list)); f.close()
		var img := Image.create_empty(nx, nz, false, Image.FORMAT_RGB8); img.fill(Color(0.12, 0.12, 0.14))
		for a: int in seen:
			var c := cell_of[a]; var at := Vector2i(c % nx, c / nx); var now := img.get_pixelv(at); var col := Color(0.9, 0.1, 0.1) if bad.has(a) else (Color(0.15, 0.3, 0.75) if wet[a] else Color(0.45, 0.42, 0.35) if steep[a] else Color(0.25, 0.55, 0.25).lightened(clampf(pos[a].y / 40.0, 0.0, 0.6)))
			if now.r < 0.85: img.set_pixelv(at, col)
		img.resize(nx * 3, nz * 3, Image.INTERPOLATE_NEAREST); img.save_png(arg("--out", "") + ".png")
		var some := PackedVector3Array(); var every := maxi(safe.size() / 3000, 1); var n_ := 0		# a few thousand good places all over it, for way_out.gd
		for a: int in safe:
			n_ += 1; if n_ % every == 0: some.append(pos[a] + Vector3.UP * rest[a])
		var g := FileAccess.open(arg("--out", "") + ".good", FileAccess.WRITE); g.store_var(some); g.close()
	await judge(list); done()
## For a test that knows what the pockets of its own neighbourhood mean (tests/city_v24/stranded.gd).
func judge(_list: Array) -> void: pass
## Whether one gets from that spot to where one gets home from.
func home_from(p: Vector3, safe: Dictionary) -> bool:
	var c := Vector2i(roundi((p.x - x0) / step), roundi((p.z - z0) / step)); var here := []
	for dz in range(-1, 2): for dx in range(-1, 2): for k in floors(c.x + dx, c.y + dz):
		if absf(pos[k].y - p.y) < 0.7: here.append(k); if safe.has(k): return true
	var on := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 0.5, 1)); if on and "CityTraffic" in str((on.collider as Node).get_path()): return true		# a parked car: one jumps down, whatever the grid thinks
	var been := {}; for k: int in here: been[k] = true
	while here.size() and been.size() < 3000:
		for b in edges(here.pop_front()): if safe.has(b): return true
		else: if not been.has(b): been[b] = true; here.append(b)
	return false
## The real Human is dropped into a pocket and tries everything a child would: sixteen ways round, running, jumping and flapping. Out is where the flood says one can go home from.
func verify(list: Array, safe: Dictionary) -> void:
	var good := {}; for a: int in safe: (good.get_or_add(cell_of[a], []) as Array).append(pos[a].y)
	get_tree().paused = false; var h := main.human; h.collision_layer = 2 | 8; h.puppet = {"move": Vector3.ZERO}; var lane := arg("--lane", "0/1").split("/"); var caught := 0; var tried := 0
	var home_free := func() -> bool:
		if not (h.is_on_floor() or h.state == Human.SWIM): return false
		var c := roundi((h.global_position.z - z0) / step) * nx + roundi((h.global_position.x - x0) / step); if not good.has(c): return false
		for y: float in good[c]: if absf(y - h.global_position.y) < 0.5: return true
		return false
	for i in list.size():
		if i % int(lane[1]) != int(lane[0]) or i >= int(arg("--most", "40")): continue
		var at := Vector3(list[i].at[0], list[i].at[1], list[i].at[2]); h.put(at + Vector3.UP * 0.35); h.puppet = {"move": Vector3.ZERO}; h.flapped = false; tried += 1; await ticks(90); var began := h.global_position; var out := false; var far := 0.0; var floor_ := 0; var n := 0
		for k in 32:
			if out: break
			var a := TAU * (k * 5 % 16) / 16.0
			for t in 150:
				h.puppet = {"move": Vector3(sin(a), 0, cos(a)), "run": 1, "jump": 2 if t % 48 == 6 or t % 48 == 30 else 1}; await get_tree().physics_frame; n += 1; if h.is_on_floor(): floor_ += 1
				far = maxf(far, h.global_position.distance_to(began))
				if t % 6 == 0 and home_free.call(): out = true; break
		if not out: caught += 1
		list[i].stuck = not out; say("dropped into pocket %d" % (i + 1), "%s: %s after %.0f s; came %.1f m far, on its feet %d%% of the time, now at %s" % [at, "GOT OUT" if out else "STUCK", n / 120.0, far, 100 * floor_ / maxi(n, 1), h.global_position.snappedf(0.1)])
	say("verified", "%d of %d pockets held a real Human" % [caught, tried]); get_tree().paused = true
## Where the feet of a body are that rests on a floor: over a steep one its round foot stays well above the point right under it.
func body(k: int) -> Vector3: return pos[k] + Vector3.UP * rest[k]
## The last safe places on the way into a pocket, and the first ones in it.
func way_in(p: Array, safe: Dictionary) -> Array:
	var first := -1; for k: int in p: if first < 0 or k < first: first = k
	var chain := [first]; var a := first
	while parent.has(a) and chain.size() < 400: a = parent[a]; chain.append(a)
	chain.reverse(); var cut := 0; for i in chain.size(): if safe.has(chain[i]): cut = i
	return chain.slice(maxi(cut - 5, 0)).map(func(k: int) -> Array: return [snappedf(pos[k].x, 0.01), snappedf(body(k).y, 0.01), snappedf(pos[k].z, 0.01), 1 if safe.has(k) else 0, snappedf(main.world.terrain.height_at(pos[k].x, pos[k].z), 0.01)])
func near(p: Vector3) -> int:
	var c := Vector2i(roundi((p.x - x0) / step), roundi((p.z - z0) / step)); var best := -1
	for dz in range(-3, 4): for dx in range(-3, 4):
		for k: int in floors(c.x + dx, c.y + dz): if steep[k] == 0 and (best < 0 or pos[k].distance_to(p) < pos[best].distance_to(p)): best = k
	return best
## Every floor of one cell that a Human fits on, and the surface of the sea.
func floors(i: int, j: int) -> PackedInt32Array:
	if i < 0 or j < 0 or i >= nx or j >= nz: return PackedInt32Array()
	var c := j * nx + i; if cells.has(c): return cells[c]
	var out := PackedInt32Array(); var x := x0 + i * step; var z := z0 + j * step; var y := top; var q := PhysicsRayQueryParameters3D.create(Vector3(x, y, z), Vector3(x, foot, z), 1); var lowest := 1e9
	for n in 14:
		q.from = Vector3(x, y, z); var h := space.intersect_ray(q)
		if h.is_empty(): break
		y = h.position.y - 0.06; lowest = h.position.y
		if h.normal.y < 0.12: continue
		if h.position.y < sea - 1.15: break
		var up: float = 0.05 + 0.25 * (1.0 / h.normal.y - 1.0); var may := false
		for k in 4:
			may = fits(h.position + Vector3.UP * up)
			if may: break
			up += 0.09
		if may: out.append(node(c, h.position, h.normal.y < SLOPE, false, up))
	if not dry and (lowest < sea - 1.15 or lowest > 1e8) and main.world.bed(Vector3(x, sea, z)) < sea - 1.15 and fits(Vector3(x, sea - 1.0, z)): out.append(node(c, Vector3(x, sea - 1.0, z), false, true, 0.0))
	cells[c] = out; return out
func node(c: int, p: Vector3, s: bool, w: bool, r: float) -> int: rest.append(r); pos.append(p); steep.append(1 if s else 0); wet.append(1 if w else 0); cell_of.append(c); out_edges.append(PackedInt32Array()); return pos.size() - 1
var _q := PhysicsShapeQueryParameters3D.new()
func fits(p: Vector3) -> bool: _q.shape = cap; _q.collision_mask = 1; _q.margin = 0.0; _q.transform = Transform3D(Basis(), p + Vector3.UP * 0.75); _q.motion = Vector3.ZERO; return space.intersect_shape(_q, 1).is_empty()
func way(from: Vector3, move: Vector3) -> bool: _q.shape = cap; _q.collision_mask = 1; _q.margin = 0.0; _q.transform = Transform3D(Basis(), from + Vector3.UP * 0.75); _q.motion = move; var r := space.cast_motion(_q); return r.size() == 0 or r[0] > 0.985
func edges(a: int) -> PackedInt32Array:
	var c := cell_of[a]; var i := c % nx; var j := c / nx; var out := PackedInt32Array(); var p := pos[a]
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		for b in floors(i + d.x, j + d.y):
			var q := pos[b]; var rise := q.y - p.y
			var may := _between(p, q) if wet[a] and wet[b] else rise < 1.0 + minf(climb - 1.0, 1.0) and _hop(p, q, rest[a], rest[b]) if wet[a] else rise < 0.05 and _hop(p, q, rest[a], rest[b]) if steep[a] else rise <= climb and _hop(p, q, rest[a], rest[b])
			if may: out.append(b)
	if steep[a] and not wet[a] and not Array(out).any(func(b: int) -> bool: return pos[b].y < p.y - 0.05):		# a notch where one slides no further: from there one can push off as from a floor, see Human.hung
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			for b in floors(i + d.x, j + d.y): if not out.has(b) and pos[b].y - p.y <= climb and _hop(p, pos[b], rest[a], rest[b]): out.append(b)
	out_edges[a] = out; return out
func _between(p: Vector3, q: Vector3) -> bool: return way(p, q - p)
## Up on the spot if need be, across, and down again.
func _hop(p: Vector3, q: Vector3, a: float, b: float) -> bool:
	var from := p + Vector3.UP * a; var to := q + Vector3.UP * b; if absf(q.y - p.y) < Vector2(q.x - p.x, q.z - p.z).length() * 1.28 and way(from, to - from): return true		# along the slope, under whatever hangs over it
	var flat := Vector3(q.x - p.x, 0, q.z - p.z); var lift := maxf(to.y - from.y, 0.0) + 0.06
	if fits(from + Vector3.UP * lift) and way(from, Vector3.UP * lift) and fits(from + Vector3.UP * lift + flat) and way(from + Vector3.UP * lift, flat) and _down(from + Vector3.UP * lift + flat, to): return true
	if to.y - from.y > 0.4 or absf(q.y - p.y) > 1.5 and not over_: return false
	for more: float in [0.5, climb - 0.6] if over_ else [0.5]:		# over a kerb or a root on the way
		if fits(from + Vector3.UP * (lift + more)) and way(from, Vector3.UP * (lift + more)) and fits(from + Vector3.UP * (lift + more) + flat) and way(from + Vector3.UP * (lift + more), flat) and _down(from + Vector3.UP * (lift + more) + flat, to): return true
	return false
## Whether falling from there ends on that floor, and not on another one above it.
func _down(from: Vector3, to: Vector3) -> bool: return from.y - to.y < 0.02 or way(from, to - from)
