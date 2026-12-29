class_name Unplace extends Node3D
## The Unplace: a place that has not happened yet. Before there was a bay, somebody rehearsed one, and nobody ever told them that it had opened.
## So the hills are still practising to be hills, the chairs are practising to be cattle, and a spare moon waits in bed for its turn. They have all been very patient.
## It hangs far above everything and far out to the side, where nobody can see it, and has its own air, its own light and its own music. They are put on each player by itself:
## one can be in here while the other one is out in the bay, and neither of them notices anything of the other's.
## The only ways in and out are doors (UnDoor). Whoever is taken anywhere else from in here, home or by a rescue, simply is there, and everything is put right by itself: see mind().

const LOW := 1500.0				# everything above this is in here
const AT := Vector3(0, 2000, 1400)
const OWN := 1 << 11			# what is drawn on this layer never sees the sun of the bay, and nobody out there can see it
const DAY := 1 << 13			# and on this one is only the sun of the bay: a picture taken in here has nothing to do with it, and it throws no shadow for it
const FAR := 1300.0				# how far one can see in here. The bay is farther down than that
const DROPS := [Color(0.98, 0.95, 0.92), Color(1.0, 0.86, 0.86), Color(1, 1, 1)]		# what flies about when somebody falls into the milk
const EVERY := 0.25				# seconds between two looks at what the players have on and with them: all of it has to be lit from in here
var main: Main
var world: World
var env := Environment.new()
var place: Node3D				# all of it. Costs nothing while nobody is in here
var scenery: UnScenery
var life: UnLife
var woods: UnWoods				# the door out in the bay, and what lies about on the way to it
var _in := {}					# player -> true, for whoever is in here
var _lit := {}					# what has been taken over onto the layer in here -> the layers it had
var _look := 0.0


## The things one can earn in here have to be known before the first wardrobe is built.
static func register_data() -> void: UnKit.order(); UnKit.register_data(); UnStory.register_data()


func setup(m: Main) -> void:
	main = m; world = m.world; world.unplace = self; UnStory.place = self; place = Node3D.new(); place.name = "Place"; place.position = AT; add_child(place)
	var sun := world.mood.sun; sun.layers = DAY; sun.light_cull_mask &= ~OWN; sun.shadow_caster_mask &= ~OWN; blind(main.camera)
	scenery = UnScenery.new(); scenery.name = "Scenery"; place.add_child(scenery); scenery.setup(env); scenery.settle(AT); life = UnLife.new(); scenery.add_child(life); life.setup(scenery, main)
	woods = UnWoods.new(); add_child(woods); woods.setup(main); life.out(woods.door); _open(false)


## Whoever looks at the bay does not see this, however high they look.
static func blind(c: CameraRig) -> void: c.cam.cull_mask = (c.cam.cull_mask | DAY) & ~OWN


# ---- where it is, and who is in it -----------------------------------------------------------------------------------------
static func holds(p: Vector3) -> bool: return p.y > LOW
func inside(h: Human) -> bool: return h != null and holds(h.global_position)
func players() -> Array: return Human.all.filter(inside)
func surface(_p: Vector3) -> float: return AT.y + float(scenery.land.plan.milk)
func bed(p: Vector3) -> float: return AT.y + scenery.land.height(p.x - AT.x, p.z - AT.z)
## Fallen off the edge of it.
func astray(p: Vector3) -> bool: return holds(p) and (p.y < AT.y - 45.0 or p.y > AT.y + 260.0 or Vector2(p.x - AT.x, p.z - AT.z).length() > 300.0)
## Where the game remembers somebody who stops playing in here: next to the door in the woods.
func doorstep() -> Vector3: return woods.doorstep()


## Everybody who has come in or gone out since the last look, however they did it.
func mind() -> void:
	for h: Human in Human.all: if inside(h) != _in.has(h.player): moved(h)
	for who: int in _in.keys():
		if Human.all.any(func(h: Human) -> bool: return h.player == who): continue
		_in.erase(who); _settle(); if who == 1 and main.duo._kept: _eyes(main.duo._kept, false)		# they have left the game from in here. Next time they begin in the bay, and want to see it
## Somebody has just been put somewhere. Their eyes are the first to know.
func moved(h: Human) -> void:
	var here := inside(h); if here == _in.has(h.player): return
	if here: _in[h.player] = true; _welcome(h)
	else: _in.erase(h.player)
	_settle(); _eyes(h, here); _relight()


func _settle() -> void: _open(not _in.is_empty())
func _open(on: bool) -> void: place.visible = on; place.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


func _eyes(h: Human, here: bool) -> void:
	var c := h.camera; if c == null: return
	c.cam.environment = env if here else null; c.cam.far = FAR if here else 3000.0; c.cam.attributes.auto_exposure_enabled = not here		# the lamp in here has been set once and for all, and nobody touches it
	if here: c.cam.cull_mask = (c.cam.cull_mask | OWN) & ~DAY
	else: blind(c)
	Quality.look_again_only(c.cam.attributes); c.snap(); c.cut()


## Whoever comes in is told where they are, as anywhere else; and from now on it is on the list of things that one has seen.
func _welcome(h: Human) -> void:
	if not main.playing: return
	if not Save.state.areas.has("unplace"): Save.state.areas.append("unplace"); Save.touch()
	if h.player == 0 and not main.duo.on(): main.ui._place("unplace", "The Unplace"); main.ui.place_sub.text = "It has not happened yet"
	else: main.ui.tell(h.player, "The Unplace. It has not happened yet.", 4.0)


# ---- what the story asks for -----------------------------------------------------------------------------------------------
func noted(job: String) -> void: Bus.mission_changed.emit(job)
func later(secs: float, what: Callable) -> void: await get_tree().create_timer(secs).timeout; what.call()


func dress() -> void:
	var q: Dictionary = Quality.LEVELS[Quality.level]; Quality._dress(env); env.sdfgi_enabled = false; env.ssil_intensity = 0.7; scenery.land.shag.set_amount(q.grass)
	scenery.sun.directional_shadow_max_distance = float(q.far) * 1.2; scenery.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q.splits == 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS


## The light in here falls on its own layer only. So whoever comes in, and what they wear, carry and are followed by, is on that layer for as long as they are here.
func _relight() -> void:
	var mine: Array[Node] = []; for h: Human in players(): mine.append(h)
	for p: Pet in main.pets.values(): if holds(p.global_position): mine.append(p)
	for p: Node in world.props.get_children(): if p is Node3D and holds(p.global_position): mine.append(p)
	var now := {}
	for n in mine: for g: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false): now[g] = true; if not _lit.has(g): _lit[g] = g.layers; g.layers = OWN
	for g: Variant in _lit.keys():
		if not is_instance_valid(g): _lit.erase(g)
		elif not now.has(g): (g as GeometryInstance3D).layers = _lit[g]; _lit.erase(g)


func _physics_process(dt: float) -> void:
	mind(); if _in.is_empty() and _lit.is_empty(): return
	_look -= dt; if _look <= 0.0: _look = EVERY; _relight()


## The grass goes along with whoever is in here, and the sky gives a little where somebody leans on it.
var _dents := PackedVector4Array([Vector4(), Vector4(), Vector4(), Vector4()])
var _leans := {}
func _process(dt: float) -> void:
	if _in.is_empty(): return
	var who := players(); if who.is_empty(): return
	var a: Vector3 = who[0].global_position - AT; var b: Vector3 = who[-1].global_position - AT; scenery.land.shag.follow(Vector2(a.x, a.z), Vector2(b.x, b.z)); var i := 0; var moved_ := false
	for h: Human in who:
		var p := h.global_position - AT; var r := Vector2(p.x, p.z).length(); var by := UnScenery.ROUND - r; var deep := clampf(1.0 - (absf(by) - 0.25) / 0.55, 0.0, 1.0) * 0.42 * signf(by) if absf(by) < 0.8 and not UnScenery.gap(p) else 0.0; var was := _dents[i]
		if deep != 0.0 and not _leans.has(h.player): _leans[h.player] = true; Sfx.play("un_canvas", h.global_position, 0.0, randf_range(0.92, 1.08))
		elif deep == 0.0: _leans.erase(h.player)
		var at := Vector3(p.x, p.y + 1.0, p.z) if deep != 0.0 else Vector3(was.x, was.y, was.z); var now := lerpf(was.w, deep, 1.0 - exp(-dt * (9.0 if deep != 0.0 else 3.0))); if absf(now) < 0.002: now = 0.0
		moved_ = moved_ or now != was.w; _dents[i] = Vector4(at.x, at.y, at.z, now); i += 1
	if moved_: scenery.canvas.set_shader_parameter("dent", _dents)
