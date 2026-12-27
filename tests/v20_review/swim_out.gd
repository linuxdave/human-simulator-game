extends "res://tests/v20_review/base.gd"
## Somebody who fell off the quay gives up climbing and swims for the nearest beach. What does the sea do with him, and where does he end up?
func _ready() -> void:
	await boot("SWIM"); Save.state.settings.deep = arg("--deep", "awake"); var p := main.human; var c := MuseCityConfig.CENTER; var toasts := []; Bus.toast.connect(func(t: String, _i: String) -> void: toasts.append(t))
	p.put(Vector3(c.x + 225.0, 0.2, c.z + 196.0 + 8.0), 0.0); still(p); await until(func() -> bool: return p.state == Human.SWIM, 600); say("in the water off the south quay, by the bridge", "state %d at %s; sea creature %s" % [p.state, p.global_position.snapped(Vector3.ONE * 0.1), Save.state.settings.deep]); var start := p.global_position
	var goal := Main.START_AT; if flag("--west"): goal = Vector3(c.x - 900.0, 0, c.z); if flag("--south"): goal = Vector3(c.x, 0, c.z + 900.0); if flag("--north"): goal = Vector3(c.x, 0, c.z - 900.0)
	if flag("--west"): p.put(Vector3(c.x - 236.0, 0.2, c.z), 0.0)
	if flag("--south"): p.put(Vector3(c.x, 0.2, c.z + 204.0), 0.0)
	if flag("--north"): p.put(Vector3(c.x, 0.2, c.z - 204.0), 0.0)
	if flag("--west") or flag("--south") or flag("--north"): still(p); await until(func() -> bool: return p.state == Human.SWIM, 600); start = p.global_position; say("start", start.snapped(Vector3.ONE * 0.1))
	var last := p.state; var events := []; var t := 0; var limit := int(arg("--seconds", "240")) * 120
	while t < limit:
		var d := goal - p.global_position; d.y = 0.0; if d.length() < 6.0: break
		p.puppet = {"move": d.normalized(), "run": 1}; await get_tree().physics_frame; t += 1
		var h: Hunt = main.deep.hunt(p); var now := "%d%s" % [p.state, " away" if h and h.away() else " noticed" if h and h.noticed() else ""]
		if events.is_empty() or events[-1].s != now: events.append({"s": now, "t": snappedf(t / 120.0, 0.1), "at": p.global_position.snapped(Vector3.ONE)})
		if p.state == Human.WALK and p.is_on_floor() and p.global_position.y > 0.3 and p.global_position.distance_to(start) > 20.0: break
	var wet: Dictionary = main.deep.water(p.global_position); say("the water here", "%s; room for the creature %s; %.0f m outside home waters; surface %.2f" % [wet, main.deep.room_for_it(p), Deep.beyond(p.global_position), main.world.terrain.sea])
	say("what happened", events.slice(0, 14)); say("toasts", toasts); say("after %.0f s" % (t / 120.0), "state %d at %s, %.0f m from the quay he fell off" % [p.state, p.global_position.snapped(Vector3.ONE * 0.1), p.global_position.distance_to(start)]); done()
