class_name MuseRoadCar extends CharacterBody3D
## Physical city vehicle. AI follows a lane by colliding in real physics;
## players take the same body over, not a decorative mesh.
const TOP := 14.0
const REVERSE := 4.5
const PARK_WAIT := 35.0
const KERB := 0.17				# as high as the edge of a road or a lot, not of a wall
const WELL_BACK := 7.0			# after a swim the car stands at least this far from where the firm ground ended
const HELD_UP := 12.0			# an empty car goes home sooner when others are waiting behind it
signal said(h: Human, line: String)		# for that player alone
var driver: Human
var passenger: Human
var visual: Node3D
var speed := 0.0
var home := Transform3D()
var route: PackedVector2Array
var lengths := PackedFloat32Array()
var route_total := 0.0
var distance_along := 0.0
var ai := false
var cruise := 7.2
var _idle := 0.0
var _entry: Dictionary = {}
var _door: Dictionary = {}
var _wheels: Array[Node3D] = []
var _trail: Array[Transform3D] = []		# where it stood with firm ground all round it, the newest last
var _wet := 0.0
var _pedal_up := 0.0			# after a rescue the pedal counts again once it has been let go, or after this long
var _at_rest := true			# an empty car that has come to rest is not moved any more
var _route_home:=0.0
var _safety_check:=0.0
var _cool := 0.0
var _blocked := 0.0			# how long something loose has been lying in a traffic car's way
var _against := 0				# how many moments in a row a push has not got the car any further
var _may := INF				# how fast a traffic car may go, for all that is in front of it

func setup(at: Vector3,yaw: float,hue: float,p: PackedVector2Array=PackedVector2Array(),s:=0.0) -> void:
	name="TrafficCar" if not p.is_empty() else "ParkedCar"
	position=at;rotation.y=yaw
	collision_layer=1|4; collision_mask=1|2|4|16
	floor_snap_length=0.35
	var shape:=BoxShape3D.new();shape.size=Vector3(1.85,1.38,4.32)
	var box:=CollisionShape3D.new();box.position.y=0.72;box.shape=shape;add_child(box)
	visual=MuseVehicles.car(self,Vector3.ZERO,0.0,hue)
	# Articulated side doors and wheel visuals are parts of the actual car.
	for side in [-1,1]:
		var hinge:=Node3D.new();hinge.position=Vector3(side*0.91,0.68,-0.64);visual.add_child(hinge)
		var panel:=MuseMeshFactory.box(Vector3(0.055,0.34,1.26),MuseMaterialFactory.mat("door%d"%int(hue*100),Color.from_hsv(hue,0.55,0.85),0.32,0.5))
		panel.position=Vector3(0,0.0,0.64);hinge.add_child(panel)
		var handle:=MuseMeshFactory.box(Vector3(0.09,0.045,0.24),MuseMaterialFactory.metal(2));handle.position=Vector3(side*0.025,0.09,1.06);hinge.add_child(handle)
		_door[side]=hinge
	for n in visual.get_children():
		if n is MeshInstance3D and n.mesh is CylinderMesh: _wheels.append(n)
	route=p
	if route.size()>2:
		ai=true
		for i in route.size():
			var l:=route[i].distance_to(route[(i+1)%route.size()]);lengths.append(l);route_total+=l
		distance_along=fposmod(s,1.0)*route_total
		_route_home=distance_along
		var q:=point_at(distance_along);var next:=point_at(distance_along+0.6)
		position=Vector3(q.x,at.y,q.y);rotation.y=atan2(q.x-next.x,q.y-next.y)
	home=transform
	add_to_group("usable");add_to_group("city_cars")

func point_at(d: float) -> Vector2:
	if route.is_empty(): return Vector2(position.x,position.z)
	d=fposmod(d,route_total)
	for i in route.size():
		if d<=lengths[i]:return route[i].lerp(route[(i+1)%route.size()],d/maxf(lengths[i],0.001))
		d-=lengths[i]
	return route[0]

func _front() -> Vector3: return -global_basis.z.normalized()
func _door_pos(h: Human) -> Vector3:
	var side:= -1.0 if driver==null else 1.0
	return global_transform*Vector3(side*1.55,0.10,0.18)
func can_use(h: Human) -> bool:
	if not is_instance_valid(h) or _cool>0.0:return false
	if h==driver or h==passenger:return absf(speed)<1.5 and not _entry.has(h)
	if h.state!=Human.WALK or absf(speed)>1.7 or not h.is_on_floor():return false
	if driver!=null and passenger!=null:return false
	return h.global_position.distance_to(_door_pos(h))<2.3
func use_text() -> String: return "Get in as driver" if driver==null else "Ride as passenger"
func use(h: Human) -> void:
	if not can_use(h):return
	if can_take_over(h):
		passenger=null;driver=h;_cool=0.35;return
	if h==driver or h==passenger:
		_begin_exit(h);return
	ai=false;speed=0.0;velocity=Vector3.ZERO;_idle=0.0
	h.last_safe=h.global_position
	_entry[h]={"from":h.global_position,"t":0.0,"side":_seat_for(h),"exit":false}
	_cool=0.35
	Save.state.stats.rides=int(Save.state.stats.rides)+1;Save.touch()

## The driver has got out, and there is a wheel within reach.
func can_take_over(h: Human)->bool:return h==passenger and driver==null and _entry.is_empty()

## The driver's seat if it is free, else the one beside it.
func _seat_for(h: Human)->int:
	if driver==null and passenger==null:_trail.assign([global_transform])
	var side:int=-1 if driver==null else 1
	if driver==null:driver=h
	else:passenger=h
	h.tongue.stow();h.city_car=self;h.state=Human.CITY_CAR;h.collision_layer=0;h.collision_mask=0;h.aboard=null
	return side

## Whoever joins in, or is fetched, while the other one is in the car sits down beside them. False if there is no seat.
func ride_along(h: Human)->bool:
	var mates:=_users()
	if mates.is_empty() or mates.size()>1 or mates[0]==h:return false
	h.put(mates[0].last_safe);_carry(h,_seat_for(h),0.0);h.last_safe=mates[0].last_safe;h.reset_physics_interpolation()
	if h.camera:h.camera.snap()
	return true

func _seat(side: int) -> Vector3:
	return global_transform*Vector3(side*0.43,0.31,0.05)
func _begin_exit(h: Human) -> void:
	var side:int=-1 if h==driver else 1
	var at:=_safe_exit(side,h)
	if at==Vector3.INF:
		said.emit(h,"No room to get out here. Move the car a little.");return
	_entry[h]={"from":h.global_position,"to":at,"t":0.0,"side":side,"exit":true}
	speed=0.0;velocity=Vector3.ZERO;_cool=0.45

func _safe_exit(side: int,h: Human) -> Vector3:
	var space:=get_world_3d().direct_space_state
	for k in [side,-side]:
		for off in [1.65,2.15,2.65]:
			var p:=global_transform*Vector3(k*off,0.2,0.0)
			var ray:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.5,p-Vector3.UP*1.0,1,[get_rid(),h.get_rid()]))
			if ray.is_empty() or ray.normal.y<0.7:continue
			var pos: Vector3=ray.position+Vector3.UP*0.06
			var q:=PhysicsShapeQueryParameters3D.new();var capsule:=CapsuleShape3D.new();capsule.radius=0.28;capsule.height=1.62;q.shape=capsule;q.transform=Transform3D(Basis(),pos+Vector3.UP*0.83);q.collision_mask=1|2|4;q.exclude=[get_rid(),h.get_rid()]
			if space.intersect_shape(q,1).is_empty():return pos
	return Vector3.INF

func detach(h: Human) -> void:
	_entry.erase(h)
	if driver==h:
		driver=null;_at_rest=false
		if passenger==null:speed=0.0;velocity.x=0.0;velocity.z=0.0		# with somebody still in it, it brakes by itself
	if passenger==h:passenger=null
	if is_instance_valid(h):
		h.city_car=null;h.rig.visible=true;h.state=Human.WALK;h.collision_layer=2|8;h.collision_mask=1|4|16
		h.velocity=Vector3.ZERO
	_cool=0.45

func _carry(h: Human,side: int,dt: float) -> void:
	if not is_instance_valid(h):return
	var seat:=_seat(side)
	if _entry.has(h):
		var e:Dictionary=_entry[h];e.t=minf(1.0,float(e.t)+dt/0.55)
		var t:=smoothstep(0.0,1.0,e.t)
		h.rig.visible=true
		h.global_position=(e.from as Vector3).lerp(e.to if e.exit else seat,t)
		_door[side].rotation.y=float(side)*sin(e.t*PI)*1.05
		if e.t>=1.0:
			_door[side].rotation.y=0.0
			if e.exit:
				detach(h);h.last_safe=h.global_position;h.reset_physics_interpolation();return
			_entry.erase(h);h.rig.visible=false
	else:
		h.global_position=seat;h.rig.visible=false
	h.heading=atan2(_front().x,_front().z);h.velocity=velocity;h.pull=Vector3.ZERO

func _drive_input(h: Human) -> Vector2:
	if not h.puppet.is_empty():return h.puppet.get("drive",Vector2.ZERO)
	if h.asleep:return Vector2.ZERO
	return Input.get_vector(h.act("left"),h.act("right"),h.act("forward"),h.act("back"),0.18)

func _physics_process(dt: float) -> void:
	_cool=maxf(0.0,_cool-dt)
	if driver!=null and not is_instance_valid(driver):driver=null
	if passenger!=null and not is_instance_valid(passenger):passenger=null
	if driver:
		_idle=0.0
		var input:=_drive_input(driver)
		if _pedal_up>0.0:
			_pedal_up=0.0 if absf(input.y)<0.2 else _pedal_up-dt
			input=Vector2.ZERO
		var gas:float=-input.y
		var target:=gas*TOP if gas>=0 else gas*REVERSE
		var brake:=driver.held("flop") or driver.held("jump")
		if brake or not _entry.is_empty():target=0.0
		speed=move_toward(speed,target,dt*(17.0 if brake else 7.2 if absf(gas)>0.1 else 4.0))
		if absf(speed)>0.25:rotation.y-=input.x*signf(speed)*minf(absf(speed)*0.21,1.9)*dt
		var forward:=_front();velocity.x=forward.x*speed;velocity.z=forward.z*speed
		_fall(dt)
		_step_kerb(forward*speed*dt)
		var before:=velocity;var stood:=global_position
		move_and_slide()
		_shove(before,(global_position-stood).length()<before.length()*dt*0.35,dt)
		speed=Vector3(velocity.x,0,velocity.z).dot(forward)
		if is_on_floor():_remember(dt)
		if _swam(dt):return
	elif ai:
		_ai_tick(dt)
	else:
		speed=move_toward(speed,0.0,dt*17.0)
		if _at_rest:velocity=Vector3.ZERO
		else:
			var roll:=_front();velocity.x=roll.x*speed;velocity.z=roll.z*speed
			_fall(dt);move_and_slide();speed=Vector3(velocity.x,0,velocity.z).dot(roll);_at_rest=is_on_floor() and absf(speed)<0.05
			if _swam(dt):return
		if not passenger:
			_idle+=dt
			if _idle>HELD_UP and (not route.is_empty() or global_position.distance_to(home.origin)>8.0):_tidy_up()
	if driver:_carry(driver,-1,dt)
	if passenger:_carry(passenger,1,dt)
	# Rotate tyres around their own axle, not the entire visual.
	for w in _wheels:w.rotate_object_local(Vector3.UP,speed*dt/0.34)

## Up a kerb, on to a lot or a road from the quay: a box with four painted wheels would stand still in front of two centimetres.
func _step_kerb(move: Vector3)->void:
	if move.length()<0.0005 or not is_on_floor():return
	var hit:=KinematicCollision3D.new();var probe:=move.normalized()*maxf(move.length(),0.06)
	if not test_move(global_transform,probe,hit) or not hit.get_collider() is StaticBody3D or hit.get_normal().y>0.6:return
	if test_move(global_transform,Vector3.UP*KERB):return
	var up:=global_transform;up.origin.y+=KERB
	if test_move(up,probe):return
	up.origin+=probe
	if not test_move(up,Vector3.DOWN*(KERB+0.05),hit):return
	var rise:=KERB+hit.get_travel().y
	if rise>0.004:global_position.y+=rise+0.004

## Loose things fly, people tumble, and the car goes on: only walls and other cars stop it. Nobody is ever hurt.
func _shove(before: Vector3,stuck: bool,dt: float)->void:
	var lost:=-1.0;var fast:=before.length();_against=_against+1 if stuck else 0
	for i in get_slide_collision_count():
		var hit:=get_slide_collision(i);var o:=hit.get_collider();var into:=before.dot(-hit.get_normal())
		if into<0.02 or hit.get_normal().y>0.6 or not is_instance_valid(o):continue
		if o is Beast and o.rider and into>3.0:_tumble(o.rider,before,into);lost=maxf(lost,0.4)
		elif o is RigidBody3D and not o.freeze:
			var go:Vector3=before*1.12-o.linear_velocity;go.y=clampf(fast*0.16,0.0,2.6)
			o.apply_central_impulse(go*o.mass*clampf(900.0/(900.0+o.mass),0.2,1.0))
			if fast>3.0:o.apply_torque_impulse(global_basis.x*(-0.3*o.mass))
			lost=maxf(lost,o.mass/(o.mass+900.0))
		elif o is Person and into>2.5:o.bowl(before);lost=maxf(lost,0.3)
		elif o is Human and not o.giant_locked:
			if into>3.0:_tumble(o,before,into);lost=maxf(lost,0.45)
			else:o.move_and_collide(Vector3(before.x,0.0,before.z)*dt*1.05);lost=maxf(lost,0.0)		# no faster than a nudge: pushed along
		elif into>6.0:_jolt(0.3);Fx.dust(get_parent(),hit.get_position())
	if lost<0.0 or _against>10:return		# wedged against something that cannot get away
	velocity.x=before.x*(1.0-lost);velocity.z=before.z*(1.0-lost)
	if fast>4.0 and lost>0.0:_jolt(0.1+lost*0.4)

func _jolt(k: float)->void:
	for h in _users():
		if h.camera:h.camera.shake(k)

## Out of the car's way, a few metres to the side, and up again: the same tumble as when two of them run into each other.
func _tumble(o: Human,before: Vector3,into: float)->void:
	var side:=1.0 if (global_transform.affine_inverse()*o.global_position).x>=0.0 else -1.0
	var go:=before.normalized()*clampf(into*0.62,3.0,7.5)+global_basis.x*side*3.2+Vector3.UP*4.2
	if o.scooter:o.scooter.leave(go)
	elif o.mount:o.mount.throw_off(go)
	elif o.state==Human.WALK or o.state==Human.FLOP:o.tongue.let_go();o.flung(go);o.state=Human.FLOP;o.flop_left=0.9
	else:return
	Fx.dust(get_parent(),o.global_position+Vector3.UP*0.3)
	if o.camera:o.camera.shake(0.4)
	add_collision_exception_with(o);get_tree().create_timer(1.2).timeout.connect(func()->void:if is_instance_valid(o):remove_collision_exception_with(o))

func _fall(dt: float)->void:
	if _wet>0.0:velocity.y=move_toward(velocity.y,-0.7,dt*36.0)
	else:velocity.y=minf(velocity.y,0.0) if is_on_floor() else maxf(-24.0,velocity.y-18.0*dt)

## Places to come back to: only where the ground is firm and level under all four corners, and a little beyond them.
func _remember(dt: float)->void:
	_safety_check-=dt
	if _safety_check>0.0 or global_position.y<MuseCityConfig.SEA_LEVEL+0.5:return
	_safety_check=0.2
	if not _trail.is_empty() and _trail[-1].origin.distance_to(global_position)<2.0:return
	var space:=get_world_3d().direct_space_state
	for corner:Vector3 in [Vector3(-1.4,0,-2.8),Vector3(1.4,0,-2.8),Vector3(-1.4,0,2.8),Vector3(1.4,0,2.8)]:
		var p:=global_transform*corner
		var r:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*0.9,p-Vector3.UP*0.4,1,[get_rid()]))
		if r.is_empty() or r.normal.y<0.85:return
	_trail.append(global_transform)
	if _trail.size()>14:_trail.pop_front()
	for h in _users():
		var dry:=_safe_exit(-1 if h==driver else 1,h)
		if dry!=Vector3.INF:h.last_safe=dry

func _users()->Array[Human]:
	var out:Array[Human]=[]
	for h in [driver,passenger]:
		if is_instance_valid(h):out.append(h)
	return out

## In the water it bobs for a moment, and then it stands on dry land again, a little way back, with whoever is in it.
func _swam(dt: float)->bool:
	if not global_position.is_finite():_recover(true);return true
	var under:=MuseCityConfig.SEA_LEVEL-global_position.y
	if under<0.55:_wet=0.0;return false
	if _wet==0.0:
		for at:Vector3 in [Vector3(0,0,-1.5),Vector3(0,0,1.2)]:Fx.splash(get_parent(),Vector3(global_position.x,MuseCityConfig.SEA_LEVEL,global_position.z)+global_basis*at)
	_wet+=dt
	if _wet<0.75 and under<4.0:return false
	_wet=0.0;var users:=_users();var fell:=global_position
	if users.is_empty():
		_recover(false)
		if global_position.distance_to(fell)<1.0:_recover(true)
		return true
	var back:=_dry_spot()
	if back==Transform3D():
		for h in users:h.last_safe=h.last_safe if h.last_safe.y>MuseCityConfig.SEA_LEVEL else home.origin
		_recover(true)
	else:
		var to_sea:=fell-back.origin;to_sea.y=0.0
		if (-back.basis.z).dot(to_sea.normalized())>0.5:back.basis=back.basis.rotated(Vector3.UP,PI)
		global_transform=back;reset_physics_interpolation();speed=0.0;velocity=Vector3.ZERO;_pedal_up=1.6;_entry.clear();_trail.assign([back])
		for side in _door:_door[side].rotation.y=0.0
		Fx.dust(get_parent(),back.origin)
		for h in users:
			_carry(h,-1 if h==driver else 1,0.0);h.reset_physics_interpolation()
			var dry:=_safe_exit(-1 if h==driver else 1,h)
			if dry!=Vector3.INF:h.last_safe=dry
			if h.camera:h.camera.snap()
	for h in users:said.emit(h,"Cars cannot swim. Back on dry land!")
	return true

## The newest remembered place that is far enough from the edge and free just now.
func _dry_spot()->Transform3D:
	if _trail.is_empty():return Transform3D()
	var edge:Vector3=_trail[-1].origin
	for reach:Vector2 in [Vector2(WELL_BACK,45.0),Vector2(0.0,45.0),Vector2(0.0,INF)]:		# never somewhere far off while there is room close by
		for i in range(_trail.size()-1,-1,-1):
			var d:float=_trail[i].origin.distance_to(edge)
			if d>=reach.x and d<=reach.y and _free(_trail[i]):return _trail[i]
	return Transform3D()

func _free(t: Transform3D)->bool:
	var q:=PhysicsShapeQueryParameters3D.new();var box:=BoxShape3D.new();box.size=Vector3(2.1,1.0,4.6);q.shape=box;q.transform=t.translated_local(Vector3(0,0.85,0));q.collision_mask=1|2|4|16;q.exclude=[get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func _near_any(dist: float,at:=global_position)->bool:
	return Human.all.any(func(h:Human)->bool:return h.global_position.distance_to(at)<dist)

## Somebody is looking this way.
func _seen()->bool:
	for h in Human.all:
		var eye:Camera3D=h.camera.cam if h.camera else null
		if eye and eye.global_position.distance_to(global_position)<150.0 and eye.is_position_in_frustum(global_position+Vector3.UP*0.7):return true
	return false

## An empty car away from its place is taken back once everybody has walked off, best while nobody is looking:
## soon when the traffic is waiting behind it, else after a while.
func _tidy_up()->void:
	var waiting:=get_tree().get_nodes_in_group("city_cars").any(func(c:MuseRoadCar)->bool:return c!=self and c.ai and c.speed<0.1 and c.global_position.distance_to(global_position)<9.0)
	var patience:=HELD_UP if waiting else PARK_WAIT
	if _idle>patience and not _near_any(10.0 if waiting else 30.0) and (_idle>patience*2.0 or not _seen()):
		var stood:=global_position;_recover(false)
		if global_position.distance_to(stood)>1.0:Fx.dust(get_parent(),stood+Vector3.UP*0.3)

func _ai_tick(dt: float) -> void:
	var q:=point_at(distance_along+2.0);var near:=point_at(distance_along+0.4)
	var ahead:=point_at(distance_along+6.0)
	var direction:=Vector3(q.x-global_position.x,0,q.y-global_position.z).normalized()
	var turn:=absf(Vector2(near.x-global_position.x,near.y-global_position.z).angle_to(Vector2(ahead.x-q.x,ahead.y-q.y)))
	var desired:=cruise*lerpf(1.0,0.48,clampf(turn*2.0,0.0,1.0))
	# Yield to pedestrians and other vehicles with actual physics body collision as hard stop.
	# With nobody about, every fourth moment is often enough: that is 24 cm of road.
	if _near_any(40.0) or (Engine.get_physics_frames()+get_index())%4==0:_may=_way_ahead(direction)
	desired=minf(desired,_may)
	speed=move_toward(speed,desired,dt*(8.2 if desired<speed else 2.6))
	if speed<0.01:velocity=Vector3.ZERO;return
	var step:=speed*dt
	var target:=point_at(distance_along+step)
	var motion:=Vector3(target.x-global_position.x,0,target.y-global_position.z)
	var yaw:=atan2(-motion.x,-motion.z)
	rotation.y=lerp_angle(rotation.y,yaw,minf(1.0,dt*12.0))
	var old:=global_position
	var hit:=move_and_collide(motion)
	if hit:
		# Restore the unadvanced path coordinate; next tick safely retries.
		global_position=old
		if hit.get_collider() is RigidBody3D:_brush_aside(hit.get_collider(),motion.normalized(),dt)
		else:speed=0.0
		velocity=Vector3.ZERO;return
	_blocked=0.0
	distance_along=fposmod(distance_along+step,route_total)
	velocity=(global_position-old)/maxf(dt,0.0001)

## How fast it may go for all that is in front of it, over the whole width of the car: not at all, or at a crawl
## when it is only a chair that somebody has left in the road.
func _way_ahead(direction: Vector3)->float:
	if _near_any(3.8):return 0.0
	for c in get_tree().get_nodes_in_group("city_cars"):
		if c==self:continue
		var d:Vector3=c.global_position-global_position
		if d.length()<maxf(5.5,speed*1.2) and direction.dot(d.normalized())>0.75:return 0.0
	var space:=get_world_3d().direct_space_state;var across:=direction.cross(Vector3.UP)*0.95;var may:=INF
	for k:float in [0.0,-1.0,1.0]:
		var eye:=global_position+Vector3.UP*0.75+across*k
		var r:=space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,eye+direction*maxf(4.6,1.9+speed*0.9),1|2|4,[get_rid()]))
		if r.is_empty():continue
		if not r.collider is RigidBody3D or r.collider is Beast or r.collider.freeze:return 0.0
		may=2.2
	return may

## To the side of the road with it. What will not budge goes home, if it has one, once nobody is about.
func _brush_aside(o: RigidBody3D,way: Vector3,dt: float)->void:
	speed=minf(speed,2.2);_blocked+=dt
	if o.freeze:speed=0.0;return
	var go:=way*2.6+way.cross(Vector3.UP)*1.8+Vector3.UP*0.5-o.linear_velocity
	o.apply_central_impulse(go*o.mass*clampf(300.0/(300.0+o.mass),0.2,1.0))
	if _blocked>4.0 and o is Prop and not _near_any(12.0):_blocked=0.0;o.back()

func _recover(force: bool) -> void:
	var recovered:=home
	var new_s:=_route_home
	if not route.is_empty():
		var got:=false
		for i in 60:		# first where nobody sees it come, then wherever there is room
			var candidate:=fposmod(_route_home+i*18.0,route_total);var room:=70.0 if i<30 else 8.0
			var q:=point_at(candidate);var n:=point_at(candidate+1.0)
			var p:=Vector3(q.x,home.origin.y,q.y)
			if _near_any(room,p):continue
			if get_tree().get_nodes_in_group("city_cars").any(func(c:Node3D)->bool:return c!=self and c.global_position.distance_to(p)<6.0):continue
			recovered=Transform3D(Basis(Vector3.UP,atan2(q.x-n.x,q.y-n.y)),p)
			new_s=candidate;got=true;break
		if not got and not force:return
	elif not force and (_near_any(4.0,home.origin) or get_tree().get_nodes_in_group("city_cars").any(func(c:Node3D)->bool:return c!=self and c.global_position.distance_to(home.origin)<4.5)):
		return
	for h in _users():
		var dry:=h.last_safe		# proved dry by _safe_exit() while the car stood on firm ground
		detach(h);h.put(dry+Vector3.UP*0.12 if force else home.origin+Vector3.UP*0.6)
	transform=recovered;_at_rest=true;_wet=0.0;reset_physics_interpolation();speed=0.0;velocity=Vector3.ZERO;_idle=0.0
	if not route.is_empty():ai=true;distance_along=new_s
