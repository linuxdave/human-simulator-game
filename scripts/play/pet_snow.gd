class_name PetSnow extends Pet
## Melvin, who was built. He hops, has opinions, and gets smaller where it is warm.

const THREE := [0.30, 0.215, 0.155]
var size := 1.0
var _say_in := 6.0
var _word: Label3D
var _said := 0.0
var _roofed := false


func _build() -> void:
	model = Node3D.new(); add_child(model); var f := Snowman.figure(THREE); model.add_child(f); f.rotation.y = 0.0; _word = Beast.label(); add_child(_word)
func use_text() -> String: return "Pat the snowman"
func _draught() -> float: return 0.55


## Under a roof it is warm, and so it is wherever no snow lies.
func warm() -> bool: return _roofed or not Winter.now.lies(global_position, 1.6)


func _physics_process(dt: float) -> void:
	super(dt); if Engine.get_physics_frames() % 30 == 0: _roofed = not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.8, global_position + Vector3.UP * 13.0, 1)).is_empty()
	size = move_toward(size, 0.42 if warm() else 1.0, dt * (0.02 if warm() else 0.10)); model.scale *= size
	_word.position.y = 1.55 * size + 0.15; _said = maxf(_said - dt, 0.0); _word.modulate.a = clampf(_said, 0.0, 1.0); _word.outline_modulate.a = _word.modulate.a; if not following or not visible: return
	_say_in -= dt; if _say_in > 0.0: return
	_say_in = randf_range(14.0, 34.0); var d: Dictionary = Data.pets[id]; var a: Array = d.warm if warm() else d.say; _word.text = a[randi() % a.size()]; _said = 3.6
