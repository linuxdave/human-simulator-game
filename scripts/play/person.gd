class_name Person extends AnimatableBody3D
## Somebody who lives in Great Nibbling Bay. They stroll, sit, chat and mind their own business, until somebody licks them. Then, for a while, they believe that they are an animal.

enum { STROLL, PAUSE, BUSY, SIT, WATCH, ANIMAL, DODGE, FLY, RISE, ASLEEP }
const GAP := 0.95					# how close they like people to stand
static var clips: AnimationLibrary
static var info: Dictionary
var crowd: Crowd
var human: Human
var _stared: Human			# whose face the head turns to
var d: Dictionary
var title := ""
var tall := 1.75
var hips := 0.95
var state := PAUSE
var yaw := 0.0
var ap: AnimationPlayer
var sk: Skeleton3D
var hat: MeshInstance3D
var chair: Prop
var path := PackedVector3Array()
var seen_by_you := 0.0
var _i := 0
var _for := 1.0
var _clip := ""
var _pace := 1.0
var _turn := 0						# which of the things they do comes next
var _wait := 0.0
var _skip := 0
var _look: LookAtModifier3D
var _say: Label3D
var _said := 0.0
var _stuck := 0.0
var _floor := 0.0
var _probe := 0.0
var _v := Vector3.ZERO
var _spin := 0.0
var _tip := 0.0
var _home := Vector3.ZERO
var _home_yaw := 0.0
var _then := BUSY
var _quiet := 0.0
var _animal := ""
var _word := 0.0
var _r := RandomNumberGenerator.new()
var _model: Node3D
var scale_ := 1.0
var sleepy := false					# goes back to sleep whatever happens
var _limp: LooseLimbs
var face: FriendFace				# only Otto's friends have one that moves
var _down := -1.0					# seconds on the ground after flying, or less than nothing
var _hopped := false
var _mid := 0.9
var _own := 0


static func library() -> void:
	if clips: return
	info = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/moves.json")); var s: Node = (load("res://assets/people/moves.gltf") as PackedScene).instantiate(); var p: AnimationPlayer = s.find_children("*", "AnimationPlayer", true, false)[0]; clips = AnimationLibrary.new()
	for n in p.get_animation_list():
		var a: Animation = p.get_animation(n).duplicate(true); a.loop_mode = Animation.LOOP_LINEAR if info[n].loop else Animation.LOOP_NONE
		for i in a.get_track_count(): a.track_set_path(i, NodePath("Skeleton3D:" + String(a.track_get_path(i)).get_slice(":", 1)))
		clips.add_animation(n, a)
	s.free()


## Where somebody's body is kept. Otto's friends have a folder of their own, and a face that moves (FriendFace).
static func body_of(who: String) -> String: var f := "res://assets/friends/%s.gltf" % who; return f if ResourceLoader.exists(f) else "res://assets/people/%s.gltf" % who
## How tall everybody is, and how high their hips are: the people of the town and the friends.
static func sizes() -> Dictionary:
	var a: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/people.json")); if FileAccess.file_exists("res://assets/friends/friends.json"): a.merge(JSON.parse_string(FileAccess.get_file_as_string("res://assets/friends/friends.json")))
	return a


func setup(c: Crowd, data: Dictionary, size: Dictionary) -> void:
	library(); crowd = c; human = c.human; d = data; title = d.name; name = String(d.who).to_pascal_case(); tall = size.tall; hips = size.hips; _r.seed = hash(d.who); sync_to_physics = false; collision_layer = 8 | 16; collision_mask = 0; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var col := CollisionShape3D.new(); var cap := CapsuleShape3D.new(); cap.radius = 0.26; cap.height = tall; col.shape = cap; col.position.y = tall * 0.5; add_child(col)
	var s: Node3D = (load(body_of(d.who)) as PackedScene).instantiate(); _model = s; add_child(s); face = FriendFace.on(s); sk = s.find_children("*", "Skeleton3D", true, false)[0]; sk.motion_scale = hips; ap = AnimationPlayer.new(); add_child(ap); ap.root_node = ap.get_path_to(sk.get_parent()); ap.add_animation_library("", clips); ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for m: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false): m.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; m.visibility_range_end = 150.0; m.custom_aabb = AABB(Vector3(-1.2, -0.4, -1.2), Vector3(2.4, 2.8, 2.4)); if String(m.name).begins_with("m_hat"): hat = m
	_look = LookAtModifier3D.new(); _look.bone_name = "head"; _look.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z; _look.primary_rotation_axis = Vector3.AXIS_Y; _look.use_secondary_rotation = true; _look.use_angle_limitation = true; _look.symmetry_limitation = true; _look.primary_limit_angle = deg_to_rad(130); _look.secondary_limit_angle = deg_to_rad(70); _look.influence = 0.0; sk.add_child(_look); _look.target_node = _look.get_path_to(crowd.eyes); _limp = LooseLimbs.new(); sk.add_child(_limp)
	if d.has("wear"): var on := BoneAttachment3D.new(); on.bone_name = "head"; sk.add_child(on); var g := MeshInstance3D.new(); g.mesh = Packs.mesh(d.get("wear_pack", "farm_hats"), d.wear); var o: Array = d.get("wear_at", [0.0, 0.0, 12.0]); g.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(o[2])).scaled(Vector3.ONE * float(d.get("wear_k", 0.50))), Vector3(0, tall - 0.080 + float(o[0]), 0.012 + float(o[1])) - sk.get_bone_global_rest(sk.find_bone("head")).origin); g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; g.visibility_range_end = 150.0; on.add_child(g)
	if d.has("k"): scale_ = d.k; s.scale = Vector3.ONE * scale_; tall *= scale_; hips *= scale_; cap.height = tall; cap.radius = 0.26 * scale_; col.position.y = tall * 0.5
	add_to_group("usable"); add_to_group("people")


## Puts them where they belong: at their post, on their chair, or anywhere.
func begin() -> void:
	if d.has("seat"):
		chair = crowd.chair_near(d.seat[0], d.seat[1])
		if chair: chair.freeze = true; var table := crowd.table_near(chair.global_position); var to := table - chair.global_position; yaw = atan2(to.x, to.z); _home = crowd.floor_at(chair.global_position) + Vector3(sin(yaw), 0, cos(yaw)) * 0.05; _home_yaw = yaw; _then = SIT
	if d.has("post"): _home = crowd.floor_at(Vector3(d.post[0], maxf(crowd.world.terrain.height_at(d.post[0], d.post[1]), 0.0) + 0.5, d.post[1])); _home_yaw = deg_to_rad(d.post[2]); _then = BUSY
	if d.has("walk"): _home = crowd.anywhere(_r); _home_yaw = _r.randf() * TAU; _then = STROLL
	global_position = _home; yaw = _home_yaw; _floor = _home.y; rotation.y = yaw
	if _then == STROLL: _go(PAUSE, _r.randf_range(0.5, 5.0))
	else: _go(_then, 0.0)
	ap.advance(_r.randf() * 5.0)


func facing() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func calm() -> bool: return state == STROLL or state == PAUSE or state == BUSY or state == SIT or state == WATCH
func lick_point(from: Vector3) -> Vector3: return global_position + Vector3.UP * (tall - 0.06 if hat and hat.visible else tall * (0.80 if state != SIT else 0.62)) + (from - global_position).normalized() * 0.12
func lick_weight() -> float: return 0.12
func can_use(h: Human) -> bool: return calm() and h.state == Human.WALK and _quiet <= 0.0 and h.global_position.distance_to(global_position) < 1.75
func use_text() -> String: return "Say hello to %s" % title
func use(_h: Human) -> void:
	_quiet = 4.0; Bus.greeted.emit(self); if d.get("mime", false): say(pick("mime"), 2.0)
	elif d.has("own") and _r.randf() < 0.85: _own += 1; say(d.own[(_own - 1) % d.own.size()], 4.8)
	elif crowd.world.mood and crowd.world.mood.night and _r.randf() < 0.6: say(pick("night"), 4.8)
	else: say(pick("hints") if _r.randf() < 0.45 else remark("hello"), 4.5)
	if state != SIT: _go(WATCH, 4.5); play("wave" if _r.randf() < 0.6 and not d.has("skirt") else "stand")


func pick(k: String) -> String: var a: Array = crowd.lines[k]; return a[_r.randi() % a.size()]
## Something about you, if there is anything to say about you.
func remark(otherwise: String) -> String:
	var a := []; var worn := human.outfit(); for slot: String in worn: var id: String = worn[slot]; if crowd.lines.has(id): a.append(id)
	if human.world.get_tree().get_nodes_in_group("goats").any(func(g: Goat) -> bool: return g.state == Goat.FOLLOW and g.global_position.distance_to(human.global_position) < 8.0): a.append("goat"); a.append("goat")
	for id: String in Save.state.company: if crowd.lines.has(id): a.append(id)
	if human.mount: a = [human.mount.kind if crowd.lines.has(human.mount.kind) else "cow"]
	return pick(a[_r.randi() % a.size()]) if not a.is_empty() and _r.randf() < 0.75 else pick(otherwise)


func say(t: String, secs := 2.6) -> void:
	if _say == null: _say = Label3D.new(); _say.set_meta("for", "speech"); _say.font = load("res://assets/ui/fredoka.woff2"); _say.font_size = 52; _say.outline_size = 16; _say.pixel_size = 0.0036; _say.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _say.width = 620; _say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _say.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM; _say.outline_modulate = Color(0.05, 0.08, 0.15); _say.visibility_range_end = 40.0; add_child(_say)
	_say.text = t; _said = secs; _say.top_level = false


## Being licked. The tongue does not stay on them: one lick is plenty.
func licked(h: Human) -> bool:
	Fx.hearts(crowd, h.tongue.tip); seen_by_you = 0.0
	if state == FLY or state == RISE: return false
	if hat and hat.visible and d.has("hat"): lose_hat(); return false
	become(crowd.next_animal(_r)); return false


func become(clip: String) -> void:
	_leave_chair(); _animal = clip; _go(ANIMAL, _r.randf_range(8.0, 11.0)); play(clip, 0.25); var a: Array = crowd.animals[clip]; _word = 0.5; _turn = 0
	if d.get("mime", false): say(pick("mime_licked"), 1.6); _word = 1.8
	crowd.found(clip, a[0], self)


func lose_hat() -> void:
	hat.visible = false; say(pick("hat"), 3.0); _go(WATCH, 4.0); play("argue", 0.2); crowd.hat_away(self); get_tree().create_timer(90.0).timeout.connect(func() -> void: if is_instance_valid(self): hat.visible = true)		# he has others


func _leave_chair() -> void:
	if chair and state == SIT: chair.freeze = false; chair.apply_central_impulse(-facing() * chair.mass * 1.2); global_position += facing() * 0.45


## Sent flying by something fast. It never hurts. Otto's friends are guests of honour: they stay on their feet, whatever comes along.
func bowl(v: Vector3) -> void:
	if state == FLY or FriendRoster.safe(self): return
	_leave_chair(); _v = Vector3(v.x, 0, v.z).limit_length(9.0) * 0.75 + Vector3.UP * clampf(v.length() * 0.42, 3.0, 5.2); _spin = _r.randf_range(5.0, 8.0) * (1.0 if _r.randf() < 0.5 else -1.0); _tip = 0.0; _down = -1.0; _hopped = false; _mid = 0.9; _limp.begin(_v); _go(FLY, 9.0); play("scared", 0.1); collision_layer = 8; Save.state.stats.bowled = int(Save.state.stats.get("bowled", 0)) + 1; Bus.bowled.emit(self)


## Hit by a snowball. Most of them know what to do about that.
var _back_in := -1.0
var _at_whom: Human
func snowed(h: Human) -> void:
	if state == FLY or state == RISE: return
	Snowball.cap(sk, "head", Vector3(0, 0.205, 0.01), 0.115, 11.0); say(pick("snowed"), 2.8); Save.state.stats["snowed"] = int(Save.state.stats.get("snowed", 0)) + 1
	if calm() and h: _at_whom = h; _back_in = _r.randf_range(0.9, 1.5); if state != SIT: _go(WATCH, 4.0)
func _throw_back() -> void:
	if not is_instance_valid(_at_whom) or not calm() or not Winter.now.on: return
	var b := Snowball.make(global_position + Vector3.UP * tall * 0.78 + facing() * 0.42); b.by = self; crowd.add_child(b); var to := _at_whom.global_position + Vector3.UP * 1.1 + _at_whom.velocity * 0.35 + Vector3(_r.randf_range(-0.5, 0.5), _r.randf_range(-0.2, 0.4), _r.randf_range(-0.5, 0.5)); b.throw_at(to, 12.0); if state != SIT: play("swat", 0.1, 1.5)


func play(clip: String, blend := 0.35, rate := 1.0) -> void:
	if _clip == clip: ap.speed_scale = rate; return
	_clip = clip; ap.play(clip, blend); ap.speed_scale = rate


## Falls over backwards like a plank, and snores.
func nod_off(at_once := false) -> void: sleepy = true; _tip = 1.0 if at_once else 0.0; _word = 1.0; _go(ASLEEP, 1e9); play("stand", 0.4)


func _go(to: int, secs: float) -> void:
	if sleepy and to in [BUSY, PAUSE, SIT, STROLL]: to = ASLEEP; secs = 1e9
	if state == ASLEEP and to != ASLEEP: _model.transform = Transform3D(); _tip = 0.0
	state = to; _for = secs; _stuck = 0.0
	match to:
		SIT: _next_thing()
		BUSY: _next_thing()
		PAUSE: play(["stand", "wait", "look", "phone"][_r.randi() % 4], 0.45)
		WATCH: play("stand" if _clip.begins_with("walk") else _clip, 0.4)


func _next_thing() -> void:
	var a: Array = d["do"]; var c: String = a[_turn % a.size()]; _turn += 1; play(c, 0.6); _for = info[c].length * (1 if info[c].length > 7.0 else 2)
	if d.has("round") and _turn % 2 == 0: var o := Vector3(_r.randf_range(-1, 1), 0, _r.randf_range(-1, 1)) * float(d.round); path = crowd.way(global_position, _home + o); _i = 1; if path.size() > 1: state = STROLL


func _set_off() -> void:
	path = crowd.way(global_position, _home if _then != STROLL else crowd.anywhere(_r)); _i = 1
	if path.size() < 2: _go(PAUSE, 2.0); return
	state = STROLL; _stuck = 0.0


func _process(dt: float) -> void:
	_wait += dt; if _skip > 0: _skip -= 1; return
	human = Human.near(global_position); var far := crowd.gap(global_position); _skip = 0 if far < 45.0 else 1 if far < 80.0 else 4; dt = minf(_wait, 0.25); _wait = 0.0; _live(dt, far); ap.advance(dt)


func _live(dt: float, far: float) -> void:
	if _back_in > 0.0: _back_in -= dt; if _back_in <= 0.0: _throw_back()
	_for -= dt; _quiet -= dt; _said -= dt
	if _say: _say.modulate.a = clampf(_said * 3.0, 0.0, 1.0); _say.outline_modulate.a = _say.modulate.a; _say.position = Vector3(0, (tall if state != SIT else tall * 0.78) + 0.34, 0); _say.visible = _said > 0.0
	var h := human.global_position; var to := h - global_position; var flat := Vector2(to.x, to.z).length(); var up := absf(to.y) < 2.6; var rush := human.velocity.length(); if _stared != human: _stared = human; _look.target_node = _look.get_path_to(crowd.face(human))
	# eyes on you: when you are close, or odd
	var stare := 0.0; if calm() and far < 30.0 and up and flat < 7.0 and Vector2(to.x, to.z).normalized().dot(Vector2(sin(yaw), cos(yaw))) > -0.35: stare = 0.85 if flat < 3.2 or rush > 6.0 or human.tongue.busy() or human.state == Human.FLOP or _quiet > 0.0 else 0.0
	_look.influence = move_toward(_look.influence, stare, dt * 2.2); _look.active = _look.influence > 0.01
	if face: face.away(far)
	if face and far < FriendFace.NEAR: face.live(dt, _said > 0.35, crowd.face(human).global_position if stare > 0.0 or (calm() and flat < 5.0) else Vector3.INF)
	if calm() and up and flat < 9.0 and human.playing(): _mind_you(to, flat, rush)
	if up and flat < 0.70 and calm() and state != SIT and human.state == Human.WALK and human.wish.dot(-to) > 0.05: _give_way(to, dt)
	match state:
		STROLL: _walk(dt, to, flat, up)
		PAUSE: if _for <= 0.0: _set_off()
		BUSY, SIT: if _for <= 0.0: _next_thing()
		WATCH: _face(to, dt * 4.0) if d.get("seat") == null else null; if _for <= 0.0: _home_again()
		ANIMAL:
			_word -= dt; if _word <= 0.0: var w: Array = crowd.animals[_animal][1]; say(w[_turn % w.size()], 1.7); _turn += 1; _word = _r.randf_range(2.2, 3.4)
			if _for <= 0.0: say(pick("after"), 3.2); _go(WATCH, 2.6); play("stand", 0.5)
		DODGE:
			global_position += _v * dt; _v = _v.lerp(Vector3.ZERO, 1.0 - exp(-dt * 4.5)); _settle(dt, 0.0); if _for <= 0.0: collision_layer = 8 | 16; _go(WATCH, 2.4); play("argue" if _r.randf() < 0.6 else "stand", 0.3)
		ASLEEP:
			var was := _tip; _tip = minf(_tip + dt * (0.25 + _tip * 4.5), 1.0); _model.transform = Transform3D(Basis(Vector3.RIGHT, -_tip * 1.53), Vector3(0, 0.13 * _tip, 0)); if was < 1.0 and _tip >= 1.0: Fx.dust(crowd, global_position - facing() * tall * 0.6 + Vector3.UP * 0.1)
			_word -= dt; if _word <= 0.0 and _tip >= 1.0: _word = 3.4; say(["Zzz.", "Zzzzz.", "... nine ...", "Zzz. Baa."][_r.randi() % 4], 2.0)
		FLY: _tumble(dt)
		RISE: if _for <= 0.0: collision_layer = 8 | 16; say(pick("fell"), 3.0); _go(WATCH, 2.5); play("stand", 0.4)
	rotation.y = yaw


## Scooters, belly flops and flying furniture.
func _mind_you(to: Vector3, flat: float, rush: float) -> void:
	var v := human.velocity; v.y = 0.0; var closing := -Vector2(v.x, v.z).dot(Vector2(to.x, to.z).normalized())
	if human.perch() and closing > 4.0 and not FriendRoster.safe(self):
		var miss := absf(Vector2(to.x, to.z).cross(Vector2(v.x, v.z).normalized()))
		if flat < 0.95: bowl(v)
		elif flat / closing < 0.62 and miss < 1.2 and state != DODGE and _quiet < 2.0:
			if _r.randf() < 0.25: _quiet = 3.0; return		# now and then nobody notices in time
			_leave_chair(); var side := Vector3(v.z, 0, -v.x).normalized(); side *= 1.0 if side.dot(-to) > 0.0 else -1.0; _v = side * 6.2; yaw = atan2(-v.x, -v.z); collision_layer = 8; _go(DODGE, 0.75); play("scared", 0.08, 1.6); say(pick("dodge"), 2.0); _quiet = 3.0
	elif flat < 0.75 and human.state == Human.FLOP and rush > 5.0: bowl(v)
	elif flat < 0.72 and rush > 6.5 and _quiet <= 0.0:
		_quiet = 5.0; say(pick("bumped"), 2.4)
		if state != SIT: _go(WATCH, 2.2); play("argue", 0.25)
	elif flat < 2.6 and _quiet <= 0.0 and rush < 5.0 and human.playing() and seen_by_you <= 0.0 and not d.get("mime", false):
		seen_by_you = 1.0; _quiet = 6.0; if _r.randf() < 0.55: say(remark("hello") if not d.has("own") else d.own[0], 3.6)
	if flat > 8.0: seen_by_you = 0.0


func _walk(dt: float, to: Vector3, flat: float, up: bool) -> void:
	if path.size() < 2 or _i >= path.size(): _arrive(); return
	var g := path[_i] - global_position; g.y = 0.0; if g.length() < 0.35: _i += 1; return
	var way := g.normalized(); var clip: String = d.get("walk", "walk"); var speed: float = info[clip].speed * hips; var keen := 1.0
	for o: Person in crowd.near(self):		# keep right when somebody comes the other way
		var q := o.global_position - global_position; q.y = 0.0; var m := q.length(); if m < 1.5 and m > 0.01 and q.normalized().dot(way) > 0.25: way = way.rotated(Vector3.UP, -0.75 * (1.0 - m / 1.9)); if m < 0.7: keen = 0.4
	if up and flat < 1.6 and flat > 0.01 and to.normalized().dot(way) > 0.3:
		if flat < GAP: play("stand", 0.3); _face(to, dt * 3.0); _stuck += dt; if _stuck > 1.2 and _quiet <= 0.0: say(pick("bumped"), 2.0); _quiet = 6.0
		way = way.rotated(Vector3.UP, -0.9); keen = 0.0 if flat < GAP else 0.6
	if keen > 0.0:
		var want := atan2(way.x, way.z); var off := wrapf(want - yaw, -PI, PI); yaw = rotate_toward(yaw, want, dt * 3.4); keen *= clampf(cos(off) * 1.3, 0.12, 1.0); play(clip, 0.35, maxf(keen, 0.35)); global_position += facing() * speed * keen * dt
	_settle(dt, path[_i].y); if _stuck > 6.0: _set_off()


## Pushed: they shuffle aside, so that nobody can ever block a door.
func _give_way(to: Vector3, dt: float) -> void:
	var off := -Vector3(to.x, 0, to.z).normalized(); var side := Vector3(off.z, 0, -off.x); var w := human.wish; side *= 1.0 if side.dot(_home - global_position + side * 0.01) > 0.0 and state != STROLL else -1.0
	for go: Vector3 in [(off + side * 0.8).normalized(), (off - side * 0.8).normalized(), off, side, -side]:
		var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.7, global_position + Vector3.UP * 0.7 + go * 0.5, 1))
		if r.is_empty(): global_position += go * dt * maxf(w.length() * 3.4, 1.6); _settle(dt, global_position.y); break
	if _quiet <= 0.0: _quiet = 5.0; say(pick("bumped") if not d.get("mime", false) else pick("mime"), 2.2)
	if state == BUSY or state == PAUSE: _go(WATCH, 2.5)


func _arrive() -> void:
	if _then == STROLL: _go(PAUSE, _r.randf_range(4.0, 11.0)); return
	if d.has("round"): _go(BUSY, 0.0); return
	yaw = _home_yaw; global_position = Vector3(_home.x, global_position.y, _home.z); if _then == SIT and chair: chair.back(); chair.freeze = true
	_go(_then, 0.0)


func _home_again() -> void:
	if _then == STROLL: _go(PAUSE, 0.5); return
	if Vector2(_home.x - global_position.x, _home.z - global_position.z).length() < 0.25: _arrive(); return
	_set_off()


func _settle(dt: float, guess: float) -> void:
	_probe -= dt
	if _probe <= 0.0: _probe = 0.12; var r := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.8, global_position + Vector3.DOWN * 1.2, 1)); _floor = r.position.y if not r.is_empty() else guess
	global_position.y = lerpf(global_position.y, _floor, 1.0 - exp(-dt * 14.0))


func _face(to: Vector3, k: float) -> void: yaw = lerp_angle(yaw, atan2(to.x, to.z), minf(k, 1.0))


func _tumble(dt: float) -> void:
	var space := get_world_3d().direct_space_state; var next := global_position + _v * dt; var way := Vector3(_v.x, 0, _v.z)
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.8, next + Vector3.UP * 0.8 + way.normalized() * 0.35, 1)); if not wall.is_empty(): _v = _v.bounce(wall.normal) * 0.4; next = global_position
	var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(next + Vector3.UP * 1.0, next + Vector3.DOWN * (0.15 if _down < 0.0 else 0.8), 1)); if not r.is_empty(): _floor = r.position.y
	if _down < 0.0:			# in the air
		_v.y -= 14.0 * dt; _tip += _spin * dt; global_position = next
		if _v.y < 0.0 and not r.is_empty():
			global_position.y = _floor; Fx.dust(crowd, global_position + Vector3.UP * 0.1)
			if _v.y < -4.0 and not _hopped: _hopped = true; _v = Vector3(_v.x * 0.7, -_v.y * 0.36, _v.z * 0.7); _spin *= 0.7
			else: _down = 0.0; _v.y = 0.0
	else:					# lies there for a moment, on its side, which is how getting up begins
		_down += dt; _v = _v.move_toward(Vector3.ZERO, dt * 13.0); global_position = Vector3(next.x, _floor, next.z); var flat := roundf((_tip + PI / 2.0) / TAU) * TAU - PI / 2.0; _spin += ((flat - _tip) * 170.0 - _spin * 17.0) * dt; _tip += _spin * dt
	_mid = lerpf(_mid, 0.9 if _down < 0.0 else 0.16, 1.0 - exp(-dt * 13.0)); _model.basis = Basis(Vector3.BACK, _tip).scaled(Vector3.ONE * scale_); _model.position = (Vector3.UP * _mid - Basis(Vector3.BACK, _tip) * Vector3.UP * 0.9) * scale_; _limp.floor_at = Vector3(global_position.x, _floor if _down >= 0.0 or not r.is_empty() else -1000.0, global_position.z)
	if _down > 0.65: _stand_straight(); global_position -= global_basis * Vector3(0.39, 0.0, 0.06) * scale_; _limp.finish(); _clip = ""; play("get_up", 0.05, 1.5); ap.seek(0.0, true); _go(RISE, info.get_up.length / 1.5 - 0.1)
	elif _for <= 0.0 or global_position.y < -6.0: _stand_straight(); _limp.finish(); global_position = _home; _go(PAUSE, 1.0); collision_layer = 8 | 16


func _stand_straight() -> void: _model.basis = Basis().scaled(Vector3.ONE * scale_); _model.position = Vector3.ZERO
