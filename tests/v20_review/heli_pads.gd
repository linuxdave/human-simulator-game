extends "res://tests/v20_review/base.gd"
## Come down on every tower pad with the real helicopter: does it land and is the pad recognised?
func _ready() -> void:
	await boot("HELIPADS"); var p := main.human; var h: MuseHelicopter = main.muse_city.helis[1]; var got := []; h.landed_on_pad.connect(func(n: Variant, _a: Variant) -> void: got.append(str(n))); await place(p, h.global_position + Vector3(2.4, 0.6, 0.0)); press_use(p); await ticks(30); say("aboard", p.helicopter == h)
	for d: Dictionary in main.muse_city.gen.helipads:
		if not String(d.name).begins_with("Tower"): continue
		if p.helicopter == null: p.put(h.global_position + Vector3(2.4, 0.6, 0.0)); still(p); await ticks(40); press_use(p); await ticks(30)
		p.puppet = {"jump": 1}
		await until(func() -> bool: return h.phase == MuseHelicopter.Phase.AIRBORNE, 900)
		h.global_position = (d.pos as Vector3) + Vector3(0, 7.0, 0); h.set("velocity", Vector3.ZERO); h.reset_physics_interpolation(); got.clear(); p.puppet = {"flop": 1}; var ok := await until(func() -> bool: return got.size() > 0 or h.phase == MuseHelicopter.Phase.PARKED, 900)
		say(d.name, "landed %s as %s, phase %s, %.1f m from the pad centre, %.2f m above it" % [ok, got, MuseHelicopter.Phase.keys()[h.phase], Vector2(h.global_position.x - d.pos.x, h.global_position.z - d.pos.z).length(), h.global_position.y - d.pos.y])
	done()
