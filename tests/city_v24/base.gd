extends "res://tests/v21_city.gd"
## What the tests of New Nibbling have in common: walking like somebody who looks where they are going, flying over the towers, and sharing the work between several games ("--part 2/3": every third piece from the second on).
const HIGH := 226.0			# over the tallest tower


func share() -> PackedStringArray: var args := OS.get_cmdline_user_args(); return args[args.find("--part") + 1].split("/") if args.has("--part") else PackedStringArray(["1", "1"])
func mine_(i: int) -> bool: var k := share(); return i % int(k[1]) == int(k[0]) - 1


## On foot to a place, round whatever stands in the way: straight on, and whoever gets no further goes a while to the side, first to one, then to the other. How far it still was from there in the end.
func go(h: Human, to: Vector3, near := 0.7, secs := 30.0, run := false) -> float:
	var turn := 0.0; var hold := 0; var was := h.global_position; var tries := 0
	for n in int(secs * 120.0):
		var d := to - h.global_position; d.y = 0.0; if d.length() < near: break
		hold -= 1; if hold == 0: turn = 0.0; was = h.global_position + Vector3.UP * 9.0
		if n % 48 == 47 and hold <= 0:
			if h.global_position.distance_to(was) < 0.3: turn = [1.35, 1.35, -1.35, -1.35, 2.2, -2.2, 0.8, -0.8][tries % 8]; hold = 90 + 30 * mini(tries, 8); tries += 1
			was = h.global_position
		var push := {"move": d.normalized().rotated(Vector3.UP, turn)}; if run and d.length() > 1.5: push.run = 1
		h.puppet = push; await get_tree().physics_frame
	still(h); var e := to - h.global_position; e.y = 0.0; return e.length()


## Everybody along a row of places of their own, at a run, all at the same time; round a post like in go(). For each: where they got stuck, or "", where they had to go round something, how long it took, and how much of that they were in the air. `each` is asked about every one of them ten times a second.
func stroll(routes: Dictionary, near := 0.9, each := Callable(), run := true) -> Dictionary:
	var at := {}; var best := {}; var idle := {}; var out := {}; var air := {}; var turn := {}; var hold := {}; var tries := {}; var n := 0
	for h: Human in routes: at[h] = 0; best[h] = INF; idle[h] = 0; air[h] = 0; turn[h] = 0.0; hold[h] = 0; tries[h] = 0; out[h] = {"stuck": "", "seconds": 0.0, "air": 0.0, "round": []}
	while n < 72000 and routes.keys().any(func(h: Human) -> bool: return at[h] < (routes[h] as Array).size() and out[h].stuck == ""):
		for h: Human in routes:
			var row: Array = routes[h]; if at[h] >= row.size() or out[h].stuck != "": still(h); continue
			var d: Vector3 = row[at[h]] - h.global_position; d.y = 0.0; var last: bool = at[h] == row.size() - 1
			if d.length() < (near if not last else minf(near, 0.6)): at[h] += 1; best[h] = INF; idle[h] = 0; hold[h] = 0; tries[h] = 0; out[h].seconds = n / 120.0; continue
			if d.length() < best[h] - 0.05: best[h] = d.length(); idle[h] = 0
			else:
				idle[h] += 1; if tries[h] > 9: out[h].stuck = "at %s, on the way to %s (%d of %d), state %d" % [Town.round_(h.global_position), Town.round_(row[at[h]]), at[h], row.size(), h.state]; continue
				if idle[h] > 60 and hold[h] <= 0:
					if tries[h] == 0: out[h].round.append(Town.round_(h.global_position))
					turn[h] = [1.35, -1.35, 1.35, -1.35, 2.2, -2.2][tries[h] % 6]; hold[h] = 60 + 40 * tries[h]; tries[h] += 1; idle[h] = 0
			hold[h] -= 1; if hold[h] == 0: best[h] = INF; idle[h] = 0
			var push := {"move": d.normalized().rotated(Vector3.UP, turn[h] if hold[h] > 0 else 0.0)}; if run and d.length() > 1.2: push.run = 1
			h.puppet = push; air[h] += 0 if h.is_on_floor() else 1
			if each.is_valid() and n % 12 == 0: each.call(h)
		await get_tree().physics_frame; n += 1
	for h: Human in routes: still(h); out[h].air = snappedf(air[h] / 120.0, 0.1)
	await ticks(12); return out
func _long(row: Array) -> float:
	var m := 0.0; for i in row.size() - 1: m += (row[i] as Vector3).distance_to(row[i + 1])
	return m


## Into a helicopter, whichever way it stands: from its left, or, where there is no room, from its right.
func aboard(h: Human, heli: MuseHelicopter, side := -1.0) -> bool:
	for s: float in [side, -side]:
		if h.helicopter == heli: break
		await place(h, heli.global_transform * Vector3(2.6 * s, 0.6, 0)); if offer(h).to_lower().contains("helicopter") or offer(h).to_lower().contains("fly") or offer(h).to_lower().contains("ride"): press(h); await ticks(10)
	return h.helicopter == heli
## Straight up over all the roofs first, then across, and down: nobody flies between the towers here.
func over_there(h: Human, heli: MuseHelicopter, to: Vector3) -> bool:
	h.puppet = {"jump": 1}; await until(func() -> bool: return heli.global_position.y > HIGH - 4.0, 4000); return await fly(h, heli, to, HIGH)
