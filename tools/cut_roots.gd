extends Node
## The roots of the banyan stood in the jungle as brown boards with roots painted on them: their picture had lost its holes when it was packed for the game. In the original (0 A.D., CC BY-SA 3.0) the brown
## between the roots is not there. This cuts it out again; the left third of the picture is plain bark and stays whole. Run it once more and it changes nothing.
##   godot --headless --path . res://tools/cut_roots.tscn        (then in jungle.gltf the material wants "alphaMode": "MASK", and Godot an import run)
const PICTURE := "res://assets/jungle/textures/jungle_banyan_trunk_1.webp"
const BARK := 0.352		# so much of the width is bark


func _ready() -> void:
	var i := Image.load_from_file(ProjectSettings.globalize_path(PICTURE)); i.convert(Image.FORMAT_RGBA8); var w := i.get_width(); var h := i.get_height()
	if i.detect_alpha() != Image.ALPHA_NONE: print("the roots are cut out already"); get_tree().quit(); return
	var brown := Color(0, 0, 0); var n := 0
	for y in range(8, 60): for x in range(int(w * 0.80), int(w * 0.98)): brown += i.get_pixel(x, y); n += 1
	brown /= float(n); var from := int(w * BARK); print("the brown between the roots is %s" % brown)
	var gone := PackedByteArray(); gone.resize(w * h); var like := func(x: int, y: int) -> float: var c := i.get_pixel(x, y); return Vector3(c.r - brown.r, c.g - brown.g, c.b - brown.b).length()
	for y in h: for x in range(from, w): if like.call(x, y) < 0.085: gone[y * w + x] = 1
	_small(gone, w, h, from, 1, 40); _small(gone, w, h, from, 0, 24)		# specks of brown in a root are bark, and specks of bark in the air are not there
	var holes := 0; for b in gone: holes += b
	var near := i.duplicate() as Image		# the colour of the nearest root goes on under the holes, so that no brown shines through at the edges
	for step in 10:
		var was := gone.duplicate(); var pic := near.duplicate() as Image
		for y in h: for x in range(from, w):
			if was[y * w + x] == 0: continue
			var sum := Color(0, 0, 0, 0); var k := 0
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1)]:
				var q := Vector2i(clampi(x + o.x, from, w - 1), posmod(y + o.y, h)); if was[q.y * w + q.x] == 0: sum += pic.get_pixel(q.x, q.y); k += 1
			if k > 0: near.set_pixel(x, y, sum / float(k)); gone[y * w + x] = 0
		if step == 0: for y in h: for x in range(from, w): if was[y * w + x] == 1: i.set_pixel(x, y, Color(0, 0, 0, 0))
	var bark := Color(0, 0, 0); var m := 0
	for y in range(0, h, 4): for x in range(from, w, 4): if i.get_pixel(x, y).a > 0.5: bark += i.get_pixel(x, y); m += 1
	bark /= float(maxi(m, 1))
	for y in h: for x in range(from, w): if i.get_pixel(x, y).a < 0.5: var c := near.get_pixel(x, y) if gone[y * w + x] == 0 else bark; i.set_pixel(x, y, Color(c.r, c.g, c.b, 0.0))
	print("cut out %.1f %% of the picture, saved %d" % [100.0 * holes / float(w * h), i.save_webp(ProjectSettings.globalize_path(PICTURE), false)]); get_tree().quit()


## Patches of one kind that are smaller than so many points become the other kind.
func _small(map: PackedByteArray, w: int, h: int, from: int, kind: int, least: int) -> void:
	var seen := PackedByteArray(); seen.resize(w * h)
	for y in h: for x in range(from, w):
		if seen[y * w + x] or map[y * w + x] != kind: continue
		var patch := [Vector2i(x, y)]; seen[y * w + x] = 1; var i := 0
		while i < patch.size():
			var p: Vector2i = patch[i]; i += 1
			for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q := p + o; if q.x < from or q.x >= w or q.y < 0 or q.y >= h or seen[q.y * w + q.x] or map[q.y * w + q.x] != kind: continue
				seen[q.y * w + q.x] = 1; patch.append(q)
		if patch.size() < least: for p: Vector2i in patch: map[p.y * w + p.x] = 1 - kind
