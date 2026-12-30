extends "res://tests/run_tests.gd"
## Billy's Turtle, OTTO-BOT and the little helicopter: is everything on them, does it move, does it come off, does it go back on. No picture is needed.
##   Godot --headless --fixed-fps 60 --path . res://tests/v26/odd.tscn -- --test-save --only odd_
const WHO: Array[String] = ["turtle", "ottobot"]
const FACTS := { "turtle": { "tall": 1.15, "hips": 0.285 }, "ottobot": { "tall": 1.25, "hips": 0.355 } }
const SHAPES: Array[String] = ["blink", "half", "squint", "talk", "smile", "oh", "tongue", "brow_up", "brow_down"]


func body(who: String) -> Node3D: return (load("res://assets/friends/%s.gltf" % who) as PackedScene).instantiate()
func bones(n: Node) -> Skeleton3D: return n.find_children("*", "Skeleton3D", true, false)[0]
func meshes(n: Node) -> Array[Node]: return n.find_children("*", "MeshInstance3D", true, false)
func triangles(m: Mesh) -> int:
	var c := 0; for i in m.get_surface_count(): c += (m as ArrayMesh).surface_get_array_index_len(i) / 3
	return c
## Somebody on the promenade who only does what they are told.
func someone(who: String) -> Person:
	var p := Person.new(); main.crowd.add_child(p); p.setup(main.crowd, { "who": who, "name": who.capitalize(), "do": ["stand"] }, Person.sizes()[who]); p.set_process(false); p.global_position = h.global_position + north() * 3.0; return p
func close_to(a: float, b: float, k := 0.002) -> bool: return absf(a - b) <= k


## The same bones as everybody else in town, or nothing they have learned would fit them.
func test_odd_bones() -> void:
	var like := (load("res://assets/people/amara.gltf") as PackedScene).instantiate(); var a := bones(like)
	for who in WHO:
		var s := body(who); var b := bones(s); ok(b.get_bone_count() == a.get_bone_count(), "%s: %d bones" % [who, b.get_bone_count()])
		for i in a.get_bone_count():
			var n := a.get_bone_name(i); var j := b.find_bone(n); if not ok(j >= 0, "%s has a %s" % [who, n]): continue
			var up := a.get_bone_parent(i); ok((b.get_bone_name(b.get_bone_parent(j)) if b.get_bone_parent(j) >= 0 else "") == (a.get_bone_name(up) if up >= 0 else ""), "%s: %s hangs where it should" % [who, n]); ok(b.get_bone_rest(j).basis.is_equal_approx(Basis.IDENTITY), "%s: %s is not turned" % [who, n])
		var size: Dictionary = Person.sizes()[who]; ok(close_to(size.tall, FACTS[who].tall) and close_to(size.hips, FACTS[who].hips), "%s: %s" % [who, size]); ok(close_to(b.get_bone_global_rest(b.find_bone("hips")).origin.y, size.hips, 0.004), "%s: hips at %.3f" % [who, b.get_bone_global_rest(b.find_bone("hips")).origin.y]); s.free()
	like.free()


## Skin, weights, pictures and shapes; as fine as a good figure on a shelf, and no finer.
func test_odd_bodies() -> void:
	for who in WHO:
		var s := body(who); var many := 0; var low := INF; var high := -INF; var loose := 0; var shapes := PackedStringArray()
		for g: MeshInstance3D in meshes(s):
			many += triangles(g.mesh); var am := g.mesh as ArrayMesh; if am.get_blend_shape_count() > 0: for i in am.get_blend_shape_count(): shapes.append(am.get_blend_shape_name(i))
			for i in am.get_surface_count():
				var arr := am.surface_get_arrays(i); var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]; var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var per := w.size() / maxi(v.size(), 1); ok(per >= 4, "%s %s: has weights" % [who, g.name])
				for k in v.size():
					low = minf(low, v[k].y); high = maxf(high, v[k].y); var sum := 0.0; for q in per: sum += w[k * per + q]
					if absf(sum - 1.0) > 0.02: loose += 1
				var m := am.surface_get_material(i) as BaseMaterial3D; ok(m != null and m.albedo_texture != null, "%s %s: painted" % [who, g.name]); if not String(g.name).begins_with("m_eyes"): ok(m.normal_texture != null and m.roughness_texture != null and m.ao_texture != null, "%s %s: with fine skin and shade" % [who, g.name]); ok(m.albedo_texture.get_width() >= 2048, "%s %s: %d wide" % [who, g.name, m.albedo_texture.get_width()])
		note("%s %d triangles" % [who, many]); ok(many > 25000 and many < 72000, "%s: %d triangles" % [who, many]); ok(loose == 0, "%s: %d places hang on no bone" % [who, loose]); ok(absf(low) < 0.012 and absf(high - float(FACTS[who].tall)) < 0.05, "%s: from %.3f to %.3f" % [who, low, high]); for n in SHAPES: ok(shapes.has(n), "%s can do %s" % [who, n])
		s.free()


## Everything the people of the town can do, they can do.
func test_odd_clips() -> void:
	Person.library(); var names := Person.clips.get_animation_list(); note("%d clips" % names.size()); ok(names.size() >= 55, "the town's clips")
	for who in WHO:
		var p := someone(who); var worst := INF; var where := ""
		for n in names:
			var a := Person.clips.get_animation(n); for i in a.get_track_count(): if not ok(p.sk.find_bone(String(a.track_get_path(i)).get_slice(":", 1)) >= 0, "%s, %s: %s" % [who, n, a.track_get_path(i)]): break
			p.play(n, 0.0)
			for k: float in [0.0, 0.33, 0.66, 0.98]:
				p.ap.seek(a.length * k, true); p.ap.advance(0.0); p.sk.force_update_all_bone_transforms()
				for i in p.sk.get_bone_count():
					var at := p.sk.get_bone_global_pose(i).origin; if not ok(at.is_finite() and at.length() < 3.0, "%s, %s: %s is at %s" % [who, n, p.sk.get_bone_name(i), at]): break
					if at.y < worst: worst = at.y; where = "%s in %s" % [p.sk.get_bone_name(i), n]
		note("%s: lowest %.3f, %s" % [who, worst, where]); ok(worst > -0.30, "nobody sinks into the ground"); p.queue_free()


## The face: it blinks, talks and makes faces, and goes back to the one in the drawing. The robot's lamps swell when he talks, and never jump.
func test_odd_faces() -> void:
	for who in WHO:
		var p := someone(who); var f := p.face; if not ok(f != null, "%s has a face" % who): continue
		var by := func(n: String) -> float: return f.skin.get_blend_shape_value(f._at[n])
		f.blink(); var most := 0.0; for i in 20: f.live(1.0 / 60.0, false); most = maxf(most, by.call("blink"))
		ok(most > 0.8, "%s shuts the eyes: %.2f" % [who, most]); most = 0.0; var from := f.lamps.bright() if f.lamps else 0.0; var last := from; var jump := 0.0; var top := from
		for i in 120:
			f.live(1.0 / 60.0, true); most = maxf(most, by.call("talk")); if f.lamps: jump = maxf(jump, absf(f.lamps.bright() - last)); last = f.lamps.bright(); top = maxf(top, last)
		ok(most > 0.5, "%s talks: %.2f" % [who, most]); if who == "ottobot": ok(f.lamps != null and top > from * 1.2 and jump < 0.12, "lamps from %.2f to %.2f, %.3f at a time" % [from, top, jump])
		else: ok(f.lamps == null, "%s has no lamps" % who)
		for m: String in FriendFace.MOODS: f.mood(m, 5.0); for i in 60: f.live(1.0 / 60.0, false)
		f.mood("happy", 5.0); for i in 60: f.live(1.0 / 60.0, false)
		ok(by.call("smile") > 0.8, "%s is happy: %.2f" % [who, by.call("smile")]); f.rest(); for n in SHAPES: ok(by.call(n) == 0.0, "%s: %s is gone" % [who, n])
		p.queue_free()


## The turtle's small shell for the palm, the cap and the apron for the bakery.
func test_odd_things() -> void:
	var p := someone("turtle"); var head := {}; p.sk.skeleton_updated.connect(func() -> void: head.at = p.sk.global_transform * p.sk.get_bone_global_pose(p.sk.find_bone("head")))		# where it is in the end, after FriendPose has had its say: between two frames a skeleton only knows what the movement wanted
	p.play("stand", 0.0); p.ap.seek(0.5, true); p.ap.advance(0.0); await ticks(2); var hand := FriendHand.give(p, "shell", true); if ok(hand != null, "the small shell"):
		var g: MeshInstance3D = meshes(hand)[0]; var box := g.global_transform * g.get_aabb(); var far := box.get_center().distance_to(hand.global_position); note("shell %.2f wide, %.2f from the wrist" % [box.get_longest_axis_size(), far]); ok(box.get_longest_axis_size() > 0.12 and box.get_longest_axis_size() < 0.34, "as big as a bun"); ok(far < 0.26, "in his hand"); ok(FriendHand.has(p, true) == "shell", "he knows it"); FriendHand.take(p, true); ok(FriendHand.has(p, true) == "", "and he can put it down")
	for what: String in ["cap", "apron"]:
		var o := FriendWear.put_on(p, what); if not ok(o != null and FriendWear.has(p, what), "he puts on the %s" % what): continue
		await ticks(2); await get_tree().process_frame; await get_tree().process_frame; var g: MeshInstance3D = o if o is MeshInstance3D else meshes(o)[0]; if what == "cap": var c: Vector3 = (head.at as Transform3D).affine_inverse() * (g.global_transform * g.get_aabb().get_center()); ok(c.y > 0.45 and c.y < 0.65 and Vector2(c.x, c.z).length() < 0.15, "on top of the head, however he holds it, not at %s" % c)
		else: ok(g.get_node_or_null(g.skeleton) == p.sk and g.skin != null, "the apron goes along with him")
		FriendWear.take_off(p, what); ok(not FriendWear.has(p, what), "and off with the %s" % what)
	ok(FriendWear.put_on(p, "crown") == null, "he has no crown"); p.queue_free()


## The helicopter: every part is there, hangs on its own hinge, and is where the old machine had it.
func test_odd_heli_parts() -> void:
	var paint := {}
	for l in MuseHeliLook.LIVERIES:
		var look := MuseHeliLook.new(); look.build(l); main.add_child(look); ok(look.livery == l, l); var all := 0; for n in MuseHeliLook.PARTS: if ok(look.part(n) != null and look.part(n).mesh != null, "%s has a %s" % [l, n]): all += triangles(look.part(n).mesh) if n != "hub" and n != "blade" else 0
		if l == "old_town": note("%d triangles" % all)
		ok(all > 120000 and all < 300000, "%d triangles" % all)
		for i in look.part("body").mesh.get_surface_count(): var m := look.part("body").get_active_material(i); if m is BaseMaterial3D and String(m.resource_name) == "skin": paint[(m as BaseMaterial3D).albedo_texture.resource_path] = true
		var box := func(n: String) -> AABB: return look.part(n).transform * look.part(n).get_aabb()
		var b: AABB = box.call("body"); ok(b.position.z > -2.45 and b.end.z < 2.60 and b.size.x < 2.7 and b.end.y < 3.2, "body %s" % b); var r: AABB = box.call("rotor"); ok(close_to(r.size.x, 11.0, 0.15) and r.position.y > 2.4 and r.end.y < 3.4, "rotor %s" % r); var t: AABB = box.call("tail"); ok(t.end.z > 5.8 and t.end.z < 6.8, "tail %s" % t)
		for n: String in ["skid_l", "skid_r"]: var s: AABB = box.call(n); ok(s.position.y > 0.08 and s.position.y < 0.17, "%s stands %.3f above nought" % [n, s.position.y]); ok(signf(s.get_center().x) == (1.0 if n == "skid_r" else -1.0), "%s is on its own side" % n)
		for n: String in ["door_l", "door_r"]: ok(signf((box.call(n) as AABB).get_center().x) == (1.0 if n == "door_r" else -1.0), "%s is on its own side" % n)
		ok(look.home("rotor").origin.y > 2.9 and Vector2(look.home("rotor").origin.x, look.home("rotor").origin.z).length() < 0.05, "the rotor turns about its mast"); ok(look.seat(0).origin.is_equal_approx(Vector3(-0.5, 1.35, -1.1)) and look.seat(1).origin.is_equal_approx(Vector3(0.5, 1.35, -1.1)), "seats"); look.queue_free()
	ok(paint.size() == 3, "three liveries: %s" % [paint.keys()])


## Two people fit in, whoever they are, and can see where they are going.
func test_odd_heli_room() -> void:
	var look := MuseHeliLook.new(); look.build("harbour"); main.add_child(look); look.global_position = Vector3(0, 900, 0); var solid := StaticBody3D.new(); solid.collision_layer = 1 << 19; look.add_child(solid)
	for n: String in ["body", "door_l", "door_r"]: var c := CollisionShape3D.new(); c.shape = look.part(n).mesh.create_trimesh_shape(); (c.shape as ConcavePolygonShape3D).backface_collision = true; c.transform = look.part(n).transform; solid.add_child(c)
	await ticks(3); var space := main.get_world_3d().direct_space_state
	for i in 2:
		var from := look.global_transform * (look.seat(i).origin + Vector3(0, 0.05, 0.05)); var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 3.0, 1 << 19)); var room := from.distance_to(up.position) if not up.is_empty() else 9.0; note("seat %d: %.2f m to the roof" % [i, room]); ok(room > 0.75, "room for a head above seat %d: %.2f" % [i, room])
		var side := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.3, from + Vector3(3.0 * (-1.0 if i == 0 else 1.0), 0.3, 0), 1 << 19)); ok(not side.is_empty() and from.distance_to(side.position) > 0.28, "and for an elbow")
	look.queue_free()


## Parts come off one by one and go back on; doors swing, rotors turn and melt into a veil.
func test_odd_heli_apart() -> void:
	var look := MuseHeliLook.new(); look.build("east"); main.add_child(look); look.global_position = Vector3(3, 900, 5)
	for n: String in ["door_l", "door_r", "skid_l", "skid_r", "tail_rotor", "tail"]:
		var was := look.part(n).global_transform; var got := look.take(n); ok(got.size() == 1 and got[0].mesh == look.part(n).mesh and got[0].transform.is_equal_approx(was), "%s comes off where it was" % n); ok(not look.part(n).visible and look.take(n).is_empty(), "%s is gone, once" % n); for g in got: g.free()
	var four := look.take("rotor"); ok(four.size() == 4 and look.part("hub").visible and not look.part("rotor").visible, "four blades and a hub: %d" % four.size()); for g in four: g.free()
	look.whole(); for n: String in ["body", "rotor", "tail_rotor", "skid_l", "skid_r", "door_l", "door_r", "tail"]: ok(look.part(n).visible and look.part(n).transform.is_equal_approx(look.home(n)), "%s is back" % n)
	ok(not look.part("hub").visible and not look.part("blade").visible, "and nothing is there twice"); look.door(0, 1.0); ok(not look.part("door_l").transform.is_equal_approx(look.home("door_l")) and look.part("door_l").position.is_equal_approx(look.home("door_l").origin) and look.part("door_r").transform.is_equal_approx(look.home("door_r")), "one door swings on its hinge"); look.door(0, 0.0)
	var veil := func() -> bool: return look._blur.all(func(b: MeshInstance3D) -> bool: return b.visible)
	for i in 30: look.spin(0.05, 1.0 / 60.0)
	ok(not veil.call() and absf(look.part("rotor").rotation.y) > 0.1, "slow: blades"); for i in 30: look.spin(1.0, 1.0 / 60.0)
	ok(veil.call() and look.part("rotor").cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "quick: a veil, and no shadow that flickers"); look.spin(0.0, 0.1); ok(not veil.call() and look.part("rotor").cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON, "still: blades again"); look.queue_free()


## The chairs know where stick, lever and pedals are, however the machine leans.
func test_odd_heli_chairs() -> void:
	var look := MuseHeliLook.new(); look.build("old_town"); main.add_child(look); look.global_transform = Transform3D(Basis.from_euler(Vector3(-0.25, 1.1, 0.3)), Vector3(20, 900, -7))
	for i in 2:
		var c := look.chair(i); var s := look.global_transform * look.seat(i); var face := -s.basis.z; var body_ := Transform3D(Basis(Vector3.UP, atan2(face.x, face.z)) * c.tilt, s.origin - Vector3.UP * 0.60)		# where human_rig puts the body
		var there := func(p: Vector3) -> Vector3: return look.global_transform.affine_inverse() * (body_ * p)
		var x := -0.5 if i == 0 else 0.5; var sit: Vector3 = there.call(c.seat()); ok(sit.distance_to(Vector3(x, 1.105, -0.985)) < 0.001, "chair %d: sits at %s" % [i, sit]); var hands: Array[Vector3] = [there.call(c.grip(0)), there.call(c.grip(1))]; var stick := Vector3(x, 1.285, -1.415)
		ok(hands.any(func(q: Vector3) -> bool: return q.distance_to(stick) < 0.001), "a hand on the stick: %s" % [hands]); var left: Vector3 = there.call(c.grip(0)); var right: Vector3 = there.call(c.grip(1)); ok(left.x < right.x, "and the hands are not crossed"); var a: Vector3 = there.call(c.foot(0)); var b: Vector3 = there.call(c.foot(1)); ok(a.x < b.x and a.y > 0.75 and a.y < 0.95, "nor the feet: %s %s" % [a, b])
	look.queue_free()
