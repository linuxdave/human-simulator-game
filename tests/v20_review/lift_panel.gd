extends "res://tests/v20_review/base.gd"
## The natural way to call a lift that is upstairs: walk up to the lit "LIFT" panel, press Use, wait. --stop metres short of the panel
func _ready() -> void:
	await boot("PANEL"); var p := main.human; var e: MuseElevator = lifts()[int(arg("--lift", "11"))]; var stop := float(arg("--stop", "0.8"))
	say("panel/label position minus shaft centre", e.global_position - e._ground); say("cabin footprint", "3.3 x 3.1 m, so its front edge is 1.55 m from the shaft centre")
	await until(func() -> bool: return e.phase == MuseElevator.Phase.CLOSED, 1500); main.duo.start(); e._request(main.duo.guest, true); await until(func() -> bool: return e.at_roof and e.phase == MuseElevator.Phase.CLOSED, 6000)
	await place(p, e._ground + Vector3(0.0, 0.3, 7.0)); say("prompt first appears", "'%s' at %.1f m from the panel" % [offer(p), p.global_position.distance_to(e.global_position)])
	var left := await walk(p, e.global_position, 600, false, stop); say("walked towards the panel", "stopped %.2f m from it, y %.2f, prompt '%s'" % [left, p.global_position.y, offer(p)]); press_use(p)
	await until(func() -> bool: return not e.at_roof and e.phase == MuseElevator.Phase.OPEN, 6000); await ticks(60)
	expect(p.global_position.y > e._ground.y - 0.3, "calling the lift from %.1f m in front of its panel is safe" % left, "player y %.2f, street %.2f" % [p.global_position.y, e._ground.y]); done()
