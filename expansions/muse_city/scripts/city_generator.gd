class_name MuseCityGenerator
extends Node3D
signal built(stats)
var stats: Dictionary = {"buildings": 0, "helipads": 0, "towers_over_100m": 0, "accessible_rooftops": 0, "trees": 0, "lamps": 0, "lit_lamps": 0, "elevators": 0, "districts": 0}
var helipads: Array[Dictionary] = []
var rooftops: Array[Vector3] = []
var scavenger_spots: Array[Vector3] = []
var elevators: Array[MuseElevator] = []
var fronts: Dictionary = {}          # by plot, "x,z": where a building stands and how its ground floor meets the pavement
var lamp_lights: Array[OmniLight3D] = []
var blocks: Array[MuseBlock] = []
const SEED: int = 20261226
const Quay := preload("res://expansions/muse_city/scripts/quay.gd")
## What the roads leave free between them: a block is 60 by 50 m, less 14 and 12 m of asphalt. Whatever is wider lies on the road.
const PLOT := Vector2(60.0 - 14.0, 50.0 - 12.0)
const DISTRICTS: Array[String] = ["downtown", "skyglass", "midtown", "garden", "harbour", "university", "arts", "market"]
func _ready() -> void:
    build()
func build() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = SEED
    _build_foundation()
    MuseBridge.build(self)
    _build_roads()
    _build_blocks(rng)
    _build_parks()
    _build_quay_and_beach()
    stats["districts"] = DISTRICTS.size()
    emit_signal("built", stats)
func _district_at(x: float, z: float) -> String:
    var c: Vector3 = MuseCityConfig.CENTER
    var gx: int = int(clampf((x - (c.x - 240.0)) / 120.0, 0.0, 3.99))
    var gz: int = int(clampf((z - (c.z - 200.0)) / 100.0, 0.0, 3.99))
    var idx: int = (gz * 4 + gx) % DISTRICTS.size()
    # deterministic pleasant mapping: centre blocks are downtown/skyglass
    if absf(x - c.x) < 120.0 and absf(z - c.z) < 100.0:
        return "downtown" if (gx + gz) % 2 == 0 else "skyglass"
    return DISTRICTS[idx]
func _build_foundation() -> void:
    var c: Vector3 = MuseCityConfig.CENTER
    # Independent raised quay foundation (NOT Terrain.land): top DECK_Y, walls down past sea bed
    MuseMeshFactory.solid_box(self, Vector3(MuseCityConfig.SIZE.x, 9.0, MuseCityConfig.SIZE.y), Vector3(c.x, MuseCityConfig.DECK_Y - 4.5, c.z), MuseMaterialFactory.quay())
    var deck: MeshInstance3D = MuseMeshFactory.box(Vector3(MuseCityConfig.SIZE.x, 0.25, MuseCityConfig.SIZE.y), MuseMaterialFactory.sidewalk())
    deck.position = Vector3(c.x, MuseCityConfig.DECK_Y + 0.12, c.z)
    add_child(deck)
    # The pavement carries people and cars where it is drawn. Without this they stood 24.5 cm inside it, and no car could climb back on to a road.
    MuseMeshFactory.add_collision(self, Vector3(MuseCityConfig.SIZE.x, 0.25, MuseCityConfig.SIZE.y), Vector3(c.x, MuseCityConfig.DECK_Y + 0.12, c.z))
## The streets are solid as ever, but they are drawn in one sheet: what is painted on them and let into them is in shaders/city_street.gdshader.
func _build_roads() -> void:
    var c: Vector3 = MuseCityConfig.CENTER
    var y: float = MuseCityConfig.DECK_Y + 0.26
    var top: float = y + 0.05
    var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_normal(Vector3.UP)
    var sheet := func(x0: float, x1: float, z0: float, z1: float) -> void:
        for p: Vector2 in [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z0), Vector2(x1, z1), Vector2(x0, z1)]: st.add_vertex(Vector3(p.x, top, p.y))
        for q: Array in [[Vector2(x0, z1), Vector2(x1, z1)], [Vector2(x1, z0), Vector2(x0, z0)], [Vector2(x1, z1), Vector2(x1, z0)], [Vector2(x0, z0), Vector2(x0, z1)]]:        # its edge, where it ends on the quay
            for p: Vector3 in [Vector3(q[0].x, y - 0.05, q[0].y), Vector3(q[0].x, top, q[0].y), Vector3(q[1].x, top, q[1].y), Vector3(q[0].x, y - 0.05, q[0].y), Vector3(q[1].x, top, q[1].y), Vector3(q[1].x, y - 0.05, q[1].y)]: st.add_vertex(p)
    var long: Vector2 = Vector2(MuseCityConfig.SIZE.x - 16.0, MuseCityConfig.SIZE.y - 16.0) * 0.5
    for i in range(-3, 4):
        var x: float = c.x + float(i) * 60.0
        MuseMeshFactory.add_collision(self, Vector3(14.0, 0.1, long.y * 2.0), Vector3(x, y, c.z))
        sheet.call(x - 7.0, x + 7.0, c.z - long.y, c.z + long.y)
        var z: float = c.z + float(i) * 50.0
        MuseMeshFactory.add_collision(self, Vector3(long.x * 2.0, 0.1, 12.0), Vector3(c.x, y, z))
        for k in range(-4, 4): sheet.call(maxf(c.x + float(k) * 60.0 + 7.0, c.x - long.x), minf(c.x + float(k + 1) * 60.0 - 7.0, c.x + long.x), z - 6.0, z + 6.0)
    st.index(); var roads := MeshInstance3D.new(); roads.name = "Streets"; roads.mesh = st.commit(); roads.material_override = MuseSkin.road(); roads.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; roads.gi_mode = GeometryInstance3D.GI_MODE_STATIC; add_child(roads)
## A tower in the middle of every block, and round it, wall to wall, the houses and shops of its quarter (MuseCityPlan, MuseBlock).
func _build_blocks(rng: RandomNumberGenerator) -> void:
    var c: Vector3 = MuseCityConfig.CENTER
    var turns: Dictionary = {}
    for b: Dictionary in MuseCityPlan.blocks(rng, _district_at):
        var made: MuseBlock = MuseBlock.make(b, turns)
        _tower(b, MuseCityPlan.made(b.id))
        if MuseCityPlan.made(b.id): blocks.append(made)
        else: _street_edge(b.at.x, b.at.z, b.tree); made.free()
    var open: Array[MuseBlock] = []; for b: Dictionary in MuseCityPlan.open_plots(): open.append(MuseBlock.make(b, turns))
    MuseBlock.stock(blocks + open)
    for b in open: b.stand(self)
    MuseSkin.tower(MuseTowers.skyline(blocks.map(func(b: MuseBlock) -> Dictionary: return b.plan)))
    for b in blocks:
        b.stand(self)
        stats["trees"] = int(stats["trees"]) + (b.plan.stands.get("tree", []) as Array).size()
        stats["lamps"] = int(stats["lamps"]) + (b.plan.stands.get("lamp", []) as Array).size()
    # Ground helipads (total pads >=6 guaranteed even if tower pads vary)
    # On open pavement, clear of the streets; the one in the east stands on a pier, as every plot there is built over.
    var pier := Vector3(c.x + MuseCityConfig.SIZE.x * 0.5 + 8.75, MuseCityConfig.DECK_Y + 0.32, c.z + 100.0)
    _heliport_pier(pier)
    var ground_pads: Array = [[Vector3(c.x - 209.0, MuseCityConfig.DECK_Y + 0.32, c.z - 174.0), "Harbour"], [pier, "East"], [Vector3(c.x - 30.0, MuseCityConfig.DECK_Y + 0.32, c.z - 174.0), "North"], [Vector3(c.x - 209.0, MuseCityConfig.DECK_Y + 0.32, c.z + 174.0), "Garden"]]
    for cfg in ground_pads:
        var holder := Node3D.new()
        holder.position = cfg[0] as Vector3
        add_child(holder)
        MuseHelipad.make(holder, Vector3.ZERO, String(cfg[1]))
        helipads.append({"pos": (cfg[0] as Vector3) + Vector3(0.0, 0.3, 0.0), "name": String(cfg[1])})
        stats["helipads"] = int(stats["helipads"]) + 1
    # And what lies round them, and round the Skyglass hall
    for b in open:
        var there: Array = ground_pads.filter(func(q: Array) -> bool: return absf(q[0].x - b.position.x) < 20.0 and absf(q[0].z - b.position.z) < 20.0)
        MuseSquare.field(self, b.plan, there[0][0] if there.size() else Vector3.ZERO, blocks.map(func(q: MuseBlock) -> Dictionary: return q.plan) + open.map(func(q: MuseBlock) -> Dictionary: return q.plan))
## A platform on four posts in the water beside the east quay, level with its pavement, with a kerb on the three open sides.
func _heliport_pier(at: Vector3) -> void:
    var top: float = MuseCityConfig.DECK_Y + 0.245
    MuseMeshFactory.solid_box(self, Vector3(17.5, 0.6, 17.5), Vector3(at.x, top - 0.3, at.z), MuseMaterialFactory.quay())
    for side: float in [-1.0, 1.0]:
        MuseMeshFactory.solid_box(self, Vector3(17.5, 0.5, 0.4), Vector3(at.x, top, at.z + side * 8.55), MuseMaterialFactory.stone(1))
        for x: float in [-6.5, 6.5]:
            var post: MeshInstance3D = MuseMeshFactory.cyl(0.6, 12.6, MuseMaterialFactory.stone(2), 16)
            post.position = Vector3(at.x + x, top - 0.5 - 6.3, at.z + side * 6.5); add_child(post)
            MuseMeshFactory.add_post(self, 0.6, 12.6, post.position)
    MuseMeshFactory.solid_box(self, Vector3(0.4, 0.5, 17.5), Vector3(at.x + 8.55, top, at.z), MuseMaterialFactory.stone(1))

func _tower(b: Dictionary, made: bool) -> void:
    var idx: int = b.idx; var bx: float = b.at.x; var bz: float = b.at.z; var h: float = b.h; var district: String = b.district
    var mat: Material = MuseMaterialFactory.skyglass(idx) if district in ["downtown", "skyglass"] else (MuseMaterialFactory.brick(idx) if idx % 3 == 0 else MuseMaterialFactory.stone(idx))
    if not made: MuseMeshFactory.solid_box(self, Vector3(42.0,0.16,34.0), Vector3(bx,MuseCityConfig.DECK_Y+0.31,bz), MuseMaterialFactory.grass() if district in ["garden","university"] else MuseMaterialFactory.plaza())
    var res: Dictionary = MuseBuildingFactory.build(self, {"name": "B%d_%d_%s" % [b.gx, b.gz, district], "pos": Vector3(bx, MuseCityConfig.DECK_Y + 0.25, bz), "height": h, "width": b.wide, "depth": b.deep, "material": mat, "archetype": b.kind, "helipad": b.pad, "roof_props": true, "pad_name": "Tower%d" % idx, "lift": b.lift, "ring": made})
    if made: MuseTowers.bare(res["root"])
    stats["buildings"] = int(stats["buildings"]) + 1
    fronts[b.id] = {"at": Vector3(bx, MuseCityConfig.DECK_Y + 0.25, bz), "front": res["front"], "made": made}
    if b.has("shore"): return        # no lift goes up there, no pad, no star
    rooftops.append(res["roof_pos"] as Vector3)
    stats["accessible_rooftops"] = int(stats["accessible_rooftops"]) + 1
    if h > 100.0:
        stats["towers_over_100m"] = int(stats["towers_over_100m"]) + 1
    if res.has("helipad"):
        helipads.append({"pos": (res["roof_pos"] as Vector3) + Vector3(0.0, 0.45, 0.0), "name": "Tower%d" % idx})
        stats["helipads"] = int(stats["helipads"]) + 1
    if b.star:
        scavenger_spots.append((res["roof_pos"] as Vector3) + Vector3(2.0, 1.4, 2.0))
    # Elevator for every 3rd building: lobby at street face, roof exit at bulkhead
    if b.lift:
        # In front of the building, and of its wide base if it has one: the cabin must not run through the wall. Between houses there is no such base; there the lift stands in an open court.
        var front: float = 13.0 if made else maxf(13.0, b.front)
        var el := MuseElevator.new()
        el.position = Vector3(bx, MuseCityConfig.DECK_Y + 1.6, bz + front)
        add_child(el)
        el.setup(Vector3(bx, MuseCityConfig.DECK_Y + 0.40, bz + front), res["roof_pos"] as Vector3, "B%d" % idx, b.deep * 0.5 - 0.2, b.pad)
        elevators.append(el)
        stats["elevators"] = int(stats["elevators"]) + 1

func _street_edge(bx: float, bz: float, tree: float) -> void:
    # Furniture along the south sidewalk of each block: tree, bench/planter, lamp every block,
    # real OmniLight only every 6th lamp (budget: <=14 street lights city-wide)
    MuseStreetFurniture.tree(self, Vector3(bx - 10.0, MuseCityConfig.DECK_Y + 0.3, bz + 16.5), tree)
    stats["trees"] = int(stats["trees"]) + 1
    MuseStreetFurniture.bench(self, Vector3(bx + 6.0, MuseCityConfig.DECK_Y + 0.3, bz + 16.5), PI)
    MuseStreetFurniture.planter(self, Vector3(bx + 10.0, MuseCityConfig.DECK_Y + 0.3, bz + 16.5))
    var lamp_count: int = int(stats["lamps"])
    var lit: bool = lamp_count % 6 == 0 and int(stats["lit_lamps"]) < 14
    var l: OmniLight3D = MuseStreetFurniture.street_light(self, Vector3(bx - 14.0, MuseCityConfig.DECK_Y + 0.3, bz + 15.0), 0.0, lit)
    stats["lamps"] = lamp_count + 1
    if l != null:
        lamp_lights.append(l)
        stats["lit_lamps"] = int(stats["lit_lamps"]) + 1
func _build_parks() -> void:
    var c: Vector3 = MuseCityConfig.CENTER
    # The central plaza with its fountain: over its bowl hangs one of the stars of the skyline hunt.
    MuseSquare.plaza(self, Vector3(c.x + 30.0, 0.0, c.z + 25.0))
    scavenger_spots.append(Vector3(c.x + 30.0, MuseCityConfig.DECK_Y + 1.8, c.z + 25.0))
    # Two parks: one with a bandstand, one with a pond and a playground
    for park_pos in [Vector3(c.x - 150.0, MuseCityConfig.DECK_Y, c.z + 125.0), Vector3(c.x + 150.0, MuseCityConfig.DECK_Y, c.z - 125.0)]:
        MuseSquare.park(self, park_pos, park_pos.x > c.x)
        stats["trees"] = int(stats["trees"]) + 6
        MuseStreetFurniture.bus_shelter(self, park_pos + Vector3(0.0, 0.47, 15.0), 0.0)
    # On the open north promenade, its front to the street and the bay behind it: on its old plot the hall and its lift stood inside a tower.
    var lobby_at := Vector3(c.x + 30.0, MuseCityConfig.DECK_Y + 0.1, c.z - 174.0)
    var lobby_el: MuseElevator = MuseDiscoverables.build_lobby(self, lobby_at, lobby_at + Vector3(6.5, 5.5, -4.5))
    elevators.append(lobby_el)
    stats["elevators"] = int(stats["elevators"]) + 1
    # The names of the quarters, on the pavement at the corners of their crossings, both posts clear of the road: x, z, and which way they look
    var signs: Array = [["quarter", -60.0 + 9.4, -50.0 + 7.0, 0.0], ["harbour", -180.0 - 8.0, -150.0 + 8.4, PI * 0.5], ["university", 120.0 + 9.4, 100.0 - 7.0, 0.0], ["arts", 60.0 + 9.4, 150.0 - 7.0, 0.0], ["old_market", -120.0 + 9.4, 50.0 + 7.0, 0.0]]
    for cfg in signs:
        MuseStreetFurniture.street_sign(self, Vector3(c.x + float(cfg[1]), MuseCityConfig.DECK_Y + 0.245, c.z + float(cfg[2])), String(cfg[0]), float(cfg[3]))
    # And the name of the whole city on a gate over the end of the bridge, for whoever comes across.
    MuseSquare.gate(self)
func _build_quay_and_beach() -> void:
    # Steps up from the water on every side, and the south quay ramp: boats beach here, players walk up.
    Quay.build(self)
    MuseSquare.shore(self)
    # Physical parked cars and marked bays are managed by MuseTraffic.
