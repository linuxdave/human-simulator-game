class_name RoleBread extends FriendRole
## The slow bread run. He has to wake up first. Then the bread is warm, and somebody else has to be quick: one loaf for each of the other five friends, before it is cold. It flies in at the door as soon as one is near enough, out of a car as well. Cold bread is taken too, and nobody loses anything.
const WARM := 330.0				# seconds
const NEAR := 11.0				# metres from the front of a shop
const ENOUGH := 1200.0
const PRIZE := "hat_bun"
var best := 0.0					# seconds, for a round with five warm loaves
var rounds := 0
var on := false
var nap := 0.0					# he is still asleep for so long
var t := 0.0
var left: Array[String] = []
var warm := 0
var riders: Array[Human] = []
var _basket := {}				# player -> what they carry on their back
var _steam := 0.0
var _next := {}					# player -> whose shop is the nearest


func ask(h: Human) -> String:
	if nap > 0.0: return ""
	if not on: return "Take bread to everybody"
	return "Enough bread for today" if riders.has(h) else "Take some bread as well"
func going() -> bool: return super() or on or nap > 0.0
func has_plans(h: Human) -> bool: return riders.has(h)
func start(h: Human) -> void:
	var k := keeper()
	if on and riders.has(h): _over("Enough bread for today."); return
	if on: riders.append(h); _load(h); k.tell("warm", 4.0); return
	riders = [h]; for o in Human.all: if o != h and o.player < 2 and within(o, 6.0): riders.append(o)
	nap = 3.9; k.tell("slowly", 3.0); k.perform("wait", 4.0, 0.8, h.global_position); k.mood("sleepy", 3.6); var a := act(h)
	for i in 3: a.at(0.9 + 0.85 * i, func() -> void: Sfx.play("city_snore", k.global_position + Vector3.UP, -3.0, 0.8); word("Zzz", k.eye() + Vector3(0.25, 0.25, 0), Color(0.80, 0.92, 1.0), 0.8 + 0.2 * i, 1.4))


func tick(dt: float) -> void:
	if nap > 0.0:
		nap -= dt; if nap > 0.0: return
		_ready_()
	if not on: return
	t += dt; if t > ENOUGH: _over("The bread has gone home."); return
	riders.assign(riders.filter(func(h: Variant) -> bool: return plays(h)))
	if riders.is_empty(): _over(""); return
	if shops._tick % 6: return
	for h in riders:
		_next[h.player] = _nearest(h.global_position); var who: String = _next[h.player]; if who == "": continue
		var d: Vector3 = shops.rooms[who].global_position - h.global_position; if Vector2(d.x, d.z).length() < NEAR and absf(d.y) < 5.0: _give(h, who); if not on: return
	var clock := "warm for %d:%02d" % [int(WARM - t) / 60, int(WARM - t) % 60] if t < WARM else "cold. Never mind."; for h in riders: note(h.player, ("%d loaves left" % left.size() if left.size() > 1 else "The last loaf") + "  ·  " + clock)
## The oven says ding.
func _ready_() -> void:
	riders.assign(riders.filter(func(h: Variant) -> bool: return plays(h)))
	if riders.is_empty(): return
	on = true; t = 0.0; warm = 0; left.assign(shops.rooms.keys().filter(func(q: String) -> bool: return q != id)); var k := keeper(); Sfx.play("dump_ding", at(-3.2, 1.2, -3.0), 2.0, 0.9); k.tell("warm", 4.4); k.mood("happy", 3.0); k.perform("happy", 2.0)
	for i in riders.size():
		var h := riders[i]; var b := piece("bread"); fly(b, k.hand() + Vector3.UP * 0.3, func() -> Vector3: return h.global_position + Vector3.UP * 1.1 if is_instance_valid(h) else k.global_position, 0.8, 0.5, _load.bind(h), 3.0); tell(h, "Five loaves for five friends. Their faces are on the map.", 5.0)
func _load(h: Human) -> void:
	if not on or not plays(h) or _basket.has(h.player): return
	var b := piece("bread"); world().add_child(b); b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _basket[h.player] = b; h.rig.kick(1.2); Sfx.play("city_rustle", h.global_position + Vector3.UP, -2.0, 0.8); _place(h, b)
func _nearest(p: Vector3) -> String:
	var who := ""; var far := INF; for q in left: var d: float = shops.rooms[q].global_position.distance_to(p); if d < far: far = d; who = q
	return who


## Straight from the basket on to their counter.
func _give(h: Human, who: String) -> void:
	left.erase(who); var hot := t < WARM; warm += int(hot); var k: FriendKeeper = shops.keepers[who]; var loaf := piece("loaf"); loaf.scale = Vector3.ONE * 1.7; var from: Vector3 = _basket[h.player].global_position + Vector3.UP * 0.3 if _basket.has(h.player) else h.global_position + Vector3.UP; var r: NibbleShops.Room = shops.rooms[who]
	Sfx.play("city_shopbell", r.global_position + Vector3.UP * 2.0, 2.0); fly(loaf, from, func() -> Vector3: return k.global_position + Vector3.UP * 0.9, 0.9, 1.1, func() -> void: _thanks(k, hot), 6.0); if left.is_empty(): _all(h)
	else: tell(h, "%s has bread. %d to go." % [FriendRoster.called(who), left.size()], 3.0)
func _thanks(k: FriendKeeper, hot: bool) -> void: Sfx.play("chomp", k.eye(), 0.0); k.tell("bread" if hot else "cold", 4.4); k.perform("happy", 2.4); k.mood("happy", 3.0); Fx.hearts(world(), k.eye())
func _all(h: Human) -> void:
	rounds += 1; var secs := t; var all := warm == 5; var record := all and (best <= 0.0 or secs < best); if record: best = secs
	for o in riders:
		Fx.confetti(world(), o.global_position + Vector3.UP * 2.0); tell(o, ("All five, and all warm: %d:%02d." % [int(secs) / 60, int(secs) % 60]) + (" Nobody was ever faster." if record and rounds > 1 else "") if all else "All five have bread. %s." % ("%d were warm" % warm if warm > 1 else "One was warm" if warm else "It crunches"), 6.0); if all and not Save.has(PRIZE): shops.fun.main.give(PRIZE, o)
	if all: for o in riders: if String(o.outfit().get("hat", "")) == "" and Save.has(PRIZE): Save.wear("hat", PRIZE, o.player)
	Sfx.play("city_ring", h.global_position, 0.0); shops.keep(); _over("")
func _over(line: String) -> void:
	on = false; nap = 0.0; left.clear(); _next.clear()
	for h: Variant in riders: if is_instance_valid(h): note(h.player, ""); if line != "": tell(h, line, 3.0)
	for who: int in _basket.keys(): _drop(who)
	riders.clear()
func _drop(who: int) -> void:
	if _basket.has(who) and is_instance_valid(_basket[who]): Fx.dust(world(), _basket[who].global_position + Vector3.UP * 0.2, Color(0.97, 0.94, 0.88)); _basket[who].queue_free()
	_basket.erase(who)


## On the back; and on the roof of whatever they drive.
func _place(h: Human, b: Node3D) -> void:
	var c := h.city_car if h.state == Human.CITY_CAR and is_instance_valid(h.city_car) else null; b.visible = h.state != Human.PREY
	if c: var box: Array = MuseCars.boxes(c.make); b.global_transform = c.global_transform * Transform3D(Basis(Vector3.UP, 0.4 if h == c.driver else -0.5), Vector3(-0.28 if h == c.driver else 0.32, box[1][0].y + box[1][1].y * 0.5 + 0.01, box[1][0].z))
	else:
		var g := h.rig.global_transform; var m := h.rig.sk.global_transform * h.rig.sk.get_bone_global_pose(h.rig.sk.find_bone("chest")) if h.rig.sk.find_bone("chest") >= 0 else g.translated_local(Vector3.UP * 0.9); b.global_transform = Transform3D(m.basis.orthonormalized() * Basis(Vector3.RIGHT, 0.10), m.origin - m.basis.orthonormalized().z * 0.33 - m.basis.orthonormalized().y * 0.16)
func frame(dt: float) -> void:
	if _basket.is_empty(): return
	_steam -= dt; var puff := _steam <= 0.0 and t < WARM; if puff: _steam = 0.55 + 0.9 * t / WARM
	for h: Variant in riders:
		if not is_instance_valid(h) or not _basket.has(h.player): continue
		_place(h, _basket[h.player]); if puff and _basket[h.player].visible: Fx.burst(world(), _basket[h.player].global_position + Vector3.UP * 0.45, 3, 1.5, Vector2(0.09, 0.09), 0.5, 25.0, [Color(1, 1, 1, 0.55), Color(0.96, 0.96, 1.0, 0.45)], 0.5)


func target(who: int) -> Dictionary:
	if not on or not _next.has(who) or String(_next[who]) == "" or not riders.any(func(h: Variant) -> bool: return is_instance_valid(h) and h.player == who): return {}
	return { "pos": shops.rooms[_next[who]].global_position, "label": "Bread for " + FriendRoster.called(_next[who]) }
func gone(who: int) -> void: _drop(who); riders.assign(riders.filter(func(h: Variant) -> bool: return is_instance_valid(h) and h.player != who)); if on and riders.is_empty(): _over("")
func shut() -> void: super(); if nap > 0.0: nap = 0.0; riders.clear()
func _exit_tree() -> void:
	super()
	for who: int in _basket: if is_instance_valid(_basket[who]): _basket[who].queue_free()
func save_data() -> Variant: return { "best": best, "rounds": rounds }
func load_data(d: Variant) -> void: best = real(d.get("best") if d is Dictionary else null, 36000.0); rounds = whole(d.get("rounds") if d is Dictionary else null)
