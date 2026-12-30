class_name FriendKeeper extends Person
## One of Otto's friends, at work: in their shop in New Nibbling, or on a visit in the old town. They stay where they are, see everybody who comes near, wave, and have something to say about it.
## They are guests of honour. Nothing knocks them over and nothing drives through them, nobody turns them into an animal; whoever licks them gets an answer.
const STAND_IN := { "otto": "luca", "ciaran": "tomas", "dax": "kofi", "roland": "norbert", "turtle": "emile", "ottobot": "henrik" }		# somebody from the town, as long as there is no body of their own
const TALL := 1.25
const TURN := 1.2				# radians: so far they turn round after somebody, and no further
const SEES := 9.0
const BODY := "res://assets/friends/%s.gltf"
const HOLDS := { "otto": [["lollipop", false]], "ciaran": [["wand", false]], "dax": [["pad", true]], "roland": [["scissors", false], ["comb", true]], "turtle": [["shell", true]] }		# what they never put down, and whether that is in the left hand
const WEARS := { "turtle": ["cap", "apron"] }		# at work
static var _sizes := {}		# how tall everybody is
var id := ""
var words := {}
var offers := Callable()		# (Human) -> String: what their button would do for that player, "" for nothing
var asked := Callable()			# (Human): and that it has been pressed
var slow := 1.0				# how fast they do everything
var _offer := ""
var _turns := {}				# list of lines -> how many of them have been said
var _busy := 0.0				# for how much longer they do what somebody has told them to
var _to := Vector3.INF			# and what they look at meanwhile
var _bumped := 0.0
var _tag: Label3D				# their name over their head, where no shop says who they are


static func has_body(who: String) -> bool: return ResourceLoader.exists(BODY % who)
static func _size(who: String) -> Dictionary:
	if _sizes.is_empty(): _sizes = Person.sizes()
	return _sizes.get(who, { "tall": TALL, "hips": 0.62 })


## c: whose eyes and lines they borrow. at: where their feet are, and which way they look. said: their part of data/friends/shops.json.
func stand(c: Crowd, who: String, at: Transform3D, said: Dictionary) -> void:
	id = who; words = said; slow = said.get("slow", 1.0); var own := has_body(who); var size := _size(who if own else String(STAND_IN[who])); var q := { "who": who if own else STAND_IN[who], "name": FriendRoster.called(who), "do": said.do }; if not own: q.k = TALL / float(size.tall)
	setup(c, q, size); d.who = who; name = "Friend" + who.to_pascal_case(); remove_from_group("people"); collision_layer = 1 | 8 | 16; PhysicsServer3D.body_set_mode(get_rid(), PhysicsServer3D.BODY_MODE_STATIC)		# solid like a wall, and it can be licked; nobody is ever carried along by them
	if own: hold(); for what: String in WEARS.get(who, []): FriendWear.put_on(self, what)
	put(at)
func hold(on := true) -> void:
	for t: Array in HOLDS.get(id, []):
		if on: FriendHand.give(self, t[0], t[1])
		else: FriendHand.take(self, t[1])
func put(at: Transform3D) -> void: var f := at.basis.z; _home = at.origin; _home_yaw = atan2(f.x, f.z); global_position = _home; yaw = _home_yaw; _floor = _home.y; rotation.y = yaw; _then = BUSY; _go(BUSY, 0.0); ap.advance(_r.randf() * 4.0)


# ---- what they say -------------------------------------------------------------------------------------------------------
## Names in it are written {otto}, {ciaran} …
static func named(t: String) -> String:
	if t.contains("{"): for who: String in FriendRoster.all(): t = t.replace("{%s}" % who, FriendRoster.called(who))
	return t
func has(list: String) -> bool: return not (words.get(list, []) as Array).is_empty()
## The next line of that list, out loud.
func tell(list: String, secs := 4.4) -> String:
	var a: Array = words.get(list, []); if a.is_empty(): return ""
	var n := int(_turns.get(list, _r.randi() % a.size() if list == "say" else 0)); _turns[list] = n + 1; return speak(a[n % a.size()], secs)
func speak(t: String, secs := 4.4) -> String:
	t = named(t); say(t, secs / slow); _say.outline_size = 22; _quiet = maxf(_quiet, secs * 0.8); var n := clampi(t.length() / 14, 1, 4); var pitch := float(words.get("voice", 1.4)); _hum(n, pitch); return t
func _hum(n: int, pitch: float) -> void:		# one hears that somebody is talking
	for i in n:
		if not is_inside_tree(): return
		Sfx.play("city_blip" if words.get("blip", false) else "city_mumble", global_position + Vector3.UP * tall, -9.0, pitch * _r.randf_range(0.9, 1.12)); await get_tree().create_timer(0.24 / slow).timeout
func mood(m: String, secs := 2.0) -> void: if face: face.mood(m, secs)
## Does this for so long, and looks there meanwhile.
func perform(clip: String, secs: float, rate := 1.0, to := Vector3.INF) -> void: play(clip, 0.2, rate * slow); _busy = secs; _to = to
func busy() -> bool: return _busy > 0.0
func tag() -> void: _tag = Beast.label(); _tag.text = FriendRoster.called(id); _tag.modulate = Color(FriendRoster.all()[id].color).lightened(0.35); _tag.pixel_size *= 0.8; _tag.position = Vector3(0, tall + 0.30, 0); _tag.visibility_range_end = SEES; add_child(_tag)
func eye() -> Vector3: return global_position + Vector3.UP * tall * 0.86
## Where the hand is that they hold things in.
func hand(right := true) -> Vector3: var i := sk.find_bone("handR" if right else "handL"); return sk.global_transform * sk.get_bone_global_pose(i).origin if i >= 0 else global_position + Vector3.UP * tall * 0.6 + facing() * 0.25


# ---- the button ----------------------------------------------------------------------------------------------------------
func can_use(h: Human) -> bool: _offer = String(offers.call(h)) if visible and offers.is_valid() and is_instance_valid(h) else ""; return _offer != ""
func use_text() -> String: return _offer
func use(h: Human) -> void: if asked.is_valid(): asked.call(h)


# ---- nobody is unkind to them --------------------------------------------------------------------------------------------
func calm() -> bool: return true
func lick_point(from: Vector3) -> Vector3: return global_position + Vector3.UP * tall * 0.84 + (from - global_position).normalized() * 0.12
func licked(h: Human) -> bool:
	Fx.hearts(crowd, h.tongue.tip); tell("lick", 3.2); mood("oh", 1.4); if not busy(): perform("laugh", 1.8)
	return false
func bowl(_v: Vector3) -> void: _nudge()
func snowed(_h: Human) -> void: Snowball.cap(sk, "head", Vector3(0, 0.205, 0.01), 0.115, 11.0); _nudge()
func become(_clip: String) -> void: pass
func lose_hat() -> void: pass
func nod_off(_at_once := false) -> void: pass
func _nudge() -> void: if _bumped <= 0.0: _bumped = 5.0; tell("bump", 3.0); mood("cheeky", 1.5)


# ---- and the rest of the day ---------------------------------------------------------------------------------------------
func _live(dt: float, far: float) -> void:
	_said -= dt; _quiet -= dt; _bumped -= dt; _busy -= dt; _for -= dt
	if _say: _say.modulate.a = clampf(_said * 3.0, 0.0, 1.0); _say.outline_modulate.a = _say.modulate.a; _say.position = Vector3(0, tall + 0.34, 0); _say.visible = _said > 0.0; _say.no_depth_test = far < SEES + 3.0; _say.scale = Vector3.ONE * clampf(far / 4.2, 0.45, 1.0)		# whoever is in the room can read it, whatever hangs from the ceiling, and from close by it is not larger than they are
	if _tag: _tag.visible = _said <= 0.0
	var to := human.global_position - global_position; var flat := Vector2(to.x, to.z).length(); var minds := far < 40.0 and flat < SEES and absf(to.y) < 5.0
	if _stared != human: _stared = human; _look.target_node = _look.get_path_to(crowd.face(human))
	_look.influence = move_toward(_look.influence, 0.9 if minds and _to == Vector3.INF else 0.0, dt * 2.4); _look.active = _look.influence > 0.01
	if face: face.away(far)
	if face and far < FriendFace.NEAR: face.live(dt, _said > 0.35, _to if _to != Vector3.INF else crowd.face(human).global_position if minds else Vector3.INF)
	if minds and flat < 0.9 and human.velocity.length() > 4.0: _nudge()
	if _busy <= 0.0:
		if _to != Vector3.INF: _to = Vector3.INF
		if _for <= 0.0 or not _clip in words.do: _next_thing()
	if _to != Vector3.INF: to = _to - global_position; minds = true; flat = Vector2(to.x, to.z).length()
	var want := _home_yaw + clampf(wrapf(atan2(to.x, to.z) - _home_yaw, -PI, PI), -TURN, TURN) if minds and flat > 0.35 else _home_yaw; yaw = lerp_angle(yaw, want, 1.0 - exp(-dt * 3.2 * slow)); rotation.y = yaw
func _next_thing() -> void: var a: Array = words.do; var c: String = a[_turn % a.size()]; _turn += 1; play(c, 0.6, slow); _for = info[c].length * (1.0 if info[c].length > 5.0 else 2.0) / slow
