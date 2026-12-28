extends Node
## Writes down what the dice decide about every house, so that furnish.py knows where doors, windows, bare walls and flat roofs are: .godot/city_build/houses.json
## Godot --headless --path . res://tools/city_dress/houses.tscn


## In the frame of a shop front: the middle of its door and how wide it is, or nothing where the door is round the corner.
func _door(kind: String, w: float, door: int) -> Array:
	if door == 2: return []
	var slim := w < 5.0; var h := w * 0.5; var side := func(edge: float, wide: float) -> Array: return [(-h + edge + wide * 0.5) if door < 0 else (h - edge - wide * 0.5) if door > 0 else 0.0, wide]
	match kind:
		"timber": return side.call(0.24 if slim else 0.40, 1.30 if slim else 1.95)
		"arcade": var n := maxi(roundi(w / 2.35), 1); var step := w / n; var i := 0 if door < 0 else n - 1 if door > 0 else n / 2; return [-h + step * (i + 0.5), step - 0.72]
		"modern": return side.call(0.30, 1.55)
		"deco": return side.call(0.40, 1.5)
		"cinema": return [0.0, w - 1.9]
		"market": return side.call(0.34, 1.15)
		"stoop": return [-h + 1.15 if door < 0 else h - 1.15, 1.4]
		"loading": var g := minf(2.7, w - 1.1); return side.call(0.55, g)
		"open": return [0.0, w - 0.8]
	return []


func _ready() -> void:
	var t0 := Time.get_ticks_msec(); MuseBlock.noting = true; var turns := {}; var all: Array[MuseBlock] = []; for b: Dictionary in MuseCityPlan.plots(): all.append(MuseBlock.make(b, turns))
	MuseBlock.stock(all); var houses := []; var bare := []; var back := []; var roof := []; var r := func(v: float) -> float: return snappedf(v, 0.001); var doors := {}
	for b in all:
		var world := Transform3D(Basis(Vector3.UP, b.plan.yaw), b.plan.at); bare.append_array(b.notes.bare); back.append_array(b.notes.back); roof.append_array(b.notes.roof)
		for h: Dictionary in b.ring.houses:
			var t: Array = MuseTrades.ALL[h.trade]; var q := { "id": h.id, "plot": b.plan.n, "quarter": b.plan.district, "street": h.street, "corner": h.corner, "trade": t[MuseTrades.ID], "goods": t[MuseTrades.GOODS], "ground": h.ground, "design": h.design, "floors": h.floors, "end": r.call(h.end), "roof": r.call(h.roof), "awning": h.awning, "fronts": [], "wall": h.wall.to_html(false), "cloth": h.cloth.to_html(false), "inside": h.get("inside", ""), "deep": h.get("deep", 0.0) }
			for f: Dictionary in h.fronts:
				var w: Transform3D = world * (f.at as Transform3D); var k: MuseKit = MuseBlock._store[["shop", h.ground, f.w, f.ends, f.door, h.awning]].kit; var u: MuseKit = MuseBlock._store[["upper", h.design, f.w, h.floors, f.ends]].kit; var s := []; var out := []; var over := []
				for a: Dictionary in k.slots:		# x, wide, z, y, deep, high; at the corner the windows of both streets meet, and what lies in the one leaves room for the other
					var x: float = a.at.x; var wide: float = a.w; var c := -1.0 if f.ends.x > 0.5 else 1.0; if f.door == 2 and wide > 1.6 and f.w * 0.5 - (c * x + wide * 0.5) < 0.7: x -= c * 0.30; wide -= 0.60
					s.append([r.call(x), r.call(wide), r.call(a.at.z), r.call(a.at.y), r.call(a.d), r.call(a.h)])
				for a: Array in k.solid:		# what of it stands before the wall, and how far
					var m: Transform3D = a[0]; var e: Vector3 = a[1]; var box := m * AABB(e * -0.5, e); if box.end.z > 0.16 and box.position.y < 2.1: out.append([r.call(box.position.x), r.call(box.end.x), r.call(box.end.z), r.call(box.end.y)])
				for a: Array in u.solid: var m: Transform3D = a[0]; var e: Vector3 = a[1]; var box := m * AABB(e * -0.5, e); if box.end.z > 0.5: over.append([r.call(box.position.x), r.call(box.end.x), r.call(box.position.y), r.call(box.end.y), r.call(box.end.z)])
				q.fronts.append({ "x": r.call(w.origin.x), "z": r.call(w.origin.z), "yaw": r.call(atan2(w.basis.z.x, w.basis.z.z)), "w": r.call(f.w), "real": r.call(f.real), "door": _door(h.ground, f.w, f.door), "slots": s, "out": out, "over": over })
			houses.append(q)
	var o := FileAccess.open("res://.godot/city_build/houses.json", FileAccess.WRITE); o.store_string(JSON.stringify({ "houses": houses, "bare": bare, "back": back, "roof": roof })); o.close()
	print("HOUSES | %d houses, %d bare walls, %d walls on yards, %d roofs, %d ms" % [houses.size(), bare.size(), back.size(), roof.size(), Time.get_ticks_msec() - t0]); get_tree().quit()
