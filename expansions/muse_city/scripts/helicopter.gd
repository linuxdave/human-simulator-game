class_name MuseHelicopter
extends CharacterBody3D
## A helicopter that one flies oneself. What it does (phase):
##   PARKED --(somebody gets in)--> SPOOL --(rotor up to speed & lift)--> AIRBORNE
##   AIRBORNE --(touchdown)--> TOUCHDOWN --(jump held)--> AIRBORNE, or --(1.2 s later)--> PARKED (its rotor runs down; the pilot may stay in and take off again)
##   in the air with NOBODY at the stick --> FAILSAFE: it flies home by itself and lands there
##   one blow that is too hard, or too many of them (harm) --> FALLING: no more power, round and round its mast and down, trailing smoke, whatever the pilot does with the stick
##   where that ends --> CRASHED: it has come apart (MuseHeliWreck), and whoever sat in it flies (Human.thrown). Nobody is ever hurt. Later on a new one stands on the pad.
## Actors are kept as OBJECT REFERENCES (never just indices). Inputs come only via MuseActorHost.
## Parked, with nobody in it and its rotor still, it does nothing at all and costs nothing.
signal landed_on_pad(pad_name, pilot_actor)
signal crashed(at, pilot_actor)
signal boarded(actor, role)
signal exited(actor)
signal said(who: Human, line: String)
enum Phase {PARKED, SPOOL, AIRBORNE, TOUCHDOWN, FAILSAFE, CRASHED, FALLING}
var phase: int = Phase.PARKED
var pilot_actor: Object = null
var passenger_actor: Object = null
var host: MuseActorHost = null
var rotor_speed: float = 0.0
var vertical: float = 0.0
var home_pad: Vector3 = Vector3(-715.0, 3.6, -645.0)
var last_safe: Vector3 = Vector3.ZERO
var livery: int = 0             # which of the three paints: Old Town, Harbour, East
var harm: float = 0.0           # 0 as new, at 1 it goes down (hurt, mend)
var look: Node3D                # what one sees of it: MuseHeliLook, or as long as there is none the plain one below
var wreck: MuseHeliWreck        # what is left of the last one
var idle_timer: float = 0.0
var _tilt: Node3D               # leans into the bends, and carries the look and the seats
var _lean: Vector2 = Vector2.ZERO    # how far: nose down, to the right
var _lean_v: Vector2 = Vector2.ZERO
var _turn: float = 0.0          # where the blades are just now
var _spin: float = 0.0          # how fast it turns round its mast because something has hit it
var _sting: int = 0             # until then nothing new counts (physics ticks)
var _under: float = 99.0        # metres of air below it
var _down: float = 0.0          # seconds since it began to fall
var _gone: float = 0.0          # and since it has come down
var _loose: bool = false        # something has pushed it off its place
var _bare: bool = false         # its rotor is gone
var _bend: float = 0.0          # how far the skids have given way
var _smoke: GPUParticles3D
var _soot: ShaderMaterial
var _hum: AudioStreamPlayer
var _said_edge: float = 0.0
var _landed_pad_name: String = ""
var _was_airborne: bool = false
var _in: Dictionary = {}         # whoever is just getting in: from where, and how far they are
var _ajar: float = 0.0          # a door that somebody has just gone out by: how much longer it takes to shut
var _ajar_side: int = 0
var _ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ONE, 1)
const MAX_ALT: float = 280.0
const MAX_SPEED: float = 38.0
const MAX_VSPEED: float = 14.0
const BOARD_RANGE: float = 3.0
const SKID: float = 0.13
const BLADE: float = 5.5       # from the mast to the tip of a blade
const MAST: Vector3 = Vector3(0.0, 3.05, 0.0)
const SOFT: float = 6.4         # metres a second: up to here it is a landing, from there on a blow
const EDGE: float = 1650.0      # from here on the wind blows it back to the city
const LOOK: String = "res://expansions/muse_city/scripts/heli_look.gd"
func _ready() -> void:
    collision_layer = 16
    collision_mask = 1
    add_to_group("usable")
    last_safe = global_position
    _ray.exclude = [get_rid()]
    var shape := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(2.6, 2.8, 7.2); shape.shape = bs; shape.position.y = 1.4 + SKID; add_child(shape)    # it stands on its skids
    _tilt = Node3D.new(); _tilt.name = "Tilt"; add_child(_tilt)
    for i in 2:
        var seat := Marker3D.new(); seat.name = ["SeatPilot", "SeatPassenger"][i]; seat.position = Vector3([-0.5, 0.5][i], 1.35, -1.1); _tilt.add_child(seat)
    _new_look()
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
    if phase not in [Phase.PARKED, Phase.TOUCHDOWN, Phase.SPOOL] or not visible: return false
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
            _in[h] = [_stood(h), 0.0]; host.seat(h, _on_the_way(h, 0.0))
        phase = Phase.SPOOL; _wake()
        emit_signal("boarded", h, "pilot")
        return true
    if passenger_actor == null and h != pilot_actor:
        _wake()
        if not MuseVehicleRegistry.claim(h, player, self): return false
        passenger_actor = h
        if host != null:
            host.release_tongue(h)
            _in[h] = [_stood(h), 0.0]; host.seat(h, _on_the_way(h, 0.0))
        emit_signal("boarded", h, "passenger")
        return true
    return false
## Explicit release: called by use-exit, Main._offer/_use glue, Human.put, Duo.stop/disconnect, rescue.
func release_player(p: int) -> void:
    if pilot_actor != null and int(pilot_actor.get("player")) == p: release_actor(pilot_actor)
    elif passenger_actor != null and int(passenger_actor.get("player")) == p: release_actor(passenger_actor)
func release_actor(actor: Object) -> void:
    if actor == null or not is_instance_valid(actor) or (actor != pilot_actor and actor != passenger_actor): return
    var was_pilot: bool = actor == pilot_actor; _in.erase(actor)
    var exit_at: Vector3 = safe_exit_position() if phase in [Phase.PARKED, Phase.TOUCHDOWN, Phase.SPOOL] else last_safe + Vector3.UP * 0.35
    MuseVehicleRegistry.release(actor, int(actor.get("player")))
    if was_pilot:
        pilot_actor = passenger_actor
        passenger_actor = null
        if pilot_actor != null:
            emit_signal("boarded", pilot_actor, "pilot")
        elif phase == Phase.AIRBORNE:
            phase = Phase.FAILSAFE; _wake()
    elif actor == passenger_actor:
        passenger_actor = null
    if phase in [Phase.PARKED, Phase.TOUCHDOWN, Phase.SPOOL]: _ajar = 1.0; _ajar_side = 1 if (global_transform.affine_inverse() * exit_at).x > 0.0 else 0; _wake()
    if host != null:
        host.unseat(actor, exit_at)
    emit_signal("exited", actor)
    if pilot_actor == null and (phase in [Phase.PARKED, Phase.TOUCHDOWN, Phase.SPOOL]):
        phase = Phase.PARKED
## Thrown out of it (Human.thrown): from now on the seat is empty. Nobody is put anywhere.
func let_go(actor: Object) -> void:
    if actor == null or not is_instance_valid(actor): return
    _in.erase(actor); MuseVehicleRegistry.release(actor, int(actor.get("player")))
    if actor == passenger_actor: passenger_actor = null
    elif actor == pilot_actor: pilot_actor = passenger_actor; passenger_actor = null
    emit_signal("exited", actor)
func seat_transform_for(actor: Object) -> Transform3D:
    var n: Node3D = _tilt.get_node("SeatPilot" if actor == pilot_actor else "SeatPassenger") as Node3D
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
    var want_rotor: float = 1.0 if phase in [Phase.SPOOL, Phase.AIRBORNE, Phase.TOUCHDOWN, Phase.FAILSAFE] else 0.42 if phase == Phase.FALLING else 0.0
    rotor_speed = move_toward(rotor_speed, want_rotor, dt * (0.5 if want_rotor > rotor_speed else 0.25))
    if rotor_speed > 0.0:
        _turn = fposmod(_turn + rotor_speed * 28.0 * dt, TAU)
        look.call("spin", rotor_speed, dt)
        _sound()
    elif _hum and _hum.playing: _hum.stop()
    _seat_occupants(dt)
    if _ajar > 0.0: _clap(dt)
    match phase:
        Phase.PARKED:
            _stand(dt)
            if phase != Phase.PARKED: return
            if pilot_actor != null and host != null and host.held(pilot_actor, "jump"):
                phase = Phase.SPOOL  # seated pilot respools for another takeoff
            elif pilot_actor == null and passenger_actor == null and rotor_speed <= 0.0 and _ajar <= 0.0 and not _loose and _lean == Vector2.ZERO and _lean_v == Vector2.ZERO:
                velocity = Vector3.ZERO; set_physics_process(false)     # until somebody gets in, or something hits it
                if harm > 0.0: _mend_later()
        Phase.SPOOL:
            _stand(dt)
            if phase != Phase.SPOOL: return
            if pilot_actor == null: phase = Phase.PARKED
            elif rotor_speed > 0.92 and host != null and host.held(pilot_actor, "jump"): _liftoff()
        Phase.AIRBORNE: _fly(dt, false)
        Phase.FAILSAFE: _fly(dt, true)
        Phase.FALLING: _fall(dt)
        Phase.TOUCHDOWN:
            _stand(dt)
            if phase != Phase.TOUCHDOWN: return
            if pilot_actor != null and host != null and host.held(pilot_actor, "jump") and rotor_speed > 0.85:
                _liftoff()
            else:
                idle_timer += dt
                if idle_timer > 1.2: phase = Phase.PARKED
func _wake() -> void: set_physics_process(true)
## On its skids. Whatever speed it still has it loses over a metre or two. If there is no ground below it any more it falls, and flies again if its rotor still turns fast enough for that.
func _stand(dt: float) -> void:
    if _loose:
        var before: Vector3 = velocity; var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, dt * 20.0)
        velocity = Vector3(flat.x, velocity.y - 18.0 * dt, flat.z); move_and_slide()
        if global_position.y < MuseCityConfig.SEA_LEVEL + 0.4: _into_the_water(before); return
        if is_on_floor():
            if before.y < -13.0: _break(before, Vector3.UP); return
            velocity.y = 0.0
            if flat == Vector3.ZERO: _loose = false; last_safe = global_position
        elif velocity.y < -3.0 and pilot_actor != null and rotor_speed > 0.6: vertical = velocity.y; phase = Phase.AIRBORNE; _was_airborne = true; _loose = false; return
    else: velocity = Vector3.ZERO
    _sway(Vector2.ZERO, dt)
func _liftoff() -> void:
    phase = Phase.AIRBORNE; _was_airborne = true; idle_timer = 0.0; vertical = 2.0; _loose = false
func _seat_occupants(dt: float) -> void:
    if host == null: return
    for a: Object in [pilot_actor, passenger_actor]: if a != null and is_instance_valid(a): host.seat(a, _on_the_way(a, dt))
## How they sit in it: something to put their hands and feet on, once the look has chairs.
func chair_of(a: Object) -> Node3D: return look.call("chair", 0 if a == pilot_actor else 1) as Node3D if look.has_method("chair") else null
## Where they stand, and which way they look, as a seat would say it.
func _stood(a: Object) -> Transform3D: return Transform3D(Basis(Vector3.UP, float(a.get("heading")) + PI), (a as Node3D).global_position + Vector3.UP * 0.6)
## Whoever gets in climbs in: half a second from where they stood, through the open door and onto their seat.
func _on_the_way(a: Object, dt: float) -> Transform3D:
    var to: Transform3D = seat_transform_for(a)
    if not _in.has(a): return to
    var q: Array = _in[a]; q[1] += dt / 0.55; var k: float = smoothstep(0.0, 1.0, q[1]); var from: Transform3D = q[0]; var right: bool = (global_transform.affine_inverse() * from.origin).x > 0.0
    if look.has_method("door"): look.call("door", 1 if right else 0, sin(PI * clampf(q[1] * 0.8 + 0.1, 0.0, 1.0)) if q[1] < 1.0 else 0.0)
    if q[1] >= 1.0: _in.erase(a); return to
    var sill: Vector3 = _tilt.global_transform * Vector3(1.30 if right else -1.30, 1.50, -1.1); return Transform3D(from.basis.slerp(to.basis.orthonormalized(), k), from.origin.lerp(sill, k).lerp(sill.lerp(to.origin, k), k))
## And whoever gets out leaves the door swinging behind them.
func _clap(dt: float) -> void:
    _ajar -= dt / 1.1; if look.has_method("door"): look.call("door", _ajar_side, smoothstep(1.0, 0.88, _ajar) * smoothstep(0.0, 0.5, _ajar) if _ajar > 0.0 else 0.0)
## The way it leans: into what one steers, and after a knock it rocks for a while.
func _sway(want: Vector2, dt: float) -> void:
    if want == Vector2.ZERO and _lean == Vector2.ZERO and _lean_v == Vector2.ZERO: return
    _lean_v += ((want - _lean) * 34.0 - _lean_v * 7.0) * dt; _lean += _lean_v * dt; _lean = _lean.clampf(-0.6, 0.6)
    if want == Vector2.ZERO and _lean.length() < 0.0008 and _lean_v.length() < 0.002: _lean = Vector2.ZERO; _lean_v = Vector2.ZERO
    _set_tilt()
func _set_tilt() -> void:
    var b: Basis = Basis(Vector3.RIGHT, -_lean.x) * Basis(Vector3.BACK, -_lean.y); _tilt.transform = Transform3D(b, Vector3(0.0, 1.5 - _bend * 0.14, 0.0) - b * Vector3(0.0, 1.5, 0.0))
## A hard landing: the skids give way to the sides, and it stands lower from then on.
func _buckle(more: float) -> void:
    _bend = clampf(_bend + more, 0.0, 1.0); _set_tilt()
    for what: String in ["skid_l", "skid_r"]:
        var g: MeshInstance3D = _part(what); if g == null: continue
        if not g.has_meta("rest"): g.set_meta("rest", g.transform)
        var side: float = -1.0 if what == "skid_l" else 1.0; var at_rest: Vector3 = (g.get_meta("rest") as Transform3D).origin; var hinge: Vector3 = at_rest if look.has_method("home") else Vector3(side * 0.62, 0.86, 0.0); var turn: Basis = Basis(Vector3.BACK, side * _bend * (0.34 if side < 0.0 else 0.27)) * Basis(Vector3.RIGHT, _bend * 0.03 * side); g.transform = Transform3D(turn, hinge - turn * hinge) * (g.get_meta("rest") as Transform3D)
func _fly(dt: float, autopilot: bool) -> void:
    var wish: Vector3 = Vector3.ZERO
    var lift: float = 0.0
    if autopilot:
        var to_home: Vector3 = home_pad - global_position
        var flat: Vector3 = Vector3(to_home.x, 0.0, to_home.z)
        if flat.length() > 6.0:
            _ray.from = global_position + Vector3.UP * 1.5; _ray.to = _ray.from + flat.normalized() * minf(flat.length(), 34.0)
            if get_world_3d().direct_space_state.intersect_ray(_ray).is_empty(): wish = flat.normalized() * MAX_SPEED * 0.55; lift = 0.25 if global_position.y < home_pad.y + 26.0 else 0.0
            else: lift = 1.0     # a house: first up, and over it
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
    _said_edge -= dt
    if absf(global_position.x) > EDGE and wish.x * global_position.x > 0.0 or absf(global_position.z) > EDGE and wish.z * global_position.z > 0.0:
        for k: int in [0, 2]: var out: float = absf(global_position[k]) - EDGE; if out > 0.0: wish[k] = lerpf(wish[k], -signf(global_position[k]) * 8.0, clampf(out / 60.0, 0.0, 1.0))
        if _said_edge <= 0.0: _said_edge = 20.0; _tell(["That way there is only sea. A lot of it.", "The wind would rather have you back in New Nibbling."])
    if harm > 0.7: lift = minf(lift, 0.72 + 0.28 * sin(Time.get_ticks_msec() * 0.011))     # its engine coughs
    vertical = clampf(vertical + lift * 22.0 * dt - vertical * 1.7 * dt, -MAX_VSPEED, MAX_VSPEED)
    var flat_v: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
    # Close to the ground the air below it carries: whoever comes straight down touches down softly, however long they hold the button. Whoever comes in fast does not.
    _under = 99.0
    if vertical < -3.0:
        for z: float in [0.0, -3.3, 3.3]:
            _ray.from = global_position + global_basis.z * z + Vector3.UP * 0.5; _ray.to = _ray.from + Vector3.DOWN * 15.0; var r: Dictionary = get_world_3d().direct_space_state.intersect_ray(_ray)
            if not r.is_empty(): _under = minf(_under, global_position.y - (r.position as Vector3).y)
    var most: float = lerpf(lerpf(4.2, MAX_VSPEED, clampf((_under - 0.5) / 12.0, 0.0, 1.0)), MAX_VSPEED, smoothstep(9.0, 19.0, flat_v.length()))
    if vertical < -most: vertical = move_toward(vertical, -most, dt * 70.0)
    velocity.x = move_toward(velocity.x, wish.x, dt * 15.0)
    velocity.z = move_toward(velocity.z, wish.z, dt * 15.0)
    velocity.y = vertical
    # Face travel direction smoothly (bounded turn rate)
    if flat_v.length() > 3.0:
        var target_yaw: float = atan2(-flat_v.x, -flat_v.z)
        rotation.y = lerp_angle(rotation.y, target_yaw, clampf(dt * 1.8, 0.0, 1.0) * (1.0 - minf(absf(_spin), 1.0)))
    _spin = move_toward(_spin, 0.0, dt * 1.6); rotation.y += _spin * dt
    var way: Vector3 = global_basis.inverse() * (wish * 0.6 + flat_v * 0.4) / MAX_SPEED; _sway(Vector2(-way.z, way.x) * 0.30, dt)
    if global_position.y > MAX_ALT:
        global_position.y = MAX_ALT; vertical = minf(vertical, 0.0)
    if not global_position.is_finite(): respawn(); return
    if _blades(): return
    var before: Vector3 = velocity
    move_and_slide()
    if global_position.y < MuseCityConfig.SEA_LEVEL + 0.8: _into_the_water(before); return
    if get_slide_collision_count() > 0: _meet(before)
## It has touched something with its body: the ground softly (a landing) or hard, or a wall.
func _meet(before: Vector3) -> void:
    var into: float = 0.0; var n: Vector3 = Vector3.UP; var at: Vector3 = global_position
    for i in get_slide_collision_count():
        var c: KinematicCollision3D = get_slide_collision(i); var k: float = -before.dot(c.get_normal())
        if k > into: into = k; n = c.get_normal(); at = c.get_position()
    if n.y > 0.7:
        var flat: float = Vector2(before.x, before.z).length(); var hard: float = into + maxf(flat - 11.0, 0.0) * 0.5
        if hard < SOFT or Engine.get_physics_frames() < _sting and hard < SOFT * 1.6:
            if vertical <= 0.6: _touchdown()
            return
        _sting = Engine.get_physics_frames() + 40; _knock(at, hard); _buckle(0.4); Sfx.play("heli_skid", at, -1.0, randf_range(0.92, 1.08))
        if hard > 21.0: harm = 1.0; _break(before, n); return
        vertical = minf(into * 0.42, 5.0); velocity = Vector3(before.x * 0.72, vertical, before.z * 0.72); _lean_v += Vector2(randf_range(-1.0, 1.0), randf_range(-1.6, 1.6)); _spin += randf_range(-0.7, 0.7)
        hurt(0.30 * pow(clampf((hard - 5.0) / 8.0, 0.0, 1.7), 1.2), at, n, pilot_actor as Node); if phase == Phase.AIRBORNE and harm < 1.0: _tell(["That was a landing. More or less.", "Softly! The skids are not made of rubber.", "Once more, but gently."])
        return
    if into < 3.0 or Engine.get_physics_frames() < _sting: return
    _sting = Engine.get_physics_frames() + 40; _knock(at, into); var off: Vector3 = Vector3(n.x, 0.0, n.z).normalized(); velocity = before + n * into * 1.3 + off * 2.5; vertical = velocity.y; _spin += randf_range(0.4, 0.9) * (1.0 if randf() < 0.5 else -1.0); _lean_v += Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0))
    hurt(0.32 * pow(clampf((into - 2.5) / 15.0, 0.0, 1.7), 1.2) if into < 26.0 else 1.0, at, n, pilot_actor as Node)
## Its blades reach further than anything else of it. Where they meet a wall, a mast or a tree, sparks fly, and it is thrown to the side. True: that was too much.
func _blades() -> bool:
    if rotor_speed < 0.5 or _bare: return false
    var hub: Vector3 = _tilt.global_transform * MAST; var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state; var a: Vector3 = Vector3(cos(_turn), 0.0, sin(_turn)); var flat: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
    if Engine.get_physics_frames() % 2 == 0: a = -a
    for way: Vector3 in [flat.normalized(), a, Vector3(-a.z, 0.0, a.x)]:
        if way == Vector3.ZERO: continue
        _ray.from = hub; _ray.to = hub + way * BLADE; var r: Dictionary = space.intersect_ray(_ray); if r.is_empty() or r.normal == Vector3.ZERO: continue
        var n: Vector3 = Vector3(r.normal.x, 0.0, r.normal.z); n = n.normalized() if n.length() > 0.2 else -way
        var into: float = -velocity.dot(n)
        if into > 21.0: _lose_rotor(n); MuseBurst.sparks(get_parent(), r.position, n); Sfx.play("heli_blade", r.position, 1.0, 0.86); _shake(0.7); _go_down(); return true     # and on it goes, into that wall
        if into > 0.0: velocity += n * into; vertical = velocity.y      # no further that way
        if Engine.get_physics_frames() < _sting: return false
        _sting = Engine.get_physics_frames() + 44; MuseBurst.sparks(get_parent(), r.position, n); Sfx.play("heli_blade", r.position, clampf(-8.0 + into * 0.4, -8.0, 1.0), randf_range(0.92, 1.08)); MuseBurst.rattle(get_parent(), r.position, 5.0 + maxf(into, 0.0), 2.6)
        velocity += n * minf(1.3 + maxf(into, 0.0) * 0.5, 9.0); _spin += (0.22 + maxf(into, 0.0) * 0.10) * (1.0 if randf() < 0.5 else -1.0); _lean_v += Vector2(n.dot(global_basis.z), n.dot(global_basis.x)) * (0.6 + into * 0.16); _shake(0.14 + maxf(into, 0.0) * 0.025)
        if into > 3.0: hurt(0.06 + 0.017 * (into - 3.0), r.position, n, pilot_actor as Node)
        return phase != Phase.AIRBORNE and phase != Phase.FAILSAFE
    return false
func _knock(at: Vector3, hard: float) -> void:
    Sfx.play("crash_big" if hard > 15.0 else "crash_mid" if hard > 9.0 else "crash_soft", at, clampf(-8.0 + hard * 0.5, -7.0, 2.0), randf_range(0.85, 1.0)); Fx.dust(get_parent(), at); MuseBurst.sparks(get_parent(), at, Vector3.UP); _shake(clampf(hard * 0.045, 0.2, 0.8))
func _shake(k: float) -> void:
    for a: Object in [pilot_actor, passenger_actor]: if a is Human and is_instance_valid(a) and (a as Human).camera: (a as Human).camera.shake(k)
func _tell(lines: Array) -> void:
    var line: String = lines.pick_random()
    for a: Object in [pilot_actor, passenger_actor]: if a is Human and is_instance_valid(a): said.emit(a, line)
func _touchdown() -> void:
    if phase == Phase.TOUCHDOWN: return  # no repeated parked-tick awards
    phase = Phase.TOUCHDOWN; idle_timer = 0.0; vertical = 0.0; velocity.y = 0.0; velocity = velocity.limit_length(7.0); _loose = true
    last_safe = global_position
    _landed_pad_name = ""
    for pad in get_tree().get_nodes_in_group("helipad"):
        var pn: Node3D = pad as Node3D
        if pn.global_position.distance_to(global_position) < 9.5:
            _landed_pad_name = pn.name; break
    if _was_airborne:
        _was_airborne = false
        emit_signal("landed_on_pad", _landed_pad_name, pilot_actor)
# ---------- harm ----------
## Something has pushed it, a car or a gust: it slides a little.
func nudge(v: Vector3) -> void:
    if phase in [Phase.CRASHED, Phase.FALLING]: return
    velocity += Vector3(v.x, 0.0, v.z); _loose = _loose or phase in [Phase.PARKED, Phase.SPOOL, Phase.TOUCHDOWN]; _lean_v += Vector2(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6)) * minf(v.length() * 0.4, 2.0); _wake()
## A car has driven into it: how much of its speed that costs the car. at, normal: where, and which way the car is thrown back.
func hit_by(car: MuseRoadCar, before: Vector3, at: Vector3, normal: Vector3) -> float:
    var into: float = -before.dot(normal); if into < 0.5 or phase in [Phase.FALLING, Phase.CRASHED]: return 0.0
    if phase in [Phase.PARKED, Phase.SPOOL, Phase.TOUCHDOWN] and velocity.length() < into * 0.5: nudge(before * 0.45)
    if into > 4.5 and Engine.get_physics_frames() >= _sting:
        _sting = Engine.get_physics_frames() + 60; _knock(at, into); car.hurt(0.012 * (into - 3.5), at, normal, car.driver); hurt(0.022 * (into - 3.5), at, -normal, car.driver)
    return clampf(0.4 + into * 0.02, 0.4, 0.65)
## So much of 1, as with the cars. At 1 it goes down, or, if it stands somewhere, comes apart.
func hurt(how_much: float, _at: Vector3, _normal: Vector3, _by: Node = null) -> void:
    if how_much <= 0.0 or phase in [Phase.CRASHED, Phase.FALLING]: return
    harm = minf(harm + how_much, 1.0); _wake(); _show_harm()
    if harm < 1.0: return
    if phase in [Phase.AIRBORNE, Phase.FAILSAFE]: _go_down()
    else: _break(Vector3(velocity.x, -7.0, velocity.z), Vector3.UP)
## Somebody looks after it: when it stands at home and nobody is there to see it, it is new again.
func _mend_later() -> void:
    if not is_inside_tree() or harm <= 0.0 or phase != Phase.PARKED or pilot_actor != null: return
    if global_position.distance_to(home_pad) < 14.0 and not Rumble.seen(global_position + Vector3.UP * 1.5, 220.0) and not _near(30.0): respawn(); return
    get_tree().create_timer(3.0, false).timeout.connect(_mend_later)
func _near(r: float) -> bool: return Human.all.any(func(h: Human) -> bool: return h.global_position.distance_to(home_pad) < r)
## As good as new.
func mend() -> void:
    harm = 0.0; _bend = 0.0; _bare = false; _soot = null
    if is_instance_valid(_smoke): _smoke.queue_free()
    _smoke = null; _new_look()
func _show_harm() -> void:
    if _soot == null:
        _soot = ShaderMaterial.new(); _soot.shader = preload("res://shaders/soot.gdshader")
        for g: GeometryInstance3D in look.find_children("*", "GeometryInstance3D", true, false): if not g.name.begins_with("Veil"): g.material_overlay = _soot
    _soot.set_shader_parameter("harm", harm)
    if harm > 0.42 and _smoke == null: _smoke = MuseCarHarm.cloud("smoke" if harm > 0.68 else "steam"); _smoke.position = Vector3(0.0, 2.45, 1.0); look.add_child(_smoke); _smoke.set_meta("dark", harm > 0.68); _smoke.emitting = true
    elif harm > 0.68 and is_instance_valid(_smoke) and not _smoke.get_meta("dark"): _smoke.queue_free(); _smoke = null; _show_harm()
func _lose_rotor(n: Vector3) -> void:
    if _bare: return
    _bare = true; var hub: MeshInstance3D = _part("rotor"); var blade: MeshInstance3D = _part("blade"); var at: Transform3D = _tilt.global_transform * Transform3D(Basis(Vector3.UP, -_turn), MAST)
    if hub: hub.visible = false
    var stump: MeshInstance3D = _part("hub")
    if stump and hub: stump.visible = true; stump.transform = hub.transform
    if blade == null or Rumble.now == null: return
    for i in 4:
        var b: Basis = at.basis * Basis(Vector3.UP, PI * 0.5 * i); var out: Vector3 = b.x
        Rumble.now.toss(blade.mesh, Transform3D(b, at.origin + b * (blade.position - _hub_of(blade))), out * randf_range(4.0, 9.0) + n * 4.0 + velocity * 0.4 + Vector3.UP * randf_range(2.0, 7.0), Vector3(randf_range(-2.0, 2.0), 13.0 * rotor_speed + 3.0, randf_range(-2.0, 2.0)), 9.0, 40.0, Vector3.ZERO, func(g: MeshInstance3D) -> void: _dress(g, blade))
## A blade may hang on the hub, or beside it on the cabin: how far from the mast its own middle is.
func _hub_of(blade: MeshInstance3D) -> Vector3: return Vector3.ZERO if blade.get_parent() == _part("rotor") else MAST
## What has come off looks as it did, with whatever was fixed to it.
func _dress(g: MeshInstance3D, like: MeshInstance3D) -> void:
    g.material_override = like.material_override; g.material_overlay = _soot
    for k in like.mesh.get_surface_count(): if like.get_surface_override_material(k): g.set_surface_override_material(k, like.get_surface_override_material(k))
    for c in like.get_children(): if c is MeshInstance3D and not c.name.begins_with("Veil"): g.add_child(c.duplicate())
func _part(called: String) -> MeshInstance3D: return look.call("part", called) as MeshInstance3D if is_instance_valid(look) else null
# ---------- down ----------
## No more power. It turns round and round its mast and sinks, faster and faster, and the stick does very little.
func _go_down() -> void:
    if phase in [Phase.FALLING, Phase.CRASHED]: return
    phase = Phase.FALLING; _down = 0.0; harm = 1.0; _was_airborne = false; _show_harm(); _spin = (3.0 if _spin >= 0.0 else -3.0); Sfx.play("heli_fail", global_position, 0.0); _tell(["Oh dear. It would like to go down now. Hold on!", "Mayday! That means: hold on to your hat!", "Hold on tight! It is going down!"])
func _fall(dt: float) -> void:
    _down += dt; var s: Vector3 = host.steer3(pilot_actor) if pilot_actor != null and host != null else Vector3.ZERO; s.y = 0.0
    velocity.x = move_toward(velocity.x, s.x * 12.0, dt * 5.5); velocity.z = move_toward(velocity.z, s.z * 12.0, dt * 5.5)
    if pilot_actor != null and host != null and host.held(pilot_actor, "jump"): vertical += dt * 2.5     # it does help a little
    vertical = move_toward(vertical, -lerpf(8.5, 21.0, clampf(_down / 7.0, 0.0, 1.0)), dt * 8.0); velocity.y = vertical
    _spin = move_toward(_spin, signf(_spin) * 4.6, dt * 2.2); rotation.y += _spin * dt; _sway(Vector2(0.16 + 0.10 * sin(_down * 2.3), 0.20 * sin(_down * 3.1) * signf(_spin)), dt)
    if fposmod(_down, 4.0) < dt and _down > 1.0: Sfx.play("heli_fail", global_position, -1.0)
    var before: Vector3 = velocity
    move_and_slide()
    if not global_position.is_finite(): respawn(); return
    if global_position.y < MuseCityConfig.SEA_LEVEL + 0.8: _into_the_water(before); return
    for i in get_slide_collision_count():
        var c: KinematicCollision3D = get_slide_collision(i); var n: Vector3 = c.get_normal()
        if n.y > 0.5: _break(before, n); return
        var into: float = -before.dot(n)
        if into > 2.0 and Engine.get_physics_frames() >= _sting:
            _sting = Engine.get_physics_frames() + 36; _knock(c.get_position(), into); velocity = before + n * (into * 1.35 + 2.5); vertical = velocity.y; _spin = -_spin; _fly_off(["door_l", "door_r", "skid_l", "skid_r"].pick_random(), n * 3.0)
    if _down > 40.0: respawn()
func _fly_off(what: String, v: Vector3) -> void:
    var g: MeshInstance3D = _part(what); if g == null or not g.visible or g.mesh == null or Rumble.now == null: return
    g.visible = false; Rumble.now.toss(g.mesh, g.global_transform.orthonormalized(), v + velocity * 0.35 + Vector3(randf_range(-2.0, 2.0), randf_range(3.0, 6.5), randf_range(-2.0, 2.0)), Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 7.0, 26.0, 40.0, Vector3.ZERO, func(q: MeshInstance3D) -> void: _dress(q, g))
## Here it ends. What flew becomes a wreck that rolls and slides as it likes, its blades, its tail, its skids and doors fly off, and whoever sat in it is thrown clear.
func _break(before: Vector3, n: Vector3, wet := false) -> void:
    if phase == Phase.CRASHED: return
    var by: Human = pilot_actor as Human if is_instance_valid(pilot_actor) else null; phase = Phase.CRASHED; _gone = 0.0; harm = 1.0; _show_harm(); var hard: float = before.length()
    velocity = before; _lose_rotor(n); _knock(global_position, 18.0 if not wet else 8.0); for what: String in (["tail", "tail_rotor", "door_l", "door_r", "skid_l", "skid_r"] if not wet else ["door_l", "door_r", "tail_rotor"]): _fly_off(what, n * randf_range(1.0, 3.0) + global_basis * {"tail": Vector3(0, 0, 4), "tail_rotor": Vector3(1, 1, 5), "door_l": Vector3(-5, 0, 0), "door_r": Vector3(5, 0, 0), "skid_l": Vector3(-4, 0, 0), "skid_r": Vector3(4, 0, 0)}[what])
    wreck = MuseHeliWreck.of(self, before, n, by, wet); emit_signal("crashed", global_position, pilot_actor); if _hum: _hum.stop()
    var out: Array[Human] = []; var flat: Vector3 = Vector3(before.x, 0.0, before.z).limit_length(16.0) * 0.5
    for actor: Object in [passenger_actor, pilot_actor]:
        if actor is Human and is_instance_valid(actor): out.append(actor); (actor as Human).thrown(flat + global_basis.x * (3.2 if actor == passenger_actor else -3.2) + Vector3.UP * (minf(9.5 + hard * 0.25, 14.0) + (1.2 if actor == passenger_actor else 0.0)) * (1.0 if not wet else 0.72), 1.7)
    for actor: Object in [passenger_actor, pilot_actor]: if is_instance_valid(actor): release_actor(actor)      # whoever cannot be thrown just now
    wreck.out = out; velocity = Vector3.ZERO; vertical = 0.0; visible = false; collision_layer = 0; collision_mask = 0; rotor_speed = 0.0; rotation = Vector3.ZERO; global_position = home_pad; _loose = false; set_physics_process(false); _wait()        # unseen, it is at home already: there the map shows it
func _into_the_water(before: Vector3) -> void:
    var at: Vector3 = Vector3(global_position.x, MuseCityConfig.SEA_LEVEL, global_position.z); for k in 4: Fx.splash(get_parent(), at + Vector3(cos(k * 1.6), 0.0, sin(k * 1.6)) * 1.6)
    Sfx.play("splashdown", at, 0.0, 0.8); _break(before, Vector3.UP, true)
## A new one, once nobody is near the pad: best when nobody looks, or else it comes up out of thin air, softly.
func _wait() -> void:
    if phase != Phase.CRASHED or not is_inside_tree(): return
    _gone += 0.5
    if fposmod(_gone, 20.0) == 14.0: for h: Human in Human.all: if h.global_position.distance_to(home_pad) < 5.0: said.emit(h, ["One step aside, please. The new helicopter would like to stand there.", "You are standing on its parking space."].pick_random())
    var near: bool = _near(5.0) or is_instance_valid(wreck) and wreck.global_position.distance_to(home_pad) < 9.0 or get_parent().get_children().any(func(o: Node) -> bool: return o is MuseHelicopter and o != self and o.visible and o.global_position.distance_to(home_pad) < 9.0)
    if _gone > 6.0 and not near and (not Rumble.seen(home_pad + Vector3.UP * 1.5, 170.0) or _gone > 16.0): respawn(); return
    get_tree().create_timer(0.5, false).timeout.connect(_wait)
func respawn() -> void:
    var seen: bool = Rumble.seen(home_pad + Vector3.UP * 1.5, 170.0) and phase == Phase.CRASHED
    rotation = Vector3.ZERO; global_position = home_pad; velocity = Vector3.ZERO; vertical = 0.0; _lean = Vector2.ZERO; _lean_v = Vector2.ZERO; _spin = 0.0; _loose = false; _tilt.transform = Transform3D()
    if harm > 0.0 or not is_instance_valid(look): mend()
    phase = Phase.PARKED; last_safe = home_pad; visible = true; collision_layer = 16; collision_mask = 1; reset_physics_interpolation(); _wake()
    if seen: MuseHeliWreck.fade(look, 1.0, 0.0, 1.6)
# ---------- what one sees and hears ----------
## Its rotor, for whoever is nearest: softly, because whoever flies has music to listen to.
func _sound() -> void:
    if DisplayServer.get_name() == "headless" or Engine.get_physics_frames() % 6 != 0: return
    if _hum == null:
        if not ResourceLoader.exists("res://assets/sounds/heli_fly.ogg"): return
        var s: AudioStreamOggVorbis = (load("res://assets/sounds/heli_fly.ogg") as AudioStreamOggVorbis).duplicate(); s.loop = true; _hum = AudioStreamPlayer.new(); _hum.stream = s; _hum.bus = "SFX"; add_child(_hum)
    var far: float = INF; for h in Human.all: far = minf(far, h.global_position.distance_to(global_position))
    if far > 150.0: if _hum.playing: _hum.stop(); return
    if not _hum.playing: _hum.play(randf())
    _hum.pitch_scale = clampf(0.30 + 0.70 * rotor_speed + (vertical * 0.007 if phase == Phase.AIRBORNE else 0.06 * sin(_down * 9.0) if phase == Phase.FALLING else 0.0), 0.2, 1.3); _hum.volume_db = -15.0 + 20.0 * log(clampf(rotor_speed, 0.03, 1.0)) / log(10.0) - 20.0 * log(maxf(far, 14.0) / 14.0) / log(10.0) - 12.0 * smoothstep(90.0, 150.0, far)
func _new_look() -> void:
    if is_instance_valid(look) and look.get_parent() == _tilt: look.queue_free()
    look = (load(LOOK) as GDScript).new() if ResourceLoader.exists(LOOK) else Plain.new()
    look.name = "Look"; _tilt.add_child(look); look.call("build", ["old_town", "harbour", "east"][posmod(livery, 3)])
    if look.has_method("seat"): for i in 2: (_tilt.get_node(["SeatPilot", "SeatPassenger"][i]) as Node3D).transform = look.call("seat", i)
## As it has looked so far, out of simple shapes, with the same parts by name as the modelled one.
class Plain extends Node3D:
    var _rotor: MeshInstance3D; var _tail: MeshInstance3D; var _parts: Dictionary = {}
    func part(called: String) -> MeshInstance3D: return _parts.get(called)
    func spin(rate: float, dt: float) -> void: _rotor.rotation.y += rate * 28.0 * dt; _tail.rotation.x += rate * 40.0 * dt
    func _add(m: MeshInstance3D, at: Vector3, to: Node3D = null) -> MeshInstance3D: m.position = at; (to if to else self).add_child(m); return m
    func build(_livery: String) -> void:
        var livery: Material = MuseMaterialFactory.heli_livery(); var dark: Material = MuseMaterialFactory.metal(0)
        var fus: MeshInstance3D = _add(MuseMeshFactory.sphere(1.35, livery), Vector3(0.0, 1.45, 0.2)); fus.scale = Vector3(0.95, 0.82, 1.9); _parts["body"] = fus
        _add(MuseMeshFactory.box(Vector3(1.9, 0.7, 3.6), livery), Vector3(0.0, 0.85, 0.1))
        var glass: MeshInstance3D = _add(MuseMeshFactory.sphere(1.02, MuseMaterialFactory.skyglass(0)), Vector3(0.0, 1.62, -1.55)); glass.scale = Vector3(0.88, 0.78, 1.0)
        _add(MuseMeshFactory.box(Vector3(1.2, 0.5, 1.8), dark), Vector3(0.0, 2.35, 0.5))
        var boom: MeshInstance3D = _add(MuseMeshFactory.cyl(0.34, 4.4, livery, 14), Vector3(0.0, 1.7, 3.9)); boom.rotation.x = PI * 0.5; _parts["tail"] = boom
        var fin: MeshInstance3D = MuseMeshFactory.box(Vector3(0.14, 0.9, 1.5), livery); _add(fin, Vector3(0.0, 2.1, -0.6), boom)
        _add(MuseMeshFactory.box(Vector3(2.2, 0.6, 0.1), livery), Vector3(0.0, 1.7, -0.1), boom)
        _tail = _add(MuseMeshFactory.box(Vector3(0.06, 1.5, 0.3), dark), Vector3(0.16, 2.3, 6.0)); _parts["tail_rotor"] = _tail
        _add(MuseMeshFactory.cyl(0.12, 0.55, dark, 10), Vector3(0.0, 2.75, 0.0))
        _rotor = _add(MuseMeshFactory.sphere(0.28, dark), Vector3(0.0, 3.05, 0.0)); _parts["rotor"] = _rotor
        var one: MeshInstance3D = MuseMeshFactory.box(Vector3(5.2, 0.07, 0.55), dark); _add(one, Vector3(2.75, 0.0, 0.0), _rotor); _parts["blade"] = one
        for i in range(1, 4): var a: float = PI * 0.5 * i; var b: MeshInstance3D = MuseMeshFactory.box(Vector3(5.2, 0.07, 0.55), dark); _add(b, Vector3(cos(a), 0.0, -sin(a)) * 2.75, _rotor); b.rotation.y = a
        for sx: float in [-1.0, 1.0]:
            var skid: MeshInstance3D = _add(MuseMeshFactory.cyl(0.09, 3.8, dark, 8), Vector3(sx * 1.05, 0.22, 0.1)); skid.rotation.x = PI * 0.5; _parts["skid_l" if sx < 0.0 else "skid_r"] = skid
            for sz: float in [-1.1, 1.1]: var strut: MeshInstance3D = _add(MuseMeshFactory.cyl(0.06, 0.75, dark, 8), Vector3(sx * 0.85, 0.55, sz)); strut.rotation.z = sx * 0.5
        _add(MuseMeshFactory.sphere(0.09, MuseMaterialFactory.mat("navr", Color(1, 0.2, 0.15), 0.3, 0.0, 0.5)), Vector3(-1.15, 1.2, 0.4)); _add(MuseMeshFactory.sphere(0.09, MuseMaterialFactory.mat("navg", Color(0.2, 1, 0.3), 0.3, 0.0, 0.5)), Vector3(1.15, 1.2, 0.4))
