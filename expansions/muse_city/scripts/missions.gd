class_name MuseCityMissions
extends Node
## Repeatable missions WIRED to real triggers: pad landings (helicopter signal), scavenger Area3D
## tokens, and a per-player HUD (CanvasLayer labels keyed by player - host attaches one HUD per viewport).
signal mission_completed(player, mission_id, reward)
signal hud_updated(player, text)
var progress: Dictionary = {}
var unlocks: Dictionary = {}
var current_target: Dictionary = {}
var active_mission: Dictionary = {}
var pads: Array[Dictionary] = []
var spots: Array[Vector3] = []
var token_areas: Array[Area3D] = []
const NEED: Dictionary = {"landing_school": 3, "air_mail": 5, "scavenger": 6}
const REWARD: Dictionary = {"landing_school": "Cap - Rotor Rookie", "air_mail": "Jacket - Air Mail", "scavenger": "Cap - Skyline Scout"}
func setup(p_pads: Array, p_spots: Array, parent3d: Node3D) -> void:
    pads = p_pads.duplicate(); spots = p_spots.duplicate()
    # Scavenger tokens: glowing original tokens with Area3D triggers (body_entered wired)
    for i in range(spots.size()):
        var pos: Vector3 = spots[i] as Vector3
        var area := Area3D.new()
        area.position = pos; area.collision_layer = 0; area.collision_mask = 2 | 8
        var s := CollisionShape3D.new(); var sh := SphereShape3D.new(); sh.radius = 3.2; s.shape = sh; area.add_child(s)
        var tok: MeshInstance3D = MuseMeshFactory.sphere(0.45, MuseMaterialFactory.mat("token", Color(1.0, 0.8, 0.25), 0.3, 0.4, 0.5)); area.add_child(tok)
        var lbl := Label3D.new(); lbl.text = "?"; lbl.font_size = 96; lbl.pixel_size = 0.02; lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.position.y = 1.1; area.add_child(lbl)
        area.set_meta("spot_index", i)
        area.body_entered.connect(_on_token_body.bind(area))
        parent3d.add_child(area)
        token_areas.append(area)
func connect_helicopter(heli: MuseHelicopter) -> void:
    heli.landed_on_pad.connect(func(_pad_name: String, pilot_actor: Object) -> void:
        if pilot_actor != null and is_instance_valid(pilot_actor):
            on_landed(int(pilot_actor.get("player")), heli.global_position))
func start_mission(player: int, mission: String) -> String:
    if not NEED.has(mission): return ""
    active_mission[player] = mission
    if not progress.has(player): progress[player] = {}
    (progress[player] as Dictionary)[mission] = 0
    var t: Dictionary = _next_target(player, mission)
    current_target[player] = t
    var text: String = "%s: %s" % [mission, String(t.get("label", "Explore Muse City"))]
    emit_signal("hud_updated", player, text)
    return text
func _next_target(player: int, mission: String) -> Dictionary:
    var stage: int = int((progress.get(player, {}) as Dictionary).get(mission, 0))
    if mission == "scavenger":
        if spots.is_empty(): return {}
        return {"pos": spots[stage % spots.size()], "label": "Find skyline token %d/%d" % [stage + 1, NEED["scavenger"]]}
    if pads.is_empty(): return {}
    var pad: Dictionary = pads[stage % pads.size()]
    return {"pos": pad["pos"], "label": "Land at %s (%d/%d)" % [String(pad["name"]), stage + 1, int(NEED[mission])]}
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
        if not (unlocks[player] as Array).has(reward): (unlocks[player] as Array).append(reward)
        emit_signal("mission_completed",player,mission,reward)
        pd[mission] = 0
        active_mission.erase(player); current_target.erase(player)
        emit_signal("hud_updated",player,"Unlocked: " + reward + " · Play again at the board")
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
    for k in dp:
        var i: int = int(k)
        if i not in [0,1] or not dp[k] is Dictionary: continue
        progress[i] = {}
        for m in dp[k]:
            if NEED.has(m): progress[i][m] = clampi(int(dp[k][m]),0,int(NEED[m])-1)
    for k in du:
        var i: int = int(k)
        if i in [0,1] and du[k] is Array: unlocks[i] = du[k].filter(func(v: Variant) -> bool: return REWARD.values().has(v))
    for k in da:
        var i: int = int(k); var m := String(da[k])
        if i in [0,1] and NEED.has(m) and progress.has(i):
            active_mission[i] = m; current_target[i] = _next_target(i,m)
