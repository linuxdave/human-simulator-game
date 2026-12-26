class_name House extends Node3D
## Your own four walls. Whatever somebody drags in there stays, also next time, until somebody drags it out again.
## Every mission that is finished sends something for the house, which arrives on the lawn. And a licked wall changes colour.

signal finished(id: String)
const ID := "own_place"
const ROOM := Vector3(4.05, 3.3, 4.36)		# half as wide, as high, half as deep, indoors
var main: Main
var at := Transform3D()
var done := false
var _wait := 2.0
var _paint: StandardMaterial3D
var _coats := {}
var _paint_tween: Tween
var _said := {}
var plan := {}
var wall := 0


func setup(m: Main) -> void:
	main = m; plan = Data.read("furniture"); var p: Dictionary = m.world.plan.home; at = Transform3D(Basis(Vector3.UP, deg_to_rad(p.yaw)), Vector3(p.at[0], p.at[1], p.at[2])); done = Save.state.missions.get(ID, {}).get("done", false)
	_furnish(); _walls()


func has(p: Vector3) -> bool: var q := at.affine_inverse() * p; return absf(q.x) < ROOM.x and absf(q.z) < ROOM.z and q.y > 0.2 and q.y < ROOM.y


## Puts everything back where it was left.
func _furnish() -> void:
	var kept: Dictionary = Save.state.home.things; var here := {}
	for p: Node in main.world.props.get_children(): if p is Prop and p.uid != "": here[p.uid] = p
	for id: String in Save.state.home.given: if not here.has("gift:" + id) and plan.gifts.has(id): here["gift:" + id] = _bring(id, false)
	for uid: String in kept.keys():
		var a: Array = kept[uid]; if a.size() != 8 or not here.has(uid): kept.erase(uid); continue
		var p: Prop = here[uid]; if main.crowd and main.crowd.people.any(func(q: Person) -> bool: return q.chair == p): p.uid = ""; p = Prop.make(a[0], Transform3D()); p.uid = uid; main.world.props.add_child(p)		# somebody is sitting on it: they get to keep theirs
		p.transform = Transform3D(Basis(Quaternion(a[4], a[5], a[6], a[7]).normalized()), Vector3(a[1], a[2] + 0.01, a[3])); p.home = p.transform; p.reset_physics_interpolation()


## A mission has been finished: something is standing on the lawn.
func deliver(id: String) -> void:
	if not plan.gifts.has(id) or Save.state.home.given.has(id): return
	Save.state.home.given.append(id); Save.touch(); _bring(id, true); await get_tree().create_timer(5.0).timeout
	Bus.toast.emit(plan.came[plan.gifts[id]], "mission")


func _bring(id: String, fresh: bool) -> Prop:
	var n: int = Save.state.home.given.find(id); var q: Array = plan.lawn[n % plan.lawn.size()]; var spot := at * Vector3(q[0], 0.0, q[1]); var y := main._floor(spot.x, spot.z).y
	var p := Prop.make(plan.gifts[id], Transform3D(at.basis * Basis(Vector3.UP, 0.4 * n), Vector3(spot.x, y + 0.03, spot.z))); p.position.y -= p.sole; p.home = p.transform; p.uid = "gift:" + id; main.world.props.add_child(p)
	if fresh: Fx.confetti(main.world, p.global_position + Vector3.UP * 1.2)
	return p


func _physics_process(dt: float) -> void:
	_wait -= dt; if _wait > 0.0: return
	_wait = 1.0; if Human.near(at.origin).global_position.distance_to(at.origin) > 40.0: return
	if not Save.state.home.has("told") and has(main.human.global_position) and main.human.playing(): Save.state.home.told = true; Save.touch(); Bus.toast.emit("It is rather empty in here. Whatever you pull in stays.", "")
	var kept: Dictionary = Save.state.home.things; var changed := false; var kinds := {}
	for p: Node in main.world.props.get_children():
		if not p is Prop or p.uid == "": continue
		if has(p.global_position):
			if not p.uid.begins_with("home:"): kinds[p.kind] = true
			if p.linear_velocity.length() > 0.15 or p._held: continue
			var t: Transform3D = p.transform; var q := t.basis.orthonormalized().get_rotation_quaternion(); var now := [p.kind, snappedf(t.origin.x, 0.001), snappedf(t.origin.y, 0.001), snappedf(t.origin.z, 0.001), snappedf(q.x, 0.0001), snappedf(q.y, 0.0001), snappedf(q.z, 0.0001), snappedf(q.w, 0.0001)]
			if not kept.has(p.uid): changed = true; p.home = t; kept[p.uid] = now; _welcome(p)
			elif Vector3(kept[p.uid][1], kept[p.uid][2], kept[p.uid][3]).distance_to(t.origin) > 0.03: changed = true; p.home = t; kept[p.uid] = now
		elif kept.has(p.uid): kept.erase(p.uid); changed = true
	if changed: Save.touch(); _count(kinds.size())


func _welcome(p: Prop) -> void:
	if _said.has(p.uid) or p.uid.begins_with("home:"): return
	_said[p.uid] = true; Fx.hearts(main.world, p.global_position + Vector3.UP * 0.6); Bus.toast.emit("%s lives here now." % plan.names.get(p.kind, "It"), "")


func _count(n: int) -> void:
	if done or (n == 0 and not Save.state.missions.has(ID)): return
	var all: int = Data.missions[ID].count; if not Save.state.missions.has(ID): Bus.toast.emit(Data.missions[ID].name, "mission")
	Save.state.missions[ID] = { "done": n >= all, "count": mini(n, all), "best": 0.0 }; Save.touch(); Bus.mission_changed.emit(ID); if n >= all: done = true; finished.emit(ID)


# ---- the walls -----------------------------------------------------------------------------------------------------
func _walls() -> void:
	for g: Node in main.world.districts.headland.get_children():
		if not g is MeshInstance3D or not String(g.get_meta("asset", "")).begins_with("home"): continue
		for i in g.mesh.get_surface_count():
			var m := g.mesh.surface_get_material(i) as StandardMaterial3D
			if m == null: continue
			if m.resource_name == "plaster":
				if _paint == null: _paint = m.duplicate()
				g.set_surface_override_material(i, _paint); _ceiling(g, i, m)
				continue
			var part: String = {"home_green": "siding", "home_green_trim": "trim", "home_white": "trim", "home_blue": "door", "home_red": "trim", "home_roof": "roof", "home_ridge": "roof"}.get(m.resource_name, "")
			if part == "": continue
			if not _coats.has(part): _coats[part] = []
			var copy := m.duplicate() as StandardMaterial3D
			var shade := 0.77 if m.resource_name in ["home_ridge", "home_green_trim"] else 1.0
			_coats[part].append({"material": copy, "original": m.albedo_color, "shade": shade})
			g.set_surface_override_material(i, copy)
	wall = posmod(int(Save.state.home.get("wall", 0)), plan.walls.size())
	_apply_palette()
	# the front wall is in two pieces, so that nobody licks the open door
	for q: Array in [[Vector3(-3.05, 0, 4.22), 0.0, 0.85], [Vector3(1.50, 0, 4.22), 0.0, 2.38], [Vector3(0, 0, -4.22), 0.0, 3.9], [Vector3(3.88, 0, 0), PI / 2.0, 4.2], [Vector3(-3.88, 0, 0), PI / 2.0, 4.2]]: var w := Wall.new(); w.house = self; w.half = q[2]; w.transform = at * Transform3D(Basis(Vector3.UP, q[1]), q[0] + Vector3.UP * 1.75); add_child(w)


## The ceiling is one piece with the walls, but it stays white: the same triangles again, in plain plaster, a hair lower.
func _ceiling(g: MeshInstance3D, i: int, m: StandardMaterial3D) -> void:
	var a := g.mesh.surface_get_arrays(i); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var uv = a[Mesh.ARRAY_TEX_UV]; var t = a[Mesh.ARRAY_TANGENT]; var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var some := false
	for k in index.size() / 3:
		if n[index[k * 3]].y > -0.7 or v[index[k * 3]].y < 2.0: continue
		some = true
		for c in 3:
			var q := index[k * 3 + c]; s.set_normal(n[q])
			if uv: s.set_uv(uv[q])
			if t: s.set_tangent(Plane(t[q * 4], t[q * 4 + 1], t[q * 4 + 2], t[q * 4 + 3]))
			s.add_vertex(v[q] + Vector3.DOWN * 0.004)
	if some: var w := MeshInstance3D.new(); w.mesh = s.commit(); var c: StandardMaterial3D = m.duplicate(); _bounce(c, 0.13); w.material_override = c; w.transform = g.global_transform; w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; w.visibility_range_end = 40.0; add_child(w)


## Light that has already been round the room once.
func _bounce(m: StandardMaterial3D, much: float) -> void: m.emission_enabled = true; m.emission = m.albedo_color; m.emission_energy_multiplier = much


## The fireflies stay outside, and so does the sign over the sand.
func _process(_dt: float) -> void:
	var out := not has(main.camera.cam.global_position) or (main.duo.on() and not has(main.duo.rig.cam.global_position)); main.world.flutter.visible = out; if main.shove: main.shove._sign.visible = out


func _apply_palette() -> void:
	var palette: Dictionary = Save.state.home.get("palette", {})
	for part: String in _coats:
		var key: String = palette.get(part, "")
		for coat: Dictionary in _coats[part]:
			var m: StandardMaterial3D = coat.material
			if key == "": m.albedo_color = coat.original
			else:
				var c := StylePalette.color(key)
				m.albedo_color = Color(c.r * coat.shade, c.g * coat.shade, c.b * coat.shade, c.a)
	if _paint:
		var inside: String = palette.get("inside", "")
		_paint.albedo_color = StylePalette.color(inside) if inside != "" else Color(plan.walls[wall][1])
		_bounce(_paint, 0.07)


## Both menu paint and wall licking affect the real rendered surfaces and are
## saved once. The roof's texture and normal map, glass, deck and collisions
## retain their original quality.
func paint_choice(part: String, key: String) -> bool:
	if not StylePalette.HOUSE_PARTS.has(part) or not StylePalette.valid(key): return false
	if not Save.state.home.has("palette"): Save.state.home.palette = {}
	if key == "":
		Save.state.home.palette.erase(part)
		if part == "inside": wall = 0; Save.state.home.wall = 0
	else: Save.state.home.palette[part] = key
	if _paint_tween and _paint_tween.is_valid(): _paint_tween.kill()
	_apply_palette()
	Save.touch()
	return true


func paint(h: Human) -> void:
	wall = (wall + 1) % plan.walls.size()
	Save.state.home.wall = wall
	if Save.state.home.has("palette"): Save.state.home.palette.erase("inside")
	Save.touch()
	if _paint:
		if _paint_tween and _paint_tween.is_valid(): _paint_tween.kill()
		_paint_tween = create_tween(); _paint_tween.set_parallel()
		_paint_tween.tween_property(_paint, "albedo_color", Color(plan.walls[wall][1]), 0.5)
		_paint_tween.tween_property(_paint, "emission", Color(plan.walls[wall][1]), 0.5)
	Bus.toast.emit("%s. It even tastes like it." % plan.walls[wall][0], "")
	Fx.dust(main.world, h.tongue.tip)


## A wall, for tongues only. Nobody walks into it: the real one is right behind.
class Wall extends StaticBody3D:
	var house: House
	var half := 4.0
	func _ready() -> void: collision_layer = 8; collision_mask = 0; var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(half * 2.0, 2.5, 0.05); c.shape = b; add_child(c)
	func lick_point(from: Vector3) -> Vector3: var q := global_transform.affine_inverse() * from; return global_transform * Vector3(clampf(q.x, 0.3 - half, half - 0.3), clampf(q.y, -0.9, 0.9), 0.0)
	func lick_weight() -> float: return -0.55
	func licked(h: Human) -> bool: house.paint(h); return false
