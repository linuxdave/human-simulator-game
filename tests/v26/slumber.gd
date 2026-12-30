extends "res://tests/v20_review/base.gd"
## Places sleep while nobody is near (Slumber). Here the second player wakes one of them up while the first one stays in the city: the farm of Mooring, with its animals and its wheat.
##   Godot --headless --fixed-fps 60 --path . res://tests/v26/slumber.tscn -- --test-save
## Nothing here asks the guest to finish Crop Circles: that job belongs to the first player.
const Core := preload("res://tests/run_tests.gd")
const DOWNTOWN := [Vector2(-482.0, -446.0), Vector2(-479.5, -446.0)]
var h: Human
var g: Human
var farm: Farm


func _ready() -> void:
	var ears := Core.Ears.new(); OS.add_logger(ears); await boot("SLEEP"); if main == null: return
	h = main.human; farm = main.farm; Controls.pretend = [0, 1]; main.duo.start(); g = main.duo.guest; await ticks(10)
	await stand(h, DOWNTOWN[0]); await stand(g, DOWNTOWN[1])
	await until(all_asleep, 900); expect(all_asleep(), "both downtown: the farm sleeps", "%d of %d animals" % [sleeping().size(), farm.beasts.size()])
	expect(farm.beasts.all(func(b: Beast) -> bool: return not solid(b)) and not farm.is_physics_processing(), "asleep they are not in the physics either, and the wheat is not looked after")
	var was := there(); await ticks(240); expect(apart(was) < 0.01, "and nobody moves or falls meanwhile", "%.3f m" % apart(was)); await first_one("before")

	await visit("the first visit", was)
	# through the wheat, on foot
	var w := farm.wheat; var from := w.out(Vector2(-13.0, -6.0)); var to := w.out(Vector2(9.0, -6.0)); await stand(g, from); var line: Array[Vector3] = []
	for i in 9: var p := from.lerp(to, (i + 2) / 12.0); line.append(Vector3(p.x, 0, p.y))
	var up_before := line.filter(func(p: Vector3) -> bool: return w.flat_at(p) < 0.3).size(); var left := await walk(g, Vector3(to.x, 0, to.y), 1400)
	expect(left < 1.0 and g.state == Human.WALK and g.is_on_floor(), "the guest walks right through the wheat", "%.1f m short of the end, %.1f m above the field" % [left, g.global_position.y - floor_y(g.global_position)])
	expect(up_before == line.size() and line.all(func(p: Vector3) -> bool: return w.flat_at(p) > 0.5), "and leaves a path in it", "%d places, all of them upright before: %s" % [line.size(), up_before == line.size()])
	await bump()
	var crop := farm.crop; var bits := crop.taken.duplicate(); var trod := path(line); var turn := farm.sails.turn; var job: Dictionary = Save.state.missions.get(MissionCrop.ID, {}).duplicate()

	# back to town, and it goes to sleep again
	await stand(g, DOWNTOWN[1]); await until(all_asleep, 900); expect(all_asleep() and farm.beasts.all(func(b: Beast) -> bool: return not solid(b)), "the guest leaves: it sleeps again", "%d of %d animals" % [sleeping().size(), farm.beasts.size()])
	was = there(); await ticks(240); expect(apart(was) < 0.01, "nothing changes while it sleeps", "%.3f m" % apart(was))
	await visit("the second visit", was)
	expect(path(line) == trod and trod.min() > 0.5, "the path in the wheat is still there"); expect(crop.taken == bits and Save.state.missions.get(MissionCrop.ID, {}).get("count", 0) == job.get("count", 0), "and the gold bits that were taken stay taken", "%d of %d" % [crop.taken.size(), crop.spots.size()])
	expect(is_finite(farm.sails.turn) and farm.is_physics_processing(), "the mill and the wheat are looked after again", "sails %.2f, then %.2f" % [turn, farm.sails.turn])
	await first_one("after"); OS.remove_logger(ears); expect(ears.heard.is_empty(), "no mistakes in the scripts", "; ".join(ears.heard)); done()


## The guest arrives at the farm while the first one stays where they are.
func visit(what: String, was: Dictionary) -> void:
	var at := h.global_position; var m := farm.wheat.out(Vector2(-13.0, -6.0)); g.put(Vector3(m.x, floor_y(Vector3(m.x, 0, m.y)) + 0.1, m.y), 0.0); still(g)
	await ticks(4); var here := farm.beasts.filter(func(b: Beast) -> bool: return b.global_position.distance_to(g.global_position) < 70.0); expect(here.size() >= 5 and here.all(func(b: Beast) -> bool: return not main.slumber.sleeps(b) and b.can_process()), what + ": whoever is near is awake at once", "%d animals within 70 m" % here.size())
	await ticks(4); expect(here.all(solid), "and solid again", "%d of %d" % [here.filter(solid).size(), here.size()])
	var off := 0.0
	for b: Beast in here: off = maxf(off, b.global_position.distance_to(was[b]))
	expect(off < 1.0, "where they were when they fell asleep", "at most %.2f m from it" % off)
	var from := there()
	await until(func() -> bool: return went(from) >= 3, 3600); expect(went(from) >= 3, "and they go about their day", "%d have walked somewhere" % went(from))
	var low := INF
	for b: Beast in here: low = minf(low, b.global_position.y - floor_y(b.global_position))
	expect(low > -0.35, "none has sunk into the ground", "lowest %.2f m" % low)
	expect(h.global_position.distance_to(at) < 0.05 and h.state == Human.WALK and h.is_on_floor(), "the first player is still downtown", "%.3f m" % h.global_position.distance_to(at)); expect(g.is_on_floor() and g.global_position.distance_to(h.global_position) > 700.0, "the guest stays on Mooring", "%.0f m away" % g.global_position.distance_to(h.global_position))


## The first player walks and jumps downtown with the real buttons, whatever the other one does.
func first_one(when: String) -> void:
	var at := h.global_position; h.puppet = {}; await ticks(2); Input.action_press(h.act("forward")); await ticks(150); Input.action_release(h.act("forward")); var far := h.global_position.distance_to(at); Input.action_press(h.act("jump")); var high := 0.0; var y := h.global_position.y
	for i in 60:
		await get_tree().physics_frame; high = maxf(high, h.global_position.y - y); if i == 20: Input.action_release(h.act("jump"))
	still(h); await until(h.is_on_floor, 240); expect(far > 1.5 and high > 0.4, "the first player heeds their own buttons, " + when, "%.1f m on, %.1f m up" % [far, high]); await stand(h, DOWNTOWN[0])


## One of the animals that stand there again: nobody walks through it. Its body is a pillar at each pair of legs, so that is where the guest walks up to it.
func bump() -> void:
	var best: Beast = null
	for b in farm.beasts: if b.mass > 90.0 and not main.slumber.sleeps(b) and (best == null or b.global_position.distance_to(g.global_position) < best.global_position.distance_to(g.global_position)): best = b
	if best == null:
		expect(false, "an animal large enough to walk into"); return
	best._go(Beast.REST, 99.0); best.linear_velocity = Vector3.ZERO; await ticks(10); var side := best.global_basis.x; var leg := best.global_basis.z * float(best.k.legs[0]); var p := best.global_position + leg + side * 2.6; g.put(Vector3(p.x, floor_y(p) + 0.1, p.z), 0.0); still(g); await ticks(40); var least := INF
	for i in 200: best._for = 99.0; g.puppet = { "move": -side }; await get_tree().physics_frame; var d := best.global_position + best.global_basis.z * float(best.k.legs[0]) - g.global_position; least = minf(least, Vector2(d.x, d.z).length())
	still(g); expect(least > float(best.k.r) + 0.1, "nobody walks through %s" % (best.title if best.title else best.kind), "no nearer than %.2f m to the middle of its legs, which are %.2f m round" % [least, float(best.k.r)]); best._go(Beast.GRAZE, 1.0)


func stand(who: Human, p: Vector2) -> void: await place(who, Vector3(p.x, floor_y(Vector3(p.x, 0, p.y)) + 0.1, p.y))
func floor_y(p: Vector3) -> float: return main._floor(p.x, p.z).y
func sleeping() -> Array: return farm.beasts.filter(func(b: Beast) -> bool: return main.slumber.sleeps(b))
func all_asleep() -> bool: return sleeping().size() == farm.beasts.size() and main.slumber.sleeps(farm)
func there() -> Dictionary:
	var out := {}
	for b in farm.beasts: out[b] = b.global_position
	return out
func apart(was: Dictionary) -> float:
	var far := 0.0
	for b: Beast in was: far = maxf(far, b.global_position.distance_to(was[b]))
	return far
func went(was: Dictionary) -> int: return farm.beasts.filter(func(b: Beast) -> bool: return b.global_position.distance_to(was[b]) > 0.6).size()
func path(line: Array[Vector3]) -> Array: return line.map(func(p: Vector3) -> float: return farm.wheat.flat_at(p))
## Can something bump into it?
func solid(b: Beast) -> bool:
	var m := b.global_position + b.global_basis * Vector3(0, float(b.k.tall) * 0.5, float(b.k.legs[0])); var q := PhysicsPointQueryParameters3D.new(); q.position = m; q.collision_mask = 4; return b.get_world_3d().direct_space_state.intersect_point(q, 16).any(func(r: Dictionary) -> bool: return r.collider == b)
