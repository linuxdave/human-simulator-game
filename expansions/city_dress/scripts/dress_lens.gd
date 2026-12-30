class_name DressLens extends Node3D
## Whatever comes right in front of a lens thins out, as the passers-by do (shaders/near.gdshaderinc). A camera that goes along a kerb has a bin, two crates and a trough sweep past within a second, each of them as large as a quarter of the picture, and that quarter flickered.
## A shader that can leave out spots costs more, and would for all the things there are. So only the few around each camera get it: they step out of their crowd, stand there by themselves, and step back in when the camera has gone on. Shadows and whatever is solid stay as they are.
const GONE := 1.2
const THERE := 2.6
const EDGE := 0.35				# they step out a little sooner than anything of them thins out
const CELL := 4.0
const LOW := 0.25				# what is lower lies on the ground
const HIGH := 7.0				# and what is larger is something one walks on or into
const WIDE := 2.7
const NONE: Array = []
var _what: Array = []			# every thing: { mesh, crowd, which of the crowd, where in it, where in the world, box in the world, whether it casts a shadow }
var _cells := {}				# square of ground -> the things that reach there
var _out := {}					# thing -> the one that stands there instead
var _spare: Array[MeshInstance3D] = []
var _gone := {}				# things that have been knocked over (Rumble): there is nothing to thin out
static var _thinned := {}


static func forget() -> void: _thinned.clear()


## A crowd of one kind: only what stands up, and whose surfaces can thin out. Of a tree it is the trunk that counts; its shadow is a crowd of its own, and its leaves melt away by themselves.
func know(p: Dictionary, crowd: MultiMesh, middle: Vector3, all: Array) -> int:
	if not thins(p): return -1
	var first := _what.size(); var r_: float = p.get("trunk", 0.0); var box: AABB = AABB(Vector3(-r_, 0.0, -r_), Vector3(r_ * 2.0, 5.0, r_ * 2.0)) if r_ > 0.0 else p.mesh.get_aabb()
	for i in all.size():
		var at: Transform3D = all[i]; var own := Transform3D(at.basis, at.origin - middle); var b := at * box; var n := _what.size(); _what.append([p.mesh, crowd, i, own, at, b, p.shade > 0.0 and r_ == 0.0]); var a := b.position; var e := b.end; var r := THERE + EDGE
		for x in range(floori((a.x - r) / CELL), floori((e.x + r) / CELL) + 1): for z in range(floori((a.z - r) / CELL), floori((e.z + r) / CELL) + 1): (_cells.get_or_add(Vector2i(x, z), []) as Array).append(n)
	return first


## Something has been knocked over, or stands there again.
func gone(n: int, yes: bool) -> void:
	if yes:
		if _out.has(n): _back(n)
		_gone[n] = true
	else: _gone.erase(n)


## Whether a piece is one of those.
static func thins(p: Dictionary) -> bool:
	if not p.has("thins"): var s: Vector3 = p.mesh.get_aabb().size; p.thins = (p.has("trunk") or s.y >= LOW and s.y <= HIGH and minf(s.x, s.z) <= WIDE) and range(p.mesh.get_surface_count()).any(func(i: int) -> bool: var m: Material = p.mesh.surface_get_material(i); return thin(m) != m)
	return p.thins


## Whether nothing at all of it is left there, so that a camera may go right through it.
static func goes(p: Dictionary) -> bool: return thins(p) and range(p.mesh.get_surface_count()).all(func(i: int) -> bool: var m: Material = p.mesh.surface_get_material(i); return thin(m) != m or m is ShaderMaterial and (m as ShaderMaterial).shader == Packs.leaf_shader)


## Behind the loading screen one thing of every material steps out and back in again, so that the graphics card has met them all before the first one is needed.
func meet() -> void:
	var met := {}
	for n in _what.size(): for i in (_what[n][0] as Mesh).get_surface_count(): _greet(n, thin((_what[n][0] as Mesh).surface_get_material(i)), met)
func _greet(n: int, m: Material, met: Dictionary) -> void:
	if m == null or met.has(m): return
	met[m] = true; if not _out.has(n): _take(n)


func _process(_dt: float) -> void:
	var now := {}
	for h in Human.all:
		var c: Camera3D = h.camera.cam if h.camera else null; if c == null: continue
		var p := c.global_position; for n: int in _cells.get(Vector2i(floori(p.x / CELL), floori(p.z / CELL)), NONE): if (_what[n][5] as AABB).grow(THERE + EDGE).has_point(p) and not _gone.has(n): now[n] = true
	for n: int in _out.keys(): if not now.has(n): _back(n)
	for n: int in now: if not _out.has(n): _take(n)


func _take(n: int) -> void:
	var w: Array = _what[n]; var g: MeshInstance3D = _spare.pop_back() if _spare.size() else _new(); g.mesh = w[0]; g.global_transform = w[4]; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if w[6] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in g.mesh.get_surface_count(): g.set_surface_override_material(i, thin(g.mesh.surface_get_material(i)))
	g.visible = true; _out[n] = g; (w[1] as MultiMesh).set_instance_transform(w[2], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), (w[3] as Transform3D).origin))
func _back(n: int) -> void:
	var w: Array = _what[n]; (w[1] as MultiMesh).set_instance_transform(w[2], w[3]); var g: MeshInstance3D = _out[n]; g.visible = false; _spare.append(g); _out.erase(n)
func _new() -> MeshInstance3D: var g := MeshInstance3D.new(); g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.set_meta("asset", "city_dress"); add_child(g); return g


## The same material, but thin in front of the lens; or the same if it cannot be.
static func thin(m: Material) -> Material:
	if m == null: return m
	var key := m.get_instance_id(); if _thinned.has(key): return _thinned[key]
	var c := m; var s := m as ShaderMaterial; var b := m as BaseMaterial3D
	if s:
		var other: String = { "dress": "dress_worn", "dress_print": "dress_print_worn", "dress_leaf": "dress_leaf", "dress_pack": "dress_pack_worn" }.get(s.shader.resource_path.get_file().get_basename(), "")
		if other != "": var o := s.duplicate() as ShaderMaterial; o.shader = load("res://shaders/%s.gdshader" % other); o.set_shader_parameter("lens", Vector2(GONE, THERE)); c = o
	elif b and b.distance_fade_mode == BaseMaterial3D.DISTANCE_FADE_DISABLED: c = b.duplicate(); HumanRig.near(c, GONE, THERE)
	_thinned[key] = c; return c
