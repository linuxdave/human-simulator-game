class_name FriendVisit extends Node3D
## A non-physical, non-playable visitor. Unlike townspeople, friends aren't
## licked, thrown, driven into, changed into animals, or chased by creatures.
## Only a first name and fictional wardrobe palette are stored here.
var profile: Dictionary
var visitor: String
var marker: Label3D
var line: Label3D
var model: Node3D
var arm: Node3D
var target: Human
var home_yaw: float
var quiet: Dictionary = {}
var speak_left := 0.0
var phase := 0.0
var visited := false
signal greeted(visitor_id: String, who: Human)

func setup(p: Dictionary) -> void:
	profile = p
	visitor = String(p.id)
	name = "Friend_" + visitor
	home_yaw = deg_to_rad(float(p.yaw))
	rotation.y = home_yaw
	if p.has("model") and ResourceLoader.exists(p.model):
		model = (load(p.model) as PackedScene).instantiate() as Node3D
		add_child(model)
	else:
		_make_model()
	marker = _label(String(p.name), 45, 0.0035, 9.0)
	marker.position.y = 2.09
	line = _label("", 40, 0.0034, 16.0)
	line.position.y = 2.13
	line.visible = false
	add_to_group("usable")
	add_to_group("friend_visitors")

func _label(words: String, size: int, px: float, far: float) -> Label3D:
	var l := Label3D.new()
	l.set_meta("for", "speech")		# who they are, and what they say
	l.text = words
	l.font = load("res://assets/ui/fredoka.woff2")
	l.font_size = size
	l.outline_size = 13
	l.outline_modulate = Color(0.08, 0.10, 0.19, 1)
	l.modulate = Color(1.0, 0.95, 0.80)
	l.pixel_size = px
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.width = 670
	l.visibility_range_end = far
	add_child(l)
	return l

func can_use(h: Human) -> bool:
	return is_instance_valid(h) and h.state == Human.WALK and h.playing() and h.global_position.distance_to(global_position) < 2.35 and float(quiet.get(h.player, 0.0)) <= 0

func use_text() -> String:
	return "Say hello to " + String(profile.name)

func use(h: Human) -> void:
	if not can_use(h): return
	quiet[h.player] = 2.0
	target = h
	speak_left = 4.5
	line.text = String(profile.again if visited else profile.hello)
	line.visible = true
	greeted.emit(visitor, h)
	visited = true

func _process(dt: float) -> void:
	phase += dt
	for player in quiet.keys():
		quiet[player] = maxf(0.0, float(quiet[player]) - dt)
	speak_left = maxf(0.0, speak_left - dt)
	line.visible = speak_left > 0.0
	marker.visible = not line.visible
	if not is_instance_valid(target) or speak_left <= 0:
		target = null
		rotation.y = lerp_angle(rotation.y, home_yaw, minf(1.0, dt * 3.5))
	else:
		var v := target.global_position - global_position
		if v.length_squared() > 0.05:
			rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), minf(1.0, dt * 7.0))
	model.position.y = sin(phase * 2.1) * 0.006
	if is_instance_valid(arm):
		arm.rotation.z = lerpf(arm.rotation.z, -0.22 if speak_left <= 0 else -2.30 + sin(phase * 12.0) * 0.26, minf(1.0, dt * 12.0))
		arm.rotation.x = sin(phase * 1.65) * 0.025

func _mat(c: Color, rough := 0.65) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _shape(parent: Node3D, mesh: Mesh, at: Vector3, dims: Vector3, material: Material, twist := 0.0) -> MeshInstance3D:
	var g := MeshInstance3D.new()
	g.mesh = mesh
	g.material_override = material
	g.position = at
	g.scale = dims
	g.rotation.z = twist
	g.visibility_range_end = 55.0
	g.visibility_range_end_margin = 9.0
	parent.add_child(g)
	return g

func _sphere(parent: Node3D, at: Vector3, dims: Vector3, material: Material, twist := 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 28
	m.rings = 14
	return _shape(parent, m, at, dims, material, twist)

func _capsule(parent: Node3D, at: Vector3, dims: Vector3, material: Material, twist := 0.0) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = 0.19
	m.height = 0.7
	m.radial_segments = 24
	m.rings = 12
	return _shape(parent, m, at, dims, material, twist)

## Deliberately fictional placeholder art, not inferred from children's looks.
## Use the same optional model hook for later private stylized asset replacement.
func _make_model() -> void:
	model = Node3D.new()
	model.name = "FictionalPlaceholder"
	add_child(model)
	var top := _mat(Color(String(profile.color)))
	var dark := _mat(Color("#32435d"))
	var lining := _mat(Color(String(profile.trim)))
	var skin := _mat(Color("#efbd91"))
	var hair := _mat(Color("#503a32"))
	var shoe := _mat(Color("#283044"))
	var white := _mat(Color("#f7faf9"))
	var eye := _mat(Color("#222939"), 0.3)
	# Chunky animated storybook child, fitted hoodie, cuffs and pockets.
	_sphere(model, Vector3(0,0.84,0), Vector3(0.51,0.67,0.37), top)
	_sphere(model, Vector3(0,1.105,-0.035), Vector3(0.48,0.28,0.42), top)
	_sphere(model, Vector3(0,0.98,0.164), Vector3(0.31,0.095,0.06), lining)
	_sphere(model, Vector3(0,0.69,0.17), Vector3(0.26,0.13,0.055), lining)
	# Backpack, contrasting piping and simple straps.
	_sphere(model, Vector3(0,0.85,-0.225), Vector3(0.38,0.48,0.25), lining)
	for d: float in [-1.0, 1.0]:
		_capsule(model, Vector3(d*0.155,0.89,0.15), Vector3(0.14,0.49,0.13), dark, d*0.08)
		_capsule(model, Vector3(d*0.125,0.37,0), Vector3(0.60,0.92,0.65), dark, d*0.025)
		_sphere(model, Vector3(d*0.125,0.105,0.055), Vector3(0.23,0.19,0.35), shoe)
		_sphere(model, Vector3(d*0.125,0.045,0.055), Vector3(0.24,0.065,0.35), white)
		_sphere(model, Vector3(d*0.125,0.132,0.147), Vector3(0.18,0.07,0.12), lining)
		var shoulder := Node3D.new()
		shoulder.position = Vector3(d*0.235,1.01,0)
		shoulder.rotation.z = d*0.22
		model.add_child(shoulder)
		_capsule(shoulder, Vector3(0,-0.20,0), Vector3(0.47,0.61,0.49), top)
		_sphere(shoulder, Vector3(0,-0.35,0), Vector3(0.175,0.09,0.17), lining)
		_sphere(shoulder, Vector3(0,-0.42,0.01), Vector3(0.145,0.17,0.14), skin)
		if d < 0.0: arm = shoulder
	# Oversized storybook head, ears and a gentle smile.
	_sphere(model, Vector3(0,1.28,0), Vector3(0.23,0.24,0.22), skin)
	_sphere(model,Vector3(0,1.51,0.01),Vector3(0.61,0.60,0.54),skin)
	_sphere(model,Vector3(0,1.66,-0.045),Vector3(0.62,0.36,0.54),hair)
	for d: float in [-1.0,1.0]:
		_sphere(model,Vector3(d*0.302,1.49,-0.005),Vector3(0.10,0.15,0.12),skin)
		_sphere(model,Vector3(d*0.117,1.535,0.245),Vector3(0.103,0.12,0.045),white)
		_sphere(model,Vector3(d*0.112,1.525,0.27),Vector3(0.052,0.071,0.021),eye)
		_sphere(model,Vector3(d*0.128,1.55,0.281),Vector3(0.017,0.02,0.011),white)
		_sphere(model,Vector3(d*0.127,1.423,0.236),Vector3(0.08,0.038,0.017),_mat(Color("#eaa082")))
	_sphere(model, Vector3(0,1.457,0.271), Vector3(0.074,0.07,0.064),skin)
	for i in range(7):
		var x := (float(i)-3.0)*0.019
		_sphere(model,Vector3(x,1.382 + x*x*4.1,0.228),Vector3(0.025,0.024,0.020),hair)
	# Two visibly different hats, purely invented costumes.
	if bool(profile.cap):
		_sphere(model,Vector3(0,1.755,-0.02),Vector3(0.66,0.22,0.60),top)
		_sphere(model,Vector3(0,1.71,0.22),Vector3(0.64,0.065,0.42),lining)
	else:
		_sphere(model,Vector3(0,1.768,0),Vector3(0.65,0.26,0.58),top)
		_sphere(model,Vector3(0,1.704,0.02),Vector3(0.66,0.10,0.59),lining)
		_sphere(model,Vector3(0,1.91,0),Vector3(0.16,0.16,0.16),lining)
