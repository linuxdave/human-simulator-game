class_name GiantsHost extends Node3D
## Binds Grok's independent giants module to actual Human, Deep, Pet and Duo.
## A dedicated southeast lane is reserved only while the new ocean monster is on;
## the original Enormouth remains unchanged everywhere else.
const Director := preload("res://expansions/giants/scripts/giants_director.gd")
const BAY := Vector2(40.0, 10.0)
const OUTWARD := Vector3(0.8660254, 0.0, -0.5)
const LANE_COS := 0.965925826
const LANE_START := 175.0
const LANE_TRIGGER := 230.0
const LANE_LIMIT := 315.0
const WOODS := Rect2(-125.0, 115.0, 60.0, 60.0)
var main: Main
var director: Node3D
var _bound: Dictionary = {}
var _locks: Dictionary = {}
var _apart := false
var _settings_key := ""
var _since := 0.0
var films: Dictionary = {}		# one for every player: what is to be seen while Tidecrown is about

func setup(m: Main) -> void:
	main = m
	director = Director.new()
	director.name = "GiantEncounters"
	add_child(director)
	_mind()
	Bus.settings_changed.connect(_apply_settings)

func _exit_tree() -> void:
	if is_instance_valid(director):
		for h in _bound.values():
			if is_instance_valid(h): unbind_player(h)

func get_controller(who: int) -> Node3D:
	return director.get_controller(who) if is_instance_valid(director) else null

## Being swallowed by Tidecrown made the whole picture flash, and that can hurt people. Until the new version has been checked, it does not come, whatever a save says.
## Only a test may wake it, and never where the picture can be seen.
const TIDECROWN_CHECKED := false
static var woken_by_a_test := false

static func tidecrown_comes() -> bool: return TIDECROWN_CHECKED or woken_by_a_test

func _ocean_on() -> bool:
	if not tidecrown_comes(): return false
	return Save.state.settings.get("deep", "awake") == "awake" and Save.state.settings.get("giant_ocean", "awake") == "awake"

func _forest_on() -> bool:
	return Save.state.settings.get("giant_forest", "awake") == "awake"

func _lane(p: Vector3, min_radius: float = LANE_START) -> bool:
	if not p.is_finite() or p.y > 100.0: return false
	var d := Vector2(p.x, p.z) - BAY
	var r := d.length()
	if r < min_radius or r > LANE_LIMIT: return false
	return d.normalized().dot(Vector2(OUTWARD.x, OUTWARD.z)) >= LANE_COS

func reserves_lane(h: Human) -> bool:
	if not is_instance_valid(h) or not _ocean_on() or not _lane(h.global_position): return false
	if h.world.deep and h.world.deep.away(h) or Unplace.holds(h.global_position): return false
	return not _vehicle(h) and h.world.bed(h.global_position) < h.world.terrain.sea - 4.5

func leeway(h: Human) -> float:
	# Only this narrow reserved lane is extended; no changes to other waters.
	return LANE_LIMIT - LANE_START + 1.0 if reserves_lane(h) else 0.0

func hunted(h: Human) -> bool:
	if not is_instance_valid(h): return false
	var ctrl = get_controller(h.player)
	return is_instance_valid(ctrl) and ctrl.get_active_encounter() != "none"

func protect_duo() -> bool:
	if Human.all.any(hunted): return true
	if _apart and main.duo and main.duo.on():
		if main.human.global_position.distance_to(main.duo.guest.global_position) < 55.0: _apart = false
	else:
		_apart = false
	return _apart

func cancel_player(h: Human, reason: String = "cancelled") -> void:
	if not is_instance_valid(h): return
	var ctrl = get_controller(h.player)
	if is_instance_valid(ctrl): ctrl.cancel_encounter(reason)
	if _locks.has(h.player): _lock(h, false)

func unbind_player(h: Human) -> void:
	if not is_instance_valid(h): return
	cancel_player(h, "player_removed")
	if is_instance_valid(director): director.unbind_player(h.player)
	_bound.erase(h.player)
	if films.has(h.player): films[h.player].free(); films.erase(h.player)

func _mind() -> void:
	if not is_instance_valid(director): return
	for who in _bound.keys():
		var old = _bound[who]
		if not is_instance_valid(old):
			director.unbind_player(who)
			_bound.erase(who)
			_locks.erase(who)
			if films.has(who): films[who].free(); films.erase(who)
		elif not Human.all.has(old):
			unbind_player(old)
	for h in Human.all:
		if not _bound.has(h.player): _bind(h)

func _bind(h: Human) -> void:
	_bound[h.player] = h
	var film := GiantFilm.new()
	film.setup(main, h)
	add_child(film)
	films[h.player] = film
	var host := {
		"player_id": str(h.player),
		"player": h,
		"water": func(at: Vector3) -> Dictionary: return _water(at),
		"is_swimming": func() -> bool: return h.state == Human.SWIM,
		"is_night": func() -> bool: return main.world.mood.night,
		"in_woods": func(at: Vector3) -> bool: return _in_woods(at),
		"busy": func() -> bool: return _busy(h),
		"vehicle": func() -> bool: return _vehicle(h),
		"height_at": func(x: float, z: float) -> float: return main.world.bed(Vector3(x, 0.0, z)),
		"safe_transform": func(kind: String) -> Variant: return _safe(h, kind),
		"set_locked": func(on: bool) -> void: _lock(h, on),
		"release_grab": func() -> Node3D: return _release_grab(h),
		"companions": func() -> Array: return _pets(h),
		"is_capturable_companion": func(n: Node3D) -> bool: return n is Pet and n.human == h and n.following and n.visible,
		"place_player": func(at: Transform3D) -> void: _place(h, at),
		"camera_snap": _snap.bind(h),
		"may_start": func(kind: String) -> bool: return _may_start(h, kind),
		"show_scene": film.show_scene,
		"spit_origin": func(landing: Transform3D, _mouth: Vector3) -> Vector3: return film.origin(landing),
		"camera": func() -> Camera3D: return h.camera.cam if is_instance_valid(h.camera) else null,
		"config": {"require_companion_opt_in": true, "ocean_zones": ["se_lane"], "ocean_approach_direction": OUTWARD, "ocean_enabled": _ocean_on(), "forest_enabled": _forest_on(), "ocean_spit_flight": Vector2(0.30, 0.82), "camera_rumble_scale": 1.0 if Save.state.settings.get("shake",true) else 0.0},
	}
	var ctrl = director.bind_player(h.player, host, false)
	ctrl.encounter_started.connect(_started.bind(h))
	ctrl.encounter_ended.connect(_ended.bind(h))

func _snap(h: Human) -> void:
	if is_instance_valid(h.camera): h.camera.cut()

func _apply_settings() -> void:
	if not is_instance_valid(director): return
	var key := str([_ocean_on(),_forest_on(),Save.state.settings.get("shake",true),Save.state.settings.get("sfx",1.0),_bound.size()])
	if key == _settings_key: return
	_settings_key = key
	for ctrl in director.get_all_controllers():
		if not is_instance_valid(ctrl): continue
		ctrl.set_ocean_enabled(_ocean_on())
		ctrl.set_forest_enabled(_forest_on())
		var sfx_on := float(Save.state.settings.get("sfx", 1.0)) > 0.0
		ctrl.set_config({"camera_rumble_scale": 1.0 if Save.state.settings.get("shake", true) else 0.0, "audio_enabled": sfx_on})

func _physics_process(dt: float) -> void:
	if not is_instance_valid(main): return
	_mind(); _since += dt; var sixth := Engine.get_physics_frames() % 6 == 0
	if sixth or _settings_key == "": _apply_settings()
	if not sixth and not Human.all.any(hunted): return		# as long as nothing is about, it thinks twenty times a second
	director.step_all(_since); _since = 0.0
	protect_duo()

func _busy(h: Human) -> bool:
	if not is_instance_valid(h) or not main.playing or main.ui.menu != null: return true
	if main.drains and main.drains.inside: return true
	if main.deep and main.deep.hunted(h) or Unplace.holds(h.global_position): return true
	if h.giant_locked: return false
	return not h.playing() or h.out() or h.state == Human.PREY or h.state == Human.NAP or h.state == Human.FLOP or h.state == Human.HOP

func _vehicle(h: Human) -> bool:
	if not is_instance_valid(h): return true
	if h.giant_locked: return false
	return h.aboard != null or h.helicopter != null or h.state in [Human.RIDE, Human.DRIVE, Human.HELM, Human.MOUNT, Human.SLIDE, Human.BEHIND, Human.HELICOPTER, Human.CITY_CAR, Human.CITY_LIFT, Human.NAP]

func _water(p: Vector3) -> Dictionary:
	var level := main.world.terrain.sea
	var depth := level - main.world.bed(p)
	var eligible := _lane(p, LANE_TRIGGER) and depth >= 8.5 and main.deep.nothing_at(p)
	# Actual bathymetry clearance in all directions around the swimmer.
	if eligible:
		for i in range(12):
			var a := float(i) * TAU / 12.0
			var q := p + Vector3(cos(a), 0.0, sin(a))*30.0
			if main.world.bed(q) > level - 4.5: eligible = false; break
	return {"zone": "se_lane" if eligible else "enormouth", "level": level, "depth": depth, "offshore": Deep.SHORE + Deep.beyond(p), "near_land": not eligible}

## Only one Tidecrown at a time: two of them would swim through each other. And none while somebody is steering something close by,
## who cannot be shown another picture for a moment.
func _may_start(h: Human, kind: String) -> bool:
	if kind != "ocean": return true
	for o in Human.all:
		if o == h or not is_instance_valid(o): continue
		var c = get_controller(o.player)
		if is_instance_valid(c) and c.get_active_encounter() == "ocean": return false
		if _vehicle(o) and o.global_position.distance_to(h.global_position) < 160.0: return false
	return true

func _in_woods(p: Vector3) -> bool:
	if p.y > 100.0 or not WOODS.has_point(Vector2(p.x, p.z)): return false
	var bed := main.world.bed(p)
	return bed > main.world.terrain.sea + 1.0 and absf(p.y-bed) < 6.0 and main.world.terrain.cover_at(p.x,p.z).a > 0.5

func _pets(h: Human) -> Array:
	var out: Array = []
	for p in main.deep.friends(h):
		if p is Pet and p.following and p.human == h:
			p.set_meta("giants_companion", true)
			out.append(p)
	return out

func _release_grab(h: Human) -> Node3D:
	var was := h.tongue.holding()
	h.tongue.let_go()
	return was if was is Prop else null

func _safe(h: Human, kind: String) -> Variant:
	# Find flat dry ground with room for the player, pet and held prop;
	# never use a deck or object as a landing surface. Failure is a retreat.
	var bases: Array[Vector3] = []
	if kind == "ocean_release":
		for shore in main.deep.shores: bases.append(shore.origin)
		bases.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(h.global_position) < b.distance_squared_to(h.global_position))
	else:
		var p := h.global_position
		# Nearby woods clearing; include dry, safe area just outside the woods.
		for r in [12.0, 20.0, 30.0, 40.0, 55.0, 70.0]:
			for i in range(12):
				var a := float(i) * TAU / 12.0
				bases.append(p + Vector3(cos(a),0.0,sin(a))*r)
	if h.last_safe.is_finite(): bases.append(h.last_safe)
	for base in bases:
		for off in [Vector2.ZERO,Vector2(4,0),Vector2(-4,0),Vector2(0,4),Vector2(0,-4),Vector2(5,5),Vector2(-5,5),Vector2(5,-5),Vector2(-5,-5)]:
			var q := base + Vector3(off.x,0,off.y)
			var at = _clear_ground(q.x,q.z,h)
			if at is Vector3:
				var xf := Transform3D(Basis(Vector3.UP,h.heading),at)
				return xf
	return null

func _clear_ground(x: float,z: float,h: Human) -> Variant:
	var p := Vector3(x,0,z)
	var y := main.world.bed(p)
	if y < main.world.terrain.sea + 0.6 or y > 90.0: return null
	var space := get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,y+8,z), Vector3(x,y-1,z),1,[h.get_rid()]))
	if hit.is_empty() or absf(hit.position.y-y)>0.4 or hit.normal.y < 0.85: return null
	for off in [Vector2(2.5,0),Vector2(-2.5,0),Vector2(0,2.5),Vector2(0,-2.5),Vector2(1.8,-1.2),Vector2(-1.8,1.2)]:
		var ax: float = x+off.x
		var az: float = z+off.y
		var b := main.world.bed(Vector3(ax,0,az))
		if b < main.world.terrain.sea+0.55 or absf(b-y)>1.0: return null
		var check := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(ax,b+5,az),Vector3(ax,b-1,az),1,[h.get_rid()]))
		if check.is_empty() or absf(check.position.y-b)>0.45 or check.normal.y<0.75: return null
	return Vector3(x,hit.position.y+0.15,z)

func _lock(h: Human,on: bool) -> void:
	if not is_instance_valid(h): return
	if on:
		if _locks.has(h.player): return
		var pets: Array = []
		for p in _pets(h):
			pets.append({"pet":p,"mode":p.process_mode,"pose":p.global_transform})
			p.process_mode = Node.PROCESS_MODE_DISABLED
		_locks[h.player] = {"state":h.state,"asleep":h.asleep,"last_safe":h.last_safe,"heading":h.heading,"at":h.global_position,"pets":pets,"placed":false,"completed":false}
		h.giant_locked = true
		h.tumble = Basis(Vector3.UP,h.heading)
		h.state = Human.PREY
		h.pull = Vector3.ZERO
		return
	if not _locks.has(h.player):
		h.giant_locked = false
		return
	var saved: Dictionary = _locks[h.player]
	_locks.erase(h.player)
	h.giant_locked = false
	if bool(saved.completed):
		h.put(h.global_position,h.heading)
	else:
		h.state = int(saved.state)
		h.asleep = bool(saved.asleep)
		h.last_safe = saved.last_safe
		h.heading = float(saved.heading)
		h.reset_physics_interpolation()
	for data in saved.pets:
		var p = data.pet
		if not is_instance_valid(p): continue
		if bool(saved.completed): p.home(p.global_position,h.heading)
		else: p.home(data.pose.origin,data.pose.basis.get_euler().y)
		p.process_mode = data.mode
		p.reset_physics_interpolation()
	h.asleep = bool(saved.asleep)

func _place(h: Human, at: Transform3D) -> void:
	if not is_instance_valid(h): return
	if not _locks.has(h.player):
		h.put(at.origin,atan2(at.basis.z.x,at.basis.z.z))
		return
	var saved: Dictionary = _locks[h.player]
	# Module uses place_player for both successful placement and cancel's exact
	# original capture pose. Keep cancel's velocity/last_safe intact.
	saved.placed = true
	saved.completed = at.origin.distance_to(saved.at) > 0.10
	h.global_position = at.origin
	h.heading = atan2(at.basis.z.x,at.basis.z.z)
	h.reset_physics_interpolation()

func _started(_id: String, kind: String, h: Human) -> void:
	if is_instance_valid(h) and main.playing:
		main.ui.tell(h.player,"Something enormous is out there. Turn back if you like." if kind=="ocean" else "Something is moving in the woods. You can run away.",5.0)

func _ended(_id: String, kind: String, reason: String, h: Human) -> void:
	if reason != "completed" or not is_instance_valid(h): return
	_apart = main.duo.on()
	if main.playing: main.ui.tell(h.player,"It spat you back safely!" if kind=="ocean" else "The woods spat you out! You're safe.",4.0)
