class_name Buoys extends Node3D
## They mark where the bay gets deep. There used to be seven. The seventh has not gone far: it is stuck on somebody.

const FROM := -56.0				# degrees round the middle of the bay
const STEP := 11.0
const GONE := 3
var world: World
var rings: Array[Node3D] = []


func setup(w: World) -> void:
	world = w; if not world.districts.has("seafront"): return
	var c: Vector3 = Deep.HOMES[0]; var white := _paint(Color(0.93, 0.92, 0.88)); var red := _paint(Color(0.72, 0.05, 0.05)); var iron := _paint(Color(0.16, 0.17, 0.18)); var pole := CylinderMesh.new(); pole.top_radius = 0.035; pole.bottom_radius = 0.045; pole.height = 2.9; pole.radial_segments = 10
	var flag := SurfaceTool.new(); flag.begin(Mesh.PRIMITIVE_TRIANGLES); for v: Vector3 in [Vector3(0, 0.30, 0), Vector3(0.78, 0.06, 0.05), Vector3(0, -0.18, 0)]: flag.set_uv(Vector2(v.x, v.y)); flag.add_vertex(v)
	flag.generate_normals(); var cloth := flag.commit(); var rag := red.duplicate() as StandardMaterial3D; rag.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 7:
		if i == GONE: continue
		var a := deg_to_rad(FROM + STEP * i); var n := Node3D.new(); n.position = Vector3(c.x + c.z * cos(a), world.terrain.sea, c.y + c.z * sin(a)); n.rotation.y = -a; n.scale = Vector3.ONE * 1.35; add_child(n); rings.append(n)
		_part(n, Lure.part("buoy"), null, Vector3(0, 0.03, 0)); _part(n, pole, white, Vector3(0, 0.75, 0)); _part(n, cloth, rag, Vector3(0, 1.85, 0)); var ball := SphereMesh.new(); ball.radius = 0.09; ball.height = 0.18; var hot := StandardMaterial3D.new(); hot.albedo_color = Color(0.7, 0.05, 0.03); hot.emission_enabled = true; hot.emission = Color(1.0, 0.10, 0.05); hot.emission_energy_multiplier = 2.5; _part(n, ball, hot, Vector3(0, 2.28, 0)); var foot := CylinderMesh.new(); foot.top_radius = 0.40; foot.bottom_radius = 0.34; foot.height = 0.22; foot.radial_segments = 20; _part(n, foot, iron, Vector3(0, 0.0, 0))
	_notice(Vector3(73.0, 0, 15.0), 320.0)


func _paint(c: Color) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.55; return m
func _part(n: Node3D, m: Mesh, coat: Material, at: Vector3) -> void:
	var g := MeshInstance3D.new(); g.mesh = m; g.position = at; if coat: g.material_override = coat
	g.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; g.visibility_range_end = 420.0; n.add_child(g)


## On the beach, where everybody can read it. Nobody does.
func _notice(at: Vector3, yaw: float) -> void:
	at.y = world.terrain.height_at(at.x, at.z); Signs.on_stake(self, at, deg_to_rad(yaw), [["deep", 2.36, 0.46, -0.02], ["safe", 1.92, -0.42, 0.03], ["missing", 1.48, 0.53, 0.015]])


func _process(_dt: float) -> void:
	var t := world.terrain.clock; for i in rings.size(): var n := rings[i]; n.position.y = world.terrain.sea + 0.06 * sin(t * 0.9 + i * 1.7); n.rotation.x = 0.07 * sin(t * 0.7 + i); n.rotation.z = 0.08 * sin(t * 0.83 + i * 2.0)
