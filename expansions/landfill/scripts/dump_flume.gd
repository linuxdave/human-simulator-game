class_name DumpFlume extends Slide
## The Log Flume: a hundred metres of trough from the way over the eggs down into the foam. One walks in through the seat, and whoever drops into it from above rides along as well.
## The line it follows comes from tools/landfill/works_flume.py, which built the trough round it. Each player has one of these; the ducks belong to both.

const TOP := 12.0					# m/s, and for those in a hurry
const FAST := 15.5
const WALL := 1.42					# this far up the side and no further
const MOUTH := 0.9					# metres from the start: here one is sitting before one knows it
const OUT := 11.5					# out of the mouth, however fast one came: into the open foam and never under the walkway behind it
const INSIDE := 5.6					# until here the camera waits in front of the seat
const SOUP := [Color(0.19, 0.150, 0.092), Color(0.42, 0.348, 0.215), Color(0.67, 0.585, 0.42)]		# cooler than the rest: it fills half the picture, and with the sun low the other brown is a red
const SAYS := { 0: "Not one duck. They saw you coming.", 12: "All twelve ducks! QUACK!" }
var main: Main
var works: DumpWorks
var jobs: DumpJobs
var whiff: DumpWhiff
var second: DumpFlume				# the other pair of trousers; only the first one has it
var ducks: Array[Dictionary] = []	# {s, phi, node, home, away, turn}
var got := 0
var _outside := false
var _box := AABB()
var _tick := 0


func open(m: Main, w: DumpWorks, j: DumpJobs, f: DumpWhiff) -> void:
	main = m; works = w; jobs = j; whiff = f; var d: Dictionary = Data.read("landfill/flume"); round_ = d.radius
	for p: Array in d.line: line.append(Vector3(p[0], p[1], p[2]))
	var n := line.size(); _box = AABB(line[0], Vector3.ZERO)
	for i in n: var t := (line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).normalized(); var u := (Vector3.UP - t * t.y).normalized(); dir.append(t); up.append(u); side.append(t.cross(u)); _box = _box.expand(line[i])
	_box = _box.grow(round_); _soup(); _ducks(); second = twin(); second.name = "Second"; add_child(second)


func twin() -> Slide: var t := DumpFlume.new(); t.line = line; t.dir = dir; t.up = up; t.side = side; t.round_ = round_; t.ducks = ducks; t.main = main; t.works = works; t.jobs = jobs; t.whiff = whiff; return t


func _soup() -> void:
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/dump_flow.gdshader"); m.set_shader_parameter("deep_tone", SOUP[0]); m.set_shader_parameter("tone", SOUP[1]); m.set_shader_parameter("froth_tone", SOUP[2])
	var g := MeshInstance3D.new(); g.name = "Soup"; g.mesh = works.mesh("flume_goo", m); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.visibility_range_end = 260.0; g.set_meta("asset", "flume_goo"); add_child(g)


func _ducks() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 7; var a := 0.0; var m := works.mesh("one_duck", load("res://assets/landfill/things.tres"))
	for i in 12:
		a = clampf(a * 0.4 + r.randf_range(-0.95, 0.95), -1.05, 1.05); var q := 13.0 + i * (long() - 22.0) / 11.0; var n := MeshInstance3D.new(); n.mesh = m; n.name = "Duck%d" % i; n.set_meta("asset", "one_duck"); n.visibility_range_end = 90.0; add_child(n)
		var u := (_mix(up, q) * cos(a) - _mix(side, q) * sin(a)).normalized(); var f := -_mix(dir, q).normalized(); var home := Transform3D(Basis(u.cross(f).normalized(), u, f).scaled(Vector3.ONE * 2.1), spot(q, a, 0.03)); n.transform = home; ducks.append({ "s": q, "phi": a, "node": n, "home": home, "away": 0.0, "turn": r.randf() * TAU, "aside": _mix(side, q).normalized() * (1.0 if a > 0.0 else -1.0) })


## Where in the trough that is: metres along it and how far up the side. x is less than nothing when it is not in there.
func where(p: Vector3) -> Vector2:
	if line.is_empty() or not _box.has_point(p): return Vector2(-1, 0)
	var best := 0; var least := INF
	for i in line.size(): var d := line[i].distance_squared_to(p); if d < least: least = d; best = i
	var o := p - line[best]; var q := best + o.dot(dir[best]); var across := o.dot(side[best]); var high := o.dot(up[best])
	return Vector2(q, atan2(across, -high)) if Vector2(across, high).length() < round_ and q > MOUTH and q < long() - 1.5 else Vector2(-1, 0)


func slide_too(h: Human) -> void: var f := self if h.player == 0 else second; if h.state != Human.SLIDE: f.enter(h, 1.0, 0.0)


func enter(h: Human, q: float, angle: float) -> void:
	var before := h.velocity.dot(_mix(dir, q)); var from := h.camera.cam.global_position if h.camera else Vector3.ZERO; start(h, clampf(before, 3.5, TOP)); s = q; phi = clampf(angle, -1.2, 1.2); got = 0; h.aboard = null
	if h.camera and q < INSIDE: _outside = true; h.camera.view({ "from": from, "to": _mix(line, 5.0), "fov": h.camera.cam.fov })
	else: _cut(h)
	Sfx.play("dump_flush", h.global_position, -1.0, 1.15); Sfx.play("dump_toot_long", h.global_position, -4.0, 1.25); jobs.tell(h, "Hold on to your trousers!", 2.2)


func _physics_process(_dt: float) -> void:
	if second == null or main == null or not main.playing: return
	for h: Human in Human.all:
		if h.state != Human.WALK or h.scooter or main.landfill.toys.flying(h): continue
		var q := where(h.global_position + Vector3.UP * 0.5); if q.x > 0.0: (self if h.player == 0 else second).enter(h, q.x, q.y)


func carry(h: Human, dt: float) -> void:
	var d := _mix(dir, s).normalized(); var r := _mix(side, s).normalized(); var top := FAST if h.held("run") else TOP; v += clampf((top + (-d.y) * 9.0 - v) * 0.9, -9.0, 9.0) * dt
	var bend := (_mix(dir, s + 1.0) - _mix(dir, s - 1.0)) * 0.5; spin += ((-15.0 * sin(phi) - bend.dot(r) * v * v * cos(phi) * 0.8) / round_ + _lean() * 8.5 - spin * 1.7) * dt; phi += spin * dt; if absf(phi) > WALL: phi = signf(phi) * WALL; spin *= -0.3
	s += v * dt; if _outside and s > INSIDE: _outside = false; _cut(h)
	if s >= long() - 0.3: _fly_out(h, d * v); return
	var p := spot(s, phi); h.global_position = p; h.velocity = d * v; h.heading = atan2(d.x, d.z); var n := (_mix(up, s) * cos(phi) - r * sin(phi)).normalized(); tilt = Basis(Vector3.UP, h.heading).inverse() * Basis(n.cross(d).normalized(), n, d); lift = 0.0
	_spray -= dt; if _spray <= 0.0: _spray = 0.11; DumpGoo.burst(main.world, p + d * 1.1, 7, 0.5, 0.07, 3.2, 46.0, "brown", -9.0)
	for q: Dictionary in ducks: if q.away <= 0.0 and absf(float(q.s) - s) < 0.7 + v * dt and absf(float(q.phi) - phi) < 0.60: _quack(q)


## Every duck of a ride is a little higher than the one before.
func _quack(q: Dictionary) -> void:
	q.away = 4.0; got += 1; var at: Vector3 = (q.home as Transform3D).origin; Sfx.play("dump_squeak", at, 1.0, 0.86 + 0.07 * got); Fx.burst(main.world, at + Vector3.UP * 0.3, 12, 0.6, Vector2(0.07, 0.07), 3.6, 120.0, [Color(1.0, 0.72, 0.06), Color(1.0, 0.92, 0.45)], -6.0)


## Over the edge and into the foam.
func _fly_out(h: Human, w: Vector3) -> void:
	var n := line.size() - 1; stop(); h.global_position = line[n] + dir[n] * 0.5 - Vector3.UP * (round_ - 0.35); h.flung(w.limit_length(OUT) + Vector3.UP * 2.8); _watch(h)
	Sfx.play("dump_toot_long", h.global_position, 2.0, 0.9); DumpGoo.burst(main.world, h.global_position + Vector3.UP * 0.4, 40, 0.9, 0.11, 6.0, 40.0, "brown", -13.0); whiff.add(h, 0.6, true); jobs.tell(h, SAYS.get(got, "%d of %d ducks. Quack." % [got, ducks.size()]), 3.4)
	if got == ducks.size(): Sfx.play("dump_ding", h.global_position, 1.0); Fx.confetti(main.world, h.global_position + Vector3.UP * 1.5)


## From one view to the next in a single step. Gliding there it would sweep past the white seat, or close over the bubbles, and the whole picture would flicker.
func _cut(h: Human) -> void: if h.camera: h.camera.view({}); h.camera._blend = 1.0
func stop() -> void:
	if _outside and is_instance_valid(human): _cut(human)
	_outside = false; super()


## The camera stays behind at the mouth and sees them go in. Flying along, half a metre above the bubbles, it would show nothing but flicker.
func _watch(h: Human) -> void:
	if h.camera == null: return
	var n := line.size() - 1; var flat := (dir[n] * Vector3(1, 0, 1)).normalized(); var shot := { "from": line[n] - flat * 1.2 + Vector3.UP * 1.5, "to": line[n] + flat * 9.0 - Vector3.UP * 2.4, "fov": 74.0 }; h.camera.view(shot)
	get_tree().create_timer(1.7, false).timeout.connect(func() -> void: if is_instance_valid(h) and h.camera and h.camera.shot == shot: _cut(h))


## Higher up than the water's own, because this one is open at the top and has a view.
func eye() -> Transform3D:
	var q := s - 4.2; var i := maxf(q, 0.0); var n := (_mix(up, i) * cos(phi * 0.3) - _mix(side, i) * sin(phi * 0.3)).normalized(); var a := _mix(line, i) + dir[0] * minf(q, 0.0) + n * 0.62; var b := _mix(line, s + 5.0) - _mix(up, s) * 0.45; if a.distance_to(b) < 1.0: b = a + _mix(dir, s)
	return Transform3D(Basis(), a).looking_at(b, n)


## The ducks rock where they sit. One that has been run over goes for a flight of its own first.
func _process(dt: float) -> void:
	if second == null: return
	_tick += 1; var near := Human.all.any(func(h: Human) -> bool: return _box.grow(35.0).has_point(h.global_position))
	for q: Dictionary in ducks:
		var g: MeshInstance3D = q.node; var home: Transform3D = q.home
		if q.away > 0.0:
			var before: float = q.away; q.away = before - dt; var t: float = 4.0 - q.away; g.visible = t < 1.7 or q.away <= 0.0; g.transform = home if q.away <= 0.0 else Transform3D(home.basis.rotated(home.basis.x.normalized(), -t * 9.0), home.origin + Vector3.UP * (13.0 * t - 9.0 * t * t) + (q.aside as Vector3) * (5.0 * t))
		elif near: g.transform = home.rotated_local(Vector3.BACK, sin(_tick * 0.045 + float(q.turn)) * 0.13)
