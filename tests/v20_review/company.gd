extends "res://tests/v20_review/base.gd"
## Companions, prompts and menus while riding.
func _ready() -> void:
	await boot("COMPANY"); var p := main.human; for id: String in Data.pets:
		if not Save.state.pets.has(id): Save.state.pets.append(id)
	for id: String in Data.pets:
		if not main.pets.has(id): main._bring(id, p.global_position)
	for id: String in main.pets: main.company(id, true)
	await ticks(60); var follow := main.pets.values().filter(func(q: Pet) -> bool: return q.following); say("companions", follow.size()); var car: MuseRoadCar = parked()[2]; await board_car(p, car); p.puppet = {"drive": Vector2(0, -1)}; await ticks(200)
	var spots := follow.map(func(q: Pet) -> Vector3: return (car.global_transform.affine_inverse() * q.global_position).snapped(Vector3.ONE * 0.01)); say("companions in the car, in car coordinates", spots); var same := 0
	for i in spots.size(): for j in i: if (spots[i] as Vector3).distance_to(spots[j]) < 0.15: same += 1
	expect(same == 0, "companions do not sit inside each other in the car", "%d overlapping pairs of %d" % [same, spots.size() * (spots.size() - 1) / 2])
	# wardrobe while driving
	var v := car.speed; var at := car.global_position; p.puppet = {}; Input.action_press("forward"); await ticks(20); Input.action_press("wardrobe"); await ticks(6); Input.action_release("wardrobe"); await ticks(114); say("wardrobe key pressed while driving", "wardrobe opened: %s" % [main.ui.menu != null]); say("meanwhile", "paused %s, car speed %.1f -> %.1f, moved %.0f m meanwhile, driver visible %s" % [get_tree().paused, v, car.speed, car.global_position.distance_to(at), p.rig.visible]); expect(main.ui.menu == null or p.rig.visible or get_tree().paused, "the wardrobe does not open over a driving car with nobody to dress", "the model is hidden while seated in the car"); Input.action_release("forward"); main.ui.close(); done()
