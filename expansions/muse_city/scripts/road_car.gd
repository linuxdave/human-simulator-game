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
var visual: MuseCars.Look
var make := MuseCars.SALOON
var trade := -1				# whose van it is
var harm := 0.0				# 0 as new, 1 bursts (hurt, mend)
var wounds: MuseCarHarm		# only what has been driven into something has any
var speed := 0.0
var home := Transform3D()
var lane: MuseTraffic.Lane		# the way it goes round when nobody drives it, and who else goes there
var route: PackedVector2Array
var route_total := 0.0
var distance_along := 0.0
var place := -1				# which space at the kerb it was taken from (MuseKerb)
var aside := 2.65				# and how far to the left of that its lane runs
var traffic: MuseTraffic
var ahead := INF				# from its middle to the middle of the next one in its lane
## Nobody is near: it only glides along its lane (MuseTraffic). It moves with every picture and not from tick to tick, wheels and doors are part of its body, and where nobody could even touch it, it is out of the physics as well (bare). As soon as somebody comes near it is all there again, whoever says so.
var far := false:
	set(on):
		if on==far:return
		far=on;if visual:visual.plain(on)
		physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF if on else Node.PHYSICS_INTERPOLATION_MODE_INHERIT
		if not on:bare=false;if is_inside_tree():reset_physics_interpolation()
var bare := false:
	set(on):
		if on==bare:return
		bare=on;if is_inside_tree():PhysicsServer3D.body_set_space(get_rid(),RID() if on else get_world_3d().space)
var ai := false:
	set(on):
		if ai!=on and lane:lane.changed=true
		if not on and rotation.x!=0.0:nose=rotation.x;rotation.x=0.0		# on a slope: whoever drives themselves stands level, and only what one sees of it leans
		ai=on
var cruise := 7.2
var _idle := 0.0
var _entry: Dictionary = {}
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
var _steer := 0.0
var _lean := 0.0
var _beam: SpotLight3D
var _parked := false			# still in its space at the kerb
var _off := 0					# ticks since it last stood on the ground
var _out := 0.0				# how fast it comes out of there, sideways
var _waits := 0.0				# for those who drive past
var nose := 0.0				# on the leaves of the bridge (Drawbridge): how far its front is up,
var bank := 0.0				# and its right side
var squash := 0.0				# just landed
var _strayed := false			# a leaf of the bridge has carried it off its lane
var _sting := 0				# until then no further blow counts (physics ticks)
var _rub := 0				# and until then nothing more is heard of what it scrapes along

## kind: make, paint, roof, trade (MuseCars.pick)
func setup(at: Vector3,yaw: float,kind: Array,l: MuseTraffic.Lane=null,s:=0.0) -> void:
	name="TrafficCar" if l else "ParkedCar"
	position=at;rotation.y=yaw
	collision_layer=1|4; collision_mask=1|2|4|16
	floor_snap_length=0.35
	make=kind[0];trade=kind[3]
	for q:Array in MuseCars.boxes(make):
		var shape:=BoxShape3D.new();shape.size=q[1]
		var box:=CollisionShape3D.new();box.position=q[0];box.shape=shape;add_child(box)
	visual=MuseCars.Look.build(make,kind[1],kind[2],kind[3]);add_child(visual)
	if l:
		lane=l;route=l.points;route_total=l.total;ai=true
		distance_along=fposmod(s,1.0)*route_total
		_route_home=distance_along
		var q:=point_at(distance_along);var next:=point_at(distance_along+0.6)
		position=Vector3(q.x,lane.road(distance_along).x,q.y);rotation.y=atan2(q.x-next.x,q.y-next.y)
		_who(1.0+float(int(distance_along*7.0)%89))
	home=transform
	add_to_group("usable");add_to_group("city_cars")
	if Drawbridge.now:Drawbridge.now.meet(self)

func point_at(d: float) -> Vector2:return lane.at(d) if lane else Vector2(position.x,position.z)

## Who is seen at the wheel, 0: nobody. Then its lamps are on after dark as well.
func _who(n: float)->void:
	visual.body.set_instance_shader_parameter("aboard",n);visual.body.set_instance_shader_parameter("going",1.0 if n>0.0 else 0.0)

func _front() -> Vector3: return -global_basis.z.normalized()
func _door_pos(h: Human) -> Vector3:
	var side:= -1.0 if driver==null else 1.0
	return global_transform*Vector3(side*1.55,0.10,0.18)
func can_use(h: Human) -> bool:
	if not is_instance_valid(h) or _cool>0.0:return false
	if harm>=1.0:return (h==driver or h==passenger) and wounds!=null and wounds.stage==MuseCarHarm.DOOMED and absf(speed)<3.0 and not _entry.has(h)		# it whistles: out, and nobody in
	if h==driver or h==passenger:return absf(speed)<1.5 and not _entry.has(h)
	if h.state!=Human.WALK or absf(speed)>1.7 or not h.is_on_floor():return false
	if driver!=null and passenger!=null:return false
	if h.global_position.distance_to(_door_pos(h))<2.3:return true
	return driver==null and passenger==null and h.global_position.distance_to(global_transform*Vector3(1.55,0.10,0.18))<2.3		# from the pavement as well, and over to the other seat
func use_text() -> String: return "Get in as driver" if driver==null else "Ride as passenger"
func use(h: Human) -> void:
	if not can_use(h):return
	if can_take_over(h):
		passenger=null;driver=h;_cool=0.35;return
	if h==driver or h==passenger:
		_begin_exit(h);return
	ai=false;speed=0.0;velocity=Vector3.ZERO;_idle=0.0
	h.last_safe=h.global_position
	var by:=1 if (global_transform.affine_inverse()*h.global_position).x>0.0 else -1
	_entry[h]={"from":h.global_position,"t":0.0,"side":_seat_for(h),"door":by,"exit":false}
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
	set_physics_process(true);MuseCarSkin.want(make,trade);MuseCarSkin.want_all();_who(100.0+h.player);_parked=place>=0 and global_position.distance_to(home.origin)<0.6;_out=0.0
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
	return global_transform*(visual.transform.basis.orthonormalized()*Vector3(side*0.36,-0.24 if make==MuseCars.OPEN else 0.31,0.20 if make==MuseCars.OPEN else 0.05))		# without a roof one sees them sit
func _begin_exit(h: Human) -> void:
	var side:int=-1 if h==driver else 1
	var at:=_safe_exit(side,h)
	if at==Vector3.INF:
		said.emit(h,"No room to get out here. Move the car a little.");return
	var by:=1 if (global_transform.affine_inverse()*at).x>0.0 else -1
	_entry[h]={"from":h.global_position,"to":at,"t":0.0,"side":side,"door":by,"exit":true}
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
	if driver==null:_who(0.0);_light(false)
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
		visual.swing(e.door,float(e.door)*sin(e.t*PI)*1.05)
		if e.t>=1.0:
			visual.swing(e.door,0.0)
			if e.exit:
				detach(h);h.last_safe=h.global_position;h.reset_physics_interpolation();return
			_entry.erase(h);h.rig.visible=make==MuseCars.OPEN
	else:
		h.global_position=seat;h.rig.visible=make==MuseCars.OPEN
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
		if wounds:input=wounds.drives(input,dt)
		var gas:float=-input.y
		var target:=gas*TOP if gas>=0 else gas*REVERSE
		var brake:=driver.held("flop") or driver.held("jump")
		if brake or not _entry.is_empty():target=0.0
		speed=move_toward(speed,target,dt*(17.0 if brake else 7.2 if absf(gas)>0.1 else 4.0))
		_steer=lerpf(_steer,-input.x*0.52,1.0-exp(-dt*9.0));_lean=lerpf(_lean,input.x*clampf(speed/TOP,-0.3,1.0)*0.052,1.0-exp(-dt*5.0))
		if absf(speed)>0.25:rotation.y-=input.x*signf(speed)*minf(absf(speed)*0.21,1.9)*dt
		if _parked:_come_out(gas,input.x,dt)
		var forward:=_front();velocity.x=forward.x*speed-home.basis.x.x*_out;velocity.z=forward.z*speed-home.basis.x.z*_out
		var up:=Drawbridge.now!=null and Drawbridge.now.ride(self,dt,gas)
		if not up:
			_fall(dt)
			_step_kerb(forward*speed*dt)
		var before:=velocity;var stood:=global_position
		move_and_slide()
		_shove(before,(global_position-stood).length()<before.length()*dt*0.35,dt)
		speed=Vector3(velocity.x,0,velocity.z).dot(forward)
		if up:Drawbridge.now.settle(self,dt)
		elif is_on_floor():_remember(dt)
		if _swam(dt):return
	elif ai:
		_ai_tick(dt)
	elif wounds and wounds.stage==MuseCarHarm.WRECK:		# black, without glass, and one can push it
		wounds.lie(dt)
		if _swam(dt):return
	else:
		speed=move_toward(speed,0.0,dt*17.0)
		if Drawbridge.now and Drawbridge.now.ride(self,dt):		# down again, back to the road
			move_and_slide();speed=Vector3(velocity.x,0,velocity.z).dot(_front());Drawbridge.now.settle(self,dt);_at_rest=false
			if _swam(dt):return
		elif _at_rest:velocity=Vector3.ZERO
		else:
			var roll:=_front();velocity.x=roll.x*speed;velocity.z=roll.z*speed
			_fall(dt);move_and_slide();speed=Vector3(velocity.x,0,velocity.z).dot(roll);_at_rest=is_on_floor() and absf(speed)<0.05
			if _swam(dt):return
		_lean=lerpf(_lean,0.0,1.0-exp(-dt*5.0))
		if not passenger:
			_idle+=dt;var off:=global_position.distance_to(home.origin)
			if _idle>HELD_UP and (lane or off>8.0 or (place>=0 and off>0.05)):_tidy_up()
			elif _idle>3.0 and off<0.05 and _at_rest and _entry.is_empty() and not lane:		# at home: nothing more to do until somebody gets in
				if wounds:set_physics_process(false)		# (it will be mended when nobody looks)
				elif place>=0:traffic.kerb.back(self)
				else:set_physics_process(false)
	if driver:_carry(driver,-1,dt)
	if passenger:_carry(passenger,1,dt)
	if absf(speed)>0.01:visual.roll(speed*dt,_steer)
	if absf(visual.body.rotation.z-_lean)>0.0005:visual.body.rotation.z=_lean
	if nose!=0.0 or bank!=0.0 or squash!=0.0:_pose(dt)
	if driver and _entry.is_empty():_light(driver.world.mood!=null and driver.world.mood.night)

## Its nose up on a ramp and down again in the air; and a little flatter for a moment when it lands.
func _pose(dt: float)->void:
	if Drawbridge.now==null or not Drawbridge.now._trips.has(self):
		nose=lerpf(nose,0.0,1.0-exp(-dt*9.0));bank=lerpf(bank,0.0,1.0-exp(-dt*9.0));if absf(nose)<0.001 and absf(bank)<0.001:nose=0.0;bank=0.0
	squash=move_toward(squash,0.0,dt*0.55);visual.transform.basis=Basis(Vector3.RIGHT,nose)*Basis(Vector3.BACK,bank)*Basis.from_scale(Vector3(1.0+squash*0.3,1.0-squash,1.0+squash*0.12))

## Out of the space at the kerb: past the one in front, however little room there is, and straight on in the lane. Whoever steers right or backs out does it alone.
func _come_out(gas: float,turn: float,dt: float)->void:
	var l:=home.affine_inverse()*global_position;var wide:=aside
	if l.x<-wide or absf(l.z)>6.0 or l.x>1.0:_parked=false;_out=0.0;return
	if gas<0.1 or turn>0.5 or not _entry.is_empty():_out=move_toward(_out,0.0,dt*9.0);return
	if l.x>-0.25 and traffic.cars.any(func(c: MuseRoadCar)->bool:
		if c==self:return false
		var q:=home.affine_inverse()*c.global_position;return absf(q.y)<2.0 and q.x<-1.2 and q.x>-wide-1.8 and q.z>-6.0 and q.z<5.5+absf(c.speed)*0.9):
		_waits+=dt;_out=0.0;speed=0.0;if _waits>0.5 and _waits-dt<=0.5:said.emit(driver,"First the others, then you.")
		return
	_waits=0.0
	_out=move_toward(_out,1.9,dt*7.0);speed=minf(speed,0.5 if l.x>-1.6 else 3.5);_steer=lerpf(_steer,0.42 if l.x>-1.2 else -0.2,1.0-exp(-dt*14.0))
	rotation.y=rotate_toward(rotation.y,home.basis.get_euler().y+0.17*sin(PI*clampf(-l.x/wide,0.0,1.0)),dt*0.6)

## Its lamps shine on the road when it is dark and a player drives.
func _light(on: bool)->void:
	if on and _beam==null:
		_beam=SpotLight3D.new();_beam.position=Vector3(0,0.78,-2.0);_beam.rotation.x=-0.10;_beam.spot_range=30.0;_beam.spot_angle=34.0;_beam.spot_attenuation=0.8;_beam.light_energy=5.0;_beam.light_color=Color(1.0,0.90,0.72);_beam.shadow_enabled=false;_beam.light_volumetric_fog_energy=0.3;add_child(_beam)
		if wounds:wounds.shine(_beam)
	if _beam and _beam.visible!=on:_beam.visible=on

## Up a kerb, on to a lot or a road from the quay: a box with four painted wheels would stand still in front of two centimetres.
func _step_kerb(move: Vector3)->void:
	_off=0 if is_on_floor() else _off+1
	if move.length()<0.0005 or _off>12:return		# on a rounded edge it is not on the floor for a moment
	var hit:=KinematicCollision3D.new();var probe:=move.normalized()*(maxf(move.length(),0.06)+0.02)		# a little further than it goes, or an edge that lies exactly there stops it before it is seen
	if not test_move(global_transform,probe,hit,0.001,false,4):return
	if not range(hit.get_collision_count()).any(func(i: int)->bool:return hit.get_collider(i) is StaticBody3D and hit.get_normal(i).y<cos(floor_max_angle)):return		# only the road under it
	# As little as it takes to get past, and not as high as the ground is behind the edge: at a corner of the pavement the car touches it with a rounded edge of its own, and that lies lower.
	var up:=global_transform
	for i in range(1,8):
		var rise:=KERB*i/7.0;up.origin.y=global_position.y+rise
		if test_move(up,probe):continue
		if not test_move(global_transform,Vector3.UP*rise):global_position.y+=rise+0.004;velocity.y=maxf(velocity.y,0.0)
		return

## Loose things fly, people tumble, and the car goes on: only walls and other cars stop it. Nobody is ever hurt.
func _shove(before: Vector3,stuck: bool,dt: float)->void:
	var lost:=-1.0;var fast:=before.length();_against=_against+1 if stuck else 0;var worst:=4.5;var hard:KinematicCollision3D
	for i in get_slide_collision_count():
		var hit:=get_slide_collision(i);var o:=hit.get_collider();var into:=before.dot(-hit.get_normal())
		if into<0.02 or hit.get_normal().y>0.6 or not is_instance_valid(o):continue
		if o is Beast and o.rider and into>3.0:_tumble(o.rider,before,into);lost=maxf(lost,0.4)
		elif o.has_method("hit_by"):lost=maxf(lost,o.hit_by(self,before,hit.get_position(),hit.get_normal()))		# it knows best itself what the car loses by it
		elif o is MuseRoadCar and o.wounds and o.wounds.stage==MuseCarHarm.WRECK:
			if into>0.5:o.wounds.pushed(before*0.75);lost=maxf(lost,clampf(0.55-into*0.01,0.3,0.55))
		elif o is RigidBody3D and not o.freeze:
			var go:Vector3=before*1.12-o.linear_velocity;go.y=clampf(fast*0.16,0.0,2.6)
			o.apply_central_impulse(go*o.mass*clampf(900.0/(900.0+o.mass),0.2,1.0))
			if fast>3.0:o.apply_torque_impulse(global_basis.x*(-0.3*o.mass))
			lost=maxf(lost,o.mass/(o.mass+900.0)*clampf(Vector2(go.x,go.z).length()/maxf(fast,0.1),0.0,1.0))		# what already flies along in front of it costs it hardly anything any more: a scooter that touched the bonnet for a third of a second stopped it dead
		elif o is Person and FriendRoster.safe(o):continue		# one of Otto's friends: the car stops at them, or goes past, and nothing happens to anybody
		elif o is ThrownClear and (o.freeze or into>4.0):o.again(before*0.6+Vector3.UP*3.4,0.7);lost=maxf(lost,0.1)		# somebody who lies there, or is just getting up
		elif o is Person and into>2.5:o.bowl(before);lost=maxf(lost,0.3)
		elif o is Human and not o.giant_locked:
			if into>3.0:_tumble(o,before,into);lost=maxf(lost,0.45)
			else:o.move_and_collide(Vector3(before.x,0.0,before.z)*dt*1.05);lost=maxf(lost,0.0)		# no faster than a nudge: pushed along
		elif into>worst:worst=into;hard=hit
		elif fast>5.0 and into>0.25 and Engine.get_physics_frames()>=_rub:_rub=Engine.get_physics_frames()+110;Sfx.play("car_scrape",hit.get_position(),clampf(fast-19.0,-14.0,-6.0),randf_range(0.9,1.1));MuseBurst.sparks(get_parent(),hit.get_position(),hit.get_normal()-before.normalized()*0.6)		# along a wall
	if hard==null and _against==4 and fast>worst:		# something loose is jammed between it and a wall
		for i in get_slide_collision_count():var hit:=get_slide_collision(i);var into:=before.dot(-hit.get_normal());if into>worst and hit.get_normal().y<0.6:worst=into;hard=hit
	if hard and Engine.get_physics_frames()>=_sting:_blow(hard,before,worst)
	if lost<0.0 or _against>10 or hard:return		# wedged against something that cannot get away
	velocity.x=before.x*(1.0-lost);velocity.z=before.z*(1.0-lost)
	if fast>4.0 and lost>0.0:_jolt(0.1+lost*0.4)

## Into something that does not give way: that costs the car some of its beauty, and the other one, too. How much depends on how fast it was; whoever only touches something has not hit it. It springs back a little.
func _blow(hit: KinematicCollision3D,before: Vector3,into: float)->void:
	var n:=hit.get_normal();var at:=hit.get_position();var o:=hit.get_collider();var much:=0.27*pow(clampf((into-3.5)/10.5,0.0,1.2),1.35);_sting=Engine.get_physics_frames()+48;var across:=_across(n,at);at=across.origin
	var other:=o as MuseRoadCar
	if other==null and traffic and o is Node and o.get_parent()==traffic.kerb:other=traffic.kerb.struck(o as StaticBody3D,hit.get_collider_shape_index())
	if other:other._sting=_sting;other.hurt(much*0.8,at,-n,driver);much*=0.9
	hurt(much,at,n,driver,across.basis.x.x);velocity.x+=n.x*minf(into*0.17,2.4);velocity.z+=n.z*minf(into*0.17,2.4);var along:=global_basis.inverse()*n;nose=-along.z*clampf(into*0.006,0.0,0.085);bank=along.x*clampf(into*0.005,0.0,0.07);squash=maxf(squash,clampf(into*0.004,0.0,0.05))
	Sfx.play("crash_big" if into>11.0 else "crash_mid" if into>7.5 else "crash_soft",at,clampf(-9.0+into*0.6,-8.0,1.0),randf_range(0.92,1.08));_jolt(clampf(into*0.05,0.15,0.65));Fx.dust(get_parent(),at)
	if into>8.0 or harm>0.4:MuseBurst.sparks(get_parent(),at,n)
	if other==null:MuseBurst.rattle(get_parent(),at-n*0.4,into)

## Where on its front or its back it was hit, and over how much of it: by a wall all across, by a post only there. [where, the width in basis.x.x]
func _across(n: Vector3,at: Vector3)->Transform3D:
	var l:=global_basis.inverse()*n;var p:=global_transform.affine_inverse()*at;var wide:=0.42
	if absf(l.z)>0.6:
		var way:=-signf(l.z);var end:float=absf(float(MuseCars.BODY[MuseCars.like(make)][0 if way<0.0 else -1][0]))-0.3;var space:=get_world_3d().direct_space_state;var found:PackedVector2Array=[];var near:=INF
		for x:float in [-0.82,-0.55,-0.28,0.0,0.28,0.55,0.82]:
			var from:=global_transform*Vector3(x,0.55,way*end);var r:=space.intersect_ray(PhysicsRayQueryParameters3D.create(from,from+global_basis*Vector3(0,0,way*1.1),1|4,[get_rid()]))
			if not r.is_empty():var d:=from.distance_to(r.position);found.append(Vector2(x,d));near=minf(near,d)
		var sum:=0.0;var many:=0
		for q in found:if q.y<near+0.22:sum+=q.x;many+=1
		if many:p.x=sum/many;wide=lerpf(0.34,0.98,(many-1)/6.0)
	return Transform3D(Basis.from_scale(Vector3(wide,1,1)),global_transform*p)

## What something did to it: so much (of 1), there, and which way it was pushed (both in the world). At 1 it cannot be saved. by: whose fault that is, if anybody's.
func hurt(how_much: float,at: Vector3,normal: Vector3,by: Node=null,wide:=0.0)->void:
	if how_much<=0.0 or harm>=1.0 or not is_inside_tree():return
	if wounds==null:MuseCarHarm.of(self)
	harm=minf(harm+how_much,1.0);wounds.blow(how_much,at,normal,wide);_idle=0.0;set_physics_process(true)
	if harm>=1.0:wounds.doom(by as Human)

## As good as new, at once and to look at as well. Whoever calls it sees to it that nobody is looking.
func mend()->void:
	harm=0.0;_sting=0;nose=0.0;bank=0.0;squash=0.0;visual.transform.basis=Basis()
	if wounds:wounds.heal()

func _jolt(k: float)->void:
	for h in _users():
		if h.camera:h.camera.shake(k)

## Out of the car's way, a few metres to the side, and up again: the same tumble as when two of them run into each other.
func _tumble(o: Human,before: Vector3,into: float)->void:
	var side:=1.0 if (global_transform.affine_inverse()*o.global_position).x>=0.0 else -1.0
	var go:=before.normalized()*clampf(into*0.62,3.0,7.5)+global_basis.x*side*3.2+Vector3.UP*4.2
	if into>6.0 and (o.scooter or o.mount or o.state==Human.WALK or o.state==Human.FLOP):o.thrown(go+Vector3.UP*1.4,0.7,self);Fx.dust(get_parent(),o.global_position+Vector3.UP*0.3);return		# head over heels, and they get up where they come to lie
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
		for side:int in [-1,1]:visual.swing(side,0.0)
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
func _tidy_up(now:=false)->void:
	if not now and (Engine.get_physics_frames()+get_index())%12!=0:return
	var waiting:=get_tree().get_nodes_in_group("city_cars").any(func(c:MuseRoadCar)->bool:return c!=self and c.ai and c.speed<0.1 and c.global_position.distance_to(global_position)<9.0)
	var patience:=HELD_UP if waiting else PARK_WAIT
	if _idle>patience and not _near_any(10.0 if waiting else 30.0) and (_idle>patience*2.0 or not _seen()):
		var stood:=global_position;_recover(false)
		if global_position.distance_to(stood)>1.0:Fx.dust(get_parent(),stood+Vector3.UP*0.3)

func _ai_tick(dt: float) -> void:
	var out:=lane.outside(distance_along);if (out or _strayed) and _carried(dt):return
	var here:=Vector2(global_position.x,global_position.z)
	var near:=point_at(distance_along+0.4);var q:=point_at(distance_along+2.0);var front:=point_at(distance_along+6.0)
	var direction:=Vector3(q.x-here.x,0,q.y-here.y).normalized()
	var turn:=(near-here).angle_to(front-q)
	var road:=lane.road(distance_along);var desired:=cruise*road.y*lerpf(1.0,0.48,clampf(absf(turn)*2.0,0.0,1.0))
	# Behind the next one in the lane, before people on a crossing, and for everything that has a body as a hard stop.
	# Every second moment is often enough to look: that is 12 cm of road.
	if (Engine.get_physics_frames()+get_index())%2==0:_may=_way_ahead(direction)
	desired=minf(minf(desired,_may),minf(_behind(),_crossing()))
	speed=move_toward(speed,desired,dt*(8.2 if desired<speed else 2.6))
	_steer=lerpf(_steer,clampf(-turn*0.9,-0.5,0.5),1.0-exp(-dt*8.0));_lean=lerpf(_lean,clampf(turn*speed*0.007,-0.035,0.035),1.0-exp(-dt*5.0))
	if speed<0.01:velocity=Vector3.ZERO;return
	var step:=speed*dt
	var target:=point_at(distance_along+step)
	var motion:=Vector3(target.x-global_position.x,0,target.y-global_position.z)
	if out:motion.y=lane.road(distance_along+step).x-global_position.y;rotation.x=lerpf(rotation.x,atan2(lane.road(distance_along+1.4).x-lane.road(distance_along-1.4).x,2.8),1.0-exp(-dt*9.0))
	elif rotation.x!=0.0 or global_position.y!=road.x:rotation.x=0.0;motion.y=road.x-global_position.y
	var yaw:=atan2(-motion.x,-motion.z)
	rotation.y=lerp_angle(rotation.y,yaw,minf(1.0,dt*12.0))
	var old:=global_position
	var hit:=move_and_collide(motion)
	if hit and out and (hit.get_normal().y>0.7 or hit.get_position().y<old.y+0.13):global_position=old+motion;hit=null		# only the road itself where two spans meet, or the edge of the doormat
	if hit:
		# Restore the unadvanced path coordinate; next tick safely retries.
		global_position=old
		if hit.get_collider() is RigidBody3D:_brush_aside(hit.get_collider(),motion.normalized(),dt)
		else:speed=0.0
		velocity=Vector3.ZERO;return
	_blocked=0.0
	distance_along=fposmod(distance_along+step,route_total)
	velocity=(global_position-old)/maxf(dt,0.0001)

## Not off the drawbridge in time, and up goes the leaf: it rolls back to the road like any other car, and goes on from there.
func _carried(dt: float)->bool:
	if Drawbridge.now==null:return false
	if Drawbridge.now.ride(self,dt):
		speed=move_toward(speed,0.0,dt*17.0);move_and_slide();speed=Vector3(velocity.x,0,velocity.z).dot(_front());Drawbridge.now.settle(self,dt);_strayed=true;return true
	if _strayed:_strayed=false;speed=0.0;velocity=Vector3.ZERO;distance_along=lane.nearest(global_position,distance_along);if global_position.y<MuseCityConfig.SEA_LEVEL:_recover(true)
	return false

func _behind()->float:return maxf(0.0,(ahead-6.2)*0.9)

## Before a crossing with somebody on it.
func _crossing()->float:
	var c:=lane.stop_after(distance_along);var may:=INF if c.x>16.0 or not traffic.held(int(c.y)) else sqrt(maxf(0.0,7.0*(c.x-0.3)))
	return may if lane.gates.is_empty() or Drawbridge.now==null or not Drawbridge.now.stops() else minf(may,_gate(Drawbridge.now))

## The drawbridge is up, or about to go: at the line, or, if it is past that, right before the leaves. Who can no longer stop at the line drives on while there is time.
func _gate(b: Drawbridge)->float:
	for g in lane.gates:
		var to:=g.x-distance_along
		if to>30.0 or distance_along>g.y+3.0:continue
		if to>-0.4 and (speed*speed<15.0*maxf(to,0.0)+1.0 or b.state>Drawbridge.CLEAR):return sqrt(7.0*maxf(0.0,to-0.1))
		if b.state>Drawbridge.CLEAR:return sqrt(7.0*maxf(0.0,g.y-distance_along))
	return INF

## How fast it may go for all that is in front of it, over the whole width of the car: not at all, or at a crawl
## when it is only a chair that somebody has left in the road. Who comes the other way does not count: they never cross.
func _way_ahead(direction: Vector3)->float:
	var out:=lane.outside(distance_along);var may:=INF;var most:=3.8
	for h in Human.all:if h.city_car==null and h.helicopter==null and h.global_position.distance_to(global_position)<(most if not out else 9.0):
		if not out:return 0.0		# somebody on foot; a player's car is something it sees
		var o:=global_transform.affine_inverse()*h.global_position;if o.z>1.5 or absf(o.y)>2.5:continue		# on the bridge there is room to pass them, slowly
		if absf(o.x)<1.75 and o.z>-4.4-speed*0.45:return 0.0
		if absf(o.x)<3.0:may=minf(may,4.0)
	var space:=get_world_3d().direct_space_state;var across:=direction.cross(Vector3.UP)*0.95
	for k:float in [0.0,-1.0,1.0]:
		var eye:=global_position+Vector3.UP*0.75+across*k
		var r:=space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,eye+direction*maxf(4.6,1.9+speed*0.9),1|2|4|16 if not out else 2|4|16,[get_rid()]))		# the rail of the bridge is never in its way
		if r.is_empty() or (r.collider is MuseRoadCar and r.collider.ai and r.collider.lane!=lane):continue
		if not r.collider is RigidBody3D or r.collider is Beast or r.collider.freeze:return 0.0
		may=minf(may,2.2)
	return may

## Nobody is near enough to see how it does it: along the lane, behind the next one, and not through anything. This is where it makes up its mind how fast to go.
static var _look_out:=PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.ONE,1|4)
func glide(dt: float)->void:
	var front:=point_at(distance_along+6.0);var q:=point_at(distance_along+2.0);var p:=point_at(distance_along)
	var out:=lane.outside(distance_along);var way:=(q-p).normalized();var want:=minf(cruise*lane.road(distance_along).y*lerpf(1.0,0.48,clampf(absf(way.angle_to(front-q))*2.0,0.0,1.0)),minf(_behind(),_crossing()))
	_look_out.collision_mask=1|4 if not out else 4;_look_out.from=Vector3(p.x,global_position.y+0.75,p.y);_look_out.to=_look_out.from+Vector3(way.x,0,way.y)*maxf(4.6,1.9+speed*0.9);_look_out.exclude=[get_rid()]
	var r:=get_world_3d().direct_space_state.intersect_ray(_look_out)
	if r and not (r.collider is RigidBody3D and not r.collider.freeze) and not (r.collider is MuseRoadCar and r.collider.ai and r.collider.lane!=lane):want=0.0
	speed=move_toward(speed,want,dt*(8.2 if want<speed else 2.6))
## And on it goes, by so much time. Whoever can be seen does this for every picture (MuseTraffic), so that it moves evenly.
func roll_on(dt: float)->void:
	if speed<0.01:velocity=Vector3.ZERO;return
	distance_along=fposmod(distance_along+speed*dt,route_total);var p:=point_at(distance_along);var q:=point_at(distance_along+0.6);var way:=(q-p).normalized()
	transform=Transform3D(Basis(Vector3.UP,atan2(-way.x,-way.y)),Vector3(p.x,lane.road(distance_along).x,p.y));velocity=Vector3(way.x,0,way.y)*speed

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
			if lane.on_leaves(candidate):continue
			var q:=point_at(candidate);var n:=point_at(candidate+1.0)
			var p:=Vector3(q.x,lane.road(candidate).x,q.y)
			if _near_any(room,p):continue
			if get_tree().get_nodes_in_group("city_cars").any(func(c:Node3D)->bool:return c!=self and c.global_position.distance_to(p)<6.0):continue
			recovered=Transform3D(Basis(Vector3.UP,atan2(q.x-n.x,q.y-n.y)),p)
			new_s=candidate;got=true;break
		if not got and not force:return
	elif not force and (_near_any(4.0,home.origin) or get_tree().get_nodes_in_group("city_cars").any(func(c:MuseRoadCar)->bool:return c!=self and not (place>=0 and c.ai) and c.global_position.distance_to(home.origin)<4.5)):
		return		# (whoever only waits in the lane beside its space is not in the way: or they would wait for one another for ever)
	for h in _users():
		var dry:=h.last_safe		# proved dry by _safe_exit() while the car stood on firm ground
		detach(h);h.put(dry+Vector3.UP*0.12 if force else home.origin+Vector3.UP*0.6)
	mend();transform=recovered;_at_rest=true;_wet=0.0;reset_physics_interpolation();speed=0.0;velocity=Vector3.ZERO;_idle=0.0;_lean=0.0;visual.body.rotation.z=0.0
	if lane:distance_along=new_s;ai=true;_who(1.0+float(int(new_s*7.0)%89));set_physics_process(true)
