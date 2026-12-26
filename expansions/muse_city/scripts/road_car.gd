class_name MuseRoadCar extends CharacterBody3D
## Physical city vehicle. AI follows a lane by colliding in real physics;
## players take the same body over, not a decorative mesh.
const TOP := 14.0
const REVERSE := 4.5
const PARK_WAIT := 35.0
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
var _recovery := 0.0
var _safe := Vector3.ZERO
var _route_home:=0.0
var _safety_check:=0.0
var _cool := 0.0
var _blocked := 0.0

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
	home=transform;_safe=position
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
	if h==driver or h==passenger:
		_begin_exit(h);return
	ai=false;speed=0.0;velocity=Vector3.ZERO;_idle=0.0
	var side: int=-1 if driver==null else 1
	if driver==null:driver=h
	else:passenger=h
	h.tongue.let_go();h.last_safe=h.global_position;h.city_car=self;h.state=Human.CITY_CAR;h.collision_layer=0;h.collision_mask=0
	h.aboard=null
	_entry[h]={"from":h.global_position,"t":0.0,"side":side,"exit":false}
	_cool=0.35
	Save.state.stats.rides=int(Save.state.stats.rides)+1;Save.touch()

func _seat(side: int) -> Vector3:
	return global_transform*Vector3(side*0.43,0.31,0.05)
func _begin_exit(h: Human) -> void:
	var side:int=-1 if h==driver else 1
	var at:=_safe_exit(side,h)
	if at==Vector3.INF:
		Bus.toast.emit("No room to get out here. Move the car a little.","");return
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
		driver=null;speed=0.0;velocity=Vector3.ZERO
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
		var gas:float=-input.y
		var target:=gas*TOP if gas>=0 else gas*REVERSE
		var brake:=driver.held("flop") or driver.held("jump")
		if brake or not _entry.is_empty():target=0.0
		speed=move_toward(speed,target,dt*(17.0 if brake else 7.2 if absf(gas)>0.1 else 4.0))
		if absf(speed)>0.25:rotation.y-=input.x*signf(speed)*minf(absf(speed)*0.21,1.9)*dt
		var forward:=_front();velocity.x=forward.x*speed;velocity.z=forward.z*speed
		velocity.y=minf(velocity.y,0.0) if is_on_floor() else maxf(-24.0,velocity.y-18.0*dt)
		move_and_slide()
		speed=Vector3(velocity.x,0,velocity.z).dot(forward)
		if is_on_floor() and global_position.y>MuseCityConfig.SEA_LEVEL+0.5:
			_safe=global_position
			_safety_check-=dt
			if _safety_check<=0.0:
				_safety_check=0.8
				var dry:=_safe_exit(-1,driver)
				if dry!=Vector3.INF:driver.last_safe=dry
				if passenger:
					var other_dry:=_safe_exit(1,passenger)
					if other_dry!=Vector3.INF:passenger.last_safe=other_dry
		if global_position.y<MuseCityConfig.SEA_LEVEL-0.8 or not global_position.is_finite():_recover(true);return
	elif ai:
		_ai_tick(dt)
	else:
		velocity=Vector3.ZERO;speed=move_toward(speed,0.0,dt*10.0)
		if not passenger:
			_idle+=dt
			if _idle>PARK_WAIT and (not route.is_empty() or global_position.distance_to(home.origin)>8.0) and not _near_any(30.0):_recover(false)
	if driver:_carry(driver,-1,dt)
	if passenger:_carry(passenger,1,dt)
	# Rotate tyres around their own axle, not the entire visual.
	for w in _wheels:w.rotate_object_local(Vector3.UP,speed*dt/0.34)

func _near_any(dist: float)->bool:
	return Human.all.any(func(h:Human)->bool:return h.global_position.distance_to(global_position)<dist)

func _ai_tick(dt: float) -> void:
	var q:=point_at(distance_along+2.0);var near:=point_at(distance_along+0.4)
	var ahead:=point_at(distance_along+6.0)
	var direction:=Vector3(q.x-global_position.x,0,q.y-global_position.z).normalized()
	var turn:=absf(Vector2(near.x-global_position.x,near.y-global_position.z).angle_to(Vector2(ahead.x-q.x,ahead.y-q.y)))
	var desired:=cruise*lerpf(1.0,0.48,clampf(turn*2.0,0.0,1.0))
	# Yield to pedestrians and other vehicles with actual physics body collision as hard stop.
	var look:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*0.75,global_position+Vector3.UP*0.75+direction*maxf(4.0,speed*0.9),1|2|4,[get_rid()]))
	if not look.is_empty() or _near_any(3.8): desired=0.0
	for c in get_tree().get_nodes_in_group("city_cars"):
		if c==self:continue
		var d:Vector3=c.global_position-global_position
		if d.length()<maxf(5.5,speed*1.2) and direction.dot(d.normalized())>0.75:desired=0.0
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
		global_position=old;speed=0.0;velocity=Vector3.ZERO;return
	distance_along=fposmod(distance_along+step,route_total)
	velocity=(global_position-old)/maxf(dt,0.0001)

func _recover(force: bool) -> void:
	var recovered:=home
	var new_s:=_route_home
	if not route.is_empty():
		var got:=false
		for i in 30:
			var candidate:=fposmod(_route_home+i*18.0,route_total)
			var q:=point_at(candidate);var n:=point_at(candidate+1.0)
			var p:=Vector3(q.x,home.origin.y,q.y)
			if get_tree().get_nodes_in_group("city_cars").any(func(c:Node3D)->bool:return c!=self and c.global_position.distance_to(p)<6.0):continue
			if Human.all.any(func(h:Human)->bool:return h.global_position.distance_to(p)<8.0):continue
			recovered=Transform3D(Basis(Vector3.UP,atan2(q.x-n.x,q.y-n.y)),p)
			new_s=candidate;got=true;break
		if not got and not force:return
	elif not force and get_tree().get_nodes_in_group("city_cars").any(func(c:Node3D)->bool:return c!=self and c.global_position.distance_to(home.origin)<4.5):
		return
	var users:Array[Human]=[]
	for h in [driver,passenger]:
		if is_instance_valid(h):users.append(h)
	for h in users:
		detach(h);h.put(_safe+Vector3.UP*0.65 if force else home.origin+Vector3.UP*0.6)
	transform=recovered;reset_physics_interpolation();speed=0.0;velocity=Vector3.ZERO;_idle=0.0
	if not route.is_empty():ai=true;distance_along=new_s
