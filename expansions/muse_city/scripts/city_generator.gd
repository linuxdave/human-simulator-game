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
    _build_parks(rng)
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
func _build_roads() -> void:
    var c: Vector3 = MuseCityConfig.CENTER
    var y: float = MuseCityConfig.DECK_Y + 0.26
    for i in range(-3, 4):
        var x: float = c.x + float(i) * 60.0
        MuseMeshFactory.solid_box(self, Vector3(14.0, 0.1, MuseCityConfig.SIZE.y - 16.0), Vector3(x, y, c.z), MuseMaterialFactory.asphalt())
        var z: float = c.z + float(i) * 50.0
        if abs(i) <= 3:
            MuseMeshFactory.solid_box(self, Vector3(MuseCityConfig.SIZE.x - 16.0, 0.1, 12.0), Vector3(c.x, y, z), MuseMaterialFactory.asphalt())
        _intersection_details(x, c.z + float(i % 3) * 50.0 - 50.0, y)
    _lane_dashes()
func _intersection_details(x: float, z: float, y: float) -> void:
    # Crosswalk: 5 zebra stripes each side
    for s in range(5):
        var off: float = -2.8 + float(s) * 1.4
        var stripe: MeshInstance3D = MuseMeshFactory.box(Vector3(0.7, 0.04, 3.4), MuseMaterialFactory.mat("zebra", Color(0.92, 0.92, 0.92), 0.8))
        stripe.position = Vector3(x + off, y + 0.06, z + 8.5)
        add_child(stripe)
        var stripe2: MeshInstance3D = MuseMeshFactory.box(Vector3(0.7, 0.04, 3.4), MuseMaterialFactory.mat("zebra", Color(0.92, 0.92, 0.92), 0.8))
        stripe2.position = Vector3(x + off, y + 0.06, z - 8.5)
        add_child(stripe2)
func _lane_dashes() -> void:
    # MultiMesh dashed centre lines: one draw call
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    var count: int = 160
    mm.instance_count = count
    var dash_mesh := BoxMesh.new()
    dash_mesh.size = Vector3(0.28, 0.04, 2.6)
    dash_mesh.material = MuseMaterialFactory.mat("lanemark", Color(0.95, 0.88, 0.4), 0.7)
    mm.mesh = dash_mesh
    var mmi := MultiMeshInstance3D.new()
    mmi.multimesh = mm
    add_child(mmi)
    var c: Vector3 = MuseCityConfig.CENTER
    var idx: int = 0
    for i in range(-3, 4):
        for k in range(22):
            if idx >= count:
                break
            var t: Transform3D = Transform3D(Basis(), Vector3(c.x + float(i) * 60.0, MuseCityConfig.DECK_Y + 0.34, c.z - 185.0 + float(k) * 17.0))
            mm.set_instance_transform(idx, t)
            idx += 1
func _build_blocks(rng: RandomNumberGenerator) -> void:
    var c: Vector3 = MuseCityConfig.CENTER
    var idx: int = 0
    var arch_list: Array[String] = MuseBuildingFactory.ARCHETYPES
    for gx in range(-3, 4):
        for gz in range(-3, 4):
            if (gx == 0 and gz == 0) or (gx == -3 and gz == 2) or (gx == 2 and gz == -3):
                continue
            var bx: float = c.x + float(gx) * 60.0 + 30.0
            var bz: float = c.z + float(gz) * 50.0 + 25.0
            if not MuseCityConfig.in_bounds(Vector3(bx, 0.0, bz), 24.0):
                continue
            idx += 1
            var district: String = _district_at(bx, bz)
            var h: float = 14.0
            match district:
                "downtown": h = rng.randf_range(55.0, 150.0) if idx % 5 != 0 else rng.randf_range(165.0, 215.0)
                "skyglass": h = rng.randf_range(40.0, 110.0)
                "midtown": h = rng.randf_range(20.0, 55.0)
                "university": h = rng.randf_range(14.0, 30.0)
                "arts": h = rng.randf_range(10.0, 26.0)
                "market": h = rng.randf_range(8.0, 18.0)
                "garden": h = rng.randf_range(8.0, 20.0)
                _: h = rng.randf_range(10.0, 34.0)
            var arch: String = arch_list[idx % arch_list.size()]
            if district == "downtown" and idx % 7 == 0:
                arch = "landmark_crown"
            var mat: Material = MuseMaterialFactory.skyglass(idx) if district in ["downtown", "skyglass"] else (MuseMaterialFactory.brick(idx) if idx % 3 == 0 else MuseMaterialFactory.stone(idx))
            var pad: bool = district in ["downtown", "skyglass"] and h >= 45.0 and idx % 2 == 0
            var lot_mat: Material = MuseMaterialFactory.grass() if district in ["garden","university"] else MuseMaterialFactory.plaza()
            MuseMeshFactory.solid_box(self, Vector3(42.0,0.16,34.0), Vector3(bx,MuseCityConfig.DECK_Y+0.31,bz), lot_mat)
            var wide: float = rng.randf_range(17.0, 24.0)
            var deep: float = rng.randf_range(15.0, 22.0)
            var res: Dictionary = MuseBuildingFactory.build(self, {"name": "B%d_%d_%s" % [gx, gz, district], "pos": Vector3(bx, MuseCityConfig.DECK_Y + 0.25, bz), "height": h, "width": wide, "depth": deep, "material": mat, "archetype": arch, "helipad": pad, "roof_props": true, "pad_name": "Tower%d" % idx, "lift": idx % 3 == 0})
            stats["buildings"] = int(stats["buildings"]) + 1
            fronts["%d,%d" % [gx, gz]] = {"at": Vector3(bx, MuseCityConfig.DECK_Y + 0.25, bz), "front": res["front"]}
            rooftops.append(res["roof_pos"] as Vector3)
            stats["accessible_rooftops"] = int(stats["accessible_rooftops"]) + 1
            if h > 100.0:
                stats["towers_over_100m"] = int(stats["towers_over_100m"]) + 1
            if res.has("helipad"):
                helipads.append({"pos": (res["roof_pos"] as Vector3) + Vector3(0.0, 0.45, 0.0), "name": "Tower%d" % idx})
                stats["helipads"] = int(stats["helipads"]) + 1
            if idx % 4 == 0:
                scavenger_spots.append((res["roof_pos"] as Vector3) + Vector3(2.0, 1.4, 2.0))
            # Elevator for every 3rd building: lobby at street face, roof exit at bulkhead
            if idx % 3 == 0:
                # In front of the building, and of its wide base if it has one: the cabin must not run through the wall.
                var front: float = maxf(13.0, deep * (0.75 if arch == "podium_tower" else 0.5) + 1.95)
                var el := MuseElevator.new()
                el.position = Vector3(bx, MuseCityConfig.DECK_Y + 1.6, bz + front)
                add_child(el)
                el.setup(Vector3(bx, MuseCityConfig.DECK_Y + 0.40, bz + front), res["roof_pos"] as Vector3, "B%d" % idx, deep * 0.5 - 0.2, pad)
                elevators.append(el)
                stats["elevators"] = int(stats["elevators"]) + 1
            _street_edge(bx, bz, rng)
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

func _street_edge(bx: float, bz: float, rng: RandomNumberGenerator) -> void:
    # Furniture along the south sidewalk of each block: tree, bench/planter, lamp every block,
    # real OmniLight only every 6th lamp (budget: <=14 street lights city-wide)
    MuseStreetFurniture.tree(self, Vector3(bx - 10.0, MuseCityConfig.DECK_Y + 0.3, bz + 16.5), rng.randf_range(0.85, 1.2))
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
func _build_parks(rng: RandomNumberGenerator) -> void:
    var c: Vector3 = MuseCityConfig.CENTER
    # Central plaza (the skipped centre block)
    MuseMeshFactory.solid_box(self, Vector3(PLOT.x, 0.22, PLOT.y), Vector3(c.x + 30.0, MuseCityConfig.DECK_Y + 0.36, c.z + 25.0), MuseMaterialFactory.plaza())
    var fountain: MeshInstance3D = MuseMeshFactory.cyl(4.2, 1.0, MuseMaterialFactory.stone(0), 24)
    fountain.position = Vector3(c.x + 30.0, MuseCityConfig.DECK_Y + 0.9, c.z + 25.0)
    add_child(fountain)
    MuseMeshFactory.add_post(self, 4.2, 1.0, fountain.position)
    var water: MeshInstance3D = MuseMeshFactory.cyl(3.7, 0.15, MuseMaterialFactory.mat("fwater", Color(0.35, 0.6, 0.8), 0.15, 0.1), 24)
    water.position = Vector3(c.x + 30.0, MuseCityConfig.DECK_Y + 1.35, c.z + 25.0)
    add_child(water)
    scavenger_spots.append(Vector3(c.x + 30.0, MuseCityConfig.DECK_Y + 1.8, c.z + 25.0))
    # Two parks with paths, trees, shelters
    for park_pos in [Vector3(c.x - 150.0, MuseCityConfig.DECK_Y, c.z + 125.0), Vector3(c.x + 150.0, MuseCityConfig.DECK_Y, c.z - 125.0)]:
        MuseMeshFactory.solid_box(self, Vector3(PLOT.x, 0.22, 36.0), park_pos + Vector3(0.0, 0.36, 0.0), MuseMaterialFactory.grass())
        for k in range(6):
            MuseStreetFurniture.tree(self, park_pos + Vector3(rng.randf_range(-20.0, 20.0), 0.45, rng.randf_range(-13.0, 13.0)), rng.randf_range(0.9, 1.5))
            stats["trees"] = int(stats["trees"]) + 1
        MuseStreetFurniture.bus_shelter(self, park_pos + Vector3(0.0, 0.45, 15.0), 0.0)
    # On the open north promenade, its front to the street and the bay behind it: on its old plot the hall and its lift stood inside a tower.
    var lobby_at := Vector3(c.x + 30.0, MuseCityConfig.DECK_Y + 0.1, c.z - 174.0)
    var lobby_el: MuseElevator = MuseDiscoverables.build_lobby(self, lobby_at, lobby_at + Vector3(6.5, 5.5, -4.5))
    elevators.append(lobby_el)
    stats["elevators"] = int(stats["elevators"]) + 1
    # The names of the quarters, on the pavement at the corners of their crossings, both posts clear of the road: x, z, and which way they look
    var signs: Array = [["quarter", -60.0 + 9.4, -50.0 + 7.0, 0.0], ["harbour", -180.0 - 8.0, -150.0 + 8.4, PI * 0.5], ["university", 120.0 + 9.4, 100.0 - 7.0, 0.0], ["arts", 60.0 + 9.4, 150.0 - 7.0, 0.0], ["old_market", -120.0 + 9.4, 50.0 + 7.0, 0.0]]
    for cfg in signs:
        MuseStreetFurniture.street_sign(self, Vector3(c.x + float(cfg[1]), MuseCityConfig.DECK_Y + 0.245, c.z + float(cfg[2])), String(cfg[0]), float(cfg[3]))
    # And the name of the whole city where the bridge arrives, for whoever comes across.
    MuseStreetFurniture.street_sign(self, Vector3(c.x + 228.0, MuseCityConfig.DECK_Y + 0.39, c.z + 189.0), "muse_city", 1.3, 2.4)
func _build_quay_and_beach() -> void:
    # Steps up from the water on every side, and the south quay ramp: boats beach here, players walk up.
    Quay.build(self)
    # Physical parked cars and marked bays are managed by MuseTraffic.
