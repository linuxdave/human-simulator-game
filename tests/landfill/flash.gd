extends "res://tests/world_polish/flash.gd"
## The same measurement as for the giants (see there; the window stays grey), for whatever bursts, burns and bounces on the landfill.
##   --what show | burp | bag | throne | fire | gate | flume | cinema | dragon   --mood night   --two   --out <folder>
var land: Landfill


func _begin() -> void:
	land = main.landfill; if arg("--mood", ""): Save.state.settings.mood = arg("--mood", "morning"); main.world.mood.apply(arg("--mood", "morning")); await ticks(30)
func _put(at: Vector3, to: Vector3, beside := Vector3(1.6, 0, 0.6)) -> void:
	for h: Human in Human.all: h.put(at + beside * h.player); still(h); h.last_safe = at
	await ticks(40); _eye(to); measuring = true; for i in 60: _eye(to); await get_tree().process_frame
func _eye(to: Vector3) -> void:
	for who in rooms.size(): var r: CameraRig = main.camera if who == 0 else main.duo.rig; var h: Human = main.human if who == 0 else main.duo.guest; var d := to - h.global_position; r.yaw = atan2(-d.x, -d.z); r.pitch = clampf(atan2(d.y - 1.6, Vector2(d.x, d.z).length()), -0.9, 0.6); r._idle = 0.0
func _film(name_: String, secs: float, to: Vector3) -> void: stage = name_; for i in int(secs * 60.0): _eye(to); await _frame()


## Everything that can blow its top does so, seen from where one stands when one has fed the Muncher.
func _show() -> void: await _begin(); var hop := land.works.spot("hopper"); await _put(hop * Vector3(0, 0.2, 6.5), hop.origin + Vector3.UP * 2.4); await _film("before", 1.0, hop.origin + Vector3.UP * 2.4); land.muncher.show_(); expect(land.muncher.shows == 1, "the show runs"); await _film("show", 8.5, hop.origin + Vector3.UP * 2.4)
## Poops one after the other into the mouth, which burps every time.
func _feeding() -> void:
	await _begin(); var hop := land.works.spot("hopper"); await _put(hop * Vector3(0, 0.2, 4.0), hop.origin + Vector3.UP * 1.5)
	for i in 6: var p: Prop = land.loose.spare(false, 0.0); if p: land.loose.appear(p, hop * Vector3(0, 3.0, 0), Vector3.DOWN)
	await _film("feeding", 9.0, hop.origin + Vector3.UP * 1.5)
func _burp() -> void: await _begin(); var q: Dictionary = land.toys._holes[0]; var o: Vector3 = (q.home as Transform3D).origin; await _put(o + Vector3(-0.2, 0.2, 0), o + Vector3(8, 1.6, 0), Vector3(2.6, 0, 0)); await _film("burps", 12.0, o + Vector3(8, 1.6, 0))
func _bag() -> void: await _begin(); var o := land.works.spot("gas_bag").origin; await _put(o + Vector3(0, 9, 0), o + Vector3(12, 5, 4), Vector3(1.2, 0, 0)); await _film("bounces", 9.0, o + Vector3(12, 5, 4))
func _throne() -> void:
	await _begin(); var th := land.works.spot("throne"); await _put(th * Vector3(0, 0.9, 2.2), th.origin + Vector3.UP * 1.4, Vector3(1.4, 0, 1.0)); stage = "flight"; press_use(main.human); await ticks(2)
	expect(land.toys.flying(main.human), "one flies"); for i in 600: await _frame()
func _fire() -> void: await _begin(); var p: Array = land.works.plan.at.vent[0]; var o := DumpWorks.place(p) * Vector3(0, 2.0, 0); var at := main._floor(o.x + 3.0, o.z); await _put(at + Vector3.UP * 0.1, o); await _film("flame", 8.0, o)
func _gate() -> void: await _begin(); await _put(Vector3(-400, 3.6, -236), Vector3(-400, 5, -190)); await _film("looking in", 6.0, Vector3(-400, 5, -190))
## Down the flume, both of them, ducks and all; and what the cinema shows.
func _flume() -> void:
	await _begin(); var e := land.works.spot("eggs"); await _put(e * Vector3(2.4, 13.7, 8.1), e * Vector3(9, 14.5, 8.1), e.basis.x * -1.3); stage = "ride"; var way := e.basis.x; var rode := [0, 0]
	for i in 760:
		for h: Human in Human.all:
			h.puppet = {"move": way} if h.state == Human.WALK and i < 200 and rode[h.player] == 0 else {"move": Vector3.ZERO}
			if h.state == Human.SLIDE: rode[h.player] += 1; if flag("--wild"): h.puppet = {"move": h.slide._mix(h.slide.side, h.slide.s) * (1.0 if i % 64 < 32 else -1.0), "run": 1}
		await _frame()
	for h: Human in Human.all: expect(rode[h.player] > 300, "player %d rode all the way down" % (h.player + 1), "%.1f s" % (rode[h.player] / 60.0))
func _cinema() -> void: await _begin(); var c := land.works.spot("pile_cinema"); await _put(c * Vector3(0, 0.3, 2.0), c * Vector3(0, 1.3, 0)); await _film("before", 1.0, c * Vector3(0, 1.3, 0)); land.fun.film(main.human); await _film("film", 8.0, c * Vector3(0, 1.3, 0))
func _dragon() -> void: await _begin(); var o := land.fun.plinth(6, 5.3, 1.3); await _put(land.fun.plinth(6, 3.2, 0.3), o); land.fun.taste(main.human, 6); stage = "hot"; for i in 300: await _frame()		# as on the throne: whoever flies does not keep staring at one point
