extends "res://tests/run_tests.gd"
## Otto's friends: their bodies, their movements, their faces, and what they hold. No picture is needed.
##   Godot --headless --fixed-fps 60 --path . res://tests/v26/friends.tscn -- --test-save [--only friends_faces]
const IDS := ["dax", "ciaran", "roland", "otto"]
const SHAPES := ["blink", "half", "talk", "smile", "oh", "brow_up", "brow_down", "tongue", "squint"]
const THINGS := { "ciaran": ["wand"], "dax": ["pad"], "roland": ["comb", "scissors"], "otto": ["lollipop"] }


## One of them, beside the player on the seafront. Nobody but the test moves him.
func friend(id: String, off := 0.0, own := true) -> Person:
	var p := Person.new(); main.crowd.add_child(p); p.setup(main.crowd, { "who": id, "name": id.capitalize(), "do": ["stand"] }, Person.sizes()[id]); p.set_process(not own); p.global_position = h.global_position + north() * 2.0 + Vector3.UP.cross(north()) * off; p.global_position.y = main._floor(p.global_position.x, p.global_position.z).y; p.yaw = atan2(-north().x, -north().z); p.rotation.y = p.yaw; p._home = p.global_position; p._home_yaw = p.yaw; p.play("stand", 0.0); return p


func test_friends_bodies() -> void:
	var like := (load("res://assets/people/amara.gltf") as PackedScene).instantiate(); var a: Skeleton3D = like.find_children("*", "Skeleton3D", true, false)[0]; var sizes := Person.sizes()
	for id: String in IDS:
		ok(ResourceLoader.exists("res://assets/friends/%s.gltf" % id) and Person.body_of(id) == "res://assets/friends/%s.gltf" % id, "%s has a body" % id); var s := (load(Person.body_of(id)) as PackedScene).instantiate(); var sk: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
		ok(sk.get_bone_count() == a.get_bone_count(), "%s has as many bones as anybody else" % id)
		for i in a.get_bone_count():
			var n := a.get_bone_name(i); var j := sk.find_bone(n); if not ok(j >= 0, "%s has the bone %s" % [id, n]): continue
			ok((sk.get_bone_name(sk.get_bone_parent(j)) if sk.get_bone_parent(j) >= 0 else "") == (a.get_bone_name(a.get_bone_parent(i)) if a.get_bone_parent(i) >= 0 else ""), "%s: %s hangs where it should" % [id, n]); ok(sk.get_bone_rest(j).basis.is_equal_approx(Basis.IDENTITY), "%s: %s is not turned at rest" % [id, n])
		var tall: float = sizes[id].tall; ok(tall > 1.15 and tall < 1.50, "%s is a child, %.2f m tall" % [id, tall]); ok(absf(sk.get_bone_global_rest(sk.find_bone("hips")).origin.y - float(sizes[id].hips)) < 0.01, "%s: friends.json knows how high the hips are" % id)
		# not too heavy, and nothing forgotten
		var tris := 0; var box := AABB(); var pics := {}
		for g: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			box = box.merge(g.get_aabb())
			for i in g.mesh.get_surface_count():
				tris += (g.mesh as ArrayMesh).surface_get_array_index_len(i) / 3; var m := g.mesh.surface_get_material(i) as BaseMaterial3D; if not ok(m != null, "%s: %s is painted" % [id, g.name]): continue
				if m.albedo_texture: pics[m.albedo_texture] = true
				ok(m.albedo_texture != null or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED, "%s: %s has a picture" % [id, g.name])
		ok(tris > 25000 and tris < 240000, "%s: %d triangles" % [id, tris]); ok(pics.size() >= 4, "%s: %d pictures" % [id, pics.size()]); for t: Texture2D in pics: ok(t.get_width() <= 2048 and t.get_height() <= 2048, "%s: a picture of %d x %d" % [id, t.get_width(), t.get_height()])
		ok(box.position.y > -0.03 and box.position.y < 0.03 and absf(box.end.y - tall) < 0.03, "%s stands on the ground and is as tall as it says: %.3f .. %.3f" % [id, box.position.y, box.end.y]); note("%s %d triangles" % [id, tris]); s.free()
	like.free()


## Where somebody's bones are in the end, after FriendPose has had its say. (Between two frames a skeleton only knows what the movement wanted.)
func final(p: Person, bones: Array[String]) -> Dictionary: var d := {}; p.sk.skeleton_updated.connect(func() -> void: for b in bones: d[b] = p.sk.get_bone_global_pose(p.sk.find_bone(b))); return d


func test_friends_move() -> void:
	await on_prom(40.0); var all: Array[Person] = []; var at: Array[Dictionary] = []; for i in IDS.size(): all.append(friend(IDS[i], (i - 1.5) * 1.2)); at.append(final(all[i], ["head", "chest", "hips", "handL", "foreL", "handR", "foreR"]))
	var clips := Person.clips.get_animation_list(); ok(clips.size() >= 55, "%d movements" % clips.size()); var worst := 0.0; var where := ""
	for n in clips:
		var a := Person.clips.get_animation(n)
		for p in all:
			for i in a.get_track_count(): var b := String(a.track_get_path(i)).get_slice(":", 1); if p.sk.find_bone(b) < 0: ok(false, "%s: %s moves a bone that is not there: %s" % [p.name, n, b])
			p.play(n, 0.0)
		for part: float in [0.2, 0.5, 0.8]:
			for p in all: p.ap.seek(a.length * part, true); p.ap.advance(0.0)
			await get_tree().process_frame; await get_tree().process_frame
			for k in all.size():
				var p := all[k]; var q := at[k]; if not ok(q.size() == 7 and (q.head as Transform3D).is_finite(), "%s: %s" % [p.name, n]): continue
				if (q.chest as Transform3D).basis.y.y < 0.45: continue		# lies on the ground
				for s: String in ["L", "R"]:
					var w: Vector3 = q["hand" + s].origin; var e: Vector3 = q["fore" + s].origin; var in_ := FriendPose._out(w + (w - e).normalized() * 0.055, Transform3D(q.head.basis, q.head * Vector3(0.0, 0.205, 0.005)), FriendPose.HEAD * 0.90).length(); ok(in_ < 0.012, "%s: %s at %.1f: a fist is %.0f mm in the head" % [p.name, n, part, in_ * 1000.0])
					if in_ > worst: worst = in_; where = "%s %s" % [p.name, n]
	note("%d movements, the worst fist is %.0f mm in a head %s" % [clips.size(), worst * 1000.0, where]); for p in all: p.queue_free()


func test_friends_faces() -> void:
	await on_prom(40.0)
	for id: String in IDS:
		var p := friend(id); var f := p.face; if not ok(f != null, "%s has a face" % id): continue
		for s: String in SHAPES: ok(f._at.has(s), "%s can do: %s" % [id, s])
		ok(f._tongue_out == (id in ["ciaran", "otto"]), "%s: the tongue hangs out as in the drawing, or does not: %s, the model is called %s" % [id, f._tongue_out, f.get_parent().name])
		var front := p.to_global(Vector3(0, 0.95, 2.0)); var blinks := 0; var shut := false; f.rest()
		for i in 1200:
			f.live(1.0 / 60.0, false, front); var v: float = f._now.blink; if v > 0.9 and not shut: blinks += 1
			shut = v > 0.9
		ok(blinks >= 3 and blinks <= 14, "%s blinks %d times in 20 seconds" % [id, blinks]); ok(f._now.talk == 0.0 and absf(f.glance.x) < 0.35, "%s is quiet and looks at you" % id)
		var lo := 1.0; var hi := 0.0
		for i in 120: f.live(1.0 / 60.0, true, front); if i > 30: lo = minf(lo, f._now.talk); hi = maxf(hi, f._now.talk)
		ok(hi > 0.6 and lo < 0.3, "%s moves the mouth to talk: %.2f .. %.2f" % [id, lo, hi]); ok(absf(f.skin.get_blend_shape_value(f._at.talk) - f._now.talk) < 0.01, "and one sees it"); if f._tongue_out: ok(f._now.tongue > 0.9, "%s takes the tongue in to talk" % id)
		for i in 90: f.live(1.0 / 60.0, false, front)
		ok(f._now.talk < 0.05 and (not f._tongue_out or f._now.tongue < 0.05), "%s: and then everything is as before" % id)
		for side in [1.0, -1.0]:
			for i in 40: f.live(1.0 / 60.0, false, p.to_global(Vector3(side * 1.5, 0.95, 1.2)))
			ok(f.glance.x * side > 0.4, "%s looks to the side: %.2f" % [id, f.glance.x])
		f.mood("proud", 1.0)
		for i in 30: f.live(1.0 / 60.0, false, front)
		ok(f._now.smile > 0.6 and f._now.brow_up > 0.5, "%s is proud" % id)
		for i in 90: f.live(1.0 / 60.0, false, front)
		ok(f._now.smile < 0.05 and f._mood == "", "%s: that is over after a while" % id); f.mood("nonsense"); ok(f._mood == "", "a mood that does not exist does nothing"); p.queue_free()


## Everything that moves by itself stops when nobody is near, and comes back.
func test_friends_far_away() -> void:
	await on_prom(40.0); var p := friend("dax", 0.0, false); await ticks(30); ok(p.face.pose.active and p.face._clock > 0.0, "near: he lives"); p.global_position = h.global_position + north() * 95.0; p._home = p.global_position; await ticks(20); var was := p.face._clock; await ticks(60); ok(p.face._clock == was, "far away the face does nothing"); ok(not p.face.pose.active, "and nobody holds his head up"); p.global_position = h.global_position + north() * 3.0; await ticks(20); ok(p.face._clock > was and p.face.pose.active, "and near again he lives again"); p.say("Hello!", 3.0); await ticks(40); ok(p.face._now.talk > 0.0 or p.face._now.oh > 0.0, "what he says he says with his mouth"); p.queue_free(); await ticks(2)


func test_friends_hold_things() -> void:
	await on_prom(40.0)
	for id: String in THINGS:
		var p := friend(id)
		for t: String in THINGS[id]:
			var left := t == "pad"; var o := FriendHand.give(p, t, left); if not ok(o != null, "%s has a %s" % [id, t]): continue
			ok(FriendHand.has(p, left) == t, "and knows it")
			for c: String in ["stand", "wave"]:
				p.play(c, 0.0); p.ap.seek(0.6, true); p.ap.advance(0.0); await get_tree().process_frame; await get_tree().process_frame; var w := p.sk.global_transform * p.sk.get_bone_global_pose(p.sk.find_bone("handL" if left else "handR")); var at: Vector3 = (o.get_child(0) as Node3D).global_transform * (FriendHand.GRIP if t == "pad" else Vector3.ZERO); ok(at.distance_to(w.origin) < 0.09, "%s: the %s is in the fist: %.3f" % [c, t, at.distance_to(w.origin)])
			FriendHand.take(p, left); ok(FriendHand.has(p, left) == "", "and puts it away")
		p.queue_free()
	var q := friend("dax"); ok(FriendHand.give(q, "trombone") == null, "nobody has a trombone"); q.queue_free()
