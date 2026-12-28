class_name MuseHelicopter
extends CharacterBody3D
## v3 helicopter. Explicit state machine:
##   PARKED --(pilot boards)--> SPOOL --(rotor>0.92 & lift)--> AIRBORNE
##   AIRBORNE --(touchdown, low speed)--> TOUCHDOWN --(jump held)--> AIRBORNE (re-takeoff)
##   TOUCHDOWN --(idle 1.2s)--> PARKED (rotor spools down; pilot may stay seated and respool with jump)
##   any airborne state with NO PILOT -> FAILSAFE: autopilot to home pad, land, PARKED.
## Actors are stored as OBJECT REFERENCES (never just indices). Inputs come only via MuseActorHost.
signal landed_on_pad(pad_name, pilot_actor)
signal crashed(at, pilot_actor)
signal boarded(actor, role)
signal exited(actor)
enum Phase {PARKED, SPOOL, AIRBORNE, TOUCHDOWN, FAILSAFE, CRASHED}
var phase: int = Phase.PARKED
var pilot_actor: Object = null
var passenger_actor: Object = null
var host: MuseActorHost = null
var rotor: Node3D
var tail_rotor: Node3D
var rotor_speed: float = 0.0
var vertical: float = 0.0
var home_pad: Vector3 = Vector3(-715.0, 3.6, -645.0)
var last_safe: Vector3 = Vector3.ZERO
var crash_timer: float = 0.0
var idle_timer: float = 0.0
var _landed_pad_name: String = ""
var _was_airborne: bool = false
const MAX_ALT: float = 280.0
const MAX_SPEED: float = 38.0
const MAX_VSPEED: float = 14.0
const BOARD_RANGE: float = 3.0
const SKID: float = 0.13
func _ready() -> void:
    collision_layer = 16
    collision_mask = 1
    add_to_group("usable")
    last_safe = global_position
    _build_visuals()
func _exit_tree() -> void:
    if is_instance_valid(pilot_actor):
        MuseVehicleRegistry.release(pilot_actor, int(pilot_actor.get("player")))
    if is_instance_valid(passenger_actor):
        MuseVehicleRegistry.release(passenger_actor, int(passenger_actor.get("player")))
func pilot_player() -> int: return int(pilot_actor.get("player")) if pilot_actor != null and is_instance_valid(pilot_actor) else -1
func passenger_player() -> int: return int(passenger_actor.get("player")) if passenger_actor != null and is_instance_valid(passenger_actor) else -1
# ---------- usable protocol ----------
func can_use(h: Object) -> bool:
    if h == null or not is_instance_valid(h): return false
    if phase not in [Phase.PARKED, Phase.TOUCHDOWN, Phase.SPOOL]: return false
    if global_position.distance_to((h as Node3D).global_position) > BOARD_RANGE + 0.5: return false
    if host != null and host.actor_state(h) != "WALK": return false
    if MuseVehicleRegistry.vehicle_of(h) != null and MuseVehicleRegistry.vehicle_of(h) != self: return false
    return pilot_actor == null or passenger_actor == null
func use_text() -> String: return "Fly helicopter" if pilot_actor == null else "Ride as passenger"
func use(h: Object) -> bool:
    if not can_use(h): return false
    var player: int = int(h.get("player"))
    if pilot_actor == null:
        if not MuseVehicleRegistry.claim(h, player, self): return false
        pilot_actor = h
        if host != null:
            host.release_tongue(h)
            host.seat(h, seat_transform_for(h))
        phase = Phase.SPOOL
        emit_signal("boarded", h, "pilot")
        return true
    if passenger_actor == null and h != pilot_actor:
        if not MuseVehicleRegistry.claim(h, player, self): return false
        passenger_actor = h
        if host != null:
            host.release_tongue(h)
            host.seat(h, seat_transform_for(h))
        emit_signal("boarded", h, "passenger")
        return true
    return false
## Explicit release: called by use-exit, Main._offer/_use glue, Human.put, Duo.stop/disconnect, rescue.
func release_player(p: int) -> void:
    if pilot_actor != null and int(pilot_actor.get("player")) == p: release_actor(pilot_actor)
    elif passenger_actor != null and int(passenger_actor.get("player")) == p: release_actor(passenger_actor)
func release_actor(actor: Object) -> void:
    if actor == null or not is_instance_valid(actor) or (actor != pilot_actor and actor != passenger_actor): return
    var was_pilot: bool = actor == pilot_actor
    var exit_at: Vector3 = safe_exit_position() if phase in [Phase.PARKED, Phase.TOUCHDOWN, Phase.SPOOL] else last_safe + Vector3.UP * 0.35
    MuseVehicleRegistry.release(actor, int(actor.get("player")))
    if was_pilot:
        pilot_actor = passenger_actor
        passenger_actor = null
        if pilot_actor != null:
            emit_signal("boarded", pilot_actor, "pilot")
        elif phase == Phase.AIRBORNE:
            phase = Phase.FAILSAFE
    elif actor == passenger_actor:
        passenger_actor = null
    if host != null:
        host.unseat(actor, exit_at)
    emit_signal("exited", actor)
    if pilot_actor == null and (phase in [Phase.PARKED, Phase.TOUCHDOWN, Phase.SPOOL]):
        phase = Phase.PARKED
func seat_transform_for(actor: Object) -> Transform3D:
    var n: Node3D = get_node("SeatPilot" if actor == pilot_actor else "SeatPassenger") as Node3D
    return n.global_transform
func safe_exit_position() -> Vector3:
    # Out onto what the craft itself stands on, where there is room to stand: by the left door, by the right one, else round the nose or the tail.
    var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
    if space != null:
        var person := PhysicsShapeQueryParameters3D.new()
        var body := CapsuleShape3D.new(); body.radius = 0.3; body.height = 1.5
        person.shape = body; person.collision_mask = 1 | 2
        for way: Vector3 in [Vector3(-3.4, 0.0, 0.0), Vector3(3.4, 0.0, 0.0), Vector3(-2.1, 0.0, 0.0), Vector3(2.1, 0.0, 0.0), Vector3(0.0, 0.0, -4.8), Vector3(0.0, 0.0, 7.4), Vector3(-1.9, 0.0, -4.4), Vector3(1.9, 0.0, -4.4)]:
            var at: Vector3 = global_position + global_transform.basis * way
            var floor_hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(0.0, 1.6, 0.0), at + Vector3(0.0, -1.0, 0.0), 1))
            if floor_hit.is_empty() or (floor_hit["normal"] as Vector3).y < 0.7: continue
            person.transform = Transform3D(Basis(), (floor_hit["position"] as Vector3) + Vector3(0.0, 0.9, 0.0))
            if space.intersect_shape(person, 1).is_empty(): return (floor_hit["position"] as Vector3) + Vector3(0.0, 0.35, 0.0)
    # Nothing like that round it: straight down beside the craft, never into air/water.
    var side: Vector3 = global_position + global_transform.basis.x * -3.4 + Vector3(0.0, 1.0, 0.0)
    if space != null:
        var query := PhysicsRayQueryParameters3D.create(side + Vector3(0.0, 2.0, 0.0), side + Vector3(0.0, -30.0, 0.0), 1)
        var hit: Dictionary = space.intersect_ray(query)
        if not hit.is_empty():
            return (hit["position"] as Vector3) + Vector3(0.0, 0.35, 0.0)
    if MuseCityConfig.is_city_solid(side.x, side.z):
        return Vector3(side.x, MuseCityConfig.ground(side.x, side.z) + 0.35, side.z)
    return last_safe + Vector3(0.0, 0.35, 0.0)
# ---------- flight ----------
func _physics_process(dt: float) -> void:
    var want_rotor: float = 1.0 if phase in [Phase.SPOOL, Phase.AIRBORNE, Phase.TOUCHDOWN, Phase.FAILSAFE] else 0.0
    rotor_speed = move_toward(rotor_speed, want_rotor, dt * (0.5 if want_rotor > rotor_speed else 0.25))
    if rotor != null: rotor.rotation.y += rotor_speed * 28.0 * dt
    if tail_rotor != null: tail_rotor.rotation.x += rotor_speed * 40.0 * dt
    _seat_occupants()
    match phase:
        Phase.CRASHED:
            crash_timer -= dt
            if crash_timer <= 0.0: respawn()
        Phase.PARKED:
            velocity = velocity.move_toward(Vector3.ZERO, dt * 10.0); move_and_slide()
            if pilot_actor != null and host != null and host.held(pilot_actor, "jump"):
                phase = Phase.SPOOL  # seated pilot respools for another takeoff
        Phase.SPOOL:
            move_and_slide()
            if pilot_actor == null: phase = Phase.PARKED
            elif rotor_speed > 0.92 and host != null and host.held(pilot_actor, "jump"): _liftoff()
        Phase.AIRBORNE: _fly(dt, false)
        Phase.FAILSAFE: _fly(dt, true)
        Phase.TOUCHDOWN:
            move_and_slide()
            if pilot_actor != null and host != null and host.held(pilot_actor, "jump") and rotor_speed > 0.85:
                _liftoff()
            else:
                idle_timer += dt
                if idle_timer > 1.2: phase = Phase.PARKED
func _liftoff() -> void:
    phase = Phase.AIRBORNE; _was_airborne = true; idle_timer = 0.0; vertical = 2.0
func _seat_occupants() -> void:
    if host == null: return
    if pilot_actor != null and is_instance_valid(pilot_actor): host.seat(pilot_actor, seat_transform_for(pilot_actor))
    if passenger_actor != null and is_instance_valid(passenger_actor): host.seat(passenger_actor, seat_transform_for(passenger_actor))
func _fly(dt: float, autopilot: bool) -> void:
    var wish: Vector3 = Vector3.ZERO
    var lift: float = 0.0
    if autopilot:
        var to_home: Vector3 = home_pad - global_position
        var flat: Vector3 = Vector3(to_home.x, 0.0, to_home.z)
        if flat.length() > 6.0:
            wish = flat.normalized() * MAX_SPEED * 0.55
            lift = 0.25 if global_position.y < home_pad.y + 26.0 else 0.0
        else:
            lift = -0.55
            if global_position.y <= home_pad.y + 1.3:
                global_position.y = home_pad.y
                _touchdown()
                return
    elif pilot_actor != null and host != null:
        var s: Vector3 = host.steer3(pilot_actor)
        s.y = 0.0
        if s.length() > 1.0: s = s.normalized()
        wish = s * MAX_SPEED
        if host.held(pilot_actor, "jump"): lift += 1.0
        if host.held(pilot_actor, "flop"): lift -= 1.0
        # Passenger inputs are NEVER read here - authority is pilot-only by construction.
    vertical = clampf(vertical + lift * 22.0 * dt - vertical * 1.7 * dt, -MAX_VSPEED, MAX_VSPEED)
    velocity.x = move_toward(velocity.x, wish.x, dt * 15.0)
    velocity.z = move_toward(velocity.z, wish.z, dt * 15.0)
    velocity.y = vertical
    # Face travel direction smoothly (bounded turn rate)
    var flat_v: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
    if flat_v.length() > 3.0:
        var target_yaw: float = atan2(-flat_v.x, -flat_v.z)
        rotation.y = lerp_angle(rotation.y, target_yaw, clampf(dt * 1.8, 0.0, 1.0))
    if global_position.y > MAX_ALT:
        global_position.y = MAX_ALT; vertical = minf(vertical, 0.0)
    var speed_pre: float = velocity.length()
    move_and_slide()
    if global_position.y < MuseCityConfig.SEA_LEVEL + 0.8 or not global_position.is_finite() or absf(global_position.x)>1800.0 or absf(global_position.z)>1800.0:
        _crash()
        return
    if get_slide_collision_count() > 0 and speed_pre > 24.0 and not is_on_floor():
        _crash()
    elif is_on_floor() and vertical <= 0.6:
        _touchdown()
func _touchdown() -> void:
    if phase == Phase.TOUCHDOWN: return  # no repeated parked-tick awards
    phase = Phase.TOUCHDOWN; idle_timer = 0.0; vertical = 0.0; velocity = Vector3.ZERO
    last_safe = global_position
    _landed_pad_name = ""
    for pad in get_tree().get_nodes_in_group("helipad"):
        var pn: Node3D = pad as Node3D
        if pn.global_position.distance_to(global_position) < 9.5:
            _landed_pad_name = pn.name; break
    if _was_airborne:
        _was_airborne = false
        emit_signal("landed_on_pad", _landed_pad_name, pilot_actor)
func _crash() -> void:
    phase = Phase.CRASHED; crash_timer = 2.5; velocity = Vector3.ZERO; rotation.z = 0.32
    emit_signal("crashed", global_position, pilot_actor)
func respawn() -> void:
    rotation = Vector3.ZERO; global_position = home_pad; velocity = Vector3.ZERO; vertical = 0.0
    phase = Phase.PARKED; last_safe = home_pad; reset_physics_interpolation()
# visuals identical in spirit to v2 (detailed fuselage) - kept compact here
func _build_visuals() -> void:
    var livery: Material = MuseMaterialFactory.heli_livery()
    var dark: Material = MuseMaterialFactory.metal(0)
    var fus: MeshInstance3D = MuseMeshFactory.sphere(1.35, livery); fus.scale = Vector3(0.95, 0.82, 1.9); fus.position = Vector3(0.0, 1.45, 0.2); add_child(fus)
    var belly: MeshInstance3D = MuseMeshFactory.box(Vector3(1.9, 0.7, 3.6), livery); belly.position = Vector3(0.0, 0.85, 0.1); add_child(belly)
    var glass: MeshInstance3D = MuseMeshFactory.sphere(1.02, MuseMaterialFactory.skyglass(0)); glass.scale = Vector3(0.88, 0.78, 1.0); glass.position = Vector3(0.0, 1.62, -1.55); add_child(glass)
    var deck: MeshInstance3D = MuseMeshFactory.box(Vector3(1.2, 0.5, 1.8), dark); deck.position = Vector3(0.0, 2.35, 0.5); add_child(deck)
    var boom: MeshInstance3D = MuseMeshFactory.cyl(0.34, 4.4, livery, 14); boom.rotation.x = PI * 0.5; boom.position = Vector3(0.0, 1.7, 3.9); add_child(boom)
    var fin: MeshInstance3D = MuseMeshFactory.box(Vector3(0.14, 1.5, 0.9), livery); fin.position = Vector3(0.0, 2.3, 6.0); add_child(fin)
    var stab: MeshInstance3D = MuseMeshFactory.box(Vector3(2.2, 0.1, 0.6), livery); stab.position = Vector3(0.0, 1.8, 5.6); add_child(stab)
    tail_rotor = Node3D.new(); tail_rotor.position = Vector3(0.16, 2.3, 6.0); add_child(tail_rotor)
    var tb: MeshInstance3D = MuseMeshFactory.box(Vector3(0.06, 1.5, 0.3), dark); tail_rotor.add_child(tb)
    var mast: MeshInstance3D = MuseMeshFactory.cyl(0.12, 0.55, dark, 10); mast.position.y = 2.75; add_child(mast)
    rotor = Node3D.new(); rotor.position.y = 3.05; add_child(rotor)
    var hub: MeshInstance3D = MuseMeshFactory.sphere(0.28, dark); rotor.add_child(hub)
    for a in [0.0, PI * 0.5]:
        var blade: MeshInstance3D = MuseMeshFactory.box(Vector3(11.0, 0.07, 0.55), dark); blade.rotation.y = a; rotor.add_child(blade)
    for sx in [-1.0, 1.0]:
        var skid: MeshInstance3D = MuseMeshFactory.cyl(0.09, 3.8, dark, 8); skid.rotation.x = PI * 0.5; skid.position = Vector3(sx * 1.05, 0.22, 0.1); add_child(skid)
        for sz in [-1.1, 1.1]:
            var strut: MeshInstance3D = MuseMeshFactory.cyl(0.06, 0.75, dark, 8); strut.rotation.z = sx * 0.5; strut.position = Vector3(sx * 0.85, 0.55, sz); add_child(strut)
    var nl: MeshInstance3D = MuseMeshFactory.sphere(0.09, MuseMaterialFactory.mat("navr", Color(1, 0.2, 0.15), 0.3, 0.0, 0.5)); nl.position = Vector3(-1.15, 1.2, 0.4); add_child(nl)
    var nr: MeshInstance3D = MuseMeshFactory.sphere(0.09, MuseMaterialFactory.mat("navg", Color(0.2, 1, 0.3), 0.3, 0.0, 0.5)); nr.position = Vector3(1.15, 1.2, 0.4); add_child(nr)
    var shape := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(2.6, 2.8, 7.2); shape.shape = bs; shape.position.y = 1.4 + SKID; add_child(shape)    # it stands on its skids
    var seat_p := Marker3D.new(); seat_p.name = "SeatPilot"; seat_p.position = Vector3(-0.5, 1.35, -1.1); add_child(seat_p)
    var seat_q := Marker3D.new(); seat_q.name = "SeatPassenger"; seat_q.position = Vector3(0.5, 1.35, -1.1); add_child(seat_q)
