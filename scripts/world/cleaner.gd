class_name Cleaner extends CompositorEffect
## Goes over the 3D picture of every view just before the scaler, the glow and the automatic exposure get it, and takes out pixels that are not numbers. See shaders/clean.glsl.
## Runs on the engine's drawing thread. When the graphics chip cannot do it, the picture simply stays as it is.

const LIMIT := 100.0			# the sun is 54, a lamp 20, and white on the screen is reached at about 10
static var all: Array[Cleaner] = []
static var off := false			# only counts: the check for flicker compares with and without
var broken := 0					# how many pixels were no numbers since the game started; known only while somebody asks, see ask()
var bright := 0
var where := Vector2i(-1, -1)	# the first of them
var _rd: RenderingDevice
var _shader: RID
var _pipe: RID
var _count: RID
var _waiting := false


## The two that belong in every world: one after the solid things and the sky, before the sea and the indirect light look at them, and one at the very end.
static func crew() -> Compositor:
	all = [Cleaner.new(EFFECT_CALLBACK_TYPE_POST_SKY), Cleaner.new(EFFECT_CALLBACK_TYPE_POST_TRANSPARENT)]; var list: Array[CompositorEffect] = []; list.assign(all)
	var c := Compositor.new(); c.compositor_effects = list; return c		# the list has to be handed over whole; what the getter gives back is a copy


## Fetches the counts from the graphics chip without waiting for it; they arrive two or three frames later.
func ask() -> void:
	if _waiting or not _count.is_valid(): return
	_waiting = true; RenderingServer.call_on_render_thread(func() -> void: if _rd.buffer_get_data_async(_count, _told) != OK: _waiting = false)
func _told(d: PackedByteArray) -> void: _waiting = false; if d.size() >= 16: broken = d.decode_u32(0); bright = d.decode_u32(4); where = Vector2i(d.decode_u32(8), d.decode_u32(12)) if broken else where
## For the check for flicker: how many it has seen up to this frame, told later.
func tell(to: Callable) -> void: RenderingServer.call_on_render_thread(func() -> void: if _count.is_valid(): _rd.buffer_get_data_async(_count, func(d: PackedByteArray) -> void: to.call(d.decode_u32(0) if d.size() >= 4 else 0)))
static func sum() -> int: return all.reduce(func(n: int, c: Cleaner) -> int: return n + c.broken, 0)


func _init(stage := EFFECT_CALLBACK_TYPE_POST_TRANSPARENT) -> void:
	effect_callback_type = stage; _rd = RenderingServer.get_rendering_device(); if _rd: RenderingServer.call_on_render_thread(_start)


func _start() -> void:
	var file := load("res://shaders/clean.glsl") as RDShaderFile; if file == null: return
	var code := file.get_spirv(); if code == null or code.compile_error_compute != "": push_warning("picture: the cleaner is not used (%s)" % (code.compile_error_compute if code else "")); return
	_shader = _rd.shader_create_from_spirv(code); if _shader.is_valid(): _pipe = _rd.compute_pipeline_create(_shader); _count = _rd.storage_buffer_create(16, PackedInt32Array([0, 0, 0, 0]).to_byte_array())


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_rd):
		if _shader.is_valid(): _rd.free_rid(_shader)		# the pipeline goes with it
		if _count.is_valid(): _rd.free_rid(_count)


func _render_callback(_stage: int, data: RenderData) -> void:
	if not _pipe.is_valid() or (off and effect_callback_type == EFFECT_CALLBACK_TYPE_POST_SKY): return
	var b := data.get_render_scene_buffers() as RenderSceneBuffersRD; if b == null: return
	var size := b.get_internal_size(); if size.x < 1 or size.y < 1 or (effect_callback_type == EFFECT_CALLBACK_TYPE_POST_SKY and b.get_msaa_3d() != RenderingServer.VIEWPORT_MSAA_DISABLED): return		# with MSAA the picture is only put together at the end
	var picture := RDUniform.new(); picture.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; picture.binding = 0; picture.add_id(b.get_color_layer(0))
	var tally := RDUniform.new(); tally.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER; tally.binding = 1; tally.add_id(_count)
	var about := PackedInt32Array([size.x, size.y]).to_byte_array(); about.append_array(PackedFloat32Array([LIMIT, 1.0 if off else 0.0]).to_byte_array())
	var l := _rd.compute_list_begin(); _rd.compute_list_bind_compute_pipeline(l, _pipe); _rd.compute_list_bind_uniform_set(l, UniformSetCacheRD.get_cache(_shader, 0, [picture, tally]), 0); _rd.compute_list_set_push_constant(l, about, about.size())
	@warning_ignore("integer_division")
	_rd.compute_list_dispatch(l, (size.x + 7) / 8, (size.y + 7) / 8, 1); _rd.compute_list_end()
