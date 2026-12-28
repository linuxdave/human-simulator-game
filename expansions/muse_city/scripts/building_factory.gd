class_name MuseBuildingFactory
extends RefCounted
## 10 architectural archetypes. Each returns {root, roof_pos, height, archetype}.
## Detail strategy (split-screen safe): shared materials, window BANDS + vertical fins + mullion
## texture (not per-window meshes), balconies only every 4th floor as one merged row slab,
## parapets are REAL collision (separate StaticBody3D boxes), roofs are flat and walkable.
const HALL: float = 4.3          # the shop floor under a slim tower
const AWNING: float = 1.8
const CLOTH: Array[Color] = [Color(0.62, 0.17, 0.14), Color(0.13, 0.38, 0.50), Color(0.80, 0.49, 0.12)]
const ARCHETYPES: Array[String] = ["skyglass_slab","setback_tower","curved_corner","podium_tower","brick_midrise","stepped_terrace","landmark_crown","slim_point","courtyard_low","glass_wedge"]

static func build(parent: Node3D, spec: Dictionary) -> Dictionary:
    var arch: String = String(spec.get("archetype", "skyglass_slab"))
    var h: float = float(spec["height"])
    var wdt: float = float(spec["width"])
    var dep: float = float(spec["depth"])
    var root := Node3D.new()
    root.name = String(spec.get("name", "Building"))
    root.position = spec["pos"] as Vector3
    parent.add_child(root)
    var facade: Material = spec["material"] as Material
    var ring: bool = bool(spec.get("ring", false))        # houses all round it: then it has no shops of its own and no wide base, those are theirs
    match arch:
        "setback_tower": _setback(root, wdt, dep, h, facade)
        "curved_corner": _curved(root, wdt, dep, h, facade)
        "podium_tower":
            if ring: _core(root, wdt, dep, h, facade, false)
            else: _podium(root, wdt, dep, h, facade)
        "stepped_terrace": _stepped(root, wdt, dep, h, facade)
        "landmark_crown": _landmark(root, wdt, dep, h, facade, bool(spec.get("helipad", false)))
        "courtyard_low": _courtyard(root, wdt, dep, h, facade)
        "glass_wedge": _wedge(root, wdt, dep, h, facade)
        "brick_midrise": _core(root, wdt, dep, h, facade, true)
        "slim_point":
            if ring: _core(root, wdt * 0.62, dep * 0.62, h, facade, false)
            else: _slim(root, wdt, dep, h, facade)
        _: _core(root, wdt, dep, h, facade, false)
    var front: Dictionary = front_of(arch, wdt, dep, bool(spec.get("lift", false)))
    if not ring: _storefront(root, front)
    _parapet_and_roof(root, wdt, dep, h, spec)
    var result: Dictionary = {"root": root, "front": front, "roof_pos": (spec["pos"] as Vector3) + Vector3(0.0, h, 0.0), "height": h, "archetype": arch}
    if bool(spec.get("helipad", false)):
        result["helipad"] = MuseHelipad.make(root, Vector3(0.0, h + 0.36, 0.0), String(spec.get("pad_name", "Pad")))    # on the roof slab, which is 0.3 thick
    return result

static func _core(root: Node3D, wdt: float, dep: float, h: float, mat: Material, balconies: bool) -> void:
    MuseMeshFactory.add_collision(root, Vector3(wdt, h, dep), Vector3(0.0, h * 0.5, 0.0))
    var core: MeshInstance3D = MuseMeshFactory.box(Vector3(wdt, h, dep), mat)
    core.position.y = h * 0.5
    root.add_child(core)
    _fins(root, wdt, dep, h)
    _bands(root, wdt, dep, h)
    if balconies:
        var floors: int = int(h / 12.0)
        for i in range(floors):
            var y: float = 8.0 + float(i) * 12.0
            if y > h - 3.0:
                break
            var slab: MeshInstance3D = MuseMeshFactory.box(Vector3(wdt * 0.7, 0.25, 1.4), MuseMaterialFactory.concrete(1))
            slab.position = Vector3(0.0, y, dep * 0.5 + 0.7)
            root.add_child(slab)

static func _fins(root: Node3D, wdt: float, dep: float, h: float) -> void:
    # Vertical facade fins: 4 thin boxes total, not per-window.
    for sx in [-1.0, 1.0]:
        for sz in [-1.0, 1.0]:
            var fin: MeshInstance3D = MuseMeshFactory.box(Vector3(0.35, h, 0.35), MuseMaterialFactory.metal(1))
            fin.position = Vector3(sx * (wdt * 0.5 + 0.1), h * 0.5, sz * (dep * 0.5 + 0.1))
            root.add_child(fin)

static func _bands(root: Node3D, wdt: float, dep: float, h: float) -> void:
    var bands: int = clampi(int(h / 7.0), 2, 20)
    for i in range(bands):
        var y: float = 4.0 + float(i) * 7.0
        if y > h - 2.0:
            break
        var win: MeshInstance3D = MuseMeshFactory.box(Vector3(wdt + 0.14, 1.7, dep + 0.14), MuseMaterialFactory.mat("winband", Color(0.78, 0.88, 0.95), 0.22, 0.4, 0.3))
        win.position.y = y
        root.add_child(win)

static func _setback(root: Node3D, wdt: float, dep: float, h: float, mat: Material) -> void:
    var h1: float = h * 0.55
    var h2: float = h * 0.30
    _core(root, wdt, dep, h1, mat, false)
    var t2 := Node3D.new(); t2.position.y = h1; root.add_child(t2)
    MuseMeshFactory.add_collision(t2, Vector3(wdt * 0.74, h2, dep * 0.74), Vector3(0.0, h2 * 0.5, 0.0))
    var m2: MeshInstance3D = MuseMeshFactory.box(Vector3(wdt * 0.74, h2, dep * 0.74), mat); m2.position.y = h2 * 0.5; t2.add_child(m2)
    var t3 := Node3D.new(); t3.position.y = h1 + h2; root.add_child(t3)
    var h3: float = h - h1 - h2
    MuseMeshFactory.add_collision(t3, Vector3(wdt * 0.48, h3, dep * 0.48), Vector3(0.0, h3 * 0.5, 0.0))
    var m3: MeshInstance3D = MuseMeshFactory.box(Vector3(wdt * 0.48, h3, dep * 0.48), mat); m3.position.y = h3 * 0.5; t3.add_child(m3)
    # terrace slab on first setback (walkable ring is the lower roof)
    var terr: MeshInstance3D = MuseMeshFactory.box(Vector3(wdt + 0.4, 0.25, dep + 0.4), MuseMaterialFactory.plaza()); terr.position.y = h1 + 0.12; root.add_child(terr)

static func _curved(root: Node3D, wdt: float, dep: float, h: float, mat: Material) -> void:
    _core(root, wdt * 0.82, dep, h, mat, false)
    var corner: MeshInstance3D = MuseMeshFactory.cyl(wdt * 0.28, h, mat, 24)
    corner.position = Vector3(wdt * 0.38, h * 0.5, dep * 0.32)
    root.add_child(corner)
    MuseMeshFactory.add_post(root, wdt * 0.28, h, corner.position)      # as round as it looks

## A slim tower on a shop floor that fills the whole plot. Without that floor its panes stood alone on the pavement, four metres in front of the wall.
static func _slim(root: Node3D, wdt: float, dep: float, h: float, mat: Material) -> void:
    _core(root, wdt * 0.62, dep * 0.62, h, mat, false)
    MuseMeshFactory.solid_box(root, Vector3(wdt * 0.96, HALL, dep), Vector3(0.0, HALL * 0.5, 0.0), MuseMaterialFactory.stone(1))
    MuseMeshFactory.solid_box(root, Vector3(wdt * 0.96 + 0.5, 0.35, dep + 0.5), Vector3(0.0, HALL + 0.175, 0.0), MuseMaterialFactory.concrete(2))

static func _podium(root: Node3D, wdt: float, dep: float, h: float, mat: Material) -> void:
    MuseMeshFactory.add_collision(root, Vector3(wdt * 1.5, 6.0, dep * 1.5), Vector3(0.0, 3.0, 0.0))
    var pod: MeshInstance3D = MuseMeshFactory.box(Vector3(wdt * 1.5, 6.0, dep * 1.5), MuseMaterialFactory.stone(0)); pod.position.y = 3.0; root.add_child(pod)
    var tower := Node3D.new(); tower.position.y = 6.0; root.add_child(tower)
    _core(tower, wdt, dep, h - 6.0, mat, false)

static func _stepped(root: Node3D, wdt: float, dep: float, h: float, mat: Material) -> void:
    var steps: int = 4
    var sh: float = h / float(steps)
    for i in range(steps):
        var f: float = 1.0 - float(i) * 0.16
        var tier := Node3D.new(); tier.position.y = sh * float(i); root.add_child(tier)
        MuseMeshFactory.add_collision(tier, Vector3(wdt * f, sh, dep * f), Vector3(0.0, sh * 0.5, 0.0))
        var m: MeshInstance3D = MuseMeshFactory.box(Vector3(wdt * f, sh, dep * f), mat); m.position.y = sh * 0.5; tier.add_child(m)
        var terr: MeshInstance3D = MuseMeshFactory.box(Vector3(wdt * f + 0.3, 0.2, dep * f + 0.3), MuseMaterialFactory.grass()); terr.position.y = sh + 0.1; tier.add_child(terr)

static func _landmark(root: Node3D, wdt: float, dep: float, h: float, mat: Material, pad: bool) -> void:
    _core(root, wdt, dep, h * 0.86, mat, false)
    var crown_y: float = h * 0.86
    var ring: MeshInstance3D = MuseMeshFactory.cyl(wdt * 0.42, 3.0, MuseMaterialFactory.metal(0), 28); ring.position.y = crown_y + 1.5; root.add_child(ring)
    var gold: Material = MuseMaterialFactory.mat("spire", Color(0.9, 0.75, 0.35), 0.35, 0.8, 0.35)
    var long: float = h * 0.14 - (3.0 if pad else 0.0)    # not through the middle of a landing pad: there the beacon stands on the lift house
    var spire: MeshInstance3D = MuseMeshFactory.cyl(0.35, long, gold, 10); spire.position.y = crown_y + 3.0 + long * 0.5; root.add_child(spire)
    var beacon: MeshInstance3D = MuseMeshFactory.sphere(0.55, MuseMaterialFactory.mat("beacon", Color(1.0, 0.35, 0.25), 0.4, 0.0, 0.5)); beacon.position.y = crown_y + 3.0 + long; root.add_child(beacon)
    if pad:
        var corner: Vector3 = _lift_house(wdt, dep, h, true)
        beacon.position = corner + Vector3(0.0, 2.8, 0.0)
        var mast: MeshInstance3D = MuseMeshFactory.cyl(0.18, 1.6, gold, 10); mast.position = corner + Vector3(0.0, 2.0, 0.0); root.add_child(mast)

static func _courtyard(root: Node3D, wdt: float, dep: float, h: float, mat: Material) -> void:
    # U-shape: two wings + back, open courtyard in front (walkable, furnished by generator)
    for cfg in [[Vector3(wdt * 0.28, h, dep), Vector3(-wdt * 0.36, h * 0.5, 0.0)], [Vector3(wdt * 0.28, h, dep), Vector3(wdt * 0.36, h * 0.5, 0.0)], [Vector3(wdt, h, dep * 0.28), Vector3(0.0, h * 0.5, -dep * 0.36)]]:
        var size: Vector3 = cfg[0] as Vector3
        var pos: Vector3 = cfg[1] as Vector3
        MuseMeshFactory.add_collision(root, size, pos)
        var m: MeshInstance3D = MuseMeshFactory.box(size, mat); m.position = pos; root.add_child(m)

static func _wedge(root: Node3D, wdt: float, dep: float, h: float, mat: Material) -> void:
    _core(root, wdt, dep, h * 0.7, mat, false)
    var top := Node3D.new(); top.position.y = h * 0.7; root.add_child(top)
    MuseMeshFactory.add_collision(top, Vector3(wdt * 0.7, h * 0.3, dep * 0.7), Vector3(-wdt * 0.12, h * 0.15, 0.0))
    var m: MeshInstance3D = MuseMeshFactory.box(Vector3(wdt * 0.7, h * 0.3, dep * 0.7), mat); m.position = Vector3(-wdt * 0.12, h * 0.15, 0.0); m.rotation.z = 0.06; top.add_child(m)

## How the ground floor of a building meets the pavement on its +Z side: where the wall is, which panes stand on it, where the awnings go, and where a name can hang on the free wall above them.
## Everything in metres from the middle of the building. Where a lift stands in front of the middle, nothing hangs into its shaft.
static func front_of(arch: String, wdt: float, dep: float, lift: bool) -> Dictionary:
    var half: float = wdt * 0.5
    var f: Dictionary = {"face": dep * 0.5, "proud": 0.31, "left": -half, "right": half, "panes": [[0.0, wdt * 0.92]], "awnings": [], "round": [], "lift": lift, "hall": false}
    for i in ([0, 2] if lift else [0, 1, 2]):
        (f["awnings"] as Array).append([(float(i) - 1.0) * wdt * 0.3, wdt * 0.26, i])
    match arch:
        "slim_point":
            f["hall"] = true; f["left"] = -wdt * 0.48; f["right"] = wdt * 0.48
        "podium_tower":        # the panes used to be inside its wide base
            f["face"] = dep * 0.75; f["proud"] = 0.05; f["left"] = -wdt * 0.75; f["right"] = wdt * 0.75
        "courtyard_low":       # one in front of each wing, and nothing across the way into the courtyard
            f["panes"] = [[-wdt * 0.36, wdt * 0.25], [wdt * 0.36, wdt * 0.25]]
            f["awnings"] = [[-wdt * 0.36, wdt * 0.24, 0], [wdt * 0.36, wdt * 0.24, 2]]
        "curved_corner":       # as far as the round corner, and round it
            var r: float = wdt * 0.28
            var ends: float = wdt * 0.38 - sqrt(maxf(r * r - pow(dep * 0.18, 2.0), 0.0))
            var from: float = -wdt * 0.41
            f["left"] = from; f["right"] = ends
            f["panes"] = [[(from + 0.3 + ends + 0.2) * 0.5, ends + 0.2 - from - 0.3]]
            f["round"] = [wdt * 0.38, dep * 0.32, r + 0.16]
            f["awnings"] = [[from + 0.5 + wdt * 0.115, wdt * 0.23, 0]]
            if not lift: (f["awnings"] as Array).append([ends - 0.7 - wdt * 0.115, wdt * 0.23, 1])
    return f

static func _storefront(root: Node3D, f: Dictionary) -> void:
    var face: float = f["face"]
    var proud: float = f["proud"]
    for p: Array in f["panes"]:
        MuseMeshFactory.solid_box(root, Vector3(p[1], 3.4, 0.3), Vector3(p[0], 1.9, face + proud - 0.15), MuseMaterialFactory.skyglass(2))
    if (f["round"] as Array).size() > 0:
        var q: Array = f["round"]
        var pane: MeshInstance3D = MuseMeshFactory.cyl(q[2], 3.4, MuseMaterialFactory.skyglass(2), 32)
        pane.position = Vector3(q[0], 1.9, q[1]); root.add_child(pane)
        MuseMeshFactory.add_post(root, q[2], 3.4, pane.position)
    for a: Array in f["awnings"]:
        var awn: MeshInstance3D = MuseMeshFactory.prism_awning(a[1], AWNING, CLOTH[int(a[2])])
        awn.position = Vector3(a[0], 3.9, face + AWNING * 0.5); root.add_child(awn)
        MuseMeshFactory.add_slope(root, Vector3(a[1], 0.10, AWNING), awn.position + Vector3(0.0, -0.05, 0.0), MuseMeshFactory.AWNING_FALL)

static func _parapet_and_roof(root: Node3D, wdt: float, dep: float, h: float, spec: Dictionary) -> void:
    # Roof slab (visual) + parapets WITH collision (v1 fix)
    var slab: MeshInstance3D = MuseMeshFactory.box(Vector3(wdt + 0.5, 0.3, dep + 0.5), MuseMaterialFactory.concrete(2))
    slab.position.y = h + 0.15
    root.add_child(slab)
    MuseMeshFactory.add_collision(root, Vector3(wdt + 0.5, 0.3, dep + 0.5), Vector3(0.0, h + 0.15, 0.0))
    var parts: Array = [[Vector3(wdt + 0.6, 1.0, 0.4), Vector3(0.0, h + 0.5, dep * 0.5)], [Vector3(wdt + 0.6, 1.0, 0.4), Vector3(0.0, h + 0.5, -dep * 0.5)], [Vector3(0.4, 1.0, dep + 0.6), Vector3(wdt * 0.5, h + 0.5, 0.0)], [Vector3(0.4, 1.0, dep + 0.6), Vector3(-wdt * 0.5, h + 0.5, 0.0)]]
    for cfg in parts:
        var size: Vector3 = cfg[0] as Vector3
        var pos: Vector3 = cfg[1] as Vector3
        MuseMeshFactory.solid_box(root, size, pos, MuseMaterialFactory.concrete(1))
    if bool(spec.get("roof_props", false)):
        # A landing pad takes the whole middle of a roof: there everything stands in the corners.
        var pad: bool = bool(spec.get("helipad", false))
        for off: Vector2 in machines(wdt, dep, pad, float(spec.get("aside", 0.0))):
            var ac: MeshInstance3D = MuseMeshFactory.box(Vector3(2.2, 1.0, 1.6), MuseMaterialFactory.metal(2))
            ac.position = Vector3(off.x, h + 0.8, off.y)
            root.add_child(ac)
            MuseMeshFactory.add_collision(root, Vector3(2.2, 1.0, 1.6), ac.position)
        # Roof access bulkhead (the "elevator house") - visual anchor for elevator top exit
        var wide: float = 2.4 if pad else 3.2
        var bulk: MeshInstance3D = MuseMeshFactory.box(Vector3(wide, 2.4, wide), MuseMaterialFactory.stone(1))
        bulk.position = _lift_house(wdt, dep, h, pad)
        root.add_child(bulk)
        MuseMeshFactory.add_collision(root, Vector3(wide, 2.4, wide), bulk.position)

## Where the lift of a tower stands, from the middle of the tower: two metres behind the line of the houses, in the court they leave open for it. That is not always the middle of the tower's front: near a corner the court lies further along the street.
static func court(b: Dictionary) -> Vector3:
    var gaps: Array = b.raw.gaps
    for g: Dictionary in gaps:
        var kind: String = g.kind; var at: Array = g.at
        if kind == "lift": return Vector3(float(at[0]), 0.0, float(at[1]) - 2.0)
    return Vector3(0.0, 0.0, float(b.front))

## The two machines on a roof. With a landing pad both stand in corners; without one the first stands at the front, on whichever side the bridge from the lift does not arrive.
static func machines(wdt: float, dep: float, pad: bool, aside: float) -> Array[Vector2]:
    if pad: return [Vector2(wdt * 0.5 - 1.45, dep * 0.5 - 1.15), Vector2(wdt * 0.5 - 1.45, 1.15 - dep * 0.5)]
    return [Vector2(wdt * (-0.3 if aside > 2.0 else 0.3), dep * 0.3), Vector2(-wdt * 0.3, -dep * 0.25)]

static func _lift_house(wdt: float, dep: float, h: float, pad: bool) -> Vector3:
    return Vector3(1.5 - wdt * 0.5, h + 1.2, 1.5 - dep * 0.5) if pad else Vector3(-wdt * 0.32, h + 1.2, -dep * 0.32)
