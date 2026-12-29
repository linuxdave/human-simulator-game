extends "res://tests/run_tests.gd"
## The Unplace, by going there and coming back. No picture is needed.
##   Godot --headless --fixed-fps 60 --path . res://tests/v25/core.tscn -- --test-save --only unplace

func test_unplace_in_and_out() -> void:
	var u := main.unplace; await put(96, 50); ok(not u.place.visible, "it costs nothing while nobody is there"); var sees := h.camera.cam.cull_mask; ok(sees & Unplace.OWN == 0, "nobody sees it from outside")
	h.put(Unplace.AT + Vector3(0, 1.0, 0)); ok(u.inside(h) and u.place.visible and h.camera.cam.environment == u.env, "in there, with its own air"); await ticks(20)
	h.put(main._on_ground(Main.START_AT.x, Main.START_AT.z)); ok(not u.place.visible and h.camera.cam.environment == null and h.camera.cam.cull_mask == sees and h.camera.cam.far == 3000.0, "out again, and everything is as it was"); await ticks(20)
	ok(u._lit.is_empty(), "nobody has kept the light of the other place on")
