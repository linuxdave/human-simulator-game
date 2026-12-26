class_name Lure extends BoneAttachment3D
## Dinner Light: a pole on the head, and a lamp on it that swings about in front of the nose. The big one has the same, and these are its own pole and lamp, only smaller.

const K := 0.125
const FOOT := Vector3(0, 1.69, -12.0)			# where the pole begins on the big one
const TIP := Vector3(0, 4.44, -18.36)			# and where the lamp hangs
static var _parts := {}							# pole, lamp, glass, buoy: meshes
var human: Human
var _lamp: Node3D
var _light: OmniLight3D
var _bob := Vector3.ZERO
var _v := Vector3.ZERO
var _t := 0.0


## Takes the big one apart for spare parts: the pole and the lamp for the hat, and the lifebuoy for the line of buoys.
static func part(id: String) -> ArrayMesh:
	if _parts.is_empty():
		var s := (load("res://expansions/ocean/assets/creature/enormouth.glb") as PackedScene).instantiate(); var flat := Basis(Vector3(0.2202, 0.2928, 0.9305), Vector3(-0.4408, 0.8808, -0.1729), Vector3(-0.8702, -0.3721, 0.3230)).orthonormalized()
		for g: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			for i in g.mesh.get_surface_count():
				var n: String = g.mesh.surface_get_material(i).resource_name; var key: String = { "wood": "pole", "brass": "lamp", "glass": "glass", "buoy": "buoy" }.get(n, ""); if key == "": continue
				var a := g.mesh.surface_get_arrays(i); a[Mesh.ARRAY_BONES] = null; a[Mesh.ARRAY_WEIGHTS] = null; var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var nor: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var from := FOOT if key == "pole" else TIP if key != "buoy" else Vector3(0.058, 4.561, 3.277)
				for j in v.size(): v[j] = v[j] - from if key != "buoy" else flat.inverse() * (v[j] - from); if key == "buoy": nor[j] = flat.inverse() * nor[j]
				a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nor; if key == "buoy": a[Mesh.ARRAY_TANGENT] = null
				var t := SurfaceTool.new(); t.create_from_arrays(a); if key == "buoy": t.generate_tangents()
				_parts[key] = t.commit()
		s.free(); for q: Array in [["pole", "pole"], ["lamp", "lantern"], ["glass", "flame"], ["buoy", "lifebuoy"]]: (_parts[q[0]] as ArrayMesh).surface_set_material(0, (load("res://expansions/ocean/materials/%s.tres" % q[1]) as Material).duplicate())
	return _parts[id]


func _ready() -> void:
	var sk := get_parent() as Skeleton3D; var o := Vector3(0, 1.70, -0.02) - sk.get_bone_global_rest(sk.find_bone(bone_name)).origin; var back := Basis(Vector3.UP, PI).scaled(Vector3.ONE * K)
	var pole := MeshInstance3D.new(); pole.mesh = part("pole"); pole.transform = Transform3D(back, o); pole.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; add_child(pole)
	_lamp = Node3D.new(); add_child(_lamp); _lamp.position = o + back * (TIP - FOOT); for k: String in ["lamp", "glass"]: var g := MeshInstance3D.new(); g.mesh = part(k); g.transform = Transform3D(back, Vector3.ZERO); g.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k == "lamp" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _lamp.add_child(g)
	_light = OmniLight3D.new(); _light.position = back * Vector3(0, -1.55, 0); _light.light_color = Color(1.0, 0.70, 0.36); _light.omni_range = 7.5; _light.omni_attenuation = 1.3; _light.shadow_enabled = false; _lamp.add_child(_light)


## It hangs from the tip, and always finds down again, only later.
func _process(dt: float) -> void:
	dt = clampf(dt, 0.0005, 0.05); _t += dt; var pivot := _lamp.global_position; const LONG := 0.28; if _bob.distance_to(pivot) > 1.5: _bob = pivot + Vector3.DOWN * LONG; _v = Vector3.ZERO
	for i in 2: var h := dt * 0.5; _v += Vector3.DOWN * 12.0 * h; _v *= exp(-1.3 * h); var was := _bob; _bob = pivot + (_bob + _v * h - pivot).normalized() * LONG; _v = ((_bob - was) / h).limit_length(9.0)
	var down := (_bob - pivot).normalized(); var f := human.rig.global_basis.z if human and human.rig else Vector3.BACK; var x := f.cross(down).normalized() if f.cross(down).length() > 0.01 else Vector3.RIGHT; _lamp.global_basis = Basis(-x, -down, x.cross(down)).orthonormalized()
	var late: bool = human != null and human.world != null and (global_position.y > 200.0 or (human.world.mood and human.world.mood.lamp_power > 0.0)); _light.light_energy = (1.1 if late else 0.35) * (1.0 + 0.06 * sin(_t * 9.0) + 0.05 * sin(_t * 23.0)); var m := part("glass").surface_get_material(0) as StandardMaterial3D; if m: m.emission_energy_multiplier = 7.0 if late else 3.0
