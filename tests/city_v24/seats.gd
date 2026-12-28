extends "res://tests/city_v24/base.gd"
## Every seat in New Nibbling a player can sit down on: whoever gets up from it stands on free ground, and gets away from there. tests/city_v24/fun.gd plays some forty of them; this looks at all of them, and plays those that look odd.
## A seat that nobody can get to does no harm. Which one can get to is asked with the game's own measures: how far the hand reaches (NibbleTalk.reach), and whether where they stand then has a way out. --test-save


func _init() -> void: tag = "CITY_SEATS"
func every() -> String: return "seats"


func part_seats() -> void:
	var h := main.human; var fun := main.muse_city.fun; var space := main.get_world_3d().direct_space_state; var far := float(fun.talk.words.seats.far)
	var all: Array[NibbleTalk.Thing] = []; for l: Array in fun.talk._grid.values(): for t: NibbleTalk.Thing in l: if t.kind == "seat": all.append(t)
	check(all.size() > 300, "there are seats", all.size()); var odd := []; var idle := 0; var t0 := Time.get_ticks_msec(); var tight := []
	for t in all:
		var foot: Vector3 = t.seat[2]; var why := _wrong(space, foot); if why == "" and not _leads(Town.floor_at(space, foot, 0.7, 1.0).position): why = "no way from there"
		if why != "": tight.append([t, why])
	print("CITY_SEATS | %d of %d end in a tight spot, looked at in %d ms" % [tight.size(), all.size(), Time.get_ticks_msec() - t0]); t0 = Time.get_ticks_msec()
	for q: Array in tight:		# can anybody sit down there at all? From the outside inwards, and eight places have to do
		var t: NibbleTalk.Thing = q[0]; var from := Vector3.INF; var tried := 0
		for r: float in [far - 0.05, 1.0, 0.6]: for i in 12:
			if from.is_finite() or tried >= 8: break
			var p := t.at + Vector3(cos(TAU * i / 12.0), 0, sin(TAU * i / 12.0)) * r; var f := Town.floor_at(space, p, 1.2, 1.4); if f.is_empty() or f.normal.y < 0.8: continue
			p = f.position; if absf(p.y - t.at.y) < 1.3 and Town.fits(space, p): tried += 1; if _leads(p): from = p
		if from.is_finite(): odd.append([t, q[1], from])
		else: idle += 1
	print("CITY_SEATS | looked round them in %d ms" % (Time.get_ticks_msec() - t0))
	print("CITY_SEATS | %d seats; before %d of them is no room to stand, or no way on, and nobody can get to them; %d that one can get to" % [all.size(), idle, odd.size()])
	var wrong := []			# whoever sat down there from where one can get to: where does the game put them when they get up?
	for q: Array in odd:
		var t: NibbleTalk.Thing = q[0]; var s := Seat.at(t.seat[0], t.seat[1], t.seat[2]); fun.add_child(s); h._stood = q[2]; var up := h._beside(s); s.free()
		var why := _wrong(space, up); if why == "" and not _leads(up): why = "no way from there"
		if why != "": wrong.append([t, why, up])
	print("CITY_SEATS | of those, %d end badly all the same" % wrong.size()); for q: Array in wrong.slice(0, 40): print("CITY_SEATS | %s at %s, up at %s: %s; %s" % [_name(q[0].at), Town.round_(q[0].at), Town.round_(q[2]), q[1], _look(q[2])])
	var stuck := []; var slow := 0.0; var told := []; var kinds := {}; var played := 0
	for q: Array in odd: var k := [_name(q[0].at).get_slice(" (", 0), q[1]]; (kinds.get_or_add(k, []) as Array).append(q)
	for k: Array in kinds: print("CITY_SEATS | before %s: %s, %d times, for example %s" % [k[0], k[1], kinds[k].size(), kinds[k].slice(0, 4).map(func(q: Array) -> String: return _name(q[0].at))])
	for q: Array in _two_of_each(kinds):
		played += 1; var t: NibbleTalk.Thing = q[0]; h.way_out.forget(); h.way_out.crumbs.clear(); await place(h, (q[2] as Vector3) + Vector3.UP * 0.1, atan2(t.at.x - q[2].x, t.at.z - q[2].z)); if fun.talk.taken(t): var e := fun.talk._entry(t); if not e.is_empty(): e.by = null
		var name_ := _name(t.at); fun.talk._sit(h, t); await ticks(30); var sat := h.state == Human.SIT; h.stand_up(); await ticks(40); var up := h.global_position; var n := 0
		while n < 3600 and Vector2(h.global_position.x - up.x, h.global_position.z - up.z).length() < 2.5: var a := float(n / 100) * 2.4; h.puppet = {"move": Vector3(sin(a), 0, cos(a)), "jump": 2 if n % 70 == 20 else 1 if n % 70 > 20 and n % 70 < 50 else 0}; await get_tree().physics_frame; n += 1
		still(h); slow = maxf(slow, n / 120.0); told.append("%s at %s, stood up at %s, away after %.1f s" % [name_, Town.round_(t.at), Town.round_(up), n / 120.0]); if n >= 3600 or not sat: stuck.append(told[-1])
	for s: String in told: if s in stuck or float(s.get_slice("away after ", 1)) > 2.5: print("CITY_SEATS | " + s)
	check(stuck.is_empty(), "from every seat one can get to, one gets away again", stuck if stuck else "%d of %d seats end in a tight spot, %d of them played, %.1f s at most" % [odd.size(), all.size(), played, slow])
	check(wrong.is_empty(), "and whoever gets up stands on free ground with a way out", "%d do not" % wrong.size() if wrong else "%d seats, before %d of them is a table or the like" % [all.size(), odd.size()])


## Whether there is a way from there. A yard or a roof without one is walked off once and then remembered: most seats stand in company.
var _shut := {}
func _leads(p: Vector3) -> bool:
	for i: int in [-1, 0, 1]: for j: int in [-1, 0, 1]: for s: Vector3 in _shut.get(Vector2i(floori(p.x * 2.0) + i, floori(p.z * 2.0) + j), []): if absf(s.y - p.y) < 0.5 and Vector2(s.x - p.x, s.z - p.z).length() < 0.35: return false
	var w := main.human.way_out; w.look_from(p); var r := 0; while r == 0: r = w.look_on()
	if r < 0 and not w._fast: for s: Vector3 in w._seen.values(): (_shut.get_or_add(Vector2i(floori(s.x * 2.0), floori(s.z * 2.0)), []) as Array).append(s)
	w._stop(); return r > 0
## What the look for a way found there.
func _look(p: Vector3) -> String:
	var w := main.human.way_out; w.look_from(p); var fast := w._fast; var r := 0; while r == 0: r = w.look_on()
	var n := w._seen.size(); var far := 0.0; for s: Vector3 in w._seen.values(): far = maxf(far, Vector2(s.x - p.x, s.z - p.z).length())
	w._stop(); return "%s, %d floors as far as %.1f m" % ["stuck fast" if fast else "a way" if r > 0 else "none", n, far]
func _two_of_each(kinds: Dictionary) -> Array:
	var out := []; for k: Array in kinds: out.append_array(kinds[k].slice(0, 2))
	return out
func _wrong(space: PhysicsDirectSpaceState3D, foot: Vector3) -> String:
	var f := Town.floor_at(space, foot, 0.7, 1.0); if f.is_empty(): return "nothing under it"
	if absf(f.position.y - foot.y) > 0.45: return "the ground is %.2f m off" % (f.position.y - foot.y)
	return "" if Town.fits(space, f.position) else "inside something"
## What it belongs to: the nearest thing of the city with seats, by its name in data/city_dress/things.json.
var _things := []
func _name(at: Vector3) -> String:
	if _things.is_empty(): var sets: Dictionary = Data.read("city_dress/things").sets; for k: String in sets: if k.contains("bench") or k.contains("chair") or k.contains("sofa") or k.contains("cafe") or k.contains("roof") or k.contains("rest") or k.contains("table") or k.contains("arch") or k.contains("picnic"): var l: Array = sets[k]; for i in range(0, l.size(), 5): _things.append([k, Vector3(l[i], l[i + 1], l[i + 2])])
	var best := ["?", Vector3.INF]; for q: Array in _things: if (q[1] as Vector3).distance_squared_to(at) < (best[1] as Vector3).distance_squared_to(at): best = q
	return "%s (%.2f, %.2f)" % [best[0], best[1].x, best[1].z]
