extends "res://tests/run_tests.gd"
## Everything run_tests.gd does, and what is new in 0.17.0: the thing that lives where the bay gets deep.
##   Godot --headless --fixed-fps 60 --path . res://tests/run_all.tscn -- --test-save [--only deep]

const SEA := -3.6


# ---- helpers ---------------------------------------------------------------------------------------------------------------
var d: Deep:
	get: return main.deep
var b: Belly:
	get: return main.deep.belly
## A spot in the open sea, so many metres outside home waters, off the beach below the house.
func offshore(out := 8.0) -> Vector3: var way := Vector2(0.985, -0.17); var p := Vector2(40, 10) + way * (175.0 + out); return Vector3(p.x, main.world.terrain.sea - 1.0, p.y)
func swim_at(p: Vector3, who: Human = h) -> void: who.put(p, PI / 2.0); who.state = Human.SWIM; who.puppet = { "move": Vector3.ZERO }; await ticks(6)
func hunt(who: Human = h) -> Hunt: return main.deep.hunt(who)
## Called before every test. Three of the old ones fail by chance now and then, in 0.16.0 as well, and here they are spared that.
## The song goes round every two and a half minutes, and when that happens while its test listens for interruptions, it takes it for one: so the song is sent back a little first.
## A cross goat throws dice before it butts, and does not butt at all when it stands more than a metre higher; its test gives it thirteen seconds, wherever it is. So it begins on level ground, with dice that make up its mind quickly.
## The gnome stands in a street by the time he is to be licked, and now and then somebody walks past just then: so nobody does.
func hush(on: bool) -> void:
	super(on or now.contains("gnome_joins")); if now.contains("music_goes_on") and Music.a.playing: Music.a.seek(25.0)
	if now.contains("goats_butt"):
		var g := stray("Keith"); var m := g.middle_of_life; g._r.seed = 114042
		for i in 60:
			var a := i * 2.4; var p: Vector3 = main._floor(m.x + cos(a) * g.roam * i / 60.0, m.z + sin(a) * g.roam * i / 60.0); if absf(main._floor(p.x + 0.5, p.z - 5.0).y - p.y) < 0.45: g.global_position = p + Vector3.UP * 0.05; g.linear_velocity = Vector3.ZERO; break
func until(what: Callable, secs: float) -> bool:
	for i in int(secs * 120.0):
		if what.call(): return true
		await ticks(1)
	return what.call()
## Nobody has ever met anybody.
func fresh() -> void:
	for q: Hunt in d.hunts.values(): q.quit(); q._cooldown = 0.0; q._swallowed = 0; q._needs_shore = false; q.site = Vector3.ZERO
	if main.duo.on(): await single()
	for id in ["deep_end", "in_and_out", "feeding_time", "bottle_post"]: Save.state.missions.erase(id)
	for id in ["hat_lure", "top_bather", "face_beard"]: Save.state.items.erase(id); for o: Dictionary in [Save.state.outfit, Save.state.outfit2]: for slot in o: if o[slot] == id: o[slot] = ""
	Save.state.areas.erase("belly"); Save.state.home.given = Save.state.home.given.filter(func(g_: String) -> bool: return not g_ in ["deep_end", "in_and_out", "feeding_time", "bottle_post"]); b.visits = 0; for p: Node in main.world.props.get_children(): if p is Prop and p.uid in ["gift:deep_end", "gift:in_and_out", "gift:feeding_time", "gift:bottle_post"]: p.free()
	Save.state.settings.deep = "awake"; for who in Human.all: who.rig.dress(who.outfit()); await ticks(4)
## In the belly at once, without the way there.
func inside(who: Human = h) -> void: who.puppet = { "move": Vector3.ZERO }; hunt(who).drop_in(); ok(await until(func() -> bool: return who.state == Human.SWIM, 6.0), "falls into the lake (%d at %s)" % [who.state, str(b.inside(who.global_position).snapped(Vector3.ONE * 0.1))])
## The rest of the way out, however it came about.
func out_again(who: Human = h, secs := 16.0) -> bool: return await until(func() -> bool: return not d.away(who) and who.state != Human.PREY, secs)
func company(id: String, who: Human = h) -> Pet:
	if not main.pets.has(id): main._bring(id, who.global_position)
	var p: Pet = main.pets[id]; p.human = who; p.home(who.global_position + Vector3(1, 0, 1), 0.0); p.follow(true); return p
## Aims and holds on, as somebody would who wants it badly.
func lick(what: Node3D, secs := 1.2, who: Human = h) -> bool:
	for i in 6:
		who.puppet = { "aim": what.lick_point(who.mouth()), "move": Vector3.ZERO }; await ticks(3); who.puppet["tongue"] = 2; await ticks(2); who.puppet["tongue"] = 1; for j in int(secs * 120.0): await ticks(1); if who.tongue.holding() == what: return true
		who.puppet = { "move": Vector3.ZERO }; await ticks(20)
	return false
func count(kind: String) -> int: return main.world.props.get_children().filter(func(n: Node) -> bool: return n is Prop and n.kind == kind).size()
func numbers() -> Array: return [main.world.props.get_child_count(), main.pets.size(), d.get_child_count(), b.get_child_count(), Human.all.size(), main.ui.hud.get_child_count(), get_tree().get_nodes_in_group("usable").size()]


# ---- when it comes, and when it does not ----------------------------------------------------------------------------------------
func test_deep_leaves_the_bay_alone() -> void:
	await fresh(); var phases := []; var hear := func(p: StringName) -> void: phases.append(p)
	hunt().phase_changed.connect(hear); for p: Vector3 in [offshore(-4.0), Vector3(150, SEA, -60), Vector3(110, SEA, -90), Vector3(100, SEA, -10), Vector3(165, SEA, 40), Vector3(478, SEA, 40), Vector3(300, SEA, -312)]: await swim_at(p); await ticks(560); ok(h.state == Human.SWIM and hunt().get_phase() == &"calm", "nothing at %s (%s)" % [str(p.snapped(Vector3.ONE)), hunt().get_phase()])
	ok(phases.is_empty(), "not a sign of it in home waters (%s)" % str(phases)); hunt().phase_changed.disconnect(hear)
	var w := d.water(offshore(-1.0)); var x := d.water(offshore(2.0)); ok(w.zone == "shallow" and x.zone == "deep" and x.offshore > d.SHORE and w.offshore < d.SHORE, "the border is where the buoys are"); ok(d.water(Vector3(76, 0, 12)).zone == "land", "the beach is land")
	var shallow := Vector3(-150, SEA, -205); note("depth there %.1f m, %.0f m outside" % [d.water(shallow).depth, Deep.beyond(shallow)]); ok(Deep.beyond(shallow) > 0.0 and d.water(shallow).depth < hunt().min_depth, "far away but not deep"); await swim_at(shallow); await ticks(600); ok(hunt().get_phase() == &"calm", "deep water only")


func test_deep_gives_time_to_turn_back() -> void:
	await fresh(); var q := hunt(); await swim_at(offshore(8.0)); await ticks(300); ok(q.get_phase() == &"calm", "nothing in the first moments (%s)" % q.get_phase()); ok(await until(func() -> bool: return q.get_phase() == &"glimmer", 3.0), "a light under the water after a while"); var t := 0
	ok(await until(func() -> bool: return q.get_phase() == &"fin", 9.0), "then a fin"); var home := (Vector3(40, 0, 10) - h.global_position); home.y = 0.0; h.puppet = { "move": home.normalized(), "run": 1 }; while d.away(h) == false and q.noticed() and t < 1500: await ticks(1); t += 1
	note("lost interest after %.1f s on the way home" % (t / 120.0)); ok(not q.noticed() and h.state == Human.SWIM, "swimming back is enough"); h.puppet = { "move": Vector3.ZERO }; await swim_at(offshore(8.0)); await ticks(400); ok(not q.noticed(), "and it has to calm down first"); ok(await until(func() -> bool: return q.noticed(), 9.0), "before it looks again"); await swim_at(offshore(-60.0)); await ticks(30); ok(not q.noticed() and h.state == Human.SWIM, "gone at once when somebody is far away")


func test_deep_leaves_everything_that_floats_alone() -> void:
	await fresh(); var q := hunt(); var s := main.ship; var was := [s.at, s.yaw, s.state, s.berth]; var o := offshore(20.0); s.at = Vector2(o.x, o.z); s.state = Ship.HOME if false else Ship.MOORED; await ticks(6); h.put(s.global_transform * (Ship._v(Ship.spec.waist) + Vector3(0, 0.1, 0)), 0.0); await ticks(720); ok(h.aboard == s and q.get_phase() == &"calm", "nothing on the deck of a ship (%s)" % q.get_phase())
	await swim_at(s.global_position + Vector3(0, -1.0, 0) + Vector3(9, 0, 0)); await ticks(900); ok(not d.away(h), "and not right beside it, where it would come up through the planks (%s)" % ",".join(q.explain()))
	s.at = was[0]; s.yaw = was[1]; s.state = was[2]; s.berth = was[3]; await ticks(6); var m := main.whale; m.global_position = Vector3(m.global_position.x, m.global_position.y, m.global_position.z); var shark: Beast = main.sea.beasts[0]; shark.global_position = offshore(12.0); await swim_at(offshore(12.0)); shark.mount(h); await ticks(10); ok(h.state == Human.MOUNT, "on a shark"); await ticks(500); ok(not q.noticed() and not d.away(h), "it does not eat sharks (%s)" % q.get_phase()); h.put(offshore(-70.0)); await ticks(20)


func test_deep_can_be_asleep() -> void:
	await fresh(); Save.state.settings.deep = "asleep"; await swim_at(offshore(12.0)); await ticks(900); ok(hunt().get_phase() == &"calm" and h.state == Human.SWIM, "nothing comes when the settings say so"); note("carried to %.0f m outside" % Deep.beyond(h.global_position)); ok(Deep.beyond(h.global_position) < 6.0, "the sea carries one back, as it always has"); Save.state.settings.deep = "awake"


# ---- the whole way -----------------------------------------------------------------------------------------------------------------
func test_deep_down_and_out() -> void:
	await fresh(); await swim_at(offshore(9.0)); var gnome := company("gnome"); var pig := company("piglet") if Data.pets.has("piglet") else null; var cone := Prop.make("cone", Transform3D(Basis(), h.global_position + Vector3(3, 0.6, 0))); cone.uid = "test:cone"; main.world.props.add_child(cone); await ticks(30)
	var world_env := main.world.mood.we.environment; var q := hunt(); var seen := []; var hear := func(p: StringName) -> void: seen.append("%s@%.1f" % [p, Engine.get_physics_frames() / 120.0]); 
	q.phase_changed.connect(hear); var t0 := Engine.get_physics_frames() / 120.0; ok(await until(func() -> bool: return q.get_phase() == &"hush", 20.0), "light, fin, silence"); ok(await lick(cone, 0.5), "holds something in the tongue"); var most := 0; var stopped := false; var high := -100.0
	while not q.inside() and most < 3600: h.puppet["tongue"] = 1; await ticks(1); most += 1; stopped = stopped or get_tree().paused or Engine.time_scale != 1.0; high = maxf(high, h.global_position.y); if main.world.mood.we.environment != world_env: stopped = true
	seen = seen.map(func(x: String) -> String: var y := x.split("@"); return "%s@%.1f" % [y[0], y[1].to_float() - t0]); note(", ".join(seen)); q.phase_changed.disconnect(hear); ok(q.inside(), "swallowed"); ok(high > 5.0, "after a ride on the tongue (%.1f m up)" % high); ok(not stopped, "nothing was paused, and the world kept its own air")
	ok(h.camera.cam.environment == b.env and h.camera.film == null and main.camera.cam.current, "own air on the own camera"); await ticks(400); ok(h.state == Human.SWIM and d.holds(h.global_position), "swims in the lake (%s)" % str(b.inside(h.global_position).snapped(Vector3.ONE * 0.1))); ok(gnome.following and d.holds(gnome.global_position) and gnome.visible, "the gnome came along"); if pig: ok(d.holds(pig.global_position) and pig.visible, "and the piglet")
	ok(is_instance_valid(cone) and cone.visible and d.holds(cone.global_position), "and what was in the tongue (%s)" % str(b.inside(cone.global_position).snapped(Vector3.ONE * 0.1))); ok(Save.state.areas.has("belly") and int(Save.state.stats.swallowed) >= 1, "it is remembered"); ok(main.ui.noted(0).contains("tablets"), "and says what to do (%s)" % main.ui.noted(0))
	b.burp(); ok(await until(func() -> bool: return h.state == Human.PREY, 5.0), "out with a burp"); ok(await out_again(), "and spat out"); await ticks(240); var beach := d._nearest(q.site).origin; ok(h.state == Human.WALK and h.is_on_floor() and h.global_position.distance_to(beach) < 9.0, "onto the nearest beach (%s, %.1f m)" % [str(h.global_position.snapped(Vector3.ONE * 0.1)), h.global_position.distance_to(beach)])
	ok(gnome.global_position.distance_to(h.global_position) < 9.0 and gnome.following and gnome.visible, "with the gnome"); ok(cone.visible and cone.global_position.distance_to(h.global_position) < 14.0 and not cone.freeze, "and the cone (%.1f m)" % cone.global_position.distance_to(h.global_position)); ok(h.camera.cam.environment == null and h.camera.cam.far == 3000.0 and h.camera.film == null and main.ui.closed(0) == 0.0 and main.ui.noted(0) == "", "with eyes as before"); ok(not b.visible and b.process_mode == Node.PROCESS_MODE_DISABLED, "nobody is left inside")
	ok(Save.has("hat_lure") and Save.state.outfit.hat == "hat_lure" and Save.state.missions.deep_end.done, "with a new hat"); ok(q.get_phase() == &"rest" and q._cooldown > 25.0, "and some peace (%.0f s)" % q._cooldown); await swim_at(offshore(9.0)); await ticks(600); ok(not q.noticed(), "it does not come again at once"); cone.queue_free()


## From every beach where somebody may be spat out, the monster can be seen doing it.
func test_deep_every_beach_has_a_view() -> void:
	await fresh(); var s := main.ship; s.at = s._spot(0); s.yaw = s._turn(0); s.berth = 0; s.state = Ship.MOORED; await ticks(10); var bad := []; var angles := []; var q := hunt()
	for i in d.shores.size():
		var t: Transform3D = d.shores[i]; ok(t.origin.y > main.world.terrain.sea + 0.25 and Deep.beyond(t.origin) < -20.0, "beach %d is dry and safe (%.2f)" % [i, t.origin.y - main.world.terrain.sea]); var show := HuntShow.new(); show.hunt = q; show.e = q; show.rig = h.camera; show.taken = { "safe": t, "friends": [] }; show._shore_level = main.world.terrain.sea; show._look_for_room()
		if not show._has_far: bad.append("%d at %s" % [i, str(t.origin.snapped(Vector3.ONE))]); continue
		angles.append(int(rad_to_deg(show._sea_dir.signed_angle_to(t.basis.z, Vector3.UP)))); if not d.nothing_at(show._far) or not d.in_view(t.origin - show._sea_dir * 6.0, show._far): bad.append("%d sees nothing" % i)
		var eye := show._shore_cam; if eye.y < main.world.terrain.height_at(eye.x, eye.z) + 0.3: bad.append("%d: the camera is in the ground" % i)
	note("%d beaches, turned by %s degrees" % [d.shores.size(), str(angles)]); ok(bad.is_empty(), "open sea from each of them (%s)" % ", ".join(bad))


# ---- inside ------------------------------------------------------------------------------------------------------------------------
## Where the tablet of this number would lie.
func AT_(i: int) -> Vector3: var q: Array = Belly.spots[i]; var from: Vector3 = b.AT + (q[0] as Vector3); var r := b.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + (q[1] as Vector3).normalized() * 30.0, Belly.SKIN)); return r.position + Vector3.UP * 0.1
## Somewhere inside: on the floor, or in the lake if it is deep there.
func in_there(p: Vector3, who: Human = h) -> void:
	var y := b.bed(Vector3(p.x, b.level + 2.5, p.z)); if y < b.level - 1.0: await swim_at(Vector3(p.x, b.level - 0.8, p.z), who); return
	who.put(Vector3(p.x, y + 0.06, p.z), PI / 2.0); who.puppet = { "move": Vector3.ZERO }; await ticks(6)
## Fetches a tablet with the tongue, and swims back into the lake with it.
func fetch(t: Prop) -> bool:
	var o := b.inside(t.global_position); var stuck := b._stuck.has(t); var from := t.global_position.move_toward(b.AT + Vector3(o.x * 0.7, 0.0, o.z * 0.35), 6.5); await in_there(from); await ticks(30); if not await lick(t, 1.6): note("(cannot reach it at %s from %s)" % [str(o.snapped(Vector3.ONE * 0.1)), str(b.inside(h.global_position).snapped(Vector3.ONE * 0.1))]); return false
	var n := b.fed; if stuck: ok(await until(func() -> bool: h.puppet["tongue"] = 1; return not b._stuck.has(t), 4.0), "hangs on until it comes off"); 
	var mid := b.AT + Vector3(8.0 if o.x > 0.0 else -4.0, 0, 0); for i in 1100:
		if b.fed > n: break
		var way := mid - h.global_position; way.y = 0.0; h.puppet = { "move": way.normalized() if way.length() > 1.0 else Vector3.ZERO, "tongue": 1 if h.tongue.holding() == t or i < 4 else 0 }; await ticks(1)
		if h.tongue.holding() != t and i % 90 == 89: h.puppet = { "move": Vector3.ZERO }; await lick(t, 0.8)
	h.puppet = { "move": Vector3.ZERO }; return b.fed > n


func test_deep_belly_by_hand() -> void:
	await fresh(); await inside(); ok(b.visible and b.visits == 1 and b.fed == 0, "open for visitors"); var low := b.wreck.global_position.y; ok(b.captain.state == Person.BUSY or b.captain.state == Person.PAUSE or b.captain.state == Person.WATCH, "somebody lives here"); ok(b.captain.global_position.distance_to(b.wreck.global_transform * Wreck.SEAT) < 0.3, "on deck")
	var times := []; for i in 3: var t: Prop = b.tablets[i]; var t0 := Engine.get_physics_frames(); ok(await fetch(t), "tablet %d goes into the lake (%s)" % [i + 1, str(b.inside(t.global_position).snapped(Vector3.ONE * 0.1))]); times.append("%.1f" % ((Engine.get_physics_frames() - t0) / 120.0)); ok(not t.visible, "and is gone"); await ticks(260); if i < 2: ok(b.fed == i + 1, "one at a time (%d)" % b.fed)
	note("seconds each: " + ", ".join(times)); ok(b.fed == 3, "three tablets"); await ticks(500); note("the lake came up %.1f m, the ship %.1f m" % [b.risen(), b.wreck.global_position.y - low]); ok(absf(b.risen() - b.RISE) < 0.1 and b.wreck.afloat > 0.99 and b.wreck.global_position.y - low > 5.0, "the lake rises, and the ship with it"); ok(h.state in [Human.SWIM, Human.WALK] and h.global_position.y > b.level - 2.2, "and whoever swims in it")
	await swim_at(b.AT + Vector3(17, b.risen() - 0.8, 1.5)); var licks := 0; while b.burping < 0.0 and licks < 9: h.puppet = { "aim": b.dangly.lick_point(Vector3.ZERO), "move": Vector3.ZERO, "tongue": 2 }; await ticks(50); h.puppet = { "move": Vector3.ZERO }; await ticks(40); licks += 1
	note("%d licks" % licks); ok(b.burping >= 0.0, "the dangly thing is tickled"); ok(await out_again(), "out it comes"); ok(Save.has("hat_lure"), "and earns a hat")


func test_deep_the_captain_can_be_visited() -> void:
	await fresh(); for c in main.ui.toasts.get_children(): c.free()
	await inside(); await ticks(400); ok(main.ui.toasts.get_children().any(func(c: Node) -> bool: return c.get_child(0).text.contains("Captain Crumb")), "he shouts across the lake"); var w := b.wreck; var side := 1.0 if (w.global_basis * Vector3.RIGHT).y < 0.0 else -1.0; var beside := w.global_transform * Vector3(4.4 * side, 0, 1.4); await swim_at(Vector3(beside.x, b.level - 0.8, beside.z)); await ticks(30)
	var on := w.global_transform * Vector3(0.6 * side, 1.7, 1.2); for i in 600: var way := on - h.global_position; way.y = 0.0; h.puppet = { "move": way.normalized() if way.length() > 0.5 else Vector3.ZERO, "jump": 2 if i % 50 == 10 else 0 }; await ticks(1); if way.length() < 0.6 and h.is_on_floor(): break
	ok(h.aboard == w or w.holds(h.global_position), "one can swim up to the wreck and climb aboard (%s, state %d)" % [str((w.global_transform.affine_inverse() * h.global_position).snapped(Vector3.ONE * 0.1)), h.state]); var short := 9.0
	for q: Vector3 in [Vector3(1.2, 1.7, -2.4), Vector3(1.25, 2.6, -4.2), Vector3(1.2, 4.0, -6.6), Vector3(0.6, 4.0, -7.6), Vector3(0.4, 4.0, -8.0)]:
		for i in 260:
			var to := w.global_transform * q; var way := to - h.global_position; way.y = 0.0; if way.length() < 0.45: break
			h.puppet = { "move": way.normalized(), "jump": 2 if i % 70 == 50 else 0 }; await ticks(1)
	h.puppet = { "move": Vector3.ZERO }; await ticks(60); short = h.global_position.distance_to(b.captain.global_position); note("%.1f m from him, at %s on the ship" % [short, str((w.global_transform.affine_inverse() * h.global_position).snapped(Vector3.ONE * 0.1))]); ok(short < 2.6 and await until(func() -> bool: return b.captain.can_use(h), 9.0), "and walk up to him"); if b.captain.can_use(h): b.captain.use(h); await ticks(4); ok(b.captain._say != null and b.captain._say.text != "", "he answers (%s)" % (b.captain._say.text.replace("\n", " ") if b.captain._say else ""))
	hunt().quit(); await ticks(4)


func test_deep_tickled_too_early() -> void:
	await fresh(); await inside(); await swim_at(b.AT + Vector3(17, -0.8, 1.5)); var y := 0.0; h.puppet = { "aim": b.dangly.lick_point(Vector3.ZERO), "move": Vector3.ZERO }; await ticks(4); ok(h.tongue.goal.get("node") == b.dangly, "can be aimed at (%s)" % str(h.tongue.goal.get("node"))); h.puppet["tongue"] = 2; for i in 60: await ticks(1); y = maxf(y, h.velocity.y)
	ok(b.burping < 0.0 and y > 1.0, "a hiccup, but no burp (%.1f m/s up)" % y); for i in 6: b.tickle(h); await ticks(10)
	ok(b.burping < 0.0 and d.inside(h), "however often"); hunt().quit(); await ticks(4)


func test_deep_helps_whoever_is_stuck() -> void:
	await fresh(); await inside(); var secs := 0.0; b._idle = b.PATIENCE - 0.5; ok(await until(func() -> bool: return b.fed == 1, 12.0), "the Captain throws one in (%d)" % b.fed); for i in 2: b._idle = b.PATIENCE + 0.1; await until(func() -> bool: return b.fed == i + 2, 12.0)
	ok(b.fed == 3, "and the others (%d)" % b.fed); b._idle = b.PATIENCE; ok(await until(func() -> bool: return b.burping >= 0.0, 4.0), "and in the end it burps by itself"); ok(await out_again(), "nobody has to stay"); note("%.0f s of patience" % secs if secs > 0.0 else "")


func test_deep_belly_puts_them_somewhere_else() -> void:
	await fresh(); await inside(); hunt().quit(); await ticks(4); ok(not b.visible and h.state == Human.WALK, "called off"); var used := {}; var bad := []
	for i in 7:		# every place he has, one after the other
		b._open(true); b._tidy(); var t: Prop = b.tablets[0]; b._stuck.erase(t); b._put_tablet(t, Belly.spots[i]); await ticks(240); var o := b.inside(t.global_position); var deep_ := b.bed(t.global_position) < b.level - 0.45; used[str(o.snapped(Vector3.ONE * 0.5))] = true; if b.astray(t.global_position) or deep_ or o.length() < 8.0: bad.append("%d at %s" % [i, str(o.snapped(Vector3.ONE * 0.1))])
	for i in 7: var y := b.bed(AT_(i)); if not Belly.spots[i][2] and y < b.AT.y + 0.18: bad.append("%d lies only %.2f above the lake" % [i, y - b.AT.y])
	ok(bad.is_empty(), "all of them dry and inside (%s)" % ", ".join(bad)); ok(used.size() == 7, "seven different places"); b._open(false); b.visits = 1; var sets := {}; for i in 6: await inside(); var k := b.tablets.map(func(t: Prop) -> String: return str(b.inside(t.home.origin).snapped(Vector3.ONE))); k.sort(); sets["|".join(k)] = true; ok(k[0] != k[1] and k[1] != k[2], "never two in one place"); hunt().quit(); await ticks(3)
	note("%d different sets in 6 visits" % sets.size()); ok(sets.size() >= 2, "not always the same ones")


func test_deep_rewards_come_once() -> void:
	await fresh(); await inside(); b.burp(); await out_again(); ok(Save.has("hat_lure"), "a hat for getting out"); var many: int = Save.state.items.size(); ok(not Save.state.missions.has("in_and_out"), "the clock does not count the first time"); ok(Save.state.home.given.count("deep_end") == 1 and count("tablet") == 4, "something for the house (%d)" % count("tablet"))
	hunt()._cooldown = 0.0; await inside(); await ticks(700); ok(main.ui.noted(0).contains(" s"), "now there is a clock (%s)" % main.ui.noted(0).replace("\n", " / ")); b.burp(); await out_again(); var m: Dictionary = Save.state.missions.in_and_out; note("%.1f s" % m.best); ok(m.done and m.best > 5.0 and m.best < 60.0 and Save.has("top_bather") and Save.state.outfit.top == "top_bather", "quick enough for a bathing costume"); ok(Save.state.items.size() == many + 1, "one thing at a time")
	var best: float = m.best; hunt()._cooldown = 0.0; await inside(); await ticks(1100); b.burp(); await out_again(); m = Save.state.missions.in_and_out; ok(m.best == best and Save.state.items.size() == many + 1, "a slower time changes nothing (%.1f)" % m.best); ok(Save.state.items.count("hat_lure") == 1 and Save.state.items.count("top_bather") == 1 and Save.state.home.given.count("in_and_out") == 1 and count("tablet") == 4, "nothing comes twice")


func test_deep_twice_in_a_row_leaves_nothing_behind() -> void:
	await fresh(); var gnome := company("gnome"); for i in 2: hunt()._cooldown = 0.0; await inside(); await ticks(500); b.burp(); await out_again(); await ticks(300)
	var was := numbers(); var pets := main.pets.size()
	for i in 2: hunt()._cooldown = 0.0; await inside(); ok(b.fed == 0 and b.risen() < 0.05 and b.wreck.afloat < 0.05, "as if nobody had been here"); b.fed = 3; await ticks(700); b.burp(); await out_again(); await ticks(300); ok(numbers() == was, "round %d: nothing more and nothing less (%s, %s)" % [i + 1, str(numbers()), str(was)])
	ok(main.pets.size() == pets and gnome.following, "no second gnome")


func test_deep_the_small_one() -> void:
	await fresh(); Save.state.pets.erase("nibble"); Save.state.company.erase("nibble"); if main.pets.has("nibble"): main.pets.nibble.queue_free(); main.pets.erase("nibble")
	b.baby.visible = true; b.baby.collision_layer = 8; b.baby.process_mode = Node.PROCESS_MODE_INHERIT; b.baby.tried.clear(); await inside(); await swim_at(b.AT + Vector3(-19.2, -0.6, -17.6)); await ticks(200); ok(b.baby.here() and b.baby.global_position.distance_to(h.global_position) < 6.0, "somebody small comes to the edge (%.1f m)" % b.baby.global_position.distance_to(h.global_position)); var list: Array = b.junk.filter(func(p: Prop) -> bool: return p.mass < 60.0).slice(0, 3); ok(list.size() == 3, "there is enough lying about")
	for i in 3:
		var p: Prop = list[i]; p.sleeping = false; p.global_position = b.baby.mouth() + Vector3(0, 0.6, 0.9); p.linear_velocity = Vector3.ZERO; ok(await until(func() -> bool: return not p.visible, 4.0), "%s goes in" % p.kind); if i == 0: ok(await until(func() -> bool: return p.visible, 5.0) and not p.freeze, "and comes back out"); await ticks(260); p.global_position = b.baby.mouth() + Vector3(0, 0.6, 0.9); await until(func() -> bool: return not p.visible, 4.0); await ticks(560); ok(b.baby.tried.size() == 1, "the same thing twice is one thing")
		else: await ticks(560)
	ok(Save.state.pets.has("nibble") and main.pets.has("nibble") and Save.state.missions.feeding_time.done, "three different ones, and he comes along"); ok(not b.baby.here(), "so he is not in the cave any more"); await ticks(200); var n: Pet = main.pets.nibble; ok(n is PetFloat and n.following and n.visible and n.global_position.distance_to(h.global_position) < 5.0, "he swims beside one (%.1f m)" % n.global_position.distance_to(h.global_position)); b.burp(); await out_again(); await ticks(240); ok(n.visible and n.global_position.distance_to(h.global_position) < 6.0, "out here as well (%.1f m)" % n.global_position.distance_to(h.global_position))
	h.puppet = { "move": Vector3(-1, 0, 0.3).normalized(), "run": 1 }; await ticks(360); h.puppet = { "move": Vector3.ZERO }; await ticks(60); ok(n.global_position.distance_to(h.global_position) < 6.0, "and when one runs"); ok(main.pets.values().count(n) == 1, "only once"); main.company("nibble", false); await ticks(10); ok(not n.following, "and stays when told"); n.queue_free(); main.pets.erase("nibble"); Save.state.pets.erase("nibble"); Save.state.missions.erase("feeding_time")


func test_deep_going_home_in_the_middle() -> void:
	await fresh(); var gnome := company("gnome"); await inside(); await ticks(100); b.fed = 1; var home := main._on_ground(Main.START_AT.x, Main.START_AT.z); h.put(home + Vector3.UP * 0.1); await ticks(60); ok(h.state == Human.WALK and h.is_on_floor() and not d.away(h) and not b.visible, "home, and nothing is left of it"); ok(h.camera.cam.environment == null and main.ui.noted(0) == "" and main.ui.closed(0) == 0.0, "with eyes as before"); await ticks(300); ok(gnome.visible and gnome.global_position.distance_to(h.global_position) < 12.0, "the gnome finds the way (%.1f m)" % gnome.global_position.distance_to(h.global_position)); ok(not Save.state.missions.has("deep_end") and not Save.has("hat_lure"), "but no hat for it")
	await swim_at(offshore(9.0)); hunt()._cooldown = 0.0; hunt()._needs_shore = false; ok(await until(func() -> bool: return hunt().get_phase() == &"rise" and h.global_position.y > 2.0, 30.0), "again, and in the air"); h.put(home + Vector3.UP * 0.1); await ticks(60); ok(h.state == Human.WALK and h.is_on_floor() and h.collision_mask & 1 and h.visible and not d.away(h), "home from there as well (%d)" % h.state); ok(h.camera.film == null and main.ui.closed(0) == 0.0, "and the film is over")


## Somebody opens the menu in the middle of it, changes clothes in there, or changes their mind about the whole thing.
func test_deep_a_menu_in_the_middle() -> void:
	await fresh(); await swim_at(offshore(9.0)); var q := hunt(); ok(await until(func() -> bool: return q.get_phase() == &"rise" and h.global_position.y > 1.0, 30.0), "in the air"); main.ui.pause(); await ticks(3); var at := h.global_position; var film := h.camera.film.global_transform; await ticks(120)
	ok(get_tree().paused and h.global_position == at and h.camera.film.global_transform == film and q.get_phase() == &"rise", "behind the menu everything waits"); main.ui.close(); await ticks(12); ok(not get_tree().paused and h.global_position != at, "and then goes on"); ok(await until(func() -> bool: return q.inside(), 14.0), "to where it was going"); await ticks(400)
	main.ui.wardrobe(); await ticks(30); ok(main.ui.menu != null and h.camera.cam.environment == b.env and d.inside(h), "the wardrobe opens in there"); main.ui.close(); await ticks(6); ok(not h.asleep and h.state == Human.SWIM and d.holds(h.global_position), "and one is still in there afterwards")
	for level: String in ["low", "ultra", "high"]: Save.state.settings.quality = level; Quality.apply(); await ticks(4); ok(b.env.ssao_enabled == Quality.LEVELS[level].ssao and h.camera.cam.environment == b.env and main.world.mood.we.environment == main.world.mood.env, "%s, inside and outside" % level)
	Save.state.settings.quality = "auto"; Quality.apply(); Save.state.settings.deep = "asleep"; b.burp(); ok(await out_again(), "whoever sends it to sleep from in there gets out all the same"); await ticks(200); ok(h.state == Human.WALK and h.global_position.y < 100.0 and h.camera.cam.environment == null, "onto the beach"); Save.state.settings.deep = "awake"


func test_deep_remembers_a_beach() -> void:
	await fresh(); await inside(); await ticks(30); main._save_in = 0.0; await ticks(4); var at: Array = Save.state.at; note("remembers %s" % str(at)); ok(at[1] < 20.0 and main.world.terrain.height_at(at[0], at[2]) > main.world.terrain.sea and Vector2(at[0] - 76.0, at[2] - 12.0).length() < 30.0, "whoever leaves the game inside wakes up on the beach"); ok(Save.store(), "is written"); var s := Save.clean(JSON.parse_string(FileAccess.get_file_as_string(Save.path()))); ok(s.at == at and s.areas.has("belly") and int(s.stats.swallowed) == int(Save.state.stats.swallowed), "and read again"); b.burp(); await out_again()


func test_deep_letters() -> void:
	await fresh(); for i: int in d.letters.bottles.keys(): d.letters.bottles[i].queue_free()
	d.letters.bottles.clear(); Save.state.letters = []; d.letters.setup(d); await ticks(4); var l := d.letters; ok(l.bottles.size() == 6, "six bottles (%d)" % l.bottles.size()); await ticks(300)
	for i: int in l.bottles.keys(): var p: Prop = l.bottles[i]; var o := p.global_position; ok(absf(o.y - main.world.terrain.sea) < 0.5, "%d floats (%.1f)" % [i, o.y]); await swim_at(o + Vector3(1.0, -0.9, 0.3)); await ticks(20); ok(Save.state.letters.has(str(i)), "%d is read by whoever swims up to it" % i)
	ok(Save.state.missions.bottle_post.done and Save.has("face_beard") and Save.state.outfit.face == "face_beard", "six letters and a beard"); ok(h.rig.worn.has("face"), "which is worn"); ok(l.bottles.is_empty(), "none left"); var s := Save.clean(Save.state.duplicate(true)); ok(s.letters.size() == 6, "remembered")


func test_deep_everything_can_be_worn() -> void:
	for id in ["hat_lure", "face_beard", "top_bather"]: var i: Dictionary = Data.items[id]; Save.unlock(id); Save.wear(i.slot, id, 0); await ticks(4); ok(h.rig.worn.has(i.slot) if i.slot != "top" else h.outfit().top == id, "%s is worn" % id); if id == "hat_lure": await ticks(120); var lamp: Lure = h.rig.worn.hat[0]; ok(lamp._lamp.global_position.y > h.global_position.y + 1.6 and lamp._light.light_energy > 0.0, "its lamp hangs in front (%.1f m up)" % (lamp._lamp.global_position.y - h.global_position.y))
	for id in ["hat_lure", "face_beard", "top_bather"]: Save.wear(Data.items[id].slot, "", 0)
	Save.wear("top", "top_red", 0); await ticks(4); ok(not h.rig.worn.has("hat"), "and taken off")




# ---- two players -----------------------------------------------------------------------------------------------------------------------
## Still in home waters, but near enough to the other one not to be fetched: the leash is 75 m long, as it always was.
const NEAR_BY := Vector3(165, SEA, 14)
## The split picture is made as on a real screen, although nothing is drawn here.
func pair_seen() -> void: await pair(); if main.duo.row == null: main.duo._cut(); await ticks(3)
## What the second player has, and should still have when the first one is somewhere else altogether.
func eyes_of(who: int) -> Dictionary: var c := main.duo.camera(who).cam; var e := main.duo.eyes[who]; return { "air": c.environment, "eye air": e.environment, "far": c.far, "curtain": main.ui.closed(who), "film": main.duo.camera(who).film, "note": main.ui.noted(who), "view": main.duo.views[who].render_target_update_mode, "compositor": e.compositor, "size": main.duo.views[who].size }
func untouched(what: Dictionary, now: Dictionary) -> String: return ", ".join(what.keys().filter(func(k: String) -> bool: return what[k] != now[k]).map(func(k: String) -> String: return "%s: %s, was %s" % [k, str(now[k]), str(what[k])]))


func test_deep_two_one_is_swallowed_the_other_swims() -> void:
	await fresh(); await swim_at(offshore(9.0)); await pair_seen(); var cow := company("gnome", g); await swim_at(NEAR_BY, g); g.puppet = { "move": Vector3.ZERO }; await ticks(30); var was := eyes_of(1); var world_was := [main.world.mood.we.environment, main.world.mood.we.compositor, main.world.mood.we.camera_attributes, main.world.mood.env.fog_density, main.world.mood.env.background_mode]; var wrong := {}; var q := hunt(h); var moved := 0.0; var last := g.global_position; var way := 1.0; var phases := {}
	Save.state.missions.erase("fish_home"); var secs := 0; while secs < 60 * 120:
		g.puppet = { "move": Vector3(0, 0, way) }; if secs % 480 == 479: way = -way
		await ticks(1); secs += 1; moved += g.global_position.distance_to(last); last = g.global_position; phases[String(q.get_phase())] = true; var now := untouched(was, eyes_of(1)); if now != "": wrong[now] = q.get_phase()
		if g.state != Human.SWIM: wrong["state %d" % g.state] = q.get_phase()
		if get_tree().paused or Engine.time_scale != 1.0: wrong["paused"] = q.get_phase()
		if [main.world.mood.we.environment, main.world.mood.we.compositor, main.world.mood.we.camera_attributes, main.world.mood.env.fog_density, main.world.mood.env.background_mode] != world_was: wrong["the world's own air"] = q.get_phase()
		if hunt(g).away() or hunt(g).noticed(): wrong["hunted"] = q.get_phase()
		if d.inside(h) and secs % 60 == 0 and b.burping < 0.0 and q.since > 6.0: b.burp()
		if q.get_phase() == &"rest": break
	note("phases: %s; the second one swam %.0f m meanwhile" % [", ".join(phases.keys()), moved]); ok(phases.has("inside") and phases.has("rest") and phases.has("rise"), "the first one is swallowed and comes back"); ok(wrong.is_empty(), "the second one notices nothing (%s)" % str(wrong)); ok(moved > 60.0, "and swims about (%.0f m)" % moved); ok(cow.human == g and cow.following and cow.visible and cow.global_position.distance_to(g.global_position) < 14.0, "with their own gnome (%.1f m)" % cow.global_position.distance_to(g.global_position)); await ticks(200)
	ok(h.state == Human.WALK and h.global_position.y < 100.0 and eyes_of(0).air == null and eyes_of(0)["eye air"] == null, "the first one has their own eyes back"); ok(main.duo.apart or h.global_position.distance_to(g.global_position) < 55.0, "nobody is fetched"); await ticks(400); ok(g.state == Human.SWIM, "nobody at all"); await single()


func test_deep_two_side_by_side() -> void:
	await fresh(); await pair_seen(); await swim_at(offshore(9.0)); await swim_at(offshore(9.0) + Vector3(2.0, 0, 2.5), g); g.puppet = { "move": Vector3.ZERO }; var q := hunt(h); var p := hunt(g); ok(await until(func() -> bool: return q.on_stage() or p.on_stage(), 12.0), "one of them is chosen"); var one := q if q.on_stage() else p; var two := p if q.on_stage() else q; var was := eyes_of(two.h.player); var bad := {}; var fast := 0.0; var from := two.h.global_position
	while not one.inside() and bad.size() < 4:
		await ticks(1); fast = maxf(fast, Vector2(two.h.velocity.x, two.h.velocity.z).length()); var now := untouched(was, eyes_of(two.h.player)); if now != "": bad[now] = true
		if two.h.state != Human.SWIM: bad["state %d" % two.h.state] = true
		if two.on_stage(): bad["hunted at the same time"] = true
	note("player %d is taken, the other one is washed %.0f m aside at %.1f m/s" % [one.h.player + 1, from.distance_to(two.h.global_position), fast]); ok(bad.is_empty(), "the other one only sees it (%s)" % str(bad.keys())); ok(fast < 12.0, "and is not thrown about"); ok(await until(func() -> bool: return two.on_stage(), 12.0), "and is next"); two.h.put(NEAR_BY); await ticks(10); ok(not two.on_stage() and not d.away(two.h), "unless they get away"); one.quit(); await ticks(4); await single()


func test_deep_two_curtain_and_air_are_for_one() -> void:
	await fresh(); await pair_seen(); await swim_at(offshore(9.0)); await swim_at(NEAR_BY, g); var q := hunt(h); ok(await until(func() -> bool: return q.get_phase() == &"rise", 24.0), "it comes"); ok(main.duo.camera(0).film != null and main.duo.camera(1).film == null, "the film is for one"); await ticks(6); ok(main.duo.eyes[0].global_position.distance_to(main.duo.camera(0).film.global_position) < 3.0 and main.duo.eyes[1].global_position.distance_to(g.global_position) < 8.0, "and only in their half")
	var dark := 0.0; while not q.inside(): await ticks(1); dark = maxf(dark, main.ui.closed(0)); if main.ui.closed(1) > 0.0: ok(false, "the other half goes dark"); break
	ok(dark > 0.9, "their half goes dark (%.2f)" % dark); var c: ColorRect = main.ui._curtains[0]; ok(absf(c.anchor_left) < 0.01 and absf(c.anchor_right - 0.5) < 0.01, "their half only"); await ticks(200); ok(main.duo.eyes[0].environment == b.env and main.duo.eyes[1].environment == null, "own air"); ok(main.ui.noted(0) != "" and main.ui.noted(1) == "", "own notes"); ok(main.duo.eyes[0].attributes != main.duo.eyes[1].attributes, "own exposure"); ok(main.world.mood.we.compositor != null and main.duo.eyes.all(func(e: Camera3D) -> bool: return e.compositor == null) and h.camera.cam.compositor == null, "and the net for broken pixels is under both: the world's own, which no camera replaces")
	ok(main.duo.views[0].world_3d == main.duo.views[1].world_3d or main.duo.views[0].own_world_3d == false, "one world"); b.burp(); await out_again(); await single()


## With real key presses and pretended gamepads instead of a puppet: whoever is being swallowed keeps their own buttons, and so does the other one.
func test_deep_two_keys_and_buttons() -> void:
	var key := func(k: Key, on: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.pressed = on; Input.parse_input_event(e); Input.flush_buffered_events()
	var stick := func(dev: int, up: float) -> void: var e := InputEventJoypadMotion.new(); e.axis = JOY_AXIS_LEFT_Y; e.axis_value = -up; e.device = dev; Input.parse_input_event(e); Input.flush_buffered_events()
	await fresh(); await pair_seen(); await swim_at(offshore(9.0)); await swim_at(NEAR_BY, g); var q := hunt(h); q._swallowed = 1; ok(await until(func() -> bool: return q.get_phase() == &"rise" and q._show != null and q._show.total > 1.4, 24.0), "the first one is taken, and not for the first time")
	Controls.pretend = []; Controls.two = true; Controls._lay_out(); h.puppet = {}; g.puppet = {}; await ticks(4); var from := g.global_position; key.call(KEY_UP, true); key.call(KEY_ENTER, true); await ticks(100); key.call(KEY_UP, false); key.call(KEY_ENTER, false); var far := from.distance_to(g.global_position)
	ok(far > 1.5 and g.state == Human.SWIM, "the second one swims on with the arrows (%.1f m)" % far); ok(q.is_showing() and q._show != null and not q._show._skipping, "and cannot end the other one's film with Enter (%s)" % q.get_phase()); key.call(KEY_SPACE, true); await ticks(6); key.call(KEY_SPACE, false); ok(q.inside() or q._show == null or q._show._skipping, "whoever is in it can, with Space")
	ok(await until(func() -> bool: return q.inside() and h.state == Human.SWIM, 9.0), "in the lake"); await ticks(120); from = g.global_position; var a := h.global_position; key.call(KEY_W, true); await ticks(100); key.call(KEY_W, false); var one := a.distance_to(h.global_position); far = from.distance_to(g.global_position); ok(one > 1.5 and far < 1.0, "W swims in there, and nowhere else (%.1f and %.1f m)" % [one, far])
	Controls.pretend = [3, 5]; Controls._lay_out(); await ticks(60); from = g.global_position; a = h.global_position; stick.call(5, 1.0); await ticks(100); stick.call(5, 0.0); await ticks(2); far = from.distance_to(g.global_position); one = a.distance_to(h.global_position); ok(far > 1.5 and one < 1.0, "and with a gamepad each (%.1f and %.1f m)" % [far, one]); await ticks(60); from = g.global_position; a = h.global_position; stick.call(3, 1.0); await ticks(100); stick.call(3, 0.0); await ticks(2); far = from.distance_to(g.global_position); one = a.distance_to(h.global_position); ok(one > 1.5 and far < 1.0, "it is the same (%.1f and %.1f m)" % [one, far])
	Controls.pretend = []; Controls._lay_out(); Controls.pad = false; h.puppet = { "move": Vector3.ZERO }; g.puppet = { "move": Vector3.ZERO }; await ticks(6); b.burp(); ok(await out_again(), "and out"); await single(); Controls.two = false; Controls._lay_out()


func test_deep_two_the_other_takes_the_ship() -> void:
	await fresh(); var s := main.ship; var berth := s.gangway(0); s.at = s._spot(0); s.yaw = s._turn(0); s.berth = 0; s.state = Ship.MOORED; await ticks(4); await swim_at(offshore(9.0)); await pair_seen(); var q := hunt(h); await swim_at(Vector3(165, SEA, -12), g); ok(await until(func() -> bool: return q.get_phase() == &"rise", 24.0), "the first one is taken"); g.put(Vector3(berth.x + 1.0, 0.3, berth.z)); g.puppet = { "move": Vector3.ZERO }; await ticks(30)
	main._find_use(); ok(main._usable.get(1) == s, "the second one can go aboard meanwhile"); main.use(g); ok(await until(func() -> bool: return g.state == Human.HELM, 4.0), "takes the wheel (%d)" % g.state); var from := s.at; g.puppet = { "move": Vector3(0.94, 0, -0.34), "run": 1 }; ok(await until(func() -> bool: return q.inside(), 14.0), "swallowed meanwhile"); ok(g.state == Human.HELM, "still at the wheel"); await ticks(1300); note("sailed %.0f m" % from.distance_to(s.at)); ok(from.distance_to(s.at) > 70.0 and g.state == Human.HELM and s.helmsman == g, "and sails away"); ok(d.inside(h), "while the first one is inside")
	b.burp(); ok(await until(func() -> bool: return h.state == Human.PREY, 5.0), "out"); var land := d.landing(h); note("lands %s, %.0f m from the ship" % [("on deck" if land.has("deck") else "in the sky" if land.has("sky") else "on a beach"), Vector2(land.at.origin.x - s.at.x, land.at.origin.z - s.at.y).length()]); ok(await out_again(h, 20.0), "spat out"); ok(g.state == Human.HELM and s.helmsman == g, "the wheel is still in the same hands"); await ticks(120)
	ok(h.aboard == s and h.is_on_floor() if land.has("deck") else h.state == Human.WALK, "on deck, if the ship is far out (%s, state %d)" % [str(h.aboard), h.state]); if land.has("deck"): var spot := s.global_transform.affine_inverse() * h.global_position; await ticks(240); var slid := spot.distance_to(s.global_transform.affine_inverse() * h.global_position); ok(slid < 0.4 and h.aboard == s and s.speed > 6.0, "and she sails on at %.0f m/s without losing anybody (slid %.2f m)" % [s.speed, slid]); ok(h.global_position.distance_to(g.global_position) < 80.0, "never far from each other (%.0f m)" % h.global_position.distance_to(g.global_position)); await ticks(300); ok(h.state == Human.WALK or h.state == Human.SWIM, "and it goes on"); g.puppet = { "move": Vector3.ZERO }; s.at = s._spot(0); s.yaw = s._turn(0); s.speed = 0.0; s.berth = 0; if s.helmsman: s.helmsman.state = Human.WALK; s.helmsman.ship = null; s.helmsman = null
	s.state = Ship.MOORED; await single(); await put(60, -4)


## The second one is on her back, a long way from any beach, so that is where the first one comes down.
func test_deep_two_the_other_rides_mildred() -> void:
	await fresh(); await inside(h); await pair_seen(); var m := main.whale; var far := func() -> float: var s := d._nearest(m.global_position).origin; return Vector2(s.x - m.global_position.x, s.z - m.global_position.z).length()
	for i in 6: g.put(m.berth_for(1)); g.aboard = m; await ticks(90); if g.aboard == m and far.call() > Deep.FAR: break
	ok(g.aboard == m and far.call() > Deep.FAR, "on her back, %.0f m from a beach" % far.call()); b.burp(); ok(await until(func() -> bool: return h.state == Human.PREY, 5.0) and await out_again(h, 20.0), "out"); await ticks(240); note("comes down %.1f m from the other one" % h.global_position.distance_to(g.global_position)); ok(h.aboard == m and h.is_on_floor() and h.state == Human.WALK, "beside the other one, and stays there (%s, state %d)" % [str(h.aboard), h.state]); ok(g.aboard == m and g.state == Human.WALK, "who has not been pushed off"); await single(); await put(60, -4)


func test_deep_two_both_cross_the_line() -> void:
	await fresh(); await pair_seen(); await swim_at(offshore(9.0)); var far := offshore(12.0) + Vector3(5, 0, 70); await swim_at(far, g); var q := hunt(h); var p := hunt(g); var both := 0; var tokens := []; var hear := func(who: Node3D) -> void: tokens.append(who)
	q.committed.connect(hear); p.committed.connect(hear); var order := []; var t := 0
	while t < 95 * 120 and not (q.get_phase() == &"rest" and p.get_phase() == &"rest"):
		await ticks(1); t += 1; if q.on_stage() and p.on_stage(): both += 1
		for x: Hunt in [q, p]: var k := "%d %s" % [x.h.player, x.get_phase()]; if order.is_empty() or not order.has(k): order.append(k)
		if q.inside() and q.since > 30.0 and b.burping < 0.0: b.burp()
		if q.inside(): h.puppet = { "move": Vector3.ZERO }
	note(", ".join(order)); ok(tokens.count(h) == 1 and tokens.count(g) == 1, "each is taken once (%d and %d)" % [tokens.count(h), tokens.count(g)]); ok(both <= 1, "one after the other (%d ticks at once)" % both); ok(order.find("1 rise") > order.find("0 inside") and order.find("0 inside") >= 0, "the second one has to wait until the stage is free"); ok(q.creature != p.creature and q.fx != p.fx and q._taken.is_empty() and p._taken.is_empty(), "nothing is shared")
	q.committed.disconnect(hear); p.committed.disconnect(hear); await ticks(240); ok(h.state != Human.PREY and g.state != Human.PREY and h.global_position.y < 100.0 and g.global_position.y < 100.0, "both are back"); ok(Save.state.items.count("hat_lure") == 1, "one kind of hat"); await single()


func test_deep_two_the_second_one_alone() -> void:
	await fresh(); await swim_at(NEAR_BY); await pair_seen(); var gnome := company("gnome", g); await swim_at(offshore(9.0), g); gnome.home(g.global_position, 0.0); gnome.follow(true); var q := hunt(g); var mine := eyes_of(0); ok(await until(func() -> bool: return q.inside(), 34.0), "the second one is swallowed (%s)" % q.get_phase()); ok(untouched(mine, eyes_of(0)) == "", "the first one's half is as it was (%s)" % untouched(mine, eyes_of(0))); ok(h.state == Human.SWIM and hunt(h).get_phase() == &"calm", "and swims about in peace"); await ticks(300); ok(d.holds(gnome.global_position) and gnome.human == g, "with the gnome")
	ok(main.ui.noted(1) != "" and main.ui.noted(0) == "", "notes on the right side"); h.puppet = { "move": Vector3(-1, 0, 0) }; await ticks(200); h.puppet = { "move": Vector3.ZERO }; b.burp(); ok(await out_again(g), "and out again"); await ticks(200); ok(Save.state.outfit2.hat == "hat_lure" and Save.state.outfit.hat != "hat_lure", "the hat goes to who earned it"); ok(eyes_of(1).air == null and eyes_of(1)["eye air"] == null and main.ui.closed(1) == 0.0, "own eyes again"); await single()


func test_deep_two_leaving_in_the_middle() -> void:
	await fresh(); var base := []
	for when in ["inside", "glimmer", "rise", "spit"]:
		await swim_at(NEAR_BY); await pair_seen(); var gnome := company("gnome", g); hunt(g)._cooldown = 0.0; hunt(g)._needs_shore = false; await swim_at(offshore(9.0), g); gnome.home(g.global_position, 0.0); gnome.follow(true); var q := hunt(g); var burped := false; var t := 0
		while String(q.get_phase()) != when and t < 60 * 120: await ticks(1); t += 1; if q.inside() and not burped and q.since > 4.0: burped = true; b.burp()
		ok(String(q.get_phase()) == when, "waits for %s (%s)" % [when, q.get_phase()]); await ticks(30); var other := g; await single(); await ticks(30); ok(Human.all.size() == 1 and not d.hunts.has(1) and not main.duo.on(), "%s: one player again" % when); ok(main.camera.cam.current and main.camera.cam.environment == null and h.state == Human.SWIM and not h.asleep, "%s: the first one plays on" % when); ok(not b.visible and main.ui.closed(1) == 0.0 and main.ui.noted(1) == "", "%s: nothing is left open" % when); ok(not other.visible and other.state == Human.WALK or other.state == Human.SWIM or not other.visible, "%s: the other has gone (%d)" % [when, other.state]); await ticks(200); ok(gnome.visible and gnome.global_position.y < 100.0, "%s: the gnome is not lost (%s)" % [when, str(gnome.global_position.snapped(Vector3.ONE))]); var n := numbers(); if base.is_empty(): base = n
		ok(n == base, "%s: nothing more and nothing less (%s, %s)" % [when, str(n), str(base)])
	await pair_seen(); ok(g.state in [Human.WALK, Human.SWIM] and g.visible and g.global_position.distance_to(h.global_position) < 3.0 and g.collision_mask & 1, "and can come back"); await single()


func test_deep_two_the_first_one_is_in_there_and_plays_alone() -> void:
	await fresh(); await pair_seen(); await inside(h); await ticks(100); ok(main.duo.on(), "one inside, one outside"); await single(); await ticks(30); ok(d.inside(h) and h.camera.cam.current and h.camera.cam.environment == b.env and b.visible, "alone in there now"); await pair_seen(); ok(await until(func() -> bool: return d.inside(g) and d.holds(g.global_position), 4.0), "whoever joins in now is in there too"); await ticks(300); ok(g.camera.cam.environment == b.env and main.ui.noted(1) != "", "with the same air")
	ok(g.state == Human.SWIM and h.state == Human.SWIM, "swimming (%d %d)" % [g.state, h.state]); b.burp(); ok(await until(func() -> bool: return h.state == Human.PREY and g.state == Human.PREY, 6.0), "one burp for both"); ok(await until(func() -> bool: return not d.away(h) and not d.away(g), 30.0), "both come out"); await ticks(260); note("%.1f m apart" % h.global_position.distance_to(g.global_position)); ok(h.global_position.distance_to(g.global_position) < 40.0 and h.global_position.y < 100.0, "near each other"); await single()


func test_deep_two_the_other_goes_down_a_drain() -> void:
	await fresh(); await pair_seen(); await inside(h); var dr := main.drains; dr.lid.global_position = dr._at_hole(0.3) + Vector3(1.4, 0, 0.3); g.put(dr._at_hole(0.3) + Vector3(0.1, 0, 0)); ok(await until(func() -> bool: return dr.inside, 8.0), "the second one falls in"); await ticks(260); ok(dr.holds(g.global_position) and d.inside(h) and d.holds(h.global_position), "the first one stays where they are"); ok(main.world.mood.we.environment == dr.env and main.duo.eyes[0].environment == b.env, "each with their own air"); ok(h.state == Human.SWIM and not h.asleep, "and swims")
	b.burp(); ok(await until(func() -> bool: return not d.away(h), 8.0), "out"); await ticks(400); ok(dr.holds(h.global_position) and h.global_position.distance_to(g.global_position) < 30.0, "and comes out of a drain (%s)" % str(h.global_position.snapped(Vector3.ONE))); ok(h.state in [Human.WALK, Human.SWIM] and h.camera.cam.environment == null, "in the same place as the other"); ok(Save.has("hat_lure"), "that counts, too"); await single(); await above()


func test_deep_two_down_a_drain_in_the_middle_of_it() -> void:
	await fresh(); await pair_seen(); await swim_at(offshore(9.0)); await swim_at(NEAR_BY, g); var q := hunt(h); ok(await until(func() -> bool: return q.get_phase() == &"rise", 24.0), "the first one is taken"); main.drains.enter(g); ok(await until(func() -> bool: return main.drains.inside, 4.0), "just when the second one goes down"); ok(await until(func() -> bool: return q.inside(), 4.0), "nobody sees an empty sea (%s)" % q.get_phase()); await ticks(300); ok(d.holds(h.global_position) and main.drains.holds(g.global_position), "each somewhere else"); q.quit(); await ticks(10); await single(); await above()


# ---- the game is closed in there ---------------------------------------------------------------------------------------------------------
func reopened() -> void:
	while not main.ready_to_play: await get_tree().process_frame
	h = main.human; main.play(); await ticks(200)


func test_deep_closing_the_game_and_starting_all_over() -> void:
	await fresh(); Save.state.pets = ["gnome"]; Save.state.company = ["gnome"]; Save.state.pet = "gnome"; Save.unlock("hat_cone"); company("gnome"); await inside(); hunt().site = offshore(9.0); await ticks(60); b.fed = 2; main._save_in = 0.0; await ticks(4); ok(Save.store(), "the game is closed in there"); var items: Array = Save.state.items.duplicate(); var up := main.get_parent()
	await get_tree().process_frame; Quality.world = null; main.free(); await get_tree().process_frame; Save.state = {}; Save.load_game(); main = (load("res://scenes/main.tscn") as PackedScene).instantiate(); up.add_child(main); await reopened()
	note("starts again at %s" % str(h.global_position.snapped(Vector3.ONE * 0.1))); ok(h.state == Human.WALK and h.is_on_floor() and h.global_position.y < 100.0 and Vector2(h.global_position.x - 76.0, h.global_position.z - 12.0).length() < 30.0, "and starts on the beach"); ok(not d.away(h) and not b.visible and b.fed == 0 and h.camera.cam.environment == null, "with nothing left of it"); ok(Save.state.items == items and Save.state.company == ["gnome"] and main.pet.following, "and everything that was there before"); ok(not Save.state.missions.has("deep_end") and Save.state.areas.has("belly"), "it has been there, but not got out")
	await swim_at(offshore(9.0)); hunt()._cooldown = 0.0; ok(await until(func() -> bool: return hunt().inside(), 40.0), "swallowed again"); await ticks(200); var old := main.get_instance_id(); main.start_over(); await ticks(10); ok(not is_instance_id_valid(old), "starting all over from in there ends that world"); main = get_tree().root.get_node("Main"); await reopened()
	ok(h.is_on_floor() and h.global_position.distance_to(Vector3(Main.START_AT.x, h.global_position.y, Main.START_AT.z)) < 3.0 and not d.away(h) and h.camera.cam.environment == null, "and begins on the lawn"); ok(Save.state.items.size() == Save.START.size() and Save.state.areas.has("belly") == false and Save.state.letters.is_empty(), "as if nothing had happened"); ok(d.letters.bottles.size() == 6 and b.baby.here(), "and everybody is where they were")
