extends Node
## Local test scene, uses --test-save and separate --user-data-dir via project setting.
var main: Main
var tests := 0
var failures := 0

func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--test-save"):
		get_tree().quit(2)
		return
	# Assert isolated dev config to avoid even the ordinary project's test saves.
	if ProjectSettings.get_setting("application/config/custom_user_dir_name") != "HumanSimulatorNpcDevelopment":
		# On canonical integrated runs use a unique QA folder in user:// too.
		Save.folder = "user://friend-visit-qa"
	Save.state = Save.fresh()
	Save.state.settings.snow = "off"
	Save.state.settings.mood = "morning"
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	while not main.ready_to_play: await get_tree().process_frame
	main.play()
	await ticks(6)
	var f: FriendVisitors = main.world.get_node("FriendVisitors")
	check(f.visitors.size() == 2,"two named friendly visitors spawn")
	var a: FriendKeeper = f.visitors[0]
	var b: FriendKeeper = f.visitors[1]
	check(a.id == "ciaran" and b.id == "dax" and a._tag.text == FriendRoster.called("ciaran") and b._tag.text == FriendRoster.called("dax"), "their names, and nothing but their first names, come from the one list")
	check(a.is_in_group("usable") and b.is_in_group("usable"),"native interaction group")
	check(not a.is_in_group("people") and not b.is_in_group("people"),"not adult chaos targets")
	check(FriendRoster.safe(a) and FriendRoster.safe(b), "guests of honour")
	var stood := a.global_position; a.bowl(Vector3(12, 6, 0)); a.become("as_goat"); await ticks(60); check(a.global_position.distance_to(stood) < 0.02 and a.state == Person.BUSY, "nothing knocks them over, and nobody makes an animal of them")
	check(FriendKeeper.has_body("ciaran") and FriendKeeper.has_body("dax") and a.face != null and b.face != null, "they have the same bodies and faces as in the city")
	check(a.global_position.y > main.world.terrain.sea and b.global_position.y > main.world.terrain.sea,"both above sea level")
	check(not Save.state.missions.has(FriendVisitors.ID),"quest not auto-completed on spawn")
	var owned: Array = Save.state.items.duplicate()
	var pets: Array = Save.state.pets.duplicate()
	var p: Human = main.human
	check(not a.can_use(p),"can't greet at arbitrary distance")
	await place(p,a)
	check(p.is_on_floor() and p.global_position.distance_to(a.global_position) < 2.35,"P1 reaches the first at ground level")
	check(a.can_use(p),"P1 can greet")
	main._find_use()
	check(main._offer(p)[0] == a and String(main._offer(p)[1]).contains(FriendRoster.called("ciaran")),"P1 actual interaction offer")
	main.use(p)
	check(Save.state.areas.has("friend_hello:kieran"),"P1 greeting persisted")
	check(Save.state.missions.get(FriendVisitors.ID,{}).get("count",0)==1,"mission first visit count")
	await ticks(4); check(a._said > 0 and a._say.text != "" and not a._tag.visible,"friendly greeting visible: " + a._say.text)
	check(not a.can_use(p),"P1 dialogue cooldown")
	# P2 joining the same friend must not duplicate shared progress.
	main.duo.start()
	await ticks(30)
	var p2: Human = main.duo.human(1)
	await place(p2,a)
	check(p2.is_on_floor() and a.can_use(p2),"P2 can independently greet")
	main._find_use()
	check(main._offer(p2)[0] == a,"P2 native use offer")
	main.use(p2)
	check(Save.state.missions[FriendVisitors.ID].count == 1,"repeated visit doesn't double count")
	# A swallowed, driving, or swimming human cannot start dialogue.
	var old := p2.state
	p2.state = Human.PREY
	check(not b.can_use(p2),"swallowed players cannot greet")
	p2.state = old
	await place(p2,b)
	check(p2.is_on_floor() and b.can_use(p2),"P2 reaches the other one on the farm")
	main._find_use()
	check(main._offer(p2)[0]==b,"P2 separate location actual use offer")
	check(not b.can_use(p),"P1 remains too far from Dax")
	main.use(p2)
	check(Save.state.missions[FriendVisitors.ID].done and Save.state.missions[FriendVisitors.ID].count == 2,"cooperative mission completes once")
	check(Save.state.items == owned and Save.state.pets == pets,"no playable characters, wardrobe items or pets unlocked")
	check(Save.state.home.given.count(FriendVisitors.ID)==1 and main.house.plan.gifts.get(FriendVisitors.ID)=="lunch","cooperative greeting sends one picnic prop to the house")
	check(Save.store(),"write visit progress")
	Save.load_game()
	check(Save.state.areas.has("friend_hello:kieran") and Save.state.areas.has("friend_hello:dax") and Save.state.missions[FriendVisitors.ID].done,"save reload retains visits")
	main.duo.stop()
	check(main.world.get_node("FriendVisitors").visitors.size()==2,"NPCs remain when P2 leaves")
	await place(main.human,a); for i in 260: await ticks(1); if a.can_use(main.human): break
	main._find_use(); main.use(main.human); check(a.words.again.any(func(t: String) -> bool: return a._say.text == FriendKeeper.named(t)), "whoever has been greeted before says something new: " + a._say.text)
	check(not a.licked(main.human) and a._say.text != "", "whoever licks one of them gets an answer: " + a._say.text)
	check(a.global_position.distance_to(b.global_position)>100,"two distinct locations")
	for friend in f.visitors:
		var q := friend.global_position
		check(not (q.x >= -155 and q.x <= -35 and q.z >= 85 and q.z <= 205), "outside nighttime forest guardian sector + 30m buffer")
		check(not (q.x >= 162 and q.x <= 334 and q.z >= -173 and q.z <= -48), "outside proposed ocean monster sector + 30m buffer")
	print("FRIEND_VISITS: %d/%d checks passed" % [tests-failures,tests])
	main.queue_free()
	await ticks(3)
	get_tree().quit(1 if failures else 0)

func ticks(n: int) -> void:
	for i in n: await get_tree().physics_frame

func place(p: Human, f: FriendKeeper) -> void:
	var at := f.global_position + Vector3(0.72,0.0,0.0)
	p.put(main._floor(at.x,at.z) + Vector3.UP*0.08, -PI/2)
	p.puppet = {"move": Vector3.ZERO}
	await ticks(30)

func check(ok: bool, what: String) -> void:
	tests += 1
	if not ok: failures += 1
	print("PASS " if ok else "FAIL ",what)
