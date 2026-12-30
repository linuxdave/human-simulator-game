class_name MuseCarSkin extends RefCounted
## The cars of MuseCars once more, with many more corners in their sheet metal, for those that have met a tree: a bonnet that has only four corners cannot be dented. The shape is the very same.
## To work one out takes a tenth of a second. So it is done a little at a time, for the car somebody sits in and for those near it, long before anybody needs it. And whatever can come off a car, by itself.
const FINE := 0.125				# metres: no edge is longer than that
static var _made := {}
static var _jobs: Array[Job] = []
static var _parts := {}

class Job extends RefCounted:
	var key := 0; var make := 0; var trade := -1; var step := 0; var kit: MuseKit; var cuts: Array[Cut] = []; var v: PackedVector3Array; var n: PackedVector3Array; var uv: PackedVector2Array; var uv2: PackedVector2Array; var col: PackedColorArray; var idx: PackedInt32Array
	var _new := PackedInt32Array(); var _at := 0; var _half := {}; var _cut := false
	func _init(m: int, whose: int) -> void: make = m; trade = whose; key = MuseCarSkin._key(m, whose)
	## One thing after the other, so that no picture has to wait for it: the body as MuseCars makes it, but with bumpers that one may look at from close by; then what can come off it, by itself; then the finer corners. True once it is done.
	func work(till: int) -> bool:
		match step:
			0: kit = MuseKit.new(); MuseCars.fine = true; MuseCars._shell(kit, make); MuseCars.fine = false
			1: MuseCars.fine = true; MuseCars._trim(kit, make, trade if make == MuseCars.VAN else -1); MuseCars.fine = false
			2:
				MuseCars.fine = true; MuseCars._seams(kit, make); MuseCars.fine = false; v = kit.v; n = kit.n; uv = kit.uv; uv2 = kit.uv2; col = kit.col; idx = kit.idx; kit = null
				if trade < 0: for which: int in [1, 2]: if not MuseCarSkin._parts.has(make * 10 + which): cuts.append(Cut.new(which, v, n, uv, uv2, col, idx))
			3:
				if cuts.size() and cuts[0].go(till): var c: Cut = cuts.pop_front(); MuseCarSkin._parts[make * 10 + c.which] = c.part()
				if cuts.size(): return false
			4: if not go(till): return false
			5: MuseCarSkin._made[key] = mesh(); return true
		step += 1; return false
	func _mid(a: int, b: int) -> int:
		var k := a * 1048576 + b if a < b else b * 1048576 + a; var got: int = _half.get(k, -1); if got >= 0: return got
		v.append((v[a] + v[b]) * 0.5); n.append((n[a] + n[b]).normalized()); uv.append((uv[a] + uv[b]) * 0.5); uv2.append(uv2[a]); col.append((col[a] + col[b]) * 0.5); got = v.size() - 1; _half[k] = got; return got
	## Every edge that is too long gets a corner in its middle, and so does its neighbour's; again and again, until none is left. True once it is done. till: when to stop for now (microseconds).
	func go(till: int) -> bool:
		const FAR := FINE * FINE
		while true:
			while _at < idx.size():
				for step in 60:
					if _at >= idx.size(): break
					var i := idx[_at]; var j := idx[_at + 1]; var k := idx[_at + 2]; _at += 3; var c := (1 if v[i].distance_squared_to(v[j]) > FAR else 0) + (2 if v[j].distance_squared_to(v[k]) > FAR else 0) + (4 if v[k].distance_squared_to(v[i]) > FAR else 0)
					if c == 0: _new.append(i); _new.append(j); _new.append(k); continue
					_cut = true; var p := _mid(i, j) if c & 1 else 0; var q := _mid(j, k) if c & 2 else 0; var r := _mid(k, i) if c & 4 else 0
					match c:
						1: _new.append_array([i, p, k, p, j, k])
						2: _new.append_array([i, j, q, i, q, k])
						3: _new.append_array([p, j, q, i, p, q, i, q, k])
						4: _new.append_array([i, j, r, r, j, k])
						5: _new.append_array([i, p, r, p, j, k, p, k, r])
						6: _new.append_array([q, k, r, i, j, q, i, q, r])
						7: _new.append_array([i, p, r, p, j, q, r, q, k, p, q, r])
				if Time.get_ticks_usec() > till: return false
			idx = _new; _new = PackedInt32Array(); _at = 0; _half.clear()
			if not _cut: return true
			_cut = false
		return true
	func mesh() -> ArrayMesh:
		var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TEX_UV2] = uv2; a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_INDEX] = idx; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.custom_aabb = m.get_aabb().grow(0.4); return m


## Whatever comes off a car, by itself: everything in it that has this number.
class Cut extends RefCounted:
	var which := 0; var all: Array; var v: PackedVector3Array; var uv2: PackedVector2Array; var idx: PackedInt32Array; var _at := 0; var _new := {}; var _to := PackedInt32Array(); var _box := AABB()
	func _init(w: int, a: PackedVector3Array, b: PackedVector3Array, c: PackedVector2Array, d: PackedVector2Array, e: PackedColorArray, i: PackedInt32Array) -> void: which = w; v = a; uv2 = d; idx = i; all = [a, b, c, d, e]
	func go(till: int) -> bool:
		while _at < idx.size():
			for step in 120:
				if _at >= idx.size(): break
				var i := idx[_at]; _at += 1; if which != 4 and int(uv2[i].x + 0.5) >> 6 != which: continue
				var k: int = _new.get(i, -1); if k < 0: k = _new.size(); _new[i] = k; _box = AABB(v[i], Vector3.ZERO) if k == 0 else _box.expand(v[i])
				_to.append(k)
			if Time.get_ticks_usec() > till: return false
		return true
	## The mesh, and where its middle is on the car.
	func part() -> Array:
		var mid := _box.get_center(); var b := []; b.resize(Mesh.ARRAY_MAX); var what := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]
		for q in 5:
			var a: Variant = all[q]; var some: Variant = a.slice(0, 0); some.resize(_new.size()); for i: int in _new: some[_new[i]] = a[i] - mid if q == 0 else a[i]
			b[what[q]] = some
		b[Mesh.ARRAY_INDEX] = _to; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b); m.surface_set_material(0, MuseCars.material()); return [m, mid]


static func _key(make: int, trade: int) -> int: return make * 100 + (trade + 1 if make == MuseCars.VAN else 0)
static func forget() -> void: _made.clear(); _jobs.clear(); _parts.clear(); _all = false; _next.clear(); _kits.clear()


## Somebody may need this one soon.
static func want(make: int, trade := -1) -> void:
	var k := _key(make, trade); if _made.has(k) or _jobs.any(func(j: Job) -> bool: return j.key == k): return
	_jobs.append(Job.new(make, trade)); if not is_instance_valid(_worker): _worker = Worker.new(); (Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_worker)


## Somebody has sat down at a wheel: sooner or later all of them.
static var _all := false
static func want_all() -> void:
	if _all: return
	_all = true; for make in MuseCars.NAMES.size(): want(make)
	for trade: int in MuseCars.TRADES: want(MuseCars.VAN, trade)
	for kind: String in MuseBurst.BITS: _next.append(MuseBurst.piece.bind(kind))
	_next.append_array([MuseBurst.ball, MuseCarHarm.tongue, MuseHubCap.disc])


## The wheel, as one sees it when the wing has gone.
static func wheel(make: int) -> Mesh:
	var k := -1 - make; if _made.has(k): return _made[k]
	var kit := _wheel_kit(make); _kits.erase(make); _made[k] = MuseCars._done(kit); return _made[k]
static func _wheel_kit(make: int) -> MuseKit:
	if not _kits.has(make): var kit := MuseKit.new(); MuseCars.fine = true; MuseCars._wheel(kit, make); MuseCars.fine = false; _kits[make] = kit
	return _kits[make]
static var _kits := {}


## It is needed now.
static func of(make: int, trade := -1) -> ArrayMesh:
	var k := _key(make, trade); want(make, trade)
	for j: Job in _jobs.duplicate(): if j.key == k: _finish(j)
	return _made[k]
static func _finish(j: Job) -> void:
	while not j.work(Time.get_ticks_usec() + 1000000000): pass
	_done(j)
static func _done(j: Job) -> void: _jobs.erase(j); if j.trade < 0: _next.append_array([_wheel_kit.bind(j.make), wheel.bind(j.make), part.bind(j.make, 4)])


## Is there as long as there is something to do.
static var _worker: Worker
class Worker extends Node:
	func _process(_dt: float) -> void: MuseCarSkin.work(); if MuseCarSkin.idle(): queue_free()
static func idle() -> bool: return _jobs.is_empty() and _next.is_empty()
## A little of what has been asked for, never two things in one picture.
static func work(most := 300) -> void:
	if _next.size(): (_next.pop_front() as Callable).call(); return
	if _jobs.is_empty(): return
	if _jobs[0].work(Time.get_ticks_usec() + most): _done(_jobs[0])
static var _next: Array[Callable] = []		# and what else such a car needs: its wheels, and whatever comes off it


## A bumper (1 in front, 2 behind) by itself, or the door on the left (4): [mesh, where its middle is on the car]
static func part(make: int, which: int) -> Array:
	var k := make * 10 + which; if _parts.has(k): return _parts[k]
	if which < 3: of(make); if _parts.has(k): return _parts[k]
	var a: Array = (MuseCars.made(make).door as Mesh).surface_get_arrays(0); var c := Cut.new(which, a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_TEX_UV], a[Mesh.ARRAY_TEX_UV2], a[Mesh.ARRAY_COLOR], a[Mesh.ARRAY_INDEX]); c.go(Time.get_ticks_usec() + 1000000000); _parts[k] = c.part(); return _parts[k]
