class_name Crate extends StaticBody3D
## A parcel with something to wear inside. Lick it, or press the button beside it.
signal opened(c: Crate)
var id := ""
var item := ""
var done := false
var lid: Node3D
var _t := 0.0


static func make(d: Dictionary, at: Vector3) -> Crate:
	var c := Crate.new(); c.id = d.id; c.item = d.item; c.position = at; c.rotation.y = deg_to_rad(d.get("yaw", 0.0)); c.collision_layer = 1 | 8; c.collision_mask = 0; var s := BoxShape3D.new(); s.size = Vector3(0.72, 0.62, 0.72); var q := CollisionShape3D.new(); q.shape = s; q.position.y = 0.31; c.add_child(q)
	var g := MeshInstance3D.new(); g.mesh = Packs.mesh("level", "parcel"); c.add_child(g); c.lid = MeshInstance3D.new(); (c.lid as MeshInstance3D).mesh = Packs.mesh("level", "parcel_lid"); c.lid.position.y = 0.54; c.add_child(c.lid); c.add_to_group("usable"); return c


func lick_point(_f: Vector3) -> Vector3: return global_position + Vector3.UP * 0.62
func lick_weight() -> float: return 0.55
func licked(_h: Human) -> bool: open(); return false
func can_use(h: Human) -> bool: return not done and h.global_position.distance_to(global_position) < 2.0
func use_text() -> String: return "Open"
func use(_h: Human) -> void: open()


func already() -> void: done = true; lid.visible = false; remove_from_group("usable"); set_meta("no_lick", true)


func open() -> void:
	if done: return
	done = true; remove_from_group("usable"); set_meta("no_lick", true); var t := create_tween().set_parallel(); t.tween_property(lid, "position", Vector3(0.75, 0.05, -0.55), 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK); t.tween_property(lid, "rotation", Vector3(2.7, 0.5, 1.1), 0.55); Fx.confetti(get_parent(), global_position + Vector3.UP * 0.9); opened.emit(self)


func _process(dt: float) -> void:
	if done: return
	_t += dt; lid.position.y = 0.54 + maxf(sin(_t * 2.3), 0.0) * 0.045 * (1.0 if fmod(_t, 4.0) < 1.4 else 0.0); lid.rotation.z = sin(_t * 21.0) * 0.02 * (1.0 if fmod(_t, 4.0) < 1.4 else 0.0)
