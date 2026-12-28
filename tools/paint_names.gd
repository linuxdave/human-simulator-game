extends Node
## Paints the other names of the shops of New Nibbling (MuseNames.MORE) into one picture, assets/signs/names.webp: a layer for each trade, with three boards one below the other, 1024 x 170.7 each.
## Every board has its own colours, one of fifteen kinds of letters (tools/city_dress/fonts, see where_from.json) and one of seven ways to be made. The little pictures are those of tools/paint_shops.gd.
## godot --headless --path . res://tools/paint_names.tscn [-- see out.jpg]     Then import once (godot --headless --import).
const OUT := "res://assets/signs/names.webp"
const ACROSS := 4
const W := 1024.0
const H := 512.0 / 3.0
const FONTS: Dictionary = preload("res://tools/city_dress/paint_prints.gd").FONTS
var shops: Node
var pen: Node
var faces := {}


func _ready() -> void:
	shops = load("res://tools/paint_shops.gd").new(); pen = load("res://tools/paint_signs.gd").new(); pen.begin(); shops.pen = pen; var plain_: Font = pen.font.base_font
	for k: String in FONTS: var f := FontFile.new(); f.load_dynamic_font(ProjectSettings.globalize_path("res://tools/city_dress/fonts/" + FONTS[k])); faces[k] = f
	var n := MuseTrades.ALL.size(); var down := ceili(float(n) / ACROSS); var all := Image.create_empty(1024 * ACROSS, 512 * down, false, Image.FORMAT_RGB8); var svg: Array[String] = []
	for i in n:
		var s := ""
		for v in 3: s += "<g clip-path='url(#b%d)'><g transform='translate(0 %.3f)'>%s</g></g>" % [v, H * v, _board(i, v, plain_)]
		svg.append("<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 1024 512' width='1024' height='512'><defs>%s</defs>%s</svg>" % ["".join(range(3).map(func(v: int) -> String: return "<clipPath id='b%d'><rect x='0' y='%.3f' width='1024' height='%.3f'/></clipPath>" % [v, H * v, H])), s])
	var pics: Array[Image] = []; pics.resize(n); var job := WorkerThreadPool.add_group_task(func(i: int) -> void: var im := Image.new(); im.load_svg_from_string(svg[i], 1.0); im.convert(Image.FORMAT_RGB8); pics[i] = im, n); WorkerThreadPool.wait_for_group_task_completion(job)
	for i in n: all.blit_rect(pics[i], Rect2i(0, 0, 1024, 512), Vector2i(i % ACROSS * 1024, i / ACROSS * 512))
	all.save_webp(OUT, true, 0.93); var at := OUT + ".import"
	if not FileAccess.file_exists(at): var f := FileAccess.open(at, FileAccess.WRITE); f.store_string("[remap]\n\nimporter=\"2d_array_texture\"\ntype=\"CompressedTexture2DArray\"\n\n[deps]\n\nsource_file=\"%s\"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality=false\ncompress/lossy_quality=0.7\ncompress/hdr_compression=1\ncompress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\nslices/horizontal=%d\nslices/vertical=%d\n" % [OUT, ACROSS, down]); f.close()
	var a := OS.get_cmdline_user_args(); var p := a.find("see"); if p >= 0: all.resize(all.get_width() / 2, all.get_height() / 2, Image.INTERPOLATE_LANCZOS); all.save_jpg(a[p + 1], 0.9)
	print("NAMES | %d boards painted" % (n * 3)); shops.free(); pen.free(); get_tree().quit()


func _rect(x: float, y: float, w: float, h: float, fill: String, more := "") -> String: return "<rect x='%.1f' y='%.1f' width='%.1f' height='%.1f' fill='%s' %s/>" % [x, y, w, h, fill, more]
func _dot(x: float, y: float, r: float, fill: String, more := "") -> String: return "<circle cx='%.1f' cy='%.1f' r='%.1f' fill='%s' %s/>" % [x, y, r, fill, more]
## How well two colours can be told apart (WCAG: 1 to 21), and which of two is the better one on a ground.
func _apart(a: String, b: String) -> float: var x := Color(a).srgb_to_linear().get_luminance() + 0.05; var y := Color(b).srgb_to_linear().get_luminance() + 0.05; return maxf(x, y) / minf(x, y)
func _star(x: float, y: float, r: float, fill: String) -> String: return "<path d='M%sZ' fill='%s'/>" % ["L".join(range(10).map(func(i: int) -> String: var q := (r if i % 2 == 0 else r * 0.42); var b := TAU * i / 10.0 - PI * 0.5; return "%.1f %.1f" % [x + cos(b) * q, y + sin(b) * q])), fill]


## A line of letters in one of the hands, as large as its box allows; how: "" flat, "shade": a second one behind it, "rim": an outline round it.
func _letters(text: String, face: String, r: Rect2, ink: String, how := "", other := "", plain_: Font = null, left := false) -> String:
	if face == "": pen.font.base_font = plain_; pen.font.variation_opentype = { pen.ts.name_to_tag("wght"): 560 }; pen.font.spacing_glyph = 40
	else: pen.font.base_font = faces[face]; pen.font.variation_opentype = {}; pen.font.spacing_glyph = { "bebas": 10, "limelight": 6, "rye": 6, "abril": 4, "elite": 2 }.get(face, 0)
	var o: Array = pen._outline(text); var b: Rect2 = o[1]; var k := minf(r.size.x / b.size.x, r.size.y / b.size.y); var x := r.position.x + (0.0 if left else (r.size.x - b.size.x * k) * 0.5) - b.position.x * k; var y := r.position.y + (r.size.y - b.size.y * k) * 0.5 - b.position.y * k
	var one := func(dx: float, dy: float, c: String, more := "") -> String: return "<path transform='translate(%.2f %.2f) scale(%.5f)' d='%s' fill='%s' %s/>" % [x + dx, y + dy, k, o[0], c, more]
	match how:
		"shade": return one.call(5.0, 5.5, other) + one.call(0.0, 0.0, ink)
		"rim": return one.call(0.0, 0.0, other, "stroke='%s' stroke-width='%.1f' stroke-linejoin='round'" % [other, 13.0 / k]) + one.call(0.0, 0.0, ink)
	return one.call(0.0, 0.0, ink)


func _board(i: int, v: int, plain_: Font) -> String:
	var t: Array = MuseTrades.ALL[i]; var q: Array = MuseNames.MORE[t[MuseTrades.ID]][v]; var c: Array = MuseNames.SCHEMES[q[3]]; var board := "#" + String(c[0]); var ink := "#" + String(c[1]); var edge := "#" + String(c[2]); var cb := Color(board); var deep := "#" + cb.darkened(0.42 if cb.get_luminance() < 0.5 else 0.22).to_html(false); var paper: String = shops.PAPER; var ci := Color(ink)
	var dark := board if cb.get_luminance() < 0.22 else ink if ci.get_luminance() < 0.22 else "#2a2622"; var name_: String = q[0]; var line: String = q[1]; var face: String = q[2]; var icon: String = t[MuseTrades.ICON]; var tiles := name_.length() <= 13 and name_.length() >= 4
	var ways: Array = ["ends", "tail", "bulbs", "frame", "band"]; if tiles and face in ["bungee", "luckiest", "alfa", "titan", "chewy"]: ways.append("tiles"); ways.append("tiles")
	if face in ["rye", "marker", "elite", "caveat"]: ways = ["planks", "planks", "tail", "frame"]
	if face in ["limelight", "monoton"]: ways = ["bulbs", "bulbs", "frame", "ends"]
	var second := edge if _apart(edge, board) > 3.4 else ink; var on_edge := dark if _apart(dark, edge) > 3.0 else paper; var way: String = ways[(i * 5 + v * 3 + i / 7) % ways.size()]; var how: String = "shade" if (i + v) % 3 < 2 and face != "monoton" else ""; var s := _rect(0, 0, W, H, board) + _rect(0, 0, W, 24, "#ffffff", "fill-opacity='0.06'") + _rect(0, H - 26, W, 26, "#000000", "fill-opacity='0.12'"); var stars := ["", ""]
	match way:
		"ends":
			var both := name_.length() <= 13; var l := 160.0; var r := 160.0 if both else 40.0; s += "<rect x='9' y='9' width='1006' height='%.1f' rx='16' fill='none' stroke='%s' stroke-width='5'/>" % [H - 18.0, edge]
			for x: float in ([86.0, 938.0] if both else [86.0]): s += _dot(x, H * 0.5, 58, paper, "stroke='%s' stroke-width='5'" % edge) + shops._icon(icon, Rect2(x - 41, H * 0.5 - 41, 82, 82), dark)
			s += _letters(name_, face, Rect2(l, 22, W - l - r, 88), ink, how, deep) + _letters(line, "", Rect2(l + 30, 127, W - l - r - 60, 19), ink, "", "", plain_)
		"tail":
			for j in 7: s += "<path d='M%f 0h34l-52 %f h-34Z' fill='%s' fill-opacity='%.2f'/>" % [770.0 + j * 52.0, H, edge, 0.35 + j * 0.10]
			s += _dot(905, H * 0.5, 66, paper, "stroke='%s' stroke-width='6'" % edge) + shops._icon(icon, Rect2(857, H * 0.5 - 48, 96, 96), dark); s += _letters(name_, face, Rect2(36, 20, 730, 92), ink, how, deep, null, true) + _letters(line, "", Rect2(38, 128, 690, 20), second, "", "", plain_, true)
		"bulbs":
			s += "<rect x='7' y='7' width='1010' height='%.1f' rx='10' fill='none' stroke='%s' stroke-width='14'/>" % [H - 14.0, deep]
			for j in 32: for y: float in [14.0, H - 14.0]: s += _dot(16.0 + j * 32.0, y, 8.5, "#fff2c0", "stroke='%s' stroke-width='2'" % edge)
			for y: float in [49.0, H * 0.5, H - 49.0]: for x: float in [14.0, W - 14.0]: s += _dot(x, y, 8.5, "#fff2c0", "stroke='%s' stroke-width='2'" % edge)
			s += _letters(name_, face, Rect2(48, 33, W - 96, 76), ink, how, deep) + _letters(line, "", Rect2(150, 121, W - 300, 17), second, "", "", plain_)
		"frame":
			s += "<path d='M34 8H990L1016 34V%.1fL990 %.1fH34L8 %.1fV34Z' fill='none' stroke='%s' stroke-width='6'/><path d='M42 19H982L1005 42V%.1fL982 %.1fH42L19 %.1fV42Z' fill='none' stroke='%s' stroke-width='2'/>" % [H - 34, H - 8, H - 34, edge, H - 42, H - 19, H - 42, edge]
			s += _letters(name_, face, Rect2(60, 30, W - 120, 80), ink, how, deep) + _letters(line, "", Rect2(190, 124, W - 380, 18), ink, "", "", plain_); for x: float in [120.0, 150.0, W - 150.0, W - 120.0]: s += _star(x, 133, 12, edge)
		"band":
			for j in 17: s += _dot(j * 64.0, H - 2.0, 33, edge)
			s += _rect(0, 0, W, 12, edge) + shops._icon(icon, Rect2(28, 24, 104, 104), dark if Color(dark).get_luminance() < cb.get_luminance() - 0.15 else paper) + _letters(name_, face, Rect2(160, 22, W - 190, 80), ink, how, deep) + _letters(line, "", Rect2(170, 113, W - 210, 16), ink, "", "", plain_)
		"tiles":
			var letters := name_.length(); var size := minf(W / (letters + 0.4), 118.0); var x := (W - size * letters) * 0.5; var n := 0
			for j in letters:
				var ch := name_[j]; if ch != " ": var on := n % 2 == 0; n += 1; s += "<g transform='rotate(%.1f %.1f %.1f)'>" % [[-3.0, 2.0, 0.0, 3.5, -2.0][(i + j) % 5], x + size * 0.5, 66.0] + _rect(x + 4, 66.0 - size * 0.5 + 4, size - 8, size - 8, deep, "rx='12' transform='translate(4 5)'") + _rect(x + 4, 66.0 - size * 0.5 + 4, size - 8, size - 8, paper if on else edge, "rx='12'") + _letters(ch, face, Rect2(x + size * 0.18, 66.0 - size * 0.32, size * 0.64, size * 0.64), dark if on else on_edge) + "</g>"
				x += size
			s += _letters(line, "", Rect2(120, 136, W - 240, 18), ink, "", "", plain_)
		"planks":
			for j in 3: s += _rect(0, H / 3.0 * j, W, H / 3.0, "#000000", "fill-opacity='%.2f'" % [0.0, 0.07, 0.03][(i + j) % 3]) + _rect(0, H / 3.0 * j - 1.5, W, 3, "#000000", "fill-opacity='0.35'")
			for x: float in [18.0, W - 18.0]: for j in 3: s += _dot(x, H / 3.0 * (j + 0.5), 5, "#1a1a1c", "fill-opacity='0.8'")
			s += "<g transform='rotate(%.1f 512 85)'>" % [-0.8, 0.6, -0.4][(i + v) % 3] + _letters(name_, face, Rect2(150, 18, W - 190, 94), ink, how, deep) + "</g>" + _letters(line, "", Rect2(170, 128, W - 230, 19), ink, "", "", plain_) + shops._icon(icon, Rect2(36, H * 0.5 - 48, 96, 96), dark if Color(dark).get_luminance() < cb.get_luminance() - 0.15 else paper)
	return s
