class_name UnDay extends Area3D
## A spare Tuesday, in a jar. Whoever touches it, or licks it, has it.

var id := ""
var _t := randf() * 9.0
var _jar: MeshInstance3D
var _gone := false


static func jar(what: String, at: Vector3) -> UnDay:
	var d := UnDay.new(); d.id = what; d.name = "Tuesday_" + what; d.position = at; d.collision_layer = 8; d.collision_mask = 2; d.monitoring = true; var c := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = 0.75; c.shape = s; c.position.y = 0.35; d.add_child(c); d._jar = UnKit.thing("jar", Vector3.ZERO, 1.55); d.add_child(d._jar)
	var l := OmniLight3D.new(); l.position = Vector3(0, 0.35, 0); l.omni_range = 4.5; l.light_color = Color(1.0, 0.72, 0.34); l.light_energy = 1.5; l.layers = Unplace.OWN; l.light_cull_mask = Unplace.OWN; l.distance_fade_enabled = true; l.distance_fade_begin = 30.0; d.add_child(l); d.body_entered.connect(d._touched); return d


func _touched(b: Node3D) -> void: if b is Human: take(b)
func lick_point(_from: Vector3) -> Vector3: return global_position + Vector3.UP * 0.4
func lick_weight() -> float: return 0.6
func licked(h: Human) -> bool: take(h); return false
func take(h: Human) -> void:
	if _gone: return
	_gone = true; collision_layer = 0; found(id, h, global_position); var t := create_tween().set_parallel(); t.tween_property(self, "scale", Vector3.ONE * 0.05, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); t.tween_property(self, "position:y", position.y + 1.2, 0.45); t.chain().tween_callback(queue_free)
static func found(what: String, h: Human, at: Vector3) -> void:
	if not UnStory.add(UnStory.DAYS, what, h): return
	Sfx.play("un_tuesday", at, 4.0); if UnStory.place: Fx.burst(UnStory.place.get_parent(), at, 40, 1.4, Vector2(0.09, 0.09), 3.2, 60.0, [Color(1.0, 0.82, 0.40), Color(1.0, 0.94, 0.75)], -2.0, true)
	var n := UnStory.count(UnStory.DAYS); if n < 7: UnStory.tell(h, "", "A spare Tuesday! %d of 7. It is still warm." % n, 3.6)
func _process(dt: float) -> void: _t += dt; if not _gone: _jar.position.y = 0.10 + 0.05 * sin(_t * 1.4); _jar.rotation.y = _t * 0.5
