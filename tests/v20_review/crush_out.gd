extends "res://tests/v20_review/base.gd"
## After being pressed into the ground: does the Use button get the player out? --stop metres in front of the panel (negative = behind it)
func _ready() -> void:
	await boot("CRUSHOUT"); var p := main.human; var e: MuseElevator = lifts()[11]; var stop := float(arg("--stop", "1.0"))
	await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 1500); e._request(p, true); await until(func() -> bool: return e.at_roof and e.phase == MuseElevator.Phase.CLOSED, 6000)
	await place(p, e._ground + Vector3(0, 0.3, 5.0)); await walk(p, e._ground + Vector3(0.3, 0, stop), 600, false, 0.12); var ask := offer(p); press_use(p); await until(func() -> bool: return not e.at_roof and e.phase == MuseElevator.Phase.OPEN, 6000); await ticks(60)
	var stuck := p.global_position.y < e._ground.y - 0.3; say("called with '%s' from %.1f m in front of the panel" % [ask, stop], "pressed into the ground: %s; prompt now '%s'" % [stuck, offer(p)]); if not stuck: done(); return
	await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 1200); say("doors shut again, prompt", "'%s'" % offer(p)); var n := 0
	while p.city_lift == null and n < 6: press_use(p); n += 1; await ticks(150)
	expect(p.city_lift == e, "pressing Use gets the player out", "%d presses" % n)
	if p.city_lift: await until(func() -> bool: return p.city_lift == null, 6000); await ticks(30); say("ends", "%s state %d" % [p.global_position, p.state])
	done()
