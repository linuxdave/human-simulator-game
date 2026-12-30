class_name FirstSight extends Node3D
## One of everything that turns up only once something happens: a dented car, steam, flames, the big puff, stars round a head, a green tongue, doves out of a hat. It hangs in the world, unseen, for as long as the game runs.
## The first time a surface is to be drawn, the engine has to work out how, and until then the picture stands still: 5.5 seconds at the first dent, on a quick PC. But it does so for everything that hangs in the world, seen or not. So now it happens behind the loading screen; and when the picture quality is changed, these go along with all the rest.
## Whoever invents something that turns up later hangs one of it in here. tests/v26/first_use.gd tells what is missing.

## The recipes of surfaces that nothing asks for while the town is being built. They are worked out on the side meanwhile, by whoever has nothing to do.
const LATER: Array[String] = ["shaders/bulb", "shaders/car_flame", "shaders/city_car_hurt", "shaders/daze_bird", "shaders/dove", "shaders/dump_worn", "shaders/friend_cable", "shaders/leaf_fall", "shaders/lime_tongue", "shaders/puff", "shaders/ripples", "shaders/scarf", "shaders/smoke", "shaders/snow_cap", "shaders/soap", "shaders/soot", "expansions/giants/shaders/vortex_aura", "expansions/giants/shaders/water_swell_ring", "expansions/ocean/shaders/iris"]
var _kept: Array[Shader] = []		# whoever lets go of one has to work it out again


## Before anything is built: whatever does not need the town.
func _ready() -> void:
	visible = false; process_mode = PROCESS_MODE_DISABLED; for n in LATER: var s: Shader = load("res://%s.gdshader" % n); s.get_rid(); _kept.append(s)
	Fx.confetti(self, Vector3.ZERO); Fx.hearts(self, Vector3.ZERO); Fx.sparks(self, Vector3.ZERO, 4, 1.0, 1.0, 40.0, [Color.WHITE]); Fx.dust(self, Vector3.ZERO); Fx.rings(self, 1.0)
	for k: String in ["steam", "smoke"]: add_child(MuseCarHarm.cloud(k))
	add_child(MuseCarHarm.fire(Vector3.ZERO)); add_child(MuseBurst.new()); add_child(MuseBurst._fan()); add_child(MuseBurst._leafy()); for k in MuseBurst.BITS: _one(MuseBurst.piece(k))
	Dazed.paint(); _many(Dazed.star(), Dazed._gold); _many(Dazed.canary(), Dazed._feathers)
	_one(Tongue._tube(), _of("lime_tongue")); _one(Tongue._tube(), _of("friend_cable")); _many(Birds.bird_mesh(), _of("dove")); _many(SphereMesh.new(), _of("soap")); _one(CylinderMesh.new(), RoleSour.glass()); _one(FriendShops._face("otto"))
	for deep: bool in [false, true]: var l := Beast.label(); l.text = "o"; l.no_depth_test = deep; add_child(l)
	add_child(FriendRole.label("o", 0.1, Color.WHITE)); _one(Grass.blade(1, 2, 0.01, 0.1), _of("park_grass"))


## And at the end, whatever does: cars with dents, and a helicopter that flies, is sooty, and melts into thin air. Then a few pictures are drawn behind the loading screen, and those have to wait until everything is ready.
## In front of the camera hangs a small mirror meanwhile, with nothing in it: the first one that is ever seen, in the first shop one goes into, wants all surfaces of the world once more in its own way.
func rest(eye: Camera3D) -> void:
	var hurt := _of("city_car_hurt"); var m := MuseCars.made(0); for g: Mesh in [m.body, m.wheel, m.door, MuseCarSkin.part(0, 4)[0]]: _one(g, hurt)
	_one(MuseHubCap.disc()); var soot := _of("soot")
	for thin: float in [0.0, 0.5]:
		var h := MuseHeliLook.new(); add_child(h); h.build(); h.spin(0.3, 0.0); for g: GeometryInstance3D in h.find_children("*", "GeometryInstance3D", true, false): g.material_overlay = soot; g.transparency = thin
	var glass := ReflectionProbe.new(); glass.size = Vector3.ONE; glass.cull_mask = 0; glass.update_mode = ReflectionProbe.UPDATE_ALWAYS; glass.position.z = -2.0; eye.add_child(glass); for i in 6: await get_tree().process_frame		# whoever has put the window away meanwhile does not keep the game from getting ready
	glass.queue_free()


func _one(mesh: Mesh, stuff: Material = null) -> void: var g := MeshInstance3D.new(); g.mesh = mesh; g.material_override = stuff; add_child(g)
func _many(mesh: Mesh, stuff: Material) -> void: var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = 1; var g := MultiMeshInstance3D.new(); g.multimesh = mm; g.material_override = stuff; add_child(g)
static func _of(shader: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % shader); return m
