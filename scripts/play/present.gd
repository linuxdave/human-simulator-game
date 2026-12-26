class_name Present extends StaticBody3D
## Something wrapped up under the tree. What comes out is always larger than you would think.

signal opened(p: Present, h: Human)
var id := ""
var kind := ""
var done := false
var lid: MeshInstance3D
var _t := randf() * 9.0


static func make(d: Dictionary, at: Vector3, yaw: float) -> Present:
	var p := Present.new(); p.id = d.id; p.kind = d.kind; p.position = at; p.rotation.y = yaw; p.collision_layer = 1 | 8; p.collision_mask = 0; var k: float = d.get("k", 0.8); var s := BoxShape3D.new(); s.size = Vector3(0.72, 0.62, 0.72) * k; var c := CollisionShape3D.new(); c.shape = s; c.position.y = 0.31 * k; p.add_child(c)
	var g := MeshInstance3D.new(); g.mesh = Packs.mesh("level", "parcel"); g.scale = Vector3.ONE * k; p.add_child(g); p.lid = MeshInstance3D.new(); p.lid.mesh = Packs.mesh("level", "parcel_lid"); p.lid.scale = g.scale; p.lid.position.y = 0.54 * k; p.set_meta("k", k); p.add_child(p.lid); p.add_to_group("usable"); return p


func lick_point(_f: Vector3) -> Vector3: return global_position + Vector3.UP * 0.5
func lick_weight() -> float: return 0.5
func licked(h: Human) -> bool: open(h); return false
func can_use(h: Human) -> bool: return not done and h.state == Human.WALK and h.global_position.distance_to(global_position) < 1.7
func use_text() -> String: return "Open it"
func use(h: Human) -> void: open(h)
func already() -> void: done = true; lid.visible = false; remove_from_group("usable"); set_meta("no_lick", true)


func open(h: Human) -> void:
	if done: return
	done = true; remove_from_group("usable"); set_meta("no_lick", true); var t := create_tween().set_parallel(); t.tween_property(lid, "position", Vector3(0.7, 0.06, -0.5), 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK); t.tween_property(lid, "rotation", Vector3(2.7, 0.5, 1.1), 0.55); Fx.confetti(get_parent(), global_position + Vector3.UP * 0.8); opened.emit(self, h)


func _process(dt: float) -> void:
	if done: return
	_t += dt; var busy := 1.0 if fmod(_t, 5.0) < 1.1 else 0.0; lid.position.y = 0.54 * float(get_meta("k")) + maxf(sin(_t * 9.0), 0.0) * 0.05 * busy; lid.rotation.z = sin(_t * 23.0) * 0.03 * busy
