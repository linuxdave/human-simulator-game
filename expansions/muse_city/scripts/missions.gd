class_name MuseCityMissions
extends Node
## Repeatable missions WIRED to real triggers: pad landings (helicopter signal), the golden stars of
## the hunt (Area3D), and a per-player HUD (CanvasLayer labels keyed by player - host attaches one HUD per viewport).
signal mission_completed(player, mission_id, reward)
signal hud_updated(player, text)
var progress: Dictionary = {}
var unlocks: Dictionary = {}
var current_target: Dictionary = {}
var active_mission: Dictionary = {}
var pads: Array[Dictionary] = []
var spots: Array[Vector3] = []
var token_areas: Array[Area3D] = []
var stars: Array[MeshInstance3D] = []
const NEED: Dictionary = {"landing_school": 3, "air_mail": 5, "scavenger": 6}
const REWARD: Dictionary = {"landing_school": "Cap - Rotor Rookie", "air_mail": "Jacket - Air Mail", "scavenger": "Cap - Skyline Scout"}
const TITLE: Dictionary = {"landing_school": "Landing school", "air_mail": "Air mail", "scavenger": "Skyline hunt"}
var lifts: Array = []
func setup(p_pads: Array, p_spots: Array, parent3d: Node3D) -> void:
    pads = p_pads.duplicate(); spots = p_spots.duplicate()
    if "elevators" in parent3d: lifts = parent3d.get("elevators")
    # What the skyline hunt is after: big golden stars that turn slowly, with Area3D triggers (body_entered wired)
    for i in range(spots.size()):
        var pos: Vector3 = spots[i] as Vector3
        var area := Area3D.new()
        area.position = pos; area.collision_layer = 0; area.collision_mask = 2 | 8
        var s := CollisionShape3D.new(); var sh := SphereShape3D.new(); sh.radius = 3.2; s.shape = sh; area.add_child(s)
        var star: MeshInstance3D = Signs.board("star", true, 0.10); star.position.y = 0.35; star.rotation.y = float(i) * 0.7; star.set_meta("held", "air"); area.add_child(star); stars.append(star)
        area.set_meta("spot_index", i)
        area.body_entered.connect(_on_token_body.bind(area))
        parent3d.add_child(area)
        token_areas.append(area)
func _physics_process(dt: float) -> void:
    for s in stars: s.rotate_y(dt * 1.5)
func connect_helicopter(heli: MuseHelicopter) -> void:
    heli.landed_on_pad.connect(func(_pad_name: String, pilot_actor: Object) -> void:
        if pilot_actor != null and is_instance_valid(pilot_actor):
            on_landed(int(pilot_actor.get("player")), heli.global_position))
func start_mission(player: int, mission: String) -> String:
    if not NEED.has(mission): return ""
    active_mission[player] = mission
    if not progress.has(player): progress[player] = {}
    # It goes on where it was left. Pressing the board again takes nothing away.
    (progress[player] as Dictionary)[mission] = done_so_far(player, mission)
    var t: Dictionary = _next_target(player, mission)
    current_target[player] = t
    var text: String = "%s: %s" % [TITLE[mission], String(t.get("label", "Explore New Nibbling"))]
    emit_signal("hud_updated", player, text)
    return text
func done_so_far(player: int, mission: String) -> int: return int((progress.get(player, {}) as Dictionary).get(mission, 0))
## A pad's name the way it is written for people: "Tower 4".
static func spoken(pad_name: String) -> String: return pad_name.replace("Tower", "Tower ") if pad_name.begins_with("Tower") else pad_name
## Whether there is a lift up to this spot, or it takes a helicopter.
func lift_to(spot: Vector3) -> bool:
    return lifts.any(func(e: Node) -> bool: var r: Vector3 = e.get("roof_pos"); return absf(r.y - spot.y) < 4.0 and Vector2(r.x - spot.x, r.z - spot.z).length() < 12.0)
func _next_target(player: int, mission: String) -> Dictionary:
    var stage: int = done_so_far(player, mission)
    if mission == "scavenger":
        if spots.is_empty(): return {}
        var spot: Vector3 = spots[stage % spots.size()]
        var up: bool = lift_to(spot)
        return {"pos": spot, "fly": not up, "label": "Star %d of %d · %s" % [stage + 1, NEED["scavenger"], "take the lift up" if up else "fly there"]}
    if pads.is_empty(): return {}
    var pad: Dictionary = pads[stage % pads.size()]
    return {"pos": pad["pos"], "fly": true, "label": "%s %d of %d · land at %s" % ["Letter" if mission == "air_mail" else "Landing", stage + 1, int(NEED[mission]), spoken(String(pad["name"]))]}
func on_landed(player: int, pos: Vector3) -> void:
    var t: Dictionary = current_target.get(player, {}) as Dictionary
    if t.is_empty() or active_mission.get(player,"") not in ["landing_school","air_mail"]: return
    if pos.distance_to(t["pos"] as Vector3) < 12.0: _advance(player)
func _on_token_body(body: Node3D, area: Area3D) -> void:
    # Host Humans are CharacterBody3D with a 'player' property; harness mocks match.
    if "player" in body:
        var p: int = int(body.get("player"))
        var t: Dictionary = current_target.get(p, {}) as Dictionary
        if active_mission.get(p,"") == "scavenger" and not t.is_empty() and body.global_position.distance_to(t["pos"] as Vector3) < 5.0:
            _advance(p)
func _advance(player: int) -> void:
    var mission: String = String(active_mission.get(player,""))
    if not NEED.has(mission): return
    var pd: Dictionary = progress.get(player,{}) as Dictionary
    pd[mission] = int(pd.get(mission,0)) + 1
    if int(pd[mission]) >= int(NEED[mission]):
        var reward: String = String(REWARD[mission])
        if not unlocks.has(player): unlocks[player] = []
        var first: bool = not (unlocks[player] as Array).has(reward)
        if first: (unlocks[player] as Array).append(reward)
        emit_signal("mission_completed",player,mission,reward)
        pd[mission] = 0
        active_mission.erase(player); current_target.erase(player)
        emit_signal("hud_updated",player,("Unlocked: " + reward if first else String(TITLE[mission]) + ": all done again") + " · Play again at the board")
        return
    current_target[player] = _next_target(player,mission)
    emit_signal("hud_updated",player,String((current_target[player] as Dictionary).get("label","")))
func wearable_unlocks(player: int) -> Array: return (unlocks.get(player, []) as Array).duplicate()
func save_data() -> Dictionary: return {"progress": progress.duplicate(true), "unlocks": unlocks.duplicate(true), "active":active_mission.duplicate(true)}
func load_data(d: Dictionary) -> void:
    progress = {}; unlocks = {}; active_mission = {}; current_target = {}
    var dp: Dictionary = d.get("progress",{}) if d.get("progress",{}) is Dictionary else {}
    var du: Dictionary = d.get("unlocks",{}) if d.get("unlocks",{}) is Dictionary else {}
    var da: Dictionary = d.get("active",{}) if d.get("active",{}) is Dictionary else {}
    # Whatever is in the file: only what makes sense is taken over.
    for k in dp:
        if str(k) not in ["0","1"] or not dp[k] is Dictionary: continue
        var i: int = int(k); progress[i] = {}
        for m in dp[k]:
            if NEED.has(m) and (dp[k][m] is int or dp[k][m] is float): progress[i][m] = clampi(int(dp[k][m]),0,int(NEED[m])-1)
    for k in du:
        if str(k) in ["0","1"] and du[k] is Array: unlocks[int(k)] = du[k].filter(func(v: Variant) -> bool: return REWARD.values().has(v))
    for k in da:
        if str(k) in ["0","1"] and da[k] is String and NEED.has(da[k]) and progress.has(int(k)):
            active_mission[int(k)] = da[k]; current_target[int(k)] = _next_target(int(k),da[k])
