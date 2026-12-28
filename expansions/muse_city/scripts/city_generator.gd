class_name MuseCityGenerator
extends Node3D
## Puts New Nibbling together on its survey (MuseCityPlan): the ground, the towers with the houses round them, the squares and the park, the shore and the bridge.
signal built(stats)
var stats: Dictionary = {"buildings": 0, "helipads": 0, "towers_over_100m": 0, "accessible_rooftops": 0, "trees": 0, "lamps": 0, "lit_lamps": 0, "elevators": 0, "districts": 0}
var helipads: Array[Dictionary] = []
var rooftops: Array[Vector3] = []
var scavenger_spots: Array[Vector3] = []
var elevators: Array[MuseElevator] = []
var fronts: Dictionary = {}          # by plot: where a tower stands and how its ground floor meets the pavement
var lamp_lights: Array[OmniLight3D] = []
var blocks: Array[MuseBlock] = []
var squares: Array[MuseSquare] = []
var ground: Node3D
var cells: DressCells
var park: DressPark
var greens: DressGreens
const Quay := preload("res://expansions/muse_city/scripts/quay.gd")
const DISTRICTS: Array[String] = ["downtown", "skyglass", "midtown", "garden", "harbour", "university", "arts", "market"]
func _ready() -> void:
    build()
func build() -> void:
    ground = DressGround.build(self)
    MuseBridge.build(self)
    _build_plots()
    _build_pads()
    _build_squares()
    Quay.build(self)
    greens = DressGreens.build(self)
    cells = DressCells.build(self)
    stats["trees"] = cells.count("trees"); stats["lamps"] = cells.count("lamps"); stats["lit_lamps"] = cells.count("lamps")
    stats["districts"] = DISTRICTS.size()
    emit_signal("built", stats)

## The towers first, in the order of their old numbers: landings, stars and lifts keep the places in their lists that the missions know them by.
func _build_plots() -> void:
    var turns: Dictionary = {}
    for b: Dictionary in MuseCityPlan.plots(): blocks.append(MuseBlock.make(b, turns))
    var high: Array[MuseBlock] = blocks.filter(func(m: MuseBlock) -> bool: return m.plan.tower)
    high.sort_custom(func(p: MuseBlock, q: MuseBlock) -> bool: return p.plan.idx < q.plan.idx)
    for m in high: _tower(m.plan)
    MuseBlock.stock(blocks)
    MuseSkin.tower(MuseTowers.skyline(blocks))
    for m in blocks: m.stand(self)

func _tower(b: Dictionary) -> void:
    var idx: int = b.idx; var h: float = b.h; var turn := Basis(Vector3.UP, b.yaw); var at := Vector3(b.at.x, MuseCityConfig.DECK_Y + 0.25, b.at.z)
    var res: Dictionary = MuseBuildingFactory.build(self, {"name": "B%s_%s" % [String(b.was).replace(",", "_"), b.district], "pos": at, "height": h, "width": b.wide, "depth": b.deep, "material": MuseMaterialFactory.stone(idx), "archetype": b.kind, "helipad": b.pad, "roof_props": true, "pad_name": "Tower%d" % idx, "lift": b.lift, "aside": MuseBuildingFactory.court(b).x, "ring": true})
    var root: Node3D = res["root"]; root.rotation.y = b.yaw; MuseTowers.bare(root)        # what one sees of it is laid by MuseTowers
    stats["buildings"] = int(stats["buildings"]) + 1
    fronts[b.id] = {"at": at, "front": res["front"], "made": true}
    rooftops.append(res["roof_pos"] as Vector3)
    stats["accessible_rooftops"] = int(stats["accessible_rooftops"]) + 1
    if h > 100.0:
        stats["towers_over_100m"] = int(stats["towers_over_100m"]) + 1
    if res.has("helipad"):
        helipads.append({"pos": (res["roof_pos"] as Vector3) + Vector3(0.0, 0.45, 0.0), "name": "Tower%d" % idx})
        stats["helipads"] = int(stats["helipads"]) + 1
    if b.star:
        scavenger_spots.append((res["roof_pos"] as Vector3) + turn * Vector3(2.0, 1.4, 2.0))
    if b.lift:
        # In front of the building, in the court that is left open for it between the houses: the cabin must not run through a wall.
        var foot := Vector3(b.at.x, 0.0, b.at.z) + turn * MuseBuildingFactory.court(b)
        var el := MuseElevator.new()
        el.position = foot + Vector3(0.0, MuseCityConfig.DECK_Y + 1.6, 0.0)
        el.rotation.y = b.yaw
        add_child(el)
        el.setup(foot + Vector3(0.0, MuseCityConfig.DECK_Y + 0.40, 0.0), res["roof_pos"] as Vector3, "B%d" % idx, b.deep * 0.5 - 0.2, b.pad)
        elevators.append(el)
        stats["elevators"] = int(stats["elevators"]) + 1

## Four landings on the ground, or nearly: round platforms on piles in the water, each with a gangway from the promenade (Quay).
func _build_pads() -> void:
    for q: Dictionary in MuseCityPlan.read().piers:
        var at := Vector3(q.at[0], MuseCityConfig.DECK_Y + 0.41, q.at[1])
        var holder := Node3D.new()
        holder.position = at
        add_child(holder)
        MuseHelipad.make(holder, Vector3.ZERO, String(q.name))
        helipads.append({"pos": at + Vector3(0.0, 0.3, 0.0), "name": String(q.name)})
        stats["helipads"] = int(stats["helipads"]) + 1

func _build_squares() -> void:
    # The plaza with its fountain: over its bowl hangs one of the stars of the skyline hunt.
    var heart: Vector3 = MuseCityPlan.world(MuseCityPlan.read().fountain)
    squares.append(MuseSquare.plaza(self, heart))
    park = DressPark.build(self)
    squares.append(park.stand)
    scavenger_spots.append(heart + Vector3(0.0, MuseCityConfig.DECK_Y + 1.8, 0.0))
    # The hall of Skyglass on the open north promenade, its front to the street and the bay behind it.
    var hall: Vector3 = MuseCityPlan.world(MuseCityPlan.read().hall, MuseCityConfig.DECK_Y + 0.1)
    var lift: MuseElevator = MuseDiscoverables.build_lobby(self, hall, hall + Vector3(6.5, 5.5, -4.5))
    elevators.append(lift)
    stats["elevators"] = int(stats["elevators"]) + 1
    squares.append(MuseSquare.hall(self, hall, blocks))
    # And the name of the whole city on a gate over the end of the bridge, for whoever comes across.
    MuseSquare.gate(self)
