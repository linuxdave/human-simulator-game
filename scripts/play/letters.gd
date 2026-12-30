class_name Letters extends Node3D
## Bottle Post: the Captain writes, corks it, and drops it in the lake. It goes out with the burps, and turns up all over the sea.
## Swim up to one, or lick it, and it is read.

const ID := "bottle_post"
var deep: Deep
var main: Main
var bottles := {}				# number -> Prop


func setup(d: Deep) -> void:
	deep = d; main = d.main; var list: Array = Data.read("deep").letters
	for i in list.size():
		var q: Array = list[i][1]; if Save.state.letters.has(str(i)) or not _wet(q[0], q[1]): continue
		var p := Prop.make("letter", Transform3D(Basis(Vector3.BACK, 0.5 + 0.2 * i), Vector3(q[0], d.world.terrain.sea - 0.1, q[1]))); p.uid = "letter:%d" % i; d.world.props.add_child(p); p.sleeping = false; bottles[i] = p
		var g := MeshInstance3D.new(); var m := ShaderMaterial.new(); m.shader = preload("res://shaders/halo.gdshader"); m.set_shader_parameter("tone", Color(1.0, 0.80, 0.42)); m.set_shader_parameter("nearer", 0.4); var s := QuadMesh.new(); s.size = Vector2.ONE; s.material = m; g.mesh = s; g.scale = Vector3.ONE * 1.5; g.top_level = false; g.name = "Glint"; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visibility_range_end = 140.0; p.add_child(g)


func _wet(x: float, z: float) -> bool: return deep.world.terrain.sea - deep.world.terrain.height_at(x, z) > 0.3
func found() -> int: return Save.state.letters.size()


func _physics_process(_dt: float) -> void:
	var t := deep.world.terrain.clock; var slow := Engine.get_physics_frames() % 6 == 0; var shine := Engine.get_physics_frames() % 3 == 0
	for i: int in bottles.keys():
		var p: Prop = bottles[i]; if not p.can_process(): continue		# out there, where nobody is: it sleeps (Slumber)
		var off := p.home.origin - p.global_position; off.y = 0.0; if off.length() > 5.0 and not p._held: p.sleeping = false; p.apply_central_force(off.normalized() * 6.0 * p.mass)		# it drifts, but not away
		if shine: (p.get_node("Glint") as MeshInstance3D).set_instance_shader_parameter("power", 0.28 * pow(maxf(sin(t * 1.7 + i * 2.1), 0.0), 6.0))
		if slow: for h in Human.all: if h.playing() and h.state != Human.PREY: var far := h.global_position.distance_to(p.global_position); if far < 1.5 or (far < 3.6 and h.tongue.holding() == p): read(i, h); break


func read(i: int, h: Human) -> void:
	var p: Prop = bottles[i]; bottles.erase(i); for q in Human.all: if q.tongue.holding() == p: q.tongue.let_go()
	Fx.splash(deep.world, p.global_position); Sfx.play("pop", p.global_position); Fx.confetti(deep.world, p.global_position + Vector3.UP * 0.5); p.queue_free(); Save.state.letters.append(str(i)); var d: Dictionary = Data.read("deep"); var all: int = d.letters.size()
	main.ui.tell(h.player, "A letter in a bottle!\n%s" % d.letters[i][0], 7.5); var n := found(); Save.state.missions[ID] = { "done": false, "count": mini(n, all), "best": 0.0 }; Save.touch(); Bus.mission_changed.emit(ID)
	if n >= all: deep.belly._done(ID, h); Bus.mission_changed.emit(ID)
