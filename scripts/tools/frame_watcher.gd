class_name FrameWatcher extends RefCounted
## Measures every finished frame of one view on the graphics chip: average red, green and blue, and how much of it, in spots of 16 by 16 pixels, was brighter than in the frame before and in the frame after.
## The numbers come back two or three frames later, so the game runs at its real speed. The pictures of the worst flash are kept.

const RING := 8
const BIG := 5.0				# out of 255
const LEAST := 8.0				# out of 255: a spot that stands out less than this is not called a flash
var view: Viewport
var size := Vector2i()
var rows: Array[PackedInt64Array] = []		# one for every frame, in order: r, g, b, light, dark, most_light, most_dark; from light on they speak of the frame before
var asked := 0
var here := 0
var worst := 0					# pixels in the biggest flash so far (more than there are if all of the picture became brighter), and which frame it was
var worst_at := -1
var big := 0					# frames so far in which the whole picture jumped by BIG or more
var _rd: RenderingDevice
var _shader: RID
var _pipe: RID
var _sampler: RID
var _sums: RID
var _ring: Array[RID] = []
var _kept: Array[RID] = []
var _n := 0
var _save := -1				# which frame of the ring to put aside at the next look


func _init(v: Viewport) -> void: view = v; _rd = RenderingServer.get_rendering_device(); RenderingServer.call_on_render_thread(_start)


func ready() -> bool: return _pipe.is_valid()


func _start() -> void:
	var code := (load("res://shaders/frame_stats.glsl") as RDShaderFile).get_spirv(); if code.compile_error_compute != "": push_error(code.compile_error_compute); return
	_shader = _rd.shader_create_from_spirv(code); _pipe = _rd.compute_pipeline_create(_shader); _sampler = _rd.sampler_create(RDSamplerState.new()); _sums = _rd.storage_buffer_create(32)


func _pictures(to: Vector2i) -> void:
	for t in _ring + _kept: _rd.free_rid(t)
	_ring.clear(); _kept.clear(); size = to; _n = 0; var f := RDTextureFormat.new(); f.format = RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM; f.width = to.x; f.height = to.y; f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	for i in RING: _ring.append(_rd.texture_create(f, RDTextureView.new()))
	for i in 2: _kept.append(_rd.texture_create(f, RDTextureView.new()))


func begin() -> void: rows.clear(); asked = 0; here = 0; worst = 0; worst_at = -1; big = 0; _n = 0; _save = -1


## Call it right after a frame was drawn.
func look() -> void: RenderingServer.call_on_render_thread(_look)
func _look() -> void:
	var t := RenderingServer.texture_get_rd_texture(view.get_texture().get_rid()); if not t.is_valid() or not _pipe.is_valid(): return
	var is_ := _rd.texture_get_format(t); if Vector2i(is_.width, is_.height) != size: _pictures(Vector2i(is_.width, is_.height))
	_put_aside(); _rd.buffer_clear(_sums, 0, 32); var u: Array[RDUniform] = []; var a := RDUniform.new(); a.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; a.binding = 0; a.add_id(_sampler); a.add_id(t); u.append(a)
	for i in 3: var g := RDUniform.new(); g.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; g.binding = 1 + i; g.add_id(_ring[posmod(_n - i, RING)]); u.append(g)
	var b := RDUniform.new(); b.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER; b.binding = 4; b.add_id(_sums); u.append(b); var about := PackedInt32Array([size.x, size.y, _n]).to_byte_array(); about.append_array(PackedFloat32Array([LEAST]).to_byte_array())
	var l := _rd.compute_list_begin(); _rd.compute_list_bind_compute_pipeline(l, _pipe); _rd.compute_list_bind_uniform_set(l, UniformSetCacheRD.get_cache(_shader, 0, u), 0); _rd.compute_list_set_push_constant(l, about, about.size())
	@warning_ignore("integer_division")
	_rd.compute_list_dispatch(l, (size.x + 15) / 16, (size.y + 15) / 16, 1); _rd.compute_list_end()
	rows.append(PackedInt64Array()); _rd.buffer_get_data_async(_sums, _got.bind(asked, _n)); asked += 1; _n += 1


func _put_aside() -> void:
	if _save < 0: return
	for k in 2: _rd.texture_copy(_ring[posmod(_save + k, RING)], _kept[k], Vector3.ZERO, Vector3.ZERO, Vector3(size.x, size.y, 1), 0, 0, 0, 0)
	_save = -1


func _got(d: PackedByteArray, i: int, n: int) -> void:
	here += 1; if i >= rows.size(): return
	var r := PackedInt64Array(); for k in 8: r.append(d.decode_u32(k * 4))
	rows[i] = r; var was: PackedInt64Array = rows[i - 1] if i > 0 else PackedInt64Array()
	var all := maxi(size.x * size.y, 1); var jump := float(maxi(absi(r[0] - was[0]), maxi(absi(r[1] - was[1]), absi(r[2] - was[2])))) / all if was.size() == 8 else 0.0; if jump > BIG: big += 1
	if _n - n >= RING - 3 or n < 2: return		# too late, the pictures have been used again
	# This frame is brighter altogether than the one before, or parts of the one before stood out: put them aside while they are still there. Not here: the engine is between two frames now, and would forget it.
	var whole := int(all * (1.0 + jump / 255.0)) if jump > BIG and r[0] + r[1] + r[2] > was[0] + was[1] + was[2] else 0
	if whole > worst: worst = whole; worst_at = i; _save = n - 1
	elif r[3] > worst: worst = r[3]; worst_at = i - 1; _save = n - 2


## The frame before the biggest flash and the flash itself, side by side. Null if there was none.
func picture() -> Image:
	if worst_at < 0: return null
	_put_aside()		# if the last flash came at the very end
	var im: Array[Image] = []; for k in 2: im.append(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, _rd.texture_get_data(_kept[k], 0)))
	var out := Image.create(size.x * 2, size.y, false, Image.FORMAT_RGBA8); for k in 2: out.blit_rect(im[k], Rect2i(Vector2i.ZERO, size), Vector2i(size.x * k, 0))
	return out


func done() -> bool: return here >= asked


func close() -> void: RenderingServer.call_on_render_thread(_close)
func _close() -> void:
	for t in _ring + _kept: _rd.free_rid(t)
	_ring.clear(); _kept.clear(); size = Vector2i(); for r in [_sums, _sampler, _shader]: if r.is_valid(): _rd.free_rid(r)
	_pipe = RID(); _shader = RID(); _sums = RID(); _sampler = RID()
