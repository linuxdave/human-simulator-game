class_name RobotLamps extends RefCounted
## The lamps of OTTO-BOT: ears, belt, elbows, knees, shoes, finger tips and the palm. While he has nothing to do they breathe, slowly; while he talks they grow a little brighter. His eyes have some light of their own, so that one finds him in the dark.
## FriendFace has him do it, and only while somebody is near; farther away they simply stay as they are. Never quicker than one soft swell in a second: nothing on him flashes.

const REST := 1.9					# how bright the lamps are when nothing happens
const BREATH := 0.16
const TALK := 0.9					# and how much more while he talks
const EYES := 0.16
var _lamps: Array[BaseMaterial3D] = []		# his own copies, so that two robots do not talk with one another's lamps
var _eyes: ShaderMaterial
var _t := 0.0
var _now := REST
var _shown := -1.0


## body: from assets/friends. eyes: what FriendFace has made of them. Whoever has no lamps gets null.
static func on(body: Node3D, eyes: ShaderMaterial) -> RobotLamps:
	var l := RobotLamps.new(); l._eyes = eyes
	for g: MeshInstance3D in body.find_children("m_*", "MeshInstance3D", true, false):
		for i in (g.mesh.get_surface_count() if g.mesh else 0):
			var was := g.mesh.surface_get_material(i) as BaseMaterial3D; if was == null or not was.emission_enabled or was.emission_texture == null: continue
			var m: BaseMaterial3D = was.duplicate(); g.set_surface_override_material(i, m); l._lamps.append(m)
	if l._lamps.is_empty(): return null
	l._t = fposmod(hash(body.name) * 0.001, 20.0); l._show(REST); return l


## One moment. talk: how busy his mouth is, 0..1.
func live(dt: float, talk: float) -> void:
	_t += dt; _now = lerpf(_now, REST + BREATH * sin(_t * 1.4) + talk * (TALK + 0.3 * sin(_t * 5.2)), 1.0 - exp(-dt * 4.0)); if absf(_now - _shown) > 0.012: _show(_now)
func bright() -> float: return _shown
func _show(v: float) -> void:
	_shown = v; for m in _lamps: m.emission_energy_multiplier = v
	if _eyes: _eyes.set_shader_parameter("own", EYES * v / REST)
