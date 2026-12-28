extends "res://tests/v20_review/base.gd"
## Geometry facts read from the running city: nothing here is guessed from source.
func _ready() -> void:
	await boot("FACTS")
	var c := MuseCityConfig.CENTER; var gen := main.muse_city.gen
	say("stats", gen.stats); say("usable nodes", get_tree().get_nodes_in_group("usable").size()); say("nodes in city", main.muse_city.find_children("*", "", true, false).size())
	for e: MuseElevator in lifts():
		var space := main.get_world_3d().direct_space_state
		var q := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = Vector3(3.3, 2.4, 3.1); q.shape = b; q.transform = Transform3D(Basis(Vector3.UP, e.yaw), e._ground + Vector3.UP * 1.45); q.collision_mask = 1; q.exclude = [e.cabin.get_rid()]
		var hits := space.intersect_shape(q, 8).map(func(r: Dictionary) -> String: return "%s/%s" % [r.collider.get_parent().name, r.collider.name])
		say("lift " + e.building_name, "ground %s top %.1f roof_exit %s roof %s cabin->roof_exit %.1f m ride %.0f m street overlaps %s" % [e._ground, e._top.y, e._roof_exit, e.roof_pos, Vector2(e._top.x - e._roof_exit.x, e._top.z - e._roof_exit.z).length(), e._top.y - e._ground.y, hits])
	for car: MuseRoadCar in main.muse_city.traffic.cars: say("car", "%s ai=%s at %s yaw %.0f" % [car.name, car.ai, car.global_position, rad_to_deg(car.rotation.y)])
	for b in gen.get_children():
		if String(b.name).begins_with("B") and "_" in String(b.name): say("building", "%s %s" % [b.name, b.position])
	for h: MuseHelicopter in main.muse_city.helis: say("heli", "%s %s" % [h.name, h.global_position])
	for p: Dictionary in gen.helipads: say("pad", p)
	say("spots", gen.scavenger_spots)
	done()
