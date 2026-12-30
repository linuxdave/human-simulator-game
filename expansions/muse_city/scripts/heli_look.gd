class_name MuseHeliLook
extends Node3D
## The look of the little helicopters of New Nibbling: an egg with sleepy headlights, two good chairs, a duck on the dashboard, and a bite out of the tail that nobody wants to talk about.
## It is made of parts that sit on their own hinges, so that they can come off:
##   body, rotor (hub and four blades), hub, blade (a single one), tail_rotor, skid_l, skid_r, door_l, door_r, tail
## var look := MuseHeliLook.new(); look.build("harbour"); add_child(look)        and while it is near: look.spin(rotor_speed, dt)
## Everything is where the machine of boxes had it: the nose towards -z, nought on the ground 13 cm under the skids, the seats at (-+0.5, 1.35, -1.1).
const LIVERIES: Array[String] = ["old_town", "harbour", "east"]		# THE WHISK, GULL ENOUGH and MAYBE
const MODEL := "res://assets/city/helicopter/helicopter.gltf"
const PICTURE := "res://assets/city/helicopter/textures/heli_skin_%s.webp"
const PARTS: Array[String] = ["body", "rotor", "hub", "blade", "tail_rotor", "skid_l", "skid_r", "door_l", "door_r", "tail"]
const REACH := 5.5					# how long a blade is
static var _skins := {}				# livery -> its paint
static var _glass: ShaderMaterial
static var _lamps: ShaderMaterial
static var _round := {}				# the two discs

var livery := ""
var _parts := {}
var _home := {}						# where each part belongs
var _blur: Array[MeshInstance3D] = []
var _fade: Array[StandardMaterial3D] = []		# paint that can grow thin: the blades of this one machine
var _turn := 0.0
var _tail_turn := 0.0
var _drift := 0.0
var _shown := -1.0
var _chairs: Array[Chair] = []


## Puts the machine together. Whatever is not a livery is a random one, but always the same one for the same word.
func build(which: String = "old_town") -> void:
	livery = which if LIVERIES.has(which) else LIVERIES[absi(which.hash()) % LIVERIES.size()]; var from: Node = (load(MODEL) as PackedScene).instantiate()
	for g: MeshInstance3D in from.find_children("*", "MeshInstance3D", true, false):
		var n := String(g.name); var m := MeshInstance3D.new(); m.name = n; m.mesh = g.mesh; m.transform = g.transform; add_child(m); _parts[n] = m; _home[n] = g.transform; m.visible = n != "hub" and n != "blade"
		for i in g.mesh.get_surface_count():
			var was := g.mesh.surface_get_material(i); var paint: Material = was
			match String(was.resource_name):
				"skin": paint = _skin(was, livery)
				"glass": paint = _window()
				"lamps": paint = _lamp(was)
				"blades": if n != "blade": paint = _thin(was)
			m.set_surface_override_material(i, paint)
	from.free()
	_veil(_parts.rotor, REACH, Basis.IDENTITY, Vector3(0, -0.07, 0), 4.0, 0.065); _veil(_parts.tail_rotor, 0.75, Basis(Vector3.BACK, PI * 0.5), Vector3(0.02, 0, 0), 3.0, 0.16); spin(0.0, 0.0)


## One of the parts, as it hangs on the machine now; null if there is no such thing.
func part(n: String) -> MeshInstance3D: return _parts.get(n)
## Where the part belongs, seen from the machine.
func home(n: String) -> Transform3D: return _home.get(n, Transform3D.IDENTITY)
## 0: whoever flies. 1: whoever screams.
func seat(i: int) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(-0.5 if i == 0 else 0.5, 1.35, -1.1))


## The same two chairs for the body of a player, as scooter, slide and garden chair have it: where one sits, holds on and puts one's feet. In Human.perch():
##   helicopter.look.chair(0 if helicopter.pilot_actor == self else 1) if state == HELICOPTER and helicopter else ...
func chair(i: int) -> Chair:
	if _chairs.is_empty(): for k in 2: var c := Chair.new(); c.name = "Chair%d" % k; c.side = -1.0 if k == 0 else 1.0; add_child(c); _chairs.append(c)
	return _chairs[clampi(i, 0, 1)]
class Chair extends Node3D:
	const UNDER := 0.60				# so far below the seat the adapter of the city puts the player
	var side := 1.0					# -1: whoever flies, on the left. They have the lever at their right hand, the other one has it at the left.
	var lift := 0.0
	## The player stands upright and only knows which way they look; the machine leans.
	var tilt: Basis:
		get: var b := _way(); return Basis(Vector3.UP, atan2(b.z.x, b.z.z)).inverse() * b
	func _way() -> Basis: return (get_parent() as Node3D).global_basis.orthonormalized() * Basis(Vector3.UP, PI)
	## A place in the machine, seen by whoever sits here.
	func _here(x: float, y: float, z: float) -> Vector3: return Basis(Vector3.UP, PI) * (Vector3(side * x, y, z) - Vector3(side * 0.5, 1.35, -1.1)) + _way().inverse() * Vector3.UP * UNDER
	func seat() -> Vector3: return _here(0.5, 1.105, -0.985)
	func foot(i: int) -> Vector3: return _here(0.45 + (0.075 if (i == 0) == (side < 0.0) else -0.075), 0.895, -1.37)		# just behind the pedals: any further and the toes come out through the hull
	func grip(i: int) -> Vector3: return _here(0.215, 1.10, -1.335) if (i == 0) == (side > 0.0) else _here(0.5, 1.285, -1.415)


## Where the four blades are now, seen from the machine: for whoever takes the rotor off and throws four single ones.
func blades() -> Array[Transform3D]:
	var out: Array[Transform3D] = []; var r: Transform3D = (_parts.rotor as Node3D).transform; for i in 4: out.append(r * Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO))
	return out
## Takes a part off. The machine goes on without it, and what comes back is a loose copy of it at the same place in the world, not in the tree yet: throw it. "rotor" comes back as four blades, and the hub stays.
func take(n: String) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []; var p: MeshInstance3D = _parts.get(n); if p == null or not p.visible: return out
	var from: Node3D = _parts.blade if n == "rotor" else p; var where: Array[Transform3D] = blades() if n == "rotor" else ([p.transform] as Array[Transform3D])
	for t in where:
		var m := MeshInstance3D.new(); m.mesh = (from as MeshInstance3D).mesh; m.name = "Loose_" + n; m.transform = (global_transform if is_inside_tree() else transform) * t; for i in m.mesh.get_surface_count(): m.set_surface_override_material(i, (from as MeshInstance3D).get_surface_override_material(i))
		out.append(m)
	p.visible = false; if n == "rotor": (_parts.hub as Node3D).visible = true; (_parts.hub as Node3D).transform = p.transform
	return out
## Everything back where it belongs, as good as it ever was.
func whole() -> void:
	for n: String in _parts: var p: MeshInstance3D = _parts[n]; p.transform = _home[n]; p.visible = n != "hub" and n != "blade"
	_shown = -1.0; spin(0.0, 0.0)
## A door swings on its front edge: side 0 left, 1 right, k 0 shut .. 1 wide open.
func door(side: int, k: float) -> void: var n := "door_r" if side == 1 else "door_l"; var h: Transform3D = _home[n]; (_parts[n] as Node3D).transform = Transform3D(h.basis * Basis(Vector3.UP, (1.0 if side == 1 else -1.0) * 1.25 * clampf(k, 0.0, 1.0)), h.origin)


## The rotors go round. rate: 0 stands .. 1 flies. While they are slow one sees blades; then they melt into a thin grey veil, so that nothing flickers, neither in the sky nor as a shadow on the ground.
func spin(rate: float, dt: float) -> void:
	_turn = fposmod(_turn + rate * 28.0 * dt, TAU); _tail_turn = fposmod(_tail_turn + rate * 40.0 * dt, TAU); _drift = fposmod(_drift + 0.05 * dt, 1.0)
	(_parts.rotor as Node3D).basis = Basis(Vector3.UP, _turn); (_parts.hub as Node3D).basis = Basis(Vector3.UP, _turn); (_parts.tail_rotor as Node3D).basis = Basis(Vector3.RIGHT, _tail_turn)
	if _blur.size() == 2 and _shown > 0.0: _blur[0].rotation.y = -_turn; _blur[1].basis = Basis(Vector3.RIGHT, -_tail_turn) * (_blur[1].get_meta("lie") as Basis); for b in _blur: b.set_instance_shader_parameter("turn", _drift)
	var k := smoothstep(0.10, 0.48, rate); if absf(k - _shown) < 0.004 and (k > 0.0) == (_shown > 0.0) and (k < 1.0) == (_shown < 1.0): return
	_shown = k; for b in _blur: b.visible = k > 0.0; b.set_instance_shader_parameter("amount", k)
	for m in _fade: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if k > 0.0 else BaseMaterial3D.TRANSPARENCY_DISABLED; m.albedo_color.a = 1.0 - 0.94 * k
	for n: String in ["rotor", "tail_rotor"]: (_parts[n] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if rate < 0.06 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---- paint, glass, lamps -----------------------------------------------------------------------------------------------------------
static func _skin(was: Material, which: String) -> Material:
	if not _skins.has(which): var m: BaseMaterial3D = was.duplicate(); m.albedo_texture = load(PICTURE % which); _skins[which] = m
	return _skins[which]
static func _window() -> Material:
	if _glass == null: _glass = ShaderMaterial.new(); _glass.shader = preload("res://shaders/heli_glass.gdshader")
	return _glass
static func _lamp(was: BaseMaterial3D) -> Material:
	if _lamps == null: _lamps = ShaderMaterial.new(); _lamps.shader = preload("res://shaders/heli_lamp.gdshader"); _lamps.set_shader_parameter("colour", was.albedo_texture); _lamps.set_shader_parameter("light", was.emission_texture)
	return _lamps
func _thin(was: BaseMaterial3D) -> Material: var m: StandardMaterial3D = was.duplicate(); _fade.append(m); return m


## A flat ring of light and dark where the blades are too quick for the eye.
func _veil(on: Node3D, reach: float, lie: Basis, at: Vector3, many: float, wide: float) -> void:
	if not _round.has(many):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var seg := 96; var rings := 6
		for r in rings + 1: for s in seg + 1: var a := TAU * s / seg; var q := float(r) / rings; st.set_uv(Vector2(q, float(s) / seg)); st.set_normal(Vector3.UP); st.add_vertex(Vector3(cos(a) * q * reach, -0.20 * q * q * (reach / REACH if many > 3.5 else 0.0), sin(a) * q * reach))
		for r in rings: for s in seg: var i := r * (seg + 1) + s; var j := i + seg + 1; for v: int in [i, i + 1, j, i + 1, j + 1, j]: st.add_index(v)
		var m := ShaderMaterial.new(); m.shader = preload("res://shaders/heli_disc.gdshader"); m.set_shader_parameter("blades", many); m.set_shader_parameter("wide", wide); if many < 3.5: m.set_shader_parameter("tint", Color(0.72, 0.68, 0.62)); m.set_shader_parameter("tip", Color(0.75, 0.13, 0.08)); m.set_shader_parameter("band", Color(0.75, 0.13, 0.08))
		st.set_material(m); _round[many] = st.commit()
	var g := MeshInstance3D.new(); g.name = "Veil"; g.mesh = _round[many]; g.basis = lie; g.set_meta("lie", lie); g.position = at; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visible = false; on.add_child(g); _blur.append(g)
