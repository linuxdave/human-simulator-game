extends "res://tests/v26/crash.gd"
## Nothing that happens for the first time may make the picture stand still: a dent, steam and flames, the big puff, stars round a head, leaves, a helicopter that comes to pieces, and what Otto's friends do in their shops.
## FirstSight gets all of it ready while the game is loading. Here each of it happens once, really played, and this looks how long the longest picture took, and whether the engine still had to work out how something is drawn.
## It needs a picture, and only the first game on a computer is a hard one: take a user folder without shader_cache, or with the one of an older version.
##   Godot --windowed --resolution 1280x720 --fixed-fps 60 --path . res://tests/v26/first_use.tscn -- --test-save --only first_
var _last := 0
var _longest := 0.0


## --like-windows: the way up to the size of the screen that the PC takes, also on a Mac.
func _ready() -> void:
	if OS.get_cmdline_user_args().has("--like-windows"): Quality.pretend = { "driver": "vulkan", "metalfx": false }
	super()
func _process(_dt: float) -> void: var was := _last; _last = Time.get_ticks_usec(); _longest = maxf(_longest, (_last - was) / 1000.0 if was else 0.0)
## How many surfaces the engine has worked out so far, and how many recipes it has kept on the disk.
func made() -> int: var r := RenderingServer; return r.get_rendering_info(r.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH) + r.get_rendering_info(r.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE) + r.get_rendering_info(r.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)
func kept() -> int:
	var n := 0; const AT := "user://shader_cache"; if not DirAccess.dir_exists_absolute(AT): return 0
	for a in DirAccess.get_directories_at(AT): for b in DirAccess.get_directories_at(AT.path_join(a)): n += DirAccess.get_files_at(AT.path_join(a).path_join(b)).size()
	return n
## Does it, and tells what that cost.
func for_once(what: String, f: Callable) -> void:
	await ticks(40); var had := made(); var files := kept(); await ticks(4); _longest = 0.0; await f.call(); await ticks(40); var long := _longest; var late := made() - had; var fresh := kept() - files
	note("%s %.0f ms%s;" % [what, long, "" if late + fresh == 0 else ", %d surfaces and %d recipes only now" % [late, fresh]]); ok(late == 0 and fresh == 0, "%s: everything was ready" % what)
func pictures() -> bool: return DisplayServer.get_name() != "headless"


func test_first_dent() -> void:
	if not pictures(): note("(needs a picture)"); return
	quiet(); var c := await car(h, on(20.0)); var b := wall(on(58.0)); note("(%d recipes on the disk)" % kept())
	await for_once("the first dent", func() -> void: await run(c, h, on(20.0))); ok(c.harm > 0.1, "a dent: %.2f" % c.harm)
	await for_once("steam, smoke and flames", func() -> void: for i in 8: if c.harm < 1.0: await run(c, h, on(20.0)))
	ok(c.harm >= 1.0, "it whistles"); var before := MuseBurst.count; await for_once("the burst", func() -> void: await until(func() -> bool: return MuseBurst.count > before, 900); await ticks(60)); ok(MuseBurst.count > before, "it burst")
	await for_once("flying, and stars", func() -> void: await until(func() -> bool: return not h.out(), 1600)); ok(h.state == Human.WALK, "and they stand again"); b.queue_free(); gone(c); await ticks(5); h.puppet = {}


func test_first_leaves() -> void:
	if not pictures(): note("(needs a picture)"); return
	quiet(); var c := await car(h, on(20.0)); var from := beside("tree", 11.0); if not ok(from != Transform3D(), "a free way to a tree"): return
	await for_once("into a tree", func() -> void: await run(c, h, from, 500); await ticks(120)); ok(MuseBurst.shaken.is_finite(), "it shakes"); gone(c); await ticks(5); h.puppet = {}


func test_first_wreck() -> void:
	if not pictures(): note("(needs a picture)"); return
	quiet(); var c := heli(0); await aboard(h, c); var f := -way_.basis.z; await up(c, on(4.0).origin + Vector3.UP * 17.0, f * 37.0 + Vector3.DOWN * 13.0); var before := MuseBurst.count; h.puppet = { "move": f, "flop": 1 }
	await for_once("a helicopter comes to pieces", func() -> void: await until(func() -> bool: return MuseBurst.count > before, 1200); await ticks(120)); ok(c.phase == Phase.CRASHED and MuseBurst.count > before, "whoomp"); var hulk := c.wreck
	await for_once("and fades away", func() -> void: if is_instance_valid(hulk): MuseHeliWreck.fade(hulk._look, 0.0, 1.0, 1.0); await ticks(150)); await until(func() -> bool: return not h.out(), 1600); if is_instance_valid(hulk): hulk.queue_free()
	c.respawn(); await ticks(30); h.puppet = {}


func test_first_shops() -> void:
	if not pictures(): note("(needs a picture)"); return
	main.muse_city.get_node("CityStreetDetail").process_mode = Node.PROCESS_MODE_INHERIT		# the crashes have sent it to sleep, and the shops with it
	var fun: NibbleFun = main.muse_city.fun; var them: FriendShops = fun.friends; h.puppet = { "move": Vector3.ZERO }; for c: MuseRoadCar in them.all_cars(): if c.harm > 0.0: c.mend()		# or else the robot would rather mend that one
	var go_in := func(id: String) -> void: var r: NibbleShops.Room = them.rooms[id]; h.put(r.global_transform * Vector3(0.0, 0.10, 2.4), r.global_rotation.y + PI); await until(func() -> bool: return r.look != null, 900); var s: Array = them.facts[id].stand; h.put(r.global_transform * Vector3(float(s[0]) * 0.6, 0.10, float(s[1]) + 1.35), r.global_rotation.y + PI); await ticks(60)
	var sour: RoleSour = them.roles.otto; var hat: RoleHat = them.roles.ciaran; var bot: RoleRobot = them.roles.ottobot; var did := [false]
	await for_once("the sweet shop", go_in.bind("otto"))
	for i in 3: await for_once("sour drop %d" % (i + 1), func() -> void: them.begin(h, "otto"); did[0] = await until(func() -> bool: return sour.left[0][i] > 0.0, 600); await ticks(120)); ok(did[0], "sour, %d" % (i + 1))
	await for_once("the hat shop", go_in.bind("ciaran"))
	for what: String in ["doves", "silk", "soap", "burp"]:
		await for_once(what, func() -> void: await until(func() -> bool: return hat._left <= 0.0, 900); hat.tricks = 0; hat.bag.assign([what]); them.begin(h, "ciaran"); did[0] = await until(func() -> bool: return hat.last == what and hat._left < float(RoleHat.LASTS[what]), 300); await ticks(150)); ok(did[0], what)
	await for_once("the robots", go_in.bind("ottobot")); await for_once("a dance", func() -> void: them.begin(h, "ottobot"); await ticks(180)); ok(bot._dancing.size() == 1, "they dance"); await until(func() -> bool: return not bot.going(), 2400); var asks := bot.ask(h)
	await for_once("the cable", func() -> void: them.begin(h, "ottobot"); did[0] = await until(func() -> bool: return bot.charged[0] > 0.0, 700); await ticks(60)); ok(did[0], "charged: '%s'" % asks)
	for id: String in ["dax", "roland", "turtle"]: await for_once("at %s's" % FriendRoster.called(id), go_in.bind(id))
	h.puppet = {}
