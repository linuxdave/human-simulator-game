class_name WayOut extends RefCounted
## Nobody stays stuck. Whoever has been running and jumping about for a while without getting away may be in a hole. Then the floors round them are looked at, a few in
## each tick, with a body's own size, step, jump and slope. Do they lead away, nothing happens: most walls are only walls. Do they lead nowhere, one great hop goes over
## the top and back to the last open place they stood on, in full view and as high as it has to be. See Human.leap.
## The same look is taken at the place where a saved game begins, and at the one a rescue goes to: the land may have changed since.

const TRY := 2.5				# seconds of wanting to get away before anybody looks
const AGAIN := 4.0				# and seconds more before the next look
const AWAY := 16.0				# a floor this far to the side is a way out
const FAR := 24.0				# and who has come this far has got away, and it begins anew
const GRID := 0.45
const CLIMB := 2.0				# what one jump reaches, with a little to spare
const DROP := 12.0				# whoever falls further than this has got away as well
const LEVEL := 0.6157			# the cosine of Human.floor_max_angle: on anything steeper nobody stands
const CRUMB := 1.5				# metres between one remembered place and the next
const MANY := 24
const AT_ONCE := 2				# floors looked at in one tick
const HOME := Vector3(96.0, 14.6, 52.0)
enum { FLOOR, STEEP, WATER }

var h: Human
var tries := 0.0
var crumbs: Array[Vector3] = []		# where they stood, the latest last
var looking := false
var _next := TRY
var _under := 0.0					# how long they have been below the ground
var _spot := Vector3.INF			# where they were when they last got away from anywhere
var _from := Vector3.ZERO			# where this look began
var _goal := Vector3.INF			# the place this look is about, or INF: it is about where they are
var _ring := false					# the places they came by are used up, and the crumbs are now the ones all round
var _lower := false
var _asked := false					# whether the street before the houses has had its turn, see _back
var _level := false					# where this look began one can stand
var _fast := false					# where this look began not even the search fits in: whoever is in there is stuck fast between two walls
var _wait := 0						# ticks more to see whether they really are, or only brushed past something
var _open := []						# floors whose neighbours nobody has looked at yet: [place, kind, metres to the side]
var _seen := {}
var _pocket: Array[Vector3] = []	# every floor of the hole they are in
var _cap := CapsuleShape3D.new()
var _q := PhysicsShapeQueryParameters3D.new()


## Only what stands still counts, layer 1: people, pets and helicopters go away again.
func _init(who: Human) -> void: h = who; _cap.radius = 0.25; _cap.height = 1.5; _q.shape = _cap; _q.collision_mask = 1; _q.margin = 0.0


func forget() -> void: tries = 0.0; _next = TRY; _spot = Vector3.INF; _stop()
func _stop() -> void:
	if _ring: crumbs.clear()
	looking = false; _ring = false; _asked = false; _goal = Vector3.INF; _open.clear(); _seen.clear(); _pocket.clear()


## Below ground and in the whale other rules hold, and there are other ways out.
func _elsewhere(p: Vector3) -> bool: var w := h.world; return w.drains != null and w.drains.holds(p) or w.deep != null and w.deep.holds(p) or Unplace.holds(p)
func minds() -> bool: return h.state in [Human.WALK, Human.FLOP, Human.SWIM, Human.DRIVE] and h.playing() and h.aboard == null and not h.giant_locked and not h.tongue.swinging() and not _elsewhere(h.global_position)


## Once a tick, after the body has moved.
func tick(dt: float) -> void:
	if not minds(): forget(); return
	var p := h.global_position; var ground := h.world.terrain.height_at(p.x, p.z) - 1.2; if DressPark.inside(p.x, p.z) > 1.0: ground = DressPark.height(p.x, p.z) - 0.6		# the hills of the park are hollow
	_under = _under + dt if p.y < ground else 0.0
	if _under > 0.6: _under = 0.0; h.rescue("Up again."); return		# through a floor. There is nothing down there
	if h.is_on_floor() and p.y > h.world.terrain.sea + 0.2 and not _ring and (crumbs.is_empty() or crumbs[-1].distance_to(p) > CRUMB):
		crumbs.append(p); if crumbs.size() > MANY: crumbs.pop_front()
	if not _spot.is_finite() or p.distance_to(_spot) > FAR and not (MuseCityConfig.behind_houses(p) and MuseCityConfig.behind_houses(_spot)): forget(); _spot = p; return
	if h.wish.length() > 0.3 or h.held("jump") or h.hung > 0.4: tries += dt
	if looking:
		var found := look_on(); if found != 0: _answer(found > 0)
	elif tries > _next and (h.is_on_floor() or h.hung > 0.0 or h.state == Human.SWIM or not _fits(p + Vector3.UP * 0.06)): looking = true; look_from(p, h.state == Human.SWIM)


## Begins to look for ways out of a place where somebody stands, hangs or swims. Whoever hangs in a notch can push off. If they have only just been put there, and it is steep, they slide first.
func look_from(at: Vector3, swims := false, slides := false) -> void:
	_open.clear(); _seen.clear(); _from = at; _level = false; _fast = not swims and not _fits(at + Vector3.UP * 0.06); _wait = 120 if _fast else 0
	if _fast: _seen[Vector3i.ZERO] = at; return
	var first := _settle(at + Vector3.UP * 0.06, swims)
	if first.is_empty(): _open.append([at, STEEP, INF]); return		# nothing under it for a long way
	_from = first[0]; _level = first[1] == FLOOR; _add(first[0], first[1] if slides or first[1] == WATER else FLOOR)


## A few more floors. 1: there is a way out, -1: there is none, 0: nobody knows yet.
func look_on() -> int:
	if _wait > 0: _wait -= 1; return 0
	for n in AT_ONCE:
		if _open.is_empty(): return -1
		var far := 0; for i in _open.size(): if _open[i][2] > _open[far][2]: far = i		# outwards first: out in the open that is twenty floors, and done
		var here: Array = _open.pop_at(far); if here[2] == INF: return 1
		_lower = false; if _all_round(here[0], here[1]): return 1
		if here[1] == STEEP and not _lower and _all_round(here[0], FLOOR): return 1		# a notch where one slides no further: from there one can push off, see Human.hung
	return 0


## Whether a place has a way out, asked in one go.
func has_one(at: Vector3, swims := false, slides := false) -> bool:
	look_from(at, swims, slides); var r := 0
	while r == 0: r = look_on()
	_stop(); return r > 0


## The floor at this place, a little higher or lower, if a body has room there; else nothing. Under a table there is a floor, but no room.
func stand(p: Vector3) -> Vector3:
	var hit := h.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.42, p + Vector3.DOWN * 0.7, 1))
	return Vector3.INF if hit.is_empty() or hit.normal.y < LEVEL or not _fits(hit.position + Vector3.UP * 0.08) else hit.position


## Where somebody begins, or is put back, who was last seen at this place: there, if one still fits in and has a way out, or else at the nearest place like that.
func good(p: Vector3) -> Vector3:
	if _elsewhere(p): return p
	var ground := h.world.bed(p); if p.y > ground - 0.4 and has_one(p, p.y < h.world.surface(p) - 0.5, true): return p
	if MuseCityConfig.behind_houses(p): var q := _street(p); if q.is_finite(): return q
	var all := _all_places(Vector3(p.x, maxf(p.y, ground), p.z)); all.reverse()
	for q in all: if has_one(q): return q
	return HOME


func _answer(away: bool) -> void:
	if _goal.is_finite():
		if not away: _back(); return
		var up := h.leap(_goal); _stop(); tries = 0.0; if up: Bus.toast.emit("Hup! Out you come.", "")
		return
	for s: Vector3 in _seen.values(): _pocket.append(s)
	if away or not _in_pocket(h.global_position) or _fast and _fits(h.global_position + Vector3.UP * 0.06): _next = tries + AGAIN; _stop(); return		# or they have found one themselves meanwhile
	_back()
func _in_pocket(p: Vector3) -> bool: return _pocket.any(func(s: Vector3) -> bool: return Vector2(s.x - p.x, s.z - p.z).length() < 0.9 and p.y > s.y - 1.0 and p.y < s.y + 4.0)


## Along the way they came, to the first place that is not in here as well. After that any open place near by.
func _back() -> void:
	if not _asked and MuseCityConfig.behind_houses(h.global_position): _asked = true; var s := _street(h.global_position); if s.is_finite(): crumbs.append(s)		# over the houses to the street: from their roofs one only falls into the yard again
	while true:
		if crumbs.is_empty():
			if _ring: break
			_ring = true; crumbs = _all_places(h.global_position); continue
		var c: Vector3 = crumbs.pop_back(); if Vector2(c.x - h.global_position.x, c.z - h.global_position.z).length() < 2.5 or _pocket.any(func(s: Vector3) -> bool: return s.distance_to(c) < 1.0): continue
		look_from(c); if _open.is_empty() or c.y - _from.y > 1.0 or _open[0][2] == INF or not _level: continue		# it stood on something that is not there any more, or right on an edge
		_goal = c; return
	_stop(); h.last_safe = HOME; h.rescue("Home again.")


## The pavement before the houses, where one of the people of the city would walk.
func _street(p: Vector3) -> Vector3: var q := MuseCrowd.spot(p, h.get_world_3d().direct_space_state); return q + Vector3.UP * 0.05 if q.is_finite() else q


## Level places under the open sky here and all round, the nearest last. Up or down counts more than along.
func _all_places(p: Vector3) -> Array[Vector3]:
	var far := []; var space := h.get_world_3d().direct_space_state
	for r: float in [0.0, 3.5, 5.0, 7.0, 10.0, 14.0, 20.0]:
		for k in (12 if r > 0.0 else 1):
			var a := TAU * (k + r) / 12.0; var q := p + Vector3(cos(a), 0, sin(a)) * r; var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 40.0, q + Vector3.DOWN * 30.0, 1))
			if hit.is_empty() or hit.normal.y < 0.85 or hit.position.y < h.world.terrain.sea + 0.3 or not _fits(hit.position + Vector3.UP * 0.12): continue
			far.append([r + 1.5 * absf(hit.position.y - p.y), hit.position + Vector3.UP * 0.05])
	far.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0]); var out: Array[Vector3] = []; for f: Array in far: out.append(f[1])
	return out


func _add(p: Vector3, kind: int) -> void:
	var d := p - _from; var key := Vector3i(roundi(d.x / GRID), roundi(p.y / 0.5), roundi(d.z / GRID)); if _seen.has(key): return
	_seen[key] = p; _open.append([p, kind, Vector2(d.x, d.z).length()])


func _all_round(p: Vector3, kind: int) -> bool:
	for k in 8: if _across(p, kind, Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0)) * GRID * (1.0 if k % 2 == 0 else 1.41421)): return true
	return false


## One step to the side: at walking height, over a kerb, up with a jump, or along the slope where there is no room overhead. True if that is already far enough away.
func _across(p: Vector3, kind: int, step: Vector3) -> bool:
	var from := p + Vector3.UP * 0.05; var most := 0.12 if kind == STEEP else CLIMB; var room := most * _cast(from, Vector3.UP * most); var low := INF; var same := 0; var n := 0
	for up: float in [0.06, room, 0.45, 1.0, 1.5]:
		n += 1; if n > 2 and (same == 2 or up >= room): break		# from the lowest and from the highest it is the same floor: then there is no other between them
		var over := from + Vector3.UP * minf(up, room); if not _fits(over) or _cast(over, step) < 0.985: continue
		var at := over + step; if not _fits(at): at = over + step * 0.96
		if not _fits(at): continue
		var to := _settle(at, false); if to.is_empty(): return true
		var q: Vector3 = to[0]; if kind == STEEP and q.y > p.y + 0.1: continue
		same += 1; if absf(q.y - low) < 0.3: continue
		low = q.y; _lower = _lower or q.y < p.y - 0.05; var d := q - _from; if Vector2(d.x, d.z).length() > AWAY and not MuseCityConfig.behind_houses(q): return true
		_add(q, to[1])
	if low < INF: return false
	for up: float in [0.4, 0.8]:
		if not _fits(p + step + Vector3.UP * up): continue
		var to := _settle(p + step + Vector3.UP * up, false); if to.is_empty() or to[1] == STEEP: continue
		var q: Vector3 = to[0]; if absf(q.y - p.y) < step.length() * 1.28 and _cast(p + Vector3.UP * 0.03, q - p) >= 0.985: _add(q, to[1]); break
	return false


## Down from here until something holds: [place, kind], or nothing if there is no floor for a long way.
func _settle(at: Vector3, swims: bool) -> Array:
	var part := 0.0 if swims else _cast(at, Vector3.DOWN * DROP); var q := at + Vector3.DOWN * DROP * part; var top := h.world.surface(q)
	if q.y < top - 1.15 and top - h.world.bed(q) > 1.15 or swims: return [Vector3(q.x, top - 1.0, q.z), WATER]
	if part > 0.999: return []
	var space := h.get_world_3d().direct_space_state; var ray := space.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 0.5, q + Vector3.DOWN * 0.45, 1)); var level: bool = not ray.is_empty() and ray.normal.y >= LEVEL
	if not level: _q.transform = Transform3D(Basis(), q + Vector3.UP * 0.75 + Vector3.DOWN * 0.03); _q.motion = Vector3.ZERO; var rest := space.get_rest_info(_q); level = not rest.is_empty() and rest.normal.y >= LEVEL
	return [q, FLOOR if level else STEEP]


func _fits(p: Vector3) -> bool: _q.transform = Transform3D(Basis(), p + Vector3.UP * 0.75); _q.motion = Vector3.ZERO; return h.get_world_3d().direct_space_state.intersect_shape(_q, 1).is_empty()
func _cast(p: Vector3, way: Vector3) -> float: _q.transform = Transform3D(Basis(), p + Vector3.UP * 0.75); _q.motion = way; var r := h.get_world_3d().direct_space_state.cast_motion(_q); return r[0] if r.size() else 1.0


## How high the hop has to go so that it passes over everything on the way: metres over the line between the two ends.
func height(from: Vector3, to: Vector3) -> float:
	var best := 3.0; var least := INF
	for high: float in [2.2, 3.2, 4.5, 6.5, 9.0, 13.0] + ([18.0, 25.0, 34.0] if MuseCityConfig.behind_houses(from) else []):
		var hits := 0; for i in range(2, 15): var t := i / 15.0; if not _fits(from.lerp(to, t) + Vector3.UP * (4.0 * high * t * (1.0 - t) + 0.1)): hits += 1
		if hits < least: least = hits; best = high
		if hits == 0: break
	return best
