extends "res://tests/v20_review/base.gd"
## The camera with a wall behind the player's back: it must not end up inside the wall, and it must not jump about on the way. Needs no window.
const WALL := Vector3(96.8, 13.4, 50.6)		# a lawn with room all around, for a wall of our own


func _ready() -> void:
	await boot("VIEW"); await ticks(30); await _glide(); await _rooms(); await _trunk(); await _two(); done()


func _turned(rig: CameraRig, yaw: float) -> void:
	rig.snap(); rig.yaw = yaw; rig.pitch = -0.16; for i in 120: rig._process(1.0 / 60.0)


func _over(rig: CameraRig) -> float: return rig.get("_over") if rig.get("_over") != null else 0.0


## Whether anything solid stands between the head and the camera.
func _behind(h: Human, rig: CameraRig) -> bool:
	var r := PhysicsRayQueryParameters3D.create(h.global_position + Vector3.UP * CameraRig.HIGH, rig.cam.global_position, 1); r.hit_from_inside = false; return not h.get_world_3d().direct_space_state.intersect_ray(r).is_empty()


## The longest way the camera goes from one picture to the next, at sixty pictures a second.
func _glide() -> void:
	var p := main.human; var rig: CameraRig = main.camera; await place(p, WALL); var at := p.global_position
	var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(12, 8, 1); c.shape = s; b.add_child(c); main.world.add_child(b); b.global_position = at + Vector3(0, 2, -0.85)		# its face is a third of a metre behind the back
	for q: Array in [["turned to the wall and away again", Vector3.ZERO, Vector3.ZERO, 0, 2.2], ["walks away from the wall", Vector3.ZERO, Vector3.BACK, 0, 0.2], ["runs away from the wall", Vector3.ZERO, Vector3.BACK, 1, 0.3], ["runs along the wall", Vector3(-5, 0, 0), Vector3.RIGHT, 1, 0.8], ["runs backwards into the wall", Vector3(0, 0, 5), Vector3.FORWARD, 1, 0.8]]:
		var spin: bool = q[2] == Vector3.ZERO; p.put(at + Vector3.UP * 0.05 + q[1], 0.0); still(p); await ticks(30); _turned(rig, 0.0 if spin else PI); var last := rig.cam.global_position; var most := 0.0; var up := 0.0
		for i in 180:
			if spin: rig.yaw += TAU / 180.0
			else: p.puppet = {"move": q[2], "run": q[3]}
			rig._idle = 0.0; await ticks(2); rig._process(1.0 / 60.0); most = maxf(most, rig.cam.global_position.distance_to(last)); up = maxf(up, _over(rig)); last = rig.cam.global_position
		still(p); expect(most <= q[4], "calm: %s" % q[0], "at most %.2f m from one picture to the next, %.1f of the way up" % [most, up])
	b.queue_free(); await ticks(4)


func _rooms() -> void:
	var p := main.human; var rig: CameraRig = main.camera; var home: Transform3D = main.house.at; var inside := 0; var n := 0; var text := ""
	for id: String in ["home", "dining"]:
		for k in 4:
			var d := Vector3.BACK.rotated(Vector3.UP, (home.basis.get_euler().y if id == "home" else 0.0) + k * PI / 2.0); p.put(home * Vector3(0.6, 0.6, 0.4) if id == "home" else Vector3(-6.0, 0.5, 8.0), atan2(-d.x, -d.z)); still(p); await ticks(60)
			p.puppet = {"move": d}; await ticks(150); p.puppet = {"move": d * -0.2}; await ticks(4); still(p); await ticks(20); _turned(rig, atan2(d.x, d.z)); n += 1; if _behind(p, rig): inside += 1; text += " %s %d" % [id, k]
	expect(inside == 0, "indoors, with the back to each wall, the camera stays in the room", "%d of %d outside%s" % [inside, n, text])
	p.put(Vector3(131.33, 0.9, 104.24)); still(p); await ticks(60); var near := INF
	for k in 12: _turned(rig, TAU * k / 12.0); near = minf(near, rig.cam.global_position.distance_to(p.global_position + Vector3.UP * CameraRig.HIGH))
	expect(near >= 0.5, "under a low roof it does not press itself against the head", "%.2f m at the nearest" % near)


func _trunk() -> void:
	var p := main.human; var rig: CameraRig = main.camera; await place(p, WALL); var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); var s := CylinderShape3D.new(); s.radius = 0.3; s.height = 6.0; c.shape = s; b.add_child(c); main.world.add_child(b); b.global_position = p.global_position + Vector3(0, 2, -0.7); await ticks(4); _turned(rig, PI)
	expect(_over(rig) < 0.01, "a trunk behind the back is no wall: the camera does not go up into the boughs", "%.2f of the way up, %.2f m behind" % [_over(rig), rig._arm]); b.queue_free(); await ticks(4)


func _two() -> void:
	main.duo.start(); await ticks(30); var g: Human = main.duo.guest; var home: Transform3D = main.house.at; var bad := ""; var d := home.basis * Vector3.LEFT; d.y = 0.0; d = d.normalized()
	for q: Array in [[main.human, main.camera, Vector3(0.6, 0.6, 1.4)], [g, main.duo.rig, Vector3(0.6, 0.6, 2.6)]]:
		var h: Human = q[0]; h.put(home * (q[2] as Vector3)); still(h); await ticks(60); h.puppet = {"move": d}; await ticks(200); h.puppet = {"move": d * -0.2}; await ticks(4); still(h); await ticks(20); _turned(q[1], atan2(d.x, d.z)); if _behind(h, q[1]) or _over(q[1]) < 0.5: bad += " P%d %.2f" % [h.player + 1, _over(q[1])]
	expect(bad == "", "the same for both players at once", "both up" if bad == "" else bad); main.duo.stop(); await ticks(10)
