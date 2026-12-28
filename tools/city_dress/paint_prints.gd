extends Node
## Paints everything in prints.gd into one book, assets/city_dress/print_color.webp, and writes down which page is which (tools/city_dress/prints.json).
## Godot --headless --path . res://tools/city_dress/paint_prints.tscn
const DressPrints := preload("res://tools/city_dress/prints.gd")
const ACROSS := 8
const PAGE := 512
const FONTS := { "bungee": "bungee/Bungee-Regular.ttf", "lobster": "lobster/Lobster-Regular.ttf", "rye": "rye/Rye-Regular.ttf", "monoton": "monoton/Monoton-Regular.ttf", "pacifico": "pacifico/Pacifico-Regular.ttf", "abril": "abrilfatface/AbrilFatface-Regular.ttf", "marker": "permanentmarker/PermanentMarker-Regular.ttf", "luckiest": "luckiestguy/LuckiestGuy-Regular.ttf", "limelight": "limelight/Limelight-Regular.ttf", "alfa": "alfaslabone/AlfaSlabOne-Regular.ttf", "elite": "specialelite/SpecialElite-Regular.ttf", "chewy": "titanone/TitanOne-Regular.ttf", "titan": "titanone/TitanOne-Regular.ttf", "caveat": "caveatbrush/CaveatBrush-Regular.ttf", "bebas": "bebasneue/BebasNeue-Regular.ttf", "shrikhand": "shrikhand/Shrikhand-Regular.ttf" }
const MORE := { "drop": "<path d='M50 6C70 36 82 50 82 66A32 32 0 0 1 18 66C18 50 30 36 50 6Z' fill='{ink}'/>" }
const SIZES := { "plate": Vector2(160, 40), "round": Vector2(100, 100), "sign": Vector2(100, 70), "poster": Vector2(70, 100), "notice": Vector2(70, 100), "chalk": Vector2(70, 100), "card": Vector2(100, 60), "arm": Vector2(160, 34), "neon": Vector2(100, 60), "map": Vector2(120, 100), "bill": Vector2(200, 100), "rules": Vector2(80, 100), "mural": Vector2(100, 100), "fascia": Vector2(240, 60), "ground": Vector2(100, 100) }
var pen: Node
var shop: Node
var faces := {}


func _ready() -> void:
	pen = load("res://tools/paint_signs.gd").new(); pen.begin(); shop = load("res://tools/paint_shops.gd").new(); shop.pen = pen
	for k: String in FONTS: var f := FontFile.new(); faces[k] = f; var e := f.load_dynamic_font(ProjectSettings.globalize_path("res://tools/city_dress/fonts/" + FONTS[k])); if e: push_error(k + ": " + error_string(e))
	var names: Array = DressPrints.SMALL.keys() + DressPrints.LARGE.keys(); var small := DressPrints.SMALL.size(); var first := 72; assert(small <= first * 4); var pages := first + DressPrints.LARGE.size(); var down := ceili(float(pages) / ACROSS); var where := {}; var svg: Array[String] = []; var side: Array[int] = []
	for i in names.size():
		var n: String = names[i]; var d: Array = DressPrints.SMALL[n] if i < small else DressPrints.LARGE[n]; var z: Vector2 = SIZES[d[0]]; var px := PAGE / 2 if i < small else PAGE; where[n] = i if i < small else 1000 + first + i - small
		svg.append("<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 %d %d' width='%d' height='%d'><g transform='scale(%f %f)'>%s</g></svg>" % [px, px, px, px, px / z.x, px / z.y, _draw(d, z)]); side.append(px)
	var pics: Array[Image] = []; pics.resize(names.size()); var job := WorkerThreadPool.add_group_task(func(i: int) -> void: var im := Image.new(); im.load_svg_from_string(svg[i], 1.0); im.convert(Image.FORMAT_RGB8); pics[i] = im, names.size()); WorkerThreadPool.wait_for_group_task_completion(job)
	var all := Image.create_empty(PAGE * ACROSS, PAGE * down, false, Image.FORMAT_RGB8)
	for i in names.size():
		var at := Vector2i(i / 4 % ACROSS * PAGE + i % 2 * PAGE / 2, i / 4 / ACROSS * PAGE + i / 2 % 2 * PAGE / 2) if i < small else Vector2i((first + i - small) % ACROSS * PAGE, (first + i - small) / ACROSS * PAGE); all.blit_rect(pics[i], Rect2i(0, 0, side[i], side[i]), at)
	var out := "res://assets/city_dress/print_color.webp"; all.save_webp(out, true, 0.93)
	if not FileAccess.file_exists(out + ".import"): var t := FileAccess.get_file_as_string("res://assets/city_dress/ground_color.webp.import"); var f := FileAccess.open(out + ".import", FileAccess.WRITE); f.store_string("[remap]\n\nimporter=\"2d_array_texture\"\ntype=\"CompressedTexture2DArray\"\n\n[deps]\n\nsource_file=\"%s\"\n\n" % out + t.substr(t.find("[params]")).replace("slices/horizontal=6", "slices/horizontal=%d" % ACROSS).replace("slices/vertical=5", "slices/vertical=%d" % down)); f.close()
	var g := FileAccess.open("res://tools/city_dress/prints.json", FileAccess.WRITE); g.store_string(JSON.stringify(where, " ")); g.close(); print("PRINTS | %d small, %d large, %d pages, %d x %d" % [small, DressPrints.LARGE.size(), pages, all.get_width(), all.get_height()]); shop.free(); pen.free(); get_tree().quit()


func _rect(x: float, y: float, w: float, h: float, fill: String, more := "") -> String: return "<rect x='%.2f' y='%.2f' width='%.2f' height='%.2f' fill='#%s' %s/>" % [x, y, w, h, fill, more]
func _frame(x: float, y: float, w: float, h: float, r: float, ink: String, thick: float) -> String: return "<rect x='%.2f' y='%.2f' width='%.2f' height='%.2f' rx='%.2f' fill='none' stroke='#%s' stroke-width='%.2f'/>" % [x, y, w, h, r, ink, thick]
func _disc(x: float, y: float, r: float, fill: String, more := "") -> String: return "<circle cx='%.2f' cy='%.2f' r='%.2f' fill='#%s' %s/>" % [x, y, r, fill, more]
func _icon(k: String, x: float, y: float, s: float, ink: String) -> String:
	if MORE.has(k): return "<g transform='translate(%.2f %.2f) scale(%.4f)'>%s</g>" % [x, y, s / 100.0, String(MORE[k]).replace("{ink}", "#" + ink)]
	return shop._icon(k, Rect2(x, y, s, s), "#" + ink) if shop.ICONS.has(k) or pen.ICONS.has(k) else ""
func _text(t: String, r: Rect2, ink: String, hand: String, left := false, cap := 0.0) -> String:
	pen.font.base_font = faces.get(hand, faces.bebas); if hand != "": pen.font.variation_opentype = {}
	return pen._fit(t, r, "#" + ink, left, cap)[0]


## Lines one below the other, as large as they fit; those that begin with "-" are small.
func _stack(words: String, r: Rect2, ink: String, second: String, hand: String, tight := 0.16, left := false, little := 0.42) -> String:
	var L := words.split("/"); var sum := 0.0; for l in L: sum += little if l.begins_with("-") else 1.0
	var u := r.size.y / (sum + tight * (L.size() - 1)); var y := r.position.y; var s := ""
	for l in L: var small := l.begins_with("-"); var h := u * (little if small else 1.0); s += _text(l.trim_prefix("-"), Rect2(r.position.x, y, r.size.x, h), second if small else ink, "bebas" if small and hand in ["monoton", "limelight", "rye", "bungee", "alfa", "shrikhand", "luckiest"] else hand, left, h * 0.92); y += h + u * tight
	return s


## Beside a picture there is little room: one long line becomes two, so that it can be read from the other side of the street.
func _halved(words: String) -> String:
	var out: Array[String] = []; var L := words.split("/"); var big := 0; for l in L: if not l.begins_with("-"): big += 1
	for l in L:
		var small := l.begins_with("-"); var t := l.trim_prefix("-"); var cut := -1
		if L.size() < 4 and t.length() > (17 if small else 11) and (small or big == 1):
			for i in t.length(): if t[i] == " " and (cut < 0 or absi(i * 2 - t.length()) < absi(cut * 2 - t.length())): cut = i
		if cut < 0: out.append(l); continue
		out.append(("-" if small else "") + t.left(cut)); out.append(("-" if small else "") + t.substr(cut + 1))
	return "/".join(out)


func _ground(kind: String, z: Vector2, a: String, b: String) -> String:
	var c := Color(a).lerp(Color(b), 0.20).to_html(false); var s := _rect(0, 0, z.x, z.y, a)
	match kind:
		"rays": for i in 14: var p := TAU * i / 14.0; var q := p + TAU / 28.0; var o := Vector2(z.x * 0.5, z.y * 0.56); s += "<path d='M%.2f %.2fL%.2f %.2fL%.2f %.2fZ' fill='#%s'/>" % [o.x, o.y, o.x + cos(p) * 200.0, o.y + sin(p) * 200.0, o.x + cos(q) * 200.0, o.y + sin(q) * 200.0, c]
		"dots": for j in int(z.y / 9.0) + 1: for i in int(z.x / 9.0) + 1: s += _disc(i * 9.0 + (j % 2) * 4.5, j * 9.0, 1.5, c)
		"stripes": for i in int((z.x + z.y) / 14.0) + 1: s += "<path d='M%.1f 0L%.1f 0L%.1f %.1fL%.1f %.1fZ' fill='#%s'/>" % [i * 14.0, i * 14.0 + 7.0, i * 14.0 + 7.0 - z.y, z.y, i * 14.0 - z.y, z.y, c]
		"check": for j in int(z.y / 7.0) + 1: for i in int(z.x / 7.0) + 1: if (i + j) % 2: s += _rect(i * 7.0, j * 7.0, 7.0, 7.0, c)
	return s


func _draw(d: Array, z: Vector2) -> String:
	var words: String = d[1]; var paper: String = d[2]; var ink: String = d[3]; var two: String = d[4]; var pic: String = d[5]; var hand: String = d[6] if d.size() > 6 else "bebas"; var how: String = d[7] if d.size() > 7 else "plain"; var s := ""
	match d[0]:
		"plate": s = _rect(0, 0, z.x, z.y, paper) + _frame(3, 3, z.x - 6, z.y - 6, 3, two, 1.4) + _text(words, Rect2(10, 9, z.x - 20, z.y - 18), ink, hand)
		"arm":
			s = _rect(0, 0, z.x, z.y, paper) + _frame(2.5, 2.5, z.x - 5, z.y - 5, 2, ink, 1.0); var x := 8.0
			if pic != "": s += _icon(pic, 7, 6, 22, two); x = 34.0
			s += _text(words, Rect2(x, 8, z.x - x - 26, z.y - 16), ink, hand, true) + _icon("right", z.x - 25, 7, 20, two)
		"round":
			s = _rect(0, 0, 100, 100, paper) + _disc(50, 50, 50, two if paper != two else ink) + _disc(50, 50, 40, paper)
			if pic != "": s += _icon(pic, 25, 25, 50, ink)
			if words != "": s += _stack(words, Rect2(22, 28, 56, 44), ink, ink, hand)
			if how == "no": s += "<path d='M22 22L78 78' stroke='#%s' stroke-width='9'/>" % two
		"sign":
			s = _rect(0, 0, z.x, z.y, paper) + _frame(3, 3, z.x - 6, z.y - 6, 4, two, 1.6); var top := 9.0
			if pic != "": s += _icon(pic, 8, 20, 30, ink); s += _stack(_halved(words), Rect2(41, 10, 53, 50), ink, two, hand)
			else: s += _stack(words, Rect2(10, top + 5, z.x - 20, z.y - 28), ink, two, hand)
			for c: Vector2 in [Vector2(6.5, 6.5), Vector2(93.5, 6.5), Vector2(6.5, 63.5), Vector2(93.5, 63.5)]: s += _disc(c.x, c.y, 1.3, "8a8a86")
		"poster":
			s = _ground(how, z, paper, two); var L := words.split("/"); var foot := L[-1].trim_prefix("-"); var head := "/".join(L.slice(0, L.size() - 1)); var high := 14.0 + 11.0 * (L.size() - 1); s += _disc(35, high + (90.0 - high) * 0.5, minf((88.0 - high) * 0.48, 27.0), two) + _icon(pic, 35 - minf((88.0 - high) * 0.33, 19.0), high + (90.0 - high) * 0.5 - minf((88.0 - high) * 0.33, 19.0), minf((88.0 - high) * 0.66, 38.0), ink if Color(ink).get_luminance() < 0.4 else paper)
			s += _stack(head, Rect2(6, 7, 58, high - 9), ink, two, hand, 0.12) + _rect(0, 89, 70, 11, ink) + _text(foot, Rect2(5, 91.4, 60, 6.2), paper, "bebas")
		"notice":
			s = _rect(0, 0, z.x, z.y, paper); var L := words.split("/"); s += _text(L[0], Rect2(6, 6, 58, 13), two, hand) + _frame(14, 24, 42, 34, 1, ink, 0.8) + _icon(pic, 21, 27, 28, ink)
			for i in range(1, L.size()): s += _text(L[i], Rect2(7, 62.0 + (i - 1) * 9.5, 56, 6.4), ink, hand)
			for i in 7: s += "<path d='M%.1f 84V100' stroke='#%s' stroke-width='0.5'/>" % [i * 10.0, ink] + (_rect(i * 10.0, 84, 10, 16, "6a6a66") if i in [2, 5] else _rect(i * 10.0 + 4.2, 86, 1.6, 12, "9a9a92"))
			s += "<path d='M0 84H70' stroke='#%s' stroke-width='0.5'/>" % ink
		"chalk":
			s = _rect(0, 0, z.x, z.y, paper) + _disc(20, 30, 26, "ffffff", "fill-opacity='0.035'") + _disc(55, 74, 30, "ffffff", "fill-opacity='0.03'"); s += _stack(words, Rect2(7, 8, 56, 56), ink, two, hand, 0.14, false, 0.55) + "<path d='M12 68H58' stroke='#%s' stroke-width='0.9'/>" % two + _icon(pic, 23, 71, 24, two)
		"card":
			s = _rect(0, 0, z.x, z.y, paper) + _frame(2.5, 2.5, z.x - 5, z.y - 5, 3, two, 1.6); var x := 7.0
			if pic != "": s += _icon(pic, 6, 15, 29, ink); x = 38.0
			s += _stack(words, Rect2(x, 11, z.x - x - 7, 38), ink, two, hand, 0.16, false, 0.6)
		"neon":
			s = _rect(0, 0, z.x, z.y, paper) + "<rect x='4' y='4' width='92' height='52' rx='8' fill='none' stroke='#%s' stroke-width='1.8'/>" % two; var b := Rect2(10, 13, 80, 34) if pic == "" else Rect2(10, 8, 80, 21); var t := _stack(words, b, ink, two, hand, 0.18, false, 0.55); s += "<g opacity='0.35' transform='translate(0.6 0.6)'>%s</g>" % t + t
			if pic != "": s += _icon(pic, 39, 32, 21, two)
		"bill": s = _ground(how, z, paper, two) + _disc(150, 50, 38, two) + _icon(pic, 123, 23, 54, ink if Color(ink).get_luminance() < 0.4 else paper) + _stack(words, Rect2(10, 16, 96, 68), ink, two if absf(Color(two).get_luminance() - Color(paper).get_luminance()) > 0.25 else ink, hand) + _frame(2.5, 2.5, z.x - 5, z.y - 5, 2, ink, 1.6)
		"fascia": s = _rect(0, 0, z.x, z.y, paper) + _frame(3, 3, z.x - 6, z.y - 6, 5, two, 1.8) + _disc(32, 30, 21, "fbf3dd") + _icon(pic, 17, 15, 30, "2a2622") + _disc(208, 30, 21, "fbf3dd") + _icon(pic, 193, 15, 30, "2a2622") + _stack(words, Rect2(60, 9, 120, 42), ink, two if Color(two).get_luminance() - Color(paper).get_luminance() > 0.2 or Color(paper).get_luminance() - Color(two).get_luminance() > 0.3 else ink, hand, 0.14, false, 0.34)
		"rules":
			s = _rect(0, 0, z.x, z.y, paper) + _frame(3, 3, z.x - 6, z.y - 6, 3, two, 1.4); var L := words.split("/"); s += _text(L[0], Rect2(9, 9, 62, 12), two, hand) + "<path d='M10 26H70' stroke='#%s' stroke-width='0.9'/>" % two; var h := 62.0 / (L.size() - 1); for i in range(1, L.size()): s += _text(L[i], Rect2(10, 30.0 + (i - 1) * h, 60, minf(h * 0.60, 9.0)), ink, hand, true, minf(h * 0.60, 7.0))
		"map": s = _map(z, paper, ink, two, words, hand)
		"mural", "ground": s = _picture(pic, paper, ink, two, words)
	return s


## New Nibbling as it is: its shore, its blocks, its park, from the plan everything else is built from.
func _map(z: Vector2, paper: String, ink: String, two: String, words: String, hand: String) -> String:
	var p: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/city_dress/plan.json")); var park: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/city_dress/park.json")); var k := 0.148; var to := func(q: Array) -> String: return "%.2f %.2f" % [z.x * 0.5 + (float(q[0]) + 520.0) * k, 60.0 + (float(q[1]) + 497.0) * k]
	var path := func(l: Array) -> String: return "M" + "L".join(l.map(to)) + "Z"
	var s := _rect(0, 0, z.x, z.y, "a9cdd6") + "<path d='%s' fill='#%s' stroke='#%s' stroke-width='0.7'/>" % [path.call(p.shore), paper, ink]; for i: Array in p.isles: s += "<path d='%s' fill='#%s' stroke='#%s' stroke-width='0.5'/>" % [path.call(i), paper, ink] if i.size() > 3 else ""
	for b: Dictionary in p.blocks: s += "<path d='%s' fill='#e0b27a' stroke='#b88a55' stroke-width='0.35'/>" % path.call(b.poly)
	s += "<path d='%s' fill='#8fb56a'/>" % path.call(p.places.park) + "<path d='%s' fill='#6fb0c8'/>" % path.call(park.shore); var h: String = to.call(p.fountain); var f := h.split(" "); s += _disc(float(f[0]), float(f[1]), 2.2, "6fb0c8", "stroke='#%s' stroke-width='0.5'" % ink) + _icon("star", float(f[0]) - 3.0, float(f[1]) + 2.0, 6.0, two)
	return s + _rect(0, 0, z.x, 16, ink) + _stack(words, Rect2(8, 2.5, z.x - 16, 11.5), paper, "ffcf4d", hand, 0.14) + _frame(1, 1, z.x - 2, z.y - 2, 1, ink, 1.6)


func _picture(what: String, paper: String, ink: String, two: String, words: String) -> String:
	var s := _rect(0, 0, 100, 100, paper); var P := "<path d='%s' fill='#%s'/>"; var L := "<path d='%s' fill='none' stroke='#%s' stroke-width='%.1f' stroke-linecap='round' stroke-linejoin='round'/>"
	match what:
		"whale":
			for i in 9: s += L % ["M0 %dC20 %d 30 %d 50 %dS80 %d 100 %d" % [12 + i * 11, 7 + i * 11, 17 + i * 11, 12 + i * 11, 7 + i * 11, 12 + i * 11], "93d2e2", 1.4]
			s += P % ["M8 58C8 34 34 26 56 32C74 37 80 48 86 40C82 32 86 24 94 22C92 28 96 32 99 34C95 42 90 50 86 60C78 78 50 84 30 78C16 74 8 68 8 58Z", ink] + P % ["M10 62C22 72 46 74 62 68C54 80 30 80 18 72Z", two] + _disc(24, 50, 2.6, "ffffff") + _disc(24, 50, 1.3, "101418") + L % ["M14 60C20 65 28 66 34 63", two, 1.2]
			for a: Array in [[36, 26, 30, 12], [38, 26, 38, 8], [40, 26, 46, 12]]: s += L % ["M%d %dC%d %d %d %d %d %d" % [38, 30, a[0], a[1], a[2] + 2, a[3] + 6, a[2], a[3]], "ffffff", 1.8]
		"cat":
			for i in 7: s += _rect(4 + i * 14, 52 + (i * 37) % 23, 11, 60, "45395a") + _rect(6 + i * 14, 58 + (i * 37) % 23, 2.4, 3, two) + _rect(11 + i * 14, 66 + (i * 37) % 23, 2.4, 3, two)
			s += _disc(78, 18, 11, two) + P % ["M28 96C22 70 30 52 38 46L34 26L46 36C49 35 53 35 56 36L68 26L64 46C72 54 78 72 72 96Z", ink] + _disc(44, 46, 3.4, "ffffff") + _disc(57, 46, 3.4, "ffffff") + _disc(44.6, 46.6, 1.7, "101418") + _disc(57.6, 46.6, 1.7, "101418") + P % ["M49 52H53L51 55Z", "ff8fb4"] + L % ["M51 55C49 59 45 59 44 57M51 55C53 59 57 59 58 57M40 53L26 50M40 56L27 58M62 53L76 50M62 56L75 58", "101418", 0.8] + L % ["M72 90C88 92 92 76 84 70", ink, 6.0]
		"octopus":
			for i in 8: var x := 10.0 + i * 11.5; var u := 62.0 + (i * 23) % 26; s += L % ["M%.1f 48C%.1f 62 %.1f 58 %.1f %.1f" % [36.0 + i * 4.0, 36.0 + i * 4.0, x, x, u], ink, 5.2] + P % ["M%.1f %.1fA7 7 0 0 1 %.1f %.1fZ" % [x - 7, u + 12, x + 7, u + 12], [two, "ffcf4d", "4a9a52", "b46a86"][i % 4]] + L % ["M%.1f %.1fV%.1f" % [x, u + 1, u + 17], "3a3128", 0.9]
			s += P % ["M28 44C26 16 74 16 72 44C72 56 28 56 28 44Z", ink] + _disc(42, 38, 5, "ffffff") + _disc(58, 38, 5, "ffffff") + _disc(43, 39, 2.4, "101418") + _disc(57, 39, 2.4, "101418") + L % ["M44 48C48 51 52 51 56 48", "7a1c22", 1.4]
		"moon":
			for i in 22: s += _disc((i * 37) % 97 + 2, (i * 61) % 60 + 3, 0.5 + (i % 3) * 0.35, "ffffff")
			s += _disc(50, 44, 27, ink) + _disc(40, 36, 4, "e0b860") + _disc(60, 52, 5.5, "e0b860") + _disc(56, 30, 2.6, "e0b860") + P % ["M0 100V84C14 76 26 80 36 86C50 78 64 78 78 86C86 80 94 80 100 84V100Z", "2f3a8a"] + "<circle cx='50' cy='44' r='34' fill='none' stroke='#%s' stroke-width='3'/>" % two + _icon("rocket", 70, 58, 20, two)
		"garden": for i in 11: var x := 5.0 + i * 9.0; var y := 34.0 + (i * 29) % 34; var c: String = [two, "ffb02e", "ef8fa6", "2f7fae"][i % 4]; s += L % ["M%.1f 100C%.1f 80 %.1f 70 %.1f %.1f" % [x, x + 4, x - 4, x, y], ink, 1.8] + P % ["M%.1f 82C%.1f 76 %.1f 74 %.1f 70C%.1f 80 %.1f 84 %.1f 82Z" % [x, x + 6, x + 10, x + 13, x + 11, x + 6, x], ink]; for j in 7: s += _disc(x + cos(TAU * j / 7.0) * 5.0, y + sin(TAU * j / 7.0) * 5.0, 3.0, c); s += _disc(x, y, 3.0, "ffe27a")
		"hello": for i in 6: s += _rect(0, i * 17, 100, 9, Color(paper).lightened(0.12).to_html(false)); s += "<g transform='rotate(-8 50 50) translate(2.4 2.8)'>%s</g><g transform='rotate(-8 50 50)'>%s</g>" % [_text(words, Rect2(6, 28, 88, 44), two, "shrikhand"), _text(words, Rect2(6, 28, 88, 44), ink, "shrikhand")]
		"fish": for i in 10: var x := (i * 31) % 80 + 2.0; var y := (i * 47) % 84 + 6.0; s += "<g transform='translate(%.1f %.1f) scale(%.2f 0.2)'>%s</g>" % [x + (20 if i % 2 else 0), y, -0.2 if i % 2 else 0.2, String(shop.ICONS.fish).replace("{ink}", "#" + ink)] + _disc(x + 24, y - 2, 1.1, two)
		"giraffe":
			s += P % ["M46 100L50 30C50 22 56 18 62 20L82 28C86 30 84 36 80 36L64 38L68 100Z", ink] + L % ["M56 20L53 8M61 19L61 7", ink, 2.4] + _disc(53, 7, 2.2, two) + _disc(61, 6, 2.2, two) + _disc(64, 26, 1.8, "101418") + L % ["M74 34C78 34 80 33 82 31", two, 1.0]
			for q: Vector2 in [Vector2(55, 44), Vector2(61, 52), Vector2(54, 58), Vector2(62, 66), Vector2(53, 73), Vector2(61, 82), Vector2(52, 89)]: s += P % ["M%.0f %.0fL%.0f %.0fL%.0f %.0fL%.0f %.0fZ" % [q.x - 4, q.y, q.x, q.y - 4, q.x + 4, q.y + 1, q.x - 1, q.y + 5], two]
			for i in 5: s += P % ["M%d 100C%d 84 %d 80 %d 72C%d 84 %d 90 %d 100Z" % [4 + i * 9, 2 + i * 9, 6 + i * 9, 10 + i * 9, 12 + i * 9, 10 + i * 9, 10 + i * 9], "4a8a4a"]
		"hop": for i in 8: s += "<rect x='%.1f' y='%.1f' width='22' height='11' fill='none' stroke='#%s' stroke-width='1.3'/>" % [39.0 if i in [0, 1, 3, 4, 6] else 27.0, 88.0 - i * 12.0, ink if i % 2 else two] + _text(str(i + 1), Rect2(45.0 if i in [0, 1, 3, 4, 6] else 33.0, 90.0 - i * 12.0, 10, 7), ink, "marker")
		"ring": for i in 4: s += _disc(50, 50, 48.0 - i * 12.0, two if i % 2 == 0 else ink)
	return s
