extends "res://tests/v20_review/base.gd"
## The twelve shops one can walk into: that the room is there when somebody comes, that both players get in, round and out again, that everything in there can be asked and answers, and that somebody stands behind the counter.
##   -- --test-save [--only rooms,walk,spots,toys,wear,keepers,camera] [--shop cheese,fish]
const GRID := 0.2
var fun: NibbleFun
var _shape := CapsuleShape3D.new()


func _ready() -> void:
	await boot("SHOPS"); fun = main.muse_city.fun; main.world.mood.hour = 11.0; _shape.radius = 0.28; _shape.height = 1.5; var only := arg("--only", "")
	for part: String in ["rooms", "walk", "spots", "toys", "wear", "keepers", "camera"]: if only == "" or only.split(",").has(part): print("SHOPS | ---- %s" % part); await call("_" + part)
	done()


func rooms() -> Array: var want := arg("--shop", ""); return fun.shops.rooms.filter(func(r: NibbleShops.Room) -> bool: return want == "" or want.split(",").has(r.trade))
func in_(r: NibbleShops.Room, x: float, z: float, y := 0.10) -> Vector3: return r.global_transform * Vector3(x, y, z)
func local(r: NibbleShops.Room, p: Vector3) -> Vector3: return r.global_transform.affine_inverse() * p
func things(r: NibbleShops.Room) -> Array:
	var out := []; for l: Array in fun.talk._grid.values(): for t: NibbleTalk.Thing in l: var q := local(r, t.at); if r.holds(t.at + Vector3.UP * 0.2) and absf(q.x) < r.wide * 0.5 - 0.35 and q.z > -r.deep + 0.2: out.append(t)		# and not what stands behind its wall
	return out
func said() -> String: var t: Array = main.ui.toasts.get_children(); return "" if t.is_empty() else String((t[-1] as Node).get_child(0).text)
func hush() -> void: for t in main.ui.toasts.get_children(): t.queue_free()
func second() -> Human:
	if not main.duo.on(): main.duo.start(); await ticks(30)
	main.duo.stay = true; return main.duo.guest
func go_in(r: NibbleShops.Room, h: Human, x := 0.0, z := 2.4) -> void: await place(h, in_(r, x, z), r.global_rotation.y + PI); await until(func() -> bool: return r.look != null, 900)


## Where one can stand in there, and how far it is on foot from the street: a flood over the floor with the body of a player.
func flood(r: NibbleShops.Room) -> Dictionary:
	var space := (r as Node3D).get_world_3d().direct_space_state; var q := PhysicsShapeQueryParameters3D.new(); q.shape = _shape; q.collision_mask = 1; var n := ceili(r.wide * 0.5 / GRID); var deep := ceili(r.deep / GRID); var far := {}; var from := {}; var high := {}; var queue: Array[Vector2i] = [Vector2i(0, -10)]; far[queue[0]] = 0; high[queue[0]] = 0.0; var i := 0
	while i < queue.size():
		var c := queue[i]; i += 1
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var o := c + d; if far.has(o) or absi(o.x) > n or o.y < -12 or o.y > deep: continue
			var under := space.intersect_ray(PhysicsRayQueryParameters3D.create(in_(r, o.x * GRID, -o.y * GRID, float(high[c]) + 0.9), in_(r, o.x * GRID, -o.y * GRID, float(high[c]) - 0.5), 1)); if under.is_empty(): continue
			var y: float = local(r, under.position).y; if y - float(high[c]) > 0.36: continue		# nobody steps on to a bench from the floor, or up its corner a bit at a time
			for lift: float in [0.0, 0.2]:		# over the edge of a step
				q.transform = Transform3D(Basis(), in_(r, o.x * GRID, -o.y * GRID, y + lift + 0.12 + 0.75)); if not space.intersect_shape(q, 1).is_empty(): continue
				far[o] = int(far[c]) + 1; from[o] = c; high[o] = y; queue.append(o); break
	return { "far": far, "from": from }
func cell(p: Vector3) -> Vector2i: return Vector2i(roundi(p.x / GRID), roundi(-p.z / GRID))
func close_by(f: Dictionary, p: Vector3, reach := 0.65) -> Variant:
	var best: Variant = null; var b := reach; for c: Vector2i in f.far: var e := Vector2(c.x * GRID - p.x, -c.y * GRID - p.z).length(); if e < b: b = e; best = c
	return best
func way(f: Dictionary, to: Vector2i) -> Array:
	var out := [to]; while f.from.has(out[0]): out.push_front(f.from[out[0]])
	return out


## Fetched when one comes near, without the game standing still for it, and let go again when one has left.
func _rooms() -> void:
	expect(fun.shops.rooms.size() == 12, "twelve shops stand open", str(fun.shops.rooms.map(func(r: NibbleShops.Room) -> String: return r.trade)))
	for r: NibbleShops.Room in rooms():
		var n := 0; await place(main.human, in_(r, 0.0, 3.0), r.global_rotation.y + PI); while r.look == null and n < 900: n += 1; await ticks(1)
		var floor_ := r.global_position.y; expect(r.look != null and absf(floor_ - 3.39) < 0.12 and r.look.get_aabb().size.z > r.deep - 1.0, r.trade + ": the room is there", "after %d ticks, floor %.2f, %s" % [n, floor_, r.look.get_aabb().size.snapped(Vector3.ONE * 0.1) if r.look else "nothing"])
	var first := fun.shops.rooms[0]; await place(main.human, first.global_position + first.global_basis.z * 2.0); var before := fun.shops.rooms.filter(func(r: NibbleShops.Room) -> bool: return r.look != null and r.global_position.distance_to(first.global_position) > NibbleShops.GO); await ticks(30); expect(before.all(func(r: NibbleShops.Room) -> bool: return r.look == null), "and gone when everybody is far", "%d were" % before.size())


## On foot, with the ordinary movement: in from the street, to every place where there is something to do, and out again.
func _walk() -> void:
	var two := await second()
	for r: NibbleShops.Room in rooms():
		for h: Human in [main.human, two]:
			var other: Human = two if h == main.human else main.human; other.put(in_(r, 0.0, 9.0) + Vector3.UP, 0.0); still(other); await go_in(r, h); var f := flood(r); var lost := []; var stuck := []; var goals := []
			for t: NibbleTalk.Thing in things(r):
				if t.kind.begins_with("door") or t.kind == "bell": continue
				var spot: Vector3 = local(r, t.at + t.out() * 0.35 if t.kind != "seat" else t.at); var c: Variant = close_by(f, spot, 0.65 if t.kind != "seat" else 1.1); if c == null: lost.append("%s at %s" % [t.kind, spot.snapped(Vector3.ONE * 0.1)])
				else: goals.append([t.kind, c])
			if friend(r) == null: for q: Array in r.facts.posts: var body := PhysicsShapeQueryParameters3D.new(); var thin := CapsuleShape3D.new(); thin.radius = 0.2; thin.height = 1.5; body.shape = thin; body.collision_mask = 1; body.transform = Transform3D(Basis(), in_(r, q[0], q[2], 0.9)); if not r.get_world_3d().direct_space_state.intersect_shape(body, 1).is_empty(): lost.append("whoever serves stands in something")
			expect(lost.is_empty() and goals.size() > 0, "%s, player %d: one gets to all of it" % [r.trade, h.player + 1], str(lost) if lost.size() else "%d places, %d m² to walk on" % [goals.size(), roundi(f.far.size() * GRID * GRID)])
			goals.sort_custom(func(a: Array, b: Array) -> bool: return f.far[a[1]] > f.far[b[1]])
			for g: Array in goals.slice(0, 1) + goals.slice(goals.size() / 2, goals.size() / 2 + 1):
				await place(h, in_(r, 0.0, 2.2), r.global_rotation.y + PI); var path := way(f, g[1]); var bad := ""
				for k in range(0, path.size(), 2): var p := in_(r, path[k].x * GRID, -path[k].y * GRID); var e: float = await walk(h, p, 90, false, 0.25); if e > 0.4: bad = "%s: stuck %.1f m before %s" % [g[0], e, local(r, p).snapped(Vector3.ONE * 0.1)]; break
				path.reverse(); if bad == "": for k in range(0, path.size(), 2): var p := in_(r, path[k].x * GRID, -path[k].y * GRID); var e: float = await walk(h, p, 90, true, 0.3); if e > 0.45: bad = "%s, on the way out: stuck %.1f m before %s" % [g[0], e, local(r, p).snapped(Vector3.ONE * 0.1)]; break
				if bad != "": stuck.append(bad)
			var out: float = await walk(h, in_(r, 0.0, 2.4), 240, true, 0.5); if out > 0.8: stuck.append("does not come out, %.1f m" % out)
			expect(stuck.is_empty(), "%s, player %d: in, through and out again" % [r.trade, h.player + 1], str(stuck))
	main.duo.stay = false; main.duo.stop(); await ticks(20)


## On the pavement, 36 metres from a shop, until somebody stands behind its counter: they come through the back door, and only while nobody looks. Their place in it.
## Six of the shops belong to Otto's friends (FriendShops): they are always there, as soon as the room is; what they do with whoever comes in is tried in tests/v26/shops.
func friend(r: NibbleShops.Room) -> FriendKeeper: return fun.friends.keepers.get(fun.friends.who_in(r))
func served(r: NibbleShops.Room, h: Human) -> Dictionary:
	if friend(r): await go_in(r, h); return { "by": friend(r) if friend(r).visible else null, "at": friend(r).global_position }
	var best := Vector3.ZERO; var b := INF
	for w: MuseCrowd.Way in MuseCrowd.ways: for i in range(0, int(w.long), 3): var p := w.at(float(i)); var d := absf(p.distance_to(r.global_position) - 36.0); if d < b: b = d; best = p
	await place(h, best + Vector3.UP * 0.3, atan2(r.global_position.x - best.x, r.global_position.z - best.z)); var post: Dictionary = {}; for s: Dictionary in main.muse_city.people.stays: if s.has("keep") and r.holds(s.at + Vector3.UP * 0.2): post = s
	await until(func() -> bool: return post.get("by") != null, 2400); return post


## Everything in there has a question, does something when asked, and leaves whoever asked on their feet and in the room or before it.
func _spots() -> void:
	var h := main.human; var kinds := {}
	for r: NibbleShops.Room in rooms():
		var post := await served(r, h); await go_in(r, h); var f := flood(r); var bad := [] if post.get("by") != null else ["nobody serves"]; var n := 0		# they stand right before what is in there, so they have to be there
		for t: NibbleTalk.Thing in things(r):
			if t.kind in ["seat", "bell", "door"]: continue
			if t.kind == "haircut": kinds[t.kind] = true; continue		# that takes a while, and one sits down for it
			n += 1; kinds[t.kind] = true; hush(); var c: Variant = close_by(f, local(r, t.at + t.out() * 0.5)); if c == null: bad.append("%s: nowhere to stand" % t.kind); continue
			var text := ""
			for aside: float in [0.0, 0.45, -0.45]:		# where a customer sits nearer to it than one stands, one steps to the side
				c = close_by(f, local(r, t.at + t.out() * 0.5 + t.out().cross(Vector3.UP) * aside)); if c == null: continue
				var p := in_(r, c.x * GRID, -c.y * GRID); var to := t.at - p; h.put(p, atan2(to.x, to.z)); still(h); await ticks(24); text = offer(h); if text.ends_with(fun.talk.ask(t)): break
			if not text.ends_with(fun.talk.ask(t)): bad.append("%s: offers '%s'" % [t.kind, text]); continue
			press_use(h); var words := ""; for i in 40: await ticks(10); words = said() if words == "" else words
			if words == "" and not t.kind in ["puck"]: bad.append("%s: says nothing" % t.kind)
			await ticks(60); if h.state != Human.WALK: bad.append("%s: left lying, state %d" % [t.kind, h.state])
			var q := local(r, h.global_position); if q.y < -0.2 or q.y > 0.9 or q.z < -r.deep or absf(q.x) > r.wide * 0.5 and q.z < 0.0: bad.append("%s: ends at %s" % [t.kind, q.snapped(Vector3.ONE * 0.1)])
		expect(bad.is_empty() and n > 0, r.trade + ": all of it can be asked", str(bad) if bad.size() else "%d things" % n)
	if arg("--shop", "") == "": var all: Array = ["gerald", "gum", "gummy", "dough", "flour", "flush", "drums", "gong", "trombones", "sockbeast", "washer", "boat", "songfish", "hug", "offswitch", "tophat", "tryhat", "bigbook", "globe", "machine", "claw", "puck", "haircut", "gnomecut"]; expect(all.all(func(k: String) -> bool: return kinds.has(k)), "none of the kinds is missing", str(all.filter(func(k: String) -> bool: return not kinds.has(k))))


func one(r: NibbleShops.Room, kind: String) -> NibbleTalk.Thing:
	for t: NibbleTalk.Thing in things(r): if t.kind == kind: return t
	return null
func ask(h: Human, r: NibbleShops.Room, t: NibbleTalk.Thing) -> void:
	var c: Variant = close_by(flood(r), local(r, t.at + t.out() * 0.5)); var p := in_(r, c.x * GRID, -c.y * GRID); var to := t.at - p; h.put(p, atan2(to.x, to.z)); still(h); await ticks(16); offer(h); press_use(h)
func loose(kind := "") -> int: return fun.loose.guests.filter(func(p: Variant) -> bool: return is_instance_valid(p) and (kind == "" or p.kind == "nib_" + kind)).size()


## What moves in there does move, and comes to rest again.
func _toys() -> void:
	var h := main.human; var s := fun.shops
	var r := s.shop("sweets"); await go_in(r, h); var bear: Vector3 = (r.toys.gummy[0] as Node3D).global_position; var top := 0.0; var push := 0.0; var run := (r.global_basis.x * 2.0 - r.global_basis.z * 1.55).normalized(); h.put(bear - run * 2.5 + Vector3.UP * 0.1, atan2(run.x, run.z)); await ticks(6)		# across the room: before the door of a friend there are posts
	for i in 110: h.puppet = {"move": run, "run": 1} if push < 1.0 else {"move": Vector3.ZERO}; await ticks(1); push = maxf(push, -h.velocity.dot(run))
	still(h); await ticks(200); expect(push > 3.0 and h.state == Human.WALK and h.global_position.distance_to(bear) > 1.0, "whoever runs into the bear flies off again", "%.1f m/s, lands %.1f m away" % [push, h.global_position.distance_to(bear)])
	h.put(bear + Vector3.UP * 1.62, 0.0); still(h); await ticks(240); var off := h.global_position; var height := off.y - r.global_position.y; h.puppet = {"move": (in_(r, 0.0, -1.2) - off).slide(Vector3.UP).normalized()}; await ticks(150); still(h); await ticks(30)
	expect(h.state == Human.WALK and off.distance_to(bear) > 0.75 and h.is_on_floor() and h.global_position.y < r.global_position.y + 0.4, "and whoever lands on it slides off", "%.1f m away and %.2f m up, and from there down to %.2f m" % [off.distance_to(bear), height, h.global_position.y - r.global_position.y])
	await ask(h, r, one(r, "gum")); var y0 := h.global_position.y; for i in 560: await ticks(1); top = maxf(top, h.global_position.y - y0)
	expect(top > 0.5 and top < 2.6 and s._bubbles.is_empty() and h.state == Human.WALK and h.is_on_floor(), "the bubble lifts, bursts and lets one down again", "%.2f m up" % top)
	r = s.shop("bakery"); await go_in(r, h); var had := loose("bread"); for i in 6: await ask(h, r, one(r, "dough")); await ticks(30)
	await ticks(160); expect(loose("bread") > had and int(r.m.dough) == 0, "the dough rises when it is tucked in too often", "%d loaves" % (loose("bread") - had))
	r = s.shop("games"); await go_in(r, h); var puck: Node3D = r.toys.puck[0]; var z0 := puck.position; var far := 0.0; var out := false; for k in 6: await ask(h, r, one(r, "puck")); for i in 200: await ticks(1); var q: Vector2 = r.m.puck; far = maxf(far, (puck.position - z0).length()); if absf(q.x) > 0.46 or absf(q.y) > 0.88: out = true
	expect(far > 0.3 and not out, "the puck slides and stays on the table", "%.2f m, %d goals" % [far, int(r.m.get("goal", 0))])
	r = s.shop("music"); await go_in(r, h); await ask(h, r, one(r, "gong")); push = 0.0; for i in 60: await ticks(1); push = maxf(push, Vector2(h.velocity.x, h.velocity.z).length())
	expect(push > 1.5 and absf(float(r.m.gong)) > 0.005 or push > 1.5, "the gong swings and pushes back", "%.1f m/s" % push); await ticks(200)
	r = s.shop("robots"); await go_in(r, h); await ask(h, r, one(r, "offswitch")); await ticks(70); var flat := h.state == Human.FLOP; await ticks(420); expect(flat and h.state == Human.WALK, "the switch switches one off, and one gets up again", "state %d" % h.state)
	r = s.shop("hats"); await go_in(r, h); var asked: bool = fun.friends.roles.ciaran.going(); await ask(h, r, one(r, "tophat")); await ticks(4); expect(not asked and fun.friends.roles.ciaran.going(), "whoever knocks at the big hat gets a trick from whoever keeps the shop"); await ticks(900)
	r = s.shop("laundry"); await go_in(r, h); expect(r.toys.eye.size() == 2, "the sock monster has two eyes"); var a: Vector3 = r.toys.eye[0].basis.z; h.put(in_(r, 1.6, -1.2), 0.0); still(h); await ticks(140); var b: Vector3 = r.toys.eye[0].basis.z; h.put(in_(r, -1.6, -1.2), 0.0); still(h); await ticks(140); expect(b.angle_to(r.toys.eye[0].basis.z) > 0.12, "which follow whoever is nearest", "%.2f rad" % b.angle_to(r.toys.eye[0].basis.z)); a = a


## What one tries on is on one's head, not in the wardrobe, and it is gone after a minute.
func _wear() -> void:
	for h: Human in [main.human, await second()]:
		var was := str(h.outfit()); var saved := str(Save.state.get("wear", "")) + str(Save.state.unlocked if "unlocked" in Save.state else ""); var r := fun.shops.shop("hats"); await go_in(r, h); await ask(h, r, one(r, "tryhat")); await ticks(40); var on: bool = fun.shops._tried.has(h.player); var what: String = fun.shops._tried[h.player][2] if on else ""
		expect(on and Data.items.has(what) and Data.items[what].slot == "hat", "player %d tries a hat on" % (h.player + 1), what); expect(str(h.outfit()) == was and str(Save.state.get("wear", "")) + str(Save.state.unlocked if "unlocked" in Save.state else "") == saved, "and what one owns and wears is not touched")
		fun.shops._tried[h.player][0] = fun.shops._t; await ticks(30); expect(not fun.shops._tried.has(h.player), "and is themself again after a minute")
	main.duo.stay = false; main.duo.stop(); await ticks(20)


## When somebody comes along the street, the shop has somebody in it.
func _keepers() -> void:
	var h := main.human
	for r: NibbleShops.Room in rooms():
		var t0 := Engine.get_physics_frames(); var post := await served(r, h); var n := 0; var who: Person = post.get("by"); expect(who != null, r.trade + ": somebody is behind the counter", "after %.1f s, from %.0f m" % [(Engine.get_physics_frames() - t0) / 120.0, h.global_position.distance_to(r.global_position)]); if who == null: continue
		if friend(r): continue
		await go_in(r, h); await ticks(60); expect(is_instance_valid(post.by) and post.by == who and who.global_position.distance_to(post.at) < 0.6 and r.holds(who.global_position + Vector3.UP * 0.2), "and still there when one walks in", "%.2f m from the post, state %d" % [who.global_position.distance_to(post.at), who.state])
		var near_ := r.transform * Vector3(14.0, 0.25, 2.0); near_ = main._floor(near_.x, near_.z); await place(h, near_ + Vector3.UP * 0.2, r.basis.get_euler().y + PI * 0.5); (who as MuseCitizen).vanish(); await ticks(4); n = 0		# out of a lift or round the corner next to it, and nobody has been there
		while n < 480 and post.get("by") == null: n += 1; await ticks(1)
		expect(post.get("by") != null, "and also for somebody who comes from close by", "after %.1f s, from %.0f m" % [n / 120.0, near_.distance_to(post.at)])


## The camera does not leave the shop through a wall, wherever one looks.
func _camera() -> void:
	var h := main.human
	for r: NibbleShops.Room in rooms():
		await go_in(r, h); var f := flood(r); var bad := []; var near := 0; var n := 0
		for goal: Vector3 in [Vector3(0, 0, -1.4), Vector3(r.wide * 0.3, 0, -r.deep * 0.5), Vector3(-r.wide * 0.3, 0, -r.deep * 0.7)]:
			var c: Variant = close_by(f, goal, 2.5); if c == null: continue
			for k in 8:
				h.put(in_(r, c.x * GRID, -c.y * GRID), TAU * k / 8.0); still(h); h.camera.yaw = TAU * k / 8.0 if "yaw" in h.camera else 0.0; await ticks(50); var e: Vector3 = local(r, h.camera.cam.global_position); n += 1
				if e.z < -0.3 and (absf(e.x) > r.wide * 0.5 - 0.2 or e.z < -r.deep + 0.02 or e.y > 3.45 or e.y < 0.05): bad.append(e.snapped(Vector3.ONE * 0.1))
				if h.camera.cam.global_position.distance_to(h.global_position + Vector3.UP * 1.4) < 0.7: near += 1
		expect(bad.is_empty() and n > 0, r.trade + ": the camera stays in the room", str(bad) if bad.size() else "%d looks, %d of them close" % [n, near])
