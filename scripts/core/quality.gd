extends Node
## Quality (autoload): four levels of picture quality. On Automatic it starts from a guess and then watches the real frame time: too slow for a few seconds, and it goes down a step.

const LEVELS := {
	"low": { "pixels": 1.3, "scaler": "spatial", "shadow": 2048, "splits": 2, "ssao": false, "ssil": false, "gi": false, "ssr": false, "fog": false, "grass": 0.35, "lod": 2.8, "far": 90.0, "msaa": 0 },
	"medium": { "pixels": 2.1, "scaler": "temporal", "shadow": 4096, "splits": 4, "ssao": true, "ssil": false, "gi": false, "ssr": false, "fog": false, "grass": 0.7, "lod": 2.0, "far": 130.0, "msaa": 0 },
	"high": { "pixels": 3.4, "scaler": "temporal", "shadow": 4096, "splits": 4, "ssao": true, "ssil": true, "gi": false, "ssr": false, "fog": true, "grass": 1.0, "lod": 1.4, "far": 170.0, "msaa": 0 },
	"ultra": { "pixels": 6.0, "scaler": "temporal", "shadow": 8192, "splits": 4, "ssao": true, "ssil": true, "gi": true, "ssr": true, "fog": true, "grass": 1.5, "lod": 0.8, "far": 220.0, "msaa": 0 } }
## The steps Automatic can take, best first: a level, and how many million pixels it draws.
const STEPS := [["high", 3.4], ["high", 2.6], ["high", 2.0], ["medium", 2.0], ["medium", 1.5], ["low", 1.5], ["low", 1.1], ["low", 0.8]]
const SLOW := 18.4			# milliseconds a frame: a little under 55 a second
var level := "high"
var pixels := 3.4
var step := 0
var hold := false			# tests and the speed test do not want the picture to change by itself
var world: World
var force := {}			# the check for flicker says here how to draw: { mode, k, msaa, aa }
var views: Array[Viewport] = []		# the two halves of the picture when two are playing; otherwise empty, and the window itself is meant
var _times := PackedFloat32Array()
var _last := 0
var _rest := 6.0			# seconds to wait before measuring (again)
var _easy := 0.0			# seconds in a row with a lot of room to spare
var _bad := {}				# steps that were too slow in this session
var eyes: Array[CameraAttributesPractical] = []		# the automatic exposure of every camera; cameras put theirs in here
const ADAPT := 0.9			# how fast they get used to the light
var _anew := 0


func _ready() -> void: process_mode = PROCESS_MODE_ALWAYS; Bus.settings_changed.connect(apply); get_viewport().size_changed.connect(_scale); RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


func guess() -> String:
	var n := RenderingServer.get_video_adapter_name().to_lower(); var t := RenderingServer.get_video_adapter_type()
	if t == RenderingDevice.DEVICE_TYPE_CPU or n.contains("llvmpipe") or n == "": return "low"
	if n.contains("apple"): return "high" if n.contains("pro") or n.contains("max") or n.contains("ultra") else "medium"
	return "high" if t == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU else "medium"


func pick() -> void:
	var s: Dictionary = Save.state.settings
	if LEVELS.has(s.quality): level = s.quality; pixels = LEVELS[level].pixels; return
	step = clampi(int(s.get("step", -1)), -1, STEPS.size() - 1); if step < 0: step = { "high": 0, "medium": 3, "low": 5 }[guess()]
	level = STEPS[step][0]; pixels = STEPS[step][1]


func automatic() -> bool: return not LEVELS.has(Save.state.settings.quality)


## Whenever the size of the picture or the way it is drawn changes, the engine forgets how bright it was and starts from its brightest: a white flash that takes a second to go away.
## So for three frames the eyes get used to the light all at once.
func look_again() -> void: _anew = 3; _adapt(get_process_delta_time())
func _adapt(dt: float) -> void: for e in eyes: e.auto_exposure_speed = ADAPT if _anew == 0 and not _one.has(e) else 1.0 / maxf(dt, 0.0005)
## The same for one player only, whose surroundings have changed all at once. The other one's eyes are left alone.
var _one := {}
func look_again_only(e: CameraAttributesPractical) -> void: _one[e] = 4; _adapt(get_process_delta_time())


## Watches how long frames really take while someone is playing. Loading, menus, other windows and single hiccups do not count.
func _process(dt: float) -> void:
	if _anew or _one.size():
		_anew = maxi(_anew - 1, 0); for e: CameraAttributesPractical in _one.keys(): _one[e] -= 1; if _one[e] <= 0: _one.erase(e)
		_adapt(dt)
	var now := Time.get_ticks_usec(); var ms := (now - _last) / 1000.0; _last = now
	if hold or not automatic() or world == null or DisplayServer.get_name() == "headless" or get_tree().paused or not get_window().has_focus() or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: _times.clear(); _rest = maxf(_rest, 1.5); return
	if _rest > 0.0: _rest -= dt; return
	_times.append(ms); if _times.size() < 90 and ms * _times.size() < 4000.0: return
	_times.sort(); var mid := _times[_times.size() / 2]; var n := _times.size(); var sum := 0.0; for i in int(n * 0.9): sum += _times[i]
	_times.clear(); var gpu := 0.0; for v in _drawn(get_viewport()): gpu += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())
	judge(maxf(mid, sum / maxf(int(n * 0.9), 1)), gpu, DisplayServer.screen_get_refresh_rate())


## Decides what to do about pictures that usually take this many milliseconds, of which the graphics chip worked for so many, on a screen of so many hertz.
func judge(usual: float, gpu: float, hz: float) -> void:
	var limit := maxf(SLOW, 1120.0 / hz) if hz > 10.0 else SLOW		# a 50 or 30 Hz screen is not a slow computer
	if usual > limit and step < STEPS.size() - 1: _bad[step] = true; _go(step + (3 if usual > 45.0 else 2 if usual > 27.0 else 1)); return
	_easy = _easy + 2.0 if gpu > 0.2 and gpu < 8.0 and usual < limit else 0.0
	if _easy > 24.0 and step > 0 and not _bad.has(step - 1): _go(step - 1)


func _go(to: int) -> void:
	step = clampi(to, 0, STEPS.size() - 1); _easy = 0.0; _rest = 4.0; Save.state.settings.step = step; Save.touch(); print("picture: now %s, %.1f million pixels" % STEPS[step]); apply()


## Two pictures cost more than one. On Automatic it begins two steps lower, and finds its way from there; afterwards it is as it was.
var _alone := -1
func pair(on: bool) -> void:
	if hold or not automatic() or DisplayServer.get_name() == "headless": return
	if on: _alone = step; _go(step + 2)
	elif _alone >= 0: _bad.clear(); _go(_alone); _alone = -1


func apply() -> void:
	Goat.polite = Save.state.settings.goats == "polite"; pick(); var s: Dictionary = Save.state.settings; var q: Dictionary = LEVELS[level]; var vp := get_viewport()
	RenderingServer.directional_shadow_atlas_set_size(q.shadow, true); for v in _drawn(vp): v.mesh_lod_threshold = q.lod; v.use_occlusion_culling = true
	_scale(); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if s.vsync else DisplayServer.VSYNC_DISABLED)
	if world and world.mood:
		if world.drains and world.drains.inside: _dress(world.drains.env)
		if world.deep: world.deep.dress()
		if world.unplace: world.unplace.dress()
		_dress(world.mood.env); world.mood.sun.directional_shadow_max_distance = q.far; world.mood.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q.splits == 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; world.terrain.grass.set_amount(q.grass); if world.wheat: world.wheat.set_amount(q.grass)
		if world.mood.current != s.mood and (world.mood.list.has(s.mood) or s.mood == "passes"): world.mood.apply(s.mood)


func _dress(e: Environment) -> void:
	var q: Dictionary = LEVELS[level]; e.ssao_enabled = q.ssao; e.ssil_enabled = q.ssil; e.ssr_enabled = q.ssr; e.sdfgi_enabled = q.gi; e.volumetric_fog_enabled = q.fog
	e.ssil_intensity = 1.1; e.ssil_radius = 4.0; e.ssr_max_steps = 48; e.sdfgi_use_occlusion = true; e.sdfgi_cascades = 4; e.sdfgi_min_cell_size = 0.25; e.sdfgi_energy = 1.1; e.sdfgi_bounce_feedback = 0.4


## Draws an empty scene for a moment with everything this level uses, before any model is loaded. Each model's shaders are then prepared once, behind the loading screen.
## It also keeps clear of a standstill in Godot 4.8, which can happen when its extra set of shaders is first asked for while many models are still waiting for theirs.
func warm(at: Node) -> void:
	pick(); var stage := Node3D.new(); var cam := Camera3D.new(); var we := WorldEnvironment.new(); var sun := DirectionalLight3D.new(); we.environment = Environment.new(); sun.shadow_enabled = true; _dress(we.environment); _scale()
	stage.add_child(we); stage.add_child(sun); stage.add_child(cam); at.add_child(stage); cam.make_current(); for i in 3: await RenderingServer.frame_post_draw
	at.remove_child(stage); stage.free()


## Draws the 3D picture at a sensible number of pixels and lets the scaler rebuild the rest.
func _scale() -> void:
	for v in _drawn(get_viewport()): _scale_one(v)
	look_again()
func _drawn(root: Viewport) -> Array[Viewport]:
	if views.size(): return views
	var one: Array[Viewport] = [root]; return one
func _scale_one(vp: Viewport) -> void:
	if not force.is_empty(): vp.scaling_3d_scale = force.k; vp.scaling_3d_mode = force.mode; vp.msaa_3d = force.get("msaa", Viewport.MSAA_DISABLED); vp.screen_space_aa = force.get("aa", Viewport.SCREEN_SPACE_AA_DISABLED); vp.use_taa = false; return
	var q: Dictionary = LEVELS[level]; var px := Vector2(get_viewport().get_visible_rect().size); if get_window(): px = Vector2(get_window().size)
	var alone := one_by_one(); var k := 1.0 if alone and not automatic() else clampf(sqrt(pixels * 1e6 / maxf(px.x * px.y, 1.0)), 0.5, 1.0); var on := chip(); var mode := way_up(on.driver, "spatial" if alone else q.scaler, k, on.metalfx)
	vp.scaling_3d_scale = k; vp.scaling_3d_mode = mode; vp.msaa_3d = Viewport.MSAA_4X if alone else q.msaa; vp.use_taa = false; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if from_older_frames(mode) else Viewport.SCREEN_SPACE_AA_FXAA


## Settings > Edges. Normally FSR 2 smooths them by putting every picture together from the last few. "msaa" looks at each frame by itself, with four samples for every edge and at the full size of the screen; on Automatic it still draws less when the computer is too slow.
func one_by_one() -> bool: return Save.state.settings.get("edges", "fsr2") == "msaa" and level != "low"


## How the 3D picture is brought up to the size of the screen.
## On Windows it is FSR 2. It moves the camera by a part of a pixel in every frame, and that is how it found the one row of broken pixels in the windows that made the picture flash white up to 0.15.0; see shaders/window.gdshader and Cleaner.
## A Mac (Metal) keeps what it got in 0.15.0: MetalFX Spatial, or plain scaling without it, and nothing that mixes in older frames.
static func way_up(driver: String, scaler: String, k: float, metalfx: bool) -> Viewport.Scaling3DMode:
	if driver == "metal": return Viewport.SCALING_3D_MODE_METALFX_SPATIAL if metalfx else Viewport.SCALING_3D_MODE_BILINEAR
	if driver == "": return Viewport.SCALING_3D_MODE_BILINEAR		# no graphics chip at all
	if scaler == "temporal": return Viewport.SCALING_3D_MODE_FSR2
	return Viewport.SCALING_3D_MODE_FSR if k < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR


static func from_older_frames(mode: Viewport.Scaling3DMode) -> bool: return mode in [Viewport.SCALING_3D_MODE_FSR2, Viewport.SCALING_3D_MODE_METALFX_TEMPORAL]


var pretend := {}			# what tests say the graphics chip is: { "driver": "metal", "metalfx": true }
func chip() -> Dictionary:
	if not pretend.is_empty(): return pretend
	var rd := RenderingServer.get_rendering_device(); if rd == null: return { "driver": "", "metalfx": false }
	return { "driver": RenderingServer.get_current_rendering_driver_name(), "metalfx": rd.has_feature(RenderingDevice.SUPPORTS_METALFX_SPATIAL) }
