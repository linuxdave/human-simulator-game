class_name MuseElevator extends Node3D
## Real exterior lift: a closed shaft, a moving glass cabin with powered sliding doors, and at each landing a folding gate, a call button and a sign.
## Riders walk in, are moved continuously with the cabin while their controls are held, and walk out again. Nobody is teleported to a roof.
## What it promises: a gate is open only where the cabin stands. The doors never shut on anybody: whoever stands in the cabin or in its door keeps
## them open, and comes along as a rider when the lift is wanted at the other end. A call is kept until it has been answered.
signal ride_requested(player,to_roof)
signal said(h,line)
enum Phase { CLOSED, OPENING, OPEN, CLOSING, TRAVEL }
const MAX_SPEED := 10.5
const ACCEL := 10.0
const CABIN_SIZE := Vector3(3.3,2.8,3.1)
const OVER := 1.06			# the landing lies this far above roof_pos: just over the parapet
const SLAB := 0.30			# the roof one walks on lies this far above roof_pos
const GATE_AT := 1.74		# from the middle of the shaft
const GATE_HIGH := 2.7
const WHITE := Color(0.93, 0.98, 1.0)			# what the screens are written in
const GREEN := Color(0.45, 0.95, 0.62)
const AMBER := Color(1.0, 0.76, 0.25)
const GREY := Color(0.58, 0.70, 0.76)
const PACE := 3.4			# metres a second, walking in and out
const WAIT := 3.0			# seconds the doors stay open for nobody in particular
static var _shafts:Array[MuseElevator]=[]
static var _glass_mat:StandardMaterial3D
static var _leaf:ArrayMesh
static var _made:={}			# the cabin and its door leaves, the same for every lift
var roof_pos:=Vector3.ZERO
var lobby_pos:=Vector3.ZERO
var building_name:=""
var roof_end:=false
var controller:MuseElevator
var other:MuseElevator
var cabin:AnimatableBody3D
var phase:=Phase.CLOSED
var at_roof:=false
var goal_roof:=false
var calls:Array[bool]=[]			# landings where somebody has pressed the button, first come first served. True is the roof
var passengers:Array[Human]=[]
var solids:Array[RID]=[]			# the shaft with its gates, and the cabin: one can see through them, so they never push a camera away at once
var plates:StaticBody3D				# floor and ceiling of the cabin once more, only for cameras: those are not of glass
var _board:Dictionary={}			# rider: {seat, way: points still to walk, exit, to: goes to the roof}
var _slide:Dictionary={}
var _doors:Dictionary={}
var _gates:Dictionary={}			# at the roof or not: {shape, leaves}
var _door_amount:=0.0
var _timer:=0.0
var _speed:=0.0
var _warned:=false
var _shown:=-1
var _panel:MeshInstance3D
var _button:MeshInstance3D
var _inside:Array[MeshInstance3D]=[]
var _ground:=Vector3.ZERO
var _top:=Vector3.ZERO
var _roof_exit:=Vector3.ZERO
var _street_exit:=Vector3.ZERO
var yaw:=0.0						# which way its street gate looks: 0 is to the south. Everything below counts along that, and across it

## What lies so far across and along from here, as the lift stands; and the other way round.
func _way(v:Vector3)->Vector3:return Basis(Vector3.UP,yaw)*v
func _in(d:Vector3)->Vector3:return Basis(Vector3.UP,-yaw)*d

## The lift stands in front of its roof, as it is turned itself. `edge` is how far that roof reaches towards it from its middle, up to the inside of the parapet;
## `steep` keeps the ramp on the roof short, where a landing pad needs the room.
func setup(p_lobby:Vector3,p_roof:Vector3,bname:String,edge:=8.0,steep:=false)->void:
	lobby_pos=p_lobby;roof_pos=p_roof;building_name=bname;controller=self;yaw=global_rotation.y
	_ground=lobby_pos;_top=Vector3(lobby_pos.x,roof_pos.y+OVER,lobby_pos.z)
	_street_exit=_ground+_way(Vector3(0,0.12,2.55));_roof_exit=_top+_way(Vector3(0,0.12,-2.75))
	_build_shaft()
	_build_cabin()
	_build_walkway(edge,steep)
	_mark()
	other=MuseElevator.new();other.controller=self;other.lobby_pos=p_lobby;other.roof_pos=p_roof;other.building_name=bname;other.roof_end=true;other.yaw=yaw;other.rotation.y=rotation.y
	other.position=get_parent().to_local(_roof_exit+Vector3.UP*1.2);get_parent().add_child(other);other._mark()
	_shafts.append(self)
	# Initially street doors open: easy to discover an occupied or idle cabin.
	phase=Phase.OPEN;_door_amount=1.0;_timer=4.0;_apply_doors();_status()

func _exit_tree()->void:_shafts.erase(self)

## For the camera of whoever is in a lift, or so near to one that it can get between the two of them.
static func beside(p:Vector3,reach:float)->MuseElevator:
	for e in _shafts:
		if absf(p.x-e._ground.x)<reach and absf(p.z-e._ground.z)<reach and p.y>e._ground.y-1.0 and p.y<e._top.y+3.0:return e
	return null

## How long the arm of that camera should be. `free` is what the world leaves it, `now` what it is. `look` asks how much is free with the lift itself in the way, or along everything that is still to come past.
## The arm goes there gently, so nothing jumps: not when a gate shuts, not at the ledges on the way, and not when somebody walks out.
func arm(h:Human,from:Vector3,to:Vector3,free:float,now:float,look:Callable)->float:
	var d:=_in(h.global_position-_ground);var p:=_in(from-cabin.global_position);to=_in(to);var e:Dictionary=_board.get(h,{});var riding:bool=not e.is_empty() and not e.exit
	if absf(d.x)>1.9 or absf(d.z)>1.9:
		# Beside it, it is a wall like any other, unless one looks in through its open door.
		var door:=((-1.5 if at_roof else 1.5)-p.z)/to.z if absf(to.z)>0.1 else -1.0;var sill:=p+to*door
		if phase!=Phase.OPEN or door<0.0 or absf(sill.x)>1.5 or sill.y<0.1 or sill.y>2.6:return look.call(false,0.0)
	elif riding and absf(d.z)<1.1:free=minf(free,look.call(true,(_top.y if e.to else _ground.y)-cabin.global_position.y))
	# Shortly before somebody gets out it also counts what they will see from out there: with a view from high up the ceiling would come in between.
	var stand:=p;var gap:=absf((_top.y if goal_roof else _ground.y)-cabin.global_position.y)
	if not e.is_empty() and (e.exit or phase==Phase.OPENING or (phase==Phase.TRAVEL and gap<6.0 and goal_roof==e.to)):stand.z=-1.9 if (goal_roof if phase==Phase.TRAVEL else at_roof) else 1.9
	# Either the camera is clear of the shaft, or it is in the cabin: never in between, among bars and panes, and never above the ceiling or under the floor. Whoever walks out takes it along from where it is.
	var back:=maxf(_side(p,to,Vector3(-1.33,0.25,-1.24),Vector3(1.33,2.45,1.24)),0.7);var high:=p.y+to.y*_side(stand,to,Vector3(-1.6,-INF,-1.5),Vector3(1.6,INF,1.5))
	if free<_side(p,to,Vector3(-2.1,-INF,-2.05),Vector3(2.1,INF,2.05)) or high<0.1 or high>2.6 or (not riding and now<back+0.3):return minf(free,back)
	return free

## From a point in a box to its side, in one direction.
static func _side(p:Vector3,to:Vector3,lo:Vector3,hi:Vector3)->float:
	var far:=INF
	for i in 3:
		if absf(to[i])>0.001:far=minf(far,((hi[i] if to[i]>0.0 else lo[i])-p[i])/to[i])
	return maxf(far,0.0)

func _local(p: Vector3)->Vector3:return to_local(p)
func _steel()->Material:return MuseMaterialFactory.metal(2)
func _glass()->Material:
	if _glass_mat==null:
		var mat:=StandardMaterial3D.new();mat.albedo_color=Color(0.27,0.55,0.65,0.21);mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.roughness=0.28;mat.metallic=0.15;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;_glass_mat=mat
	return _glass_mat
func _box(parent:Node3D,size:Vector3,at:Vector3,mat:Material)->MeshInstance3D:
	var q:=MuseMeshFactory.box(size,mat);q.position=at;parent.add_child(q);return q
func _body_box(parent:Node3D,size:Vector3,at:Vector3,mat:Material)->StaticBody3D:
	return MuseMeshFactory.solid_box(parent,size,at,mat)
func _shape(parent:Node3D,size:Vector3,at:Vector3)->CollisionShape3D:
	var sh:=BoxShape3D.new();sh.size=size;var col:=CollisionShape3D.new();col.shape=sh;col.position=at;parent.add_child(col);return col

func _build_shaft()->void:
	var h:=maxf(3.0,_top.y-_ground.y+3.15);var base:=_local(_ground);var up:=_top.y-_ground.y
	var mid:=base+Vector3.UP*h*0.5
	for x in [-1.82,1.82]:
		for z in [-1.72,1.72]:
			_box(self,Vector3(0.16,h,0.16),mid+Vector3(x,0,z),_steel())
	# Slim structural ring rails give a visible sense of vertical progress. Only
	# 12 rings per shaft at most; no expensive lights or per-frame render updates.
	var n:=clampi(ceili(h/14.0),2,12)
	for i in n:
		var y:float=h*float(i)/maxf(n-1,1)
		for x in [-1.82,1.82]:_box(self,Vector3(0.12,0.13,3.44),base+Vector3(x,y,0),_steel())
		for z in [-1.72,1.72]:_box(self,Vector3(3.64,0.13,0.12),base+Vector3(0,y,z),_steel())
	_body_box(self,Vector3(3.85,0.22,3.68),base+Vector3.UP*(h+0.1),_steel())
	# The lattice is shut all the way up: only the two gates lead in, so nobody gets underneath the cabin or falls down the shaft.
	var shaft:=StaticBody3D.new();shaft.name="Shaft";shaft.collision_layer=1;shaft.collision_mask=0;add_child(shaft);solids.append(shaft.get_rid())
	for s in [-1.0,1.0]:_shape(shaft,Vector3(0.12,h,3.5),base+Vector3(s*1.80,h*0.5,0))
	_shape(shaft,Vector3(3.6,h-GATE_HIGH,0.12),base+Vector3(0,(h+GATE_HIGH)*0.5,GATE_AT))
	_shape(shaft,Vector3(3.6,up-0.16,0.12),base+Vector3(0,(up-0.16)*0.5,-GATE_AT))
	_shape(shaft,Vector3(3.6,h-up-GATE_HIGH,0.12),base+Vector3(0,(h+up+GATE_HIGH)*0.5,-GATE_AT))
	# Glass where people stand beside it.
	for s in [-1.0,1.0]:
		for y:float in [0.0,up]:_box(self,Vector3(0.05,GATE_HIGH-0.1,3.28),base+Vector3(s*1.80,y+GATE_HIGH*0.5,0),_glass())
	_box(self,Vector3(3.48,GATE_HIGH-0.1,0.05),base+Vector3(0,GATE_HIGH*0.5,-GATE_AT),_glass())
	_gate(false,base+Vector3(0,0,GATE_AT));_gate(true,base+Vector3(0,up,-GATE_AT))

## A folding gate of upright bars, whose two leaves bunch up against the posts.
func _gate(roof:bool,at:Vector3)->void:
	var body:=AnimatableBody3D.new();body.name="RoofGate" if roof else "StreetGate";body.sync_to_physics=false;body.collision_layer=1;body.collision_mask=0;add_child(body);body.position=at;solids.append(body.get_rid())
	if _leaf==null:
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var paint:=MuseMaterialFactory.mat("lift_gate",Color(0.95,0.70,0.17),0.42,0.25)
		var parts:=[[Vector3(1.72,0.07,0.05),Vector3(0.86,0.12,0)],[Vector3(1.72,0.07,0.05),Vector3(0.86,1.15,0)],[Vector3(1.72,0.07,0.05),Vector3(0.86,GATE_HIGH-0.16,0)],[Vector3(0.11,GATE_HIGH-0.14,0.09),Vector3(1.66,GATE_HIGH*0.5,0)]]
		for i in 8:parts.append([Vector3(0.05,GATE_HIGH-0.16,0.035),Vector3(0.04+i*0.215,GATE_HIGH*0.5,0)])
		for p:Array in parts:
			var b:=BoxMesh.new();b.size=p[0];st.append_from(b,0,Transform3D(Basis(),p[1]))
		_leaf=st.commit();_leaf.surface_set_material(0,paint)
	var leaves:Array[MeshInstance3D]=[]
	for s in [-1.0,1.0]:
		var q:=MeshInstance3D.new();q.mesh=_leaf;q.position.x=s*1.72;q.rotation.y=0.0 if s<0.0 else PI;body.add_child(q);leaves.append(q)
	_gates[roof]={"shape":_shape(body,Vector3(3.5,GATE_HIGH,0.12),Vector3(0,GATE_HIGH*0.5,0)),"leaves":leaves}

func _build_cabin()->void:
	cabin=AnimatableBody3D.new();cabin.name="MovingCabin";cabin.sync_to_physics=false;cabin.collision_layer=1|16;cabin.collision_mask=0;add_child(cabin);cabin.position=_local(_ground);solids.append(cabin.get_rid())
	var mat:=MuseMaterialFactory.mat("lift_floor",Color(0.22,0.27,0.29),0.58,0.25)
	_cabin_piece(Vector3(3.3,0.17,3.1),Vector3(0,-0.085,0),mat,true)
	_cabin_piece(Vector3(3.3,0.18,3.1),Vector3(0,2.78,0),_steel(),true)
	plates=StaticBody3D.new();plates.name="Plates";plates.collision_layer=CameraRig.SCREENS;plates.collision_mask=0;cabin.add_child(plates)
	_shape(plates,Vector3(3.3,0.17,3.1),Vector3(0,-0.085,0));_shape(plates,Vector3(3.3,0.18,3.1),Vector3(0,2.78,0))
	var glass:=_glass()
	for side in [-1.0,1.0]:
		_cabin_piece(Vector3(0.12,2.55,3.06),Vector3(side*1.59,1.30,0),glass,true)
		for y in [0.32,2.5]:_cabin_piece(Vector3(0.15,0.13,3.05),Vector3(side*1.59,y,0),_steel(),false)
		for z in [-1.48,1.48]:_cabin_piece(Vector3(0.16,2.7,0.15),Vector3(side*1.59,1.35,z),_steel(),false)
		# Front and rear doors allow street-side entry and roof-side exit.
		for sign_ in [-1,1]:
			var p:=Node3D.new();p.position=Vector3(side*0.61,1.30,sign_*1.5);cabin.add_child(p)
			_box(p,Vector3(1.20,2.56,0.08),Vector3.ZERO,glass)
			_box(p,Vector3(0.08,2.58,0.12),Vector3(side*-0.56,0,0),_steel())
			_box(p,Vector3(1.2,0.14,0.12),Vector3(0,1.20,0),_steel())
			_one(p,"door %d"%int(side))
			var key:="%d:%d"%[sign_,int(side)];_doors[key]=p
			_slide[key]=_shape(cabin,Vector3(1.52,2.55,0.13),Vector3(side*0.78,1.30,sign_*1.5))
			_shape(cabin,Vector3(0.40,2.55,0.13),Vector3(side*1.03,1.30,sign_*1.5))		# where the open leaf is
	for z in [-1.48,1.48]:
		for x in [-1.41,1.41]:_cabin_piece(Vector3(0.38,2.55,0.12),Vector3(x,1.3,z),_steel(),true)
	var ceil:=MuseMaterialFactory.mat("lift_light",Color(0.84,0.93,0.84),0.34,0.0,0.9)
	_box(cabin,Vector3(1.1,0.035,1.4),Vector3(0,2.66,0),ceil)
	_one(cabin,"cabin")
	# A small screen under the ceiling over each of the two doors, so that one is in view whichever way one looks.
	for way in [1.0,-1.0]:
		var screen:=Signs.board("cabin",false,0.05);screen.transform=Transform3D(Basis(Vector3.UP,0.0 if way>0.0 else PI),Vector3(0,2.565,-1.32*way));screen.set_meta("held","ceiling");cabin.add_child(screen);_inside.append(screen)

## The boxes on a node become one mesh with a surface for each material. A cabin was twenty-seven drawings, all of them once more for its shadow, wherever one stood in the city.
static func _one(parent:Node3D,key:String)->void:
	var by:={}
	for q in parent.get_children():
		if not (q is MeshInstance3D and q.mesh is BoxMesh):continue
		var m:Material=q.mesh.material
		if not by.has(m):by[m]=SurfaceTool.new();by[m].begin(Mesh.PRIMITIVE_TRIANGLES)
		by[m].append_from(q.mesh,0,q.transform);q.free()
	if not _made.has(key):
		var mesh:=ArrayMesh.new()
		for m:Material in by:by[m].commit(mesh);mesh.surface_set_material(mesh.get_surface_count()-1,m)
		_made[key]=mesh
	var g:=MeshInstance3D.new();g.mesh=_made[key];parent.add_child(g)

func _cabin_piece(size:Vector3,at:Vector3,mat:Material,solid:bool)->void:
	_box(cabin,size,at,mat)
	if solid:_shape(cabin,size,at)

func _build_walkway(edge:float,steep:bool)->void:
	# Street landing plate, flush with the cabin's floor.
	_body_box(self,Vector3(3.3,0.14,2.1),_local(_ground)+Vector3(0,-0.07,2.55),_steel())
	# Actual roof-side walkway with collision and railings, over the parapet.
	var at:=_local(_top);var end:=maxf(3.4,_in(_ground-roof_pos).z-edge+0.1);var long:=end-1.5
	_body_box(self,Vector3(2.8,0.15,long),at+Vector3(0,-0.075,-1.5-long*0.5),MuseMaterialFactory.quay())
	for x in [-1.38,1.38]:_body_box(self,Vector3(0.12,0.85,long),at+Vector3(x,0.42,-1.5-long*0.5),_steel())
	# Then a ramp down to the existing roof, keeping the original destination accessible rather than spawning in a parapet.
	var run:=1.35 if steep else 2.2;var drop:=OVER-SLAB
	var holder:=Node3D.new();holder.position=at+Vector3(0,-drop*0.5,-end-run*0.5);holder.rotation.x=-atan2(drop,run);add_child(holder)
	var slope:=Vector2(run,drop).length()
	_body_box(holder,Vector3(2.5,0.14,slope+0.14),Vector3(0,-0.07,0),MuseMaterialFactory.quay())
	if not steep:
		for x in [-1.22,1.22]:_body_box(holder,Vector3(0.09,0.55,slope),Vector3(x,0.28,0),_steel())

func _mark()->void:
	add_to_group("usable")
	var out:=-1.0 if roof_end else 1.0;var at:=_local(controller._top if roof_end else controller._ground)
	var dark:=MuseMaterialFactory.mat("lift_panel",Color(0.07,0.16,0.2),0.42)
	_box(self,Vector3(3.3,0.70,0.12),at+Vector3(0,GATE_HIGH+0.37,out*1.90),dark)
	_panel=Signs.board("lift",false,0.03);_panel.position=at+Vector3(0,GATE_HIGH+0.37,out*1.973);_panel.rotation.y=PI if roof_end else 0.0;_panel.set_meta("held","wall");add_child(_panel)
	# The call button: on a post beside the street gate, and on the railing of the walkway.
	var post:=at+(Vector3(1.20,0,-2.20) if roof_end else Vector3(2.16,0,2.00))
	_body_box(self,Vector3(0.13,1.16,0.13),post+Vector3.UP*0.58,_steel())
	_box(self,Vector3(0.36,0.46,0.18),post+Vector3.UP*1.32,dark)
	_button=_box(self,Vector3(0.17,0.17,0.06),post+Vector3(0,1.30,out*0.11),null)
	_light(false)

func _light(on:bool)->void:
	_button.material_override=MuseMaterialFactory.mat("lift_called",Color(1.0,0.72,0.18),0.4,0.0,0.6) if on else MuseMaterialFactory.mat("lift_ready",Color(0.36,0.86,0.55),0.4,0.0,0.45)

func can_use(h:Human)->bool:
	if not is_instance_valid(h) or h.state!=Human.WALK or not h.is_on_floor():return false
	var lift:=controller
	if lift._within(h.global_position):return roof_end==lift.at_roof and lift.phase!=Phase.TRAVEL
	# Out in front of the gate, on the whole landing: not from beside or behind the shaft.
	var out:=_in(h.global_position-lobby_pos).z
	if (-out if roof_end else out)<1.2:return false
	return h.global_position.distance_to(lift._roof_exit if roof_end else lift._street_exit)<4.1
func use_text()->String:
	var lift:=controller
	if lift.at_roof==roof_end and lift.phase!=Phase.TRAVEL:
		if lift.phase==Phase.OPEN or lift.phase==Phase.OPENING:return "Ride down to the street" if roof_end else "Ride up to the roof"
		return "Open the lift"
	if lift.calls.has(roof_end) or (lift.phase==Phase.TRAVEL and lift.goal_roof==roof_end):return "Lift is coming"
	return "Call the lift"
func use(h:Human)->void:
	if is_instance_valid(h) and h.city_lift!=null:
		if h.city_lift==controller:controller._step_out(h)
	elif can_use(h):controller._request(h,roof_end)

## For somebody who is in it already: the button gets them out again as long as the doors are open.
func offer(h:Human,key:String)->Array:
	var e:Dictionary=_board.get(h,{})
	if phase==Phase.OPEN and not e.is_empty() and not e.exit:return [self,"%s  Step out · the lift leaves in a moment"%key]
	if phase==Phase.TRAVEL:return [null,"Riding %s · %d m to go"%["up to the roof" if goal_roof else "down to the street",ceili(absf((_top.y if goal_roof else _ground.y)-cabin.global_position.y))]]
	return [null,"Doors closing" if phase==Phase.CLOSING else "Doors opening"]

func _request(h:Human,from_roof:bool)->void:
	if from_roof!=at_roof or phase==Phase.TRAVEL or phase==Phase.CLOSED or phase==Phase.CLOSING:
		if not calls.has(from_roof):calls.append(from_roof)
		_status()
	elif _take(h):
		# A moment for the other player, if there is one about.
		var mate:=Human.all.any(func(o:Human)->bool:return o!=h and o.city_lift==null and o.global_position.distance_to(_landing(at_roof))<14.0)
		_timer=2.4 if mate else 0.8;ride_requested.emit(h.player,not at_roof)
		_status()

func _landing(roof:bool)->Vector3:return _roof_exit if roof else _street_exit
## Through the middle of the door, on the side that is open.
func _door(x:float,z:float,roof:bool)->Vector3:return (_top if roof else _ground)+_way(Vector3(clampf(x,-0.45,0.45),0.04,-z if roof else z))

## Somebody becomes a rider, and walks to a free place. False when they cannot: on a scooter, for example.
func _take(h:Human)->bool:
	if h.city_lift!=null or passengers.size()>=2 or not (h.state==Human.WALK or h.state==Human.FLOP):return false
	var seat:=-0.62
	for e:Dictionary in _board.values():
		if not e.exit and e.seat<0.0:seat=0.62
	var way:Array[Vector3]=[];var here:=_in(h.global_position-_ground);var x:=here.x;var out:=absf(here.z)
	if out>1.9:way.append(_door(x,2.1,at_roof))
	if out>1.2:way.append(_door(x,1.1,at_roof))
	way.append(cabin.global_position+_way(Vector3(seat,0.04,0)))
	_hold(h,{"seat":seat,"way":way,"exit":false,"to":not at_roof});h.last_safe=_landing(at_roof)
	return true

func _hold(h:Human,e:Dictionary)->void:
	h.tongue.stow();h.city_lift=self;h.state=Human.CITY_LIFT;h.collision_layer=0;h.collision_mask=0;h.aboard=null;h.velocity=Vector3.ZERO
	passengers.append(h);_board[h]=e

func _step_out(h:Human)->void:
	var e:Dictionary=_board.get(h,{})
	if e.is_empty() or e.exit or not (phase==Phase.OPEN or phase==Phase.OPENING):return
	var side:=signf(float(e.seat));e.exit=true;e.way=[_door(side*0.42,1.1,at_roof),_door(side*0.42,2.1,at_roof),(_top if at_roof else _ground)+_way(Vector3(side*0.6,0.04,-2.9 if at_roof else 2.9))]

## The second player joins while the first one rides: in the other place of the same cabin, or at the landing when the ride is over anyway.
func ride_along(h:Human)->void:
	var mate:=passengers.any(func(o:Human)->bool:return o!=h and not _board[o].exit)
	if not mate or passengers.size()>=2:h.put(_landing(at_roof)+Vector3.UP*0.1,yaw+(PI if at_roof else 0.0));return
	var e:Dictionary=_board[passengers[0]]
	h.put(cabin.global_position+_way(Vector3(-float(e.seat),0.04,0)),passengers[0].heading)
	_hold(h,{"seat":-float(e.seat),"way":[] as Array[Vector3],"exit":false,"to":e.to});h.last_safe=_landing(not e.to)

## In the cabin, or in its door while that is open.
func _within(p:Vector3)->bool:
	var d:=_in(p-cabin.global_position)
	if absf(d.x)>1.7 or d.y<-0.5 or d.y>2.5:return false
	var door:=2.08 if phase==Phase.OPENING or phase==Phase.OPEN or phase==Phase.CLOSING else 1.62
	return (-d.z<door and d.z<1.62) if at_roof else (d.z<door and -d.z<1.62)
func _standing()->Array[Human]:
	var out:Array[Human]=[]
	for h in Human.all:
		if h.city_lift==null and _within(h.global_position):out.append(h)
	return out

## Nobody can get into the shaft past the gates. Should somebody be in there all the same, above or below the cabin, they are shown out.
func _stray()->bool:
	var found:=false
	for h in Human.all:
		var d:=_in(h.global_position-_ground)
		if absf(d.x)>1.70 or absf(d.z)>1.62 or d.y<-1.0 or h.global_position.y>_top.y+3.0 or h.city_lift!=null or h.giant_locked or h.state not in [Human.WALK,Human.FLOP,Human.DRIVE,Human.MOUNT] or _within(h.global_position):continue
		var roof:=h.global_position.y>cabin.global_position.y;var out:=(_top if roof else _ground)+_way(Vector3(0,0.04,-2.9 if roof else 2.9));found=true
		if h.global_position.distance_to(out)>8.0 or not (h.state==Human.WALK or h.state==Human.FLOP) or passengers.size()>=2:h.put(out,yaw+(PI if roof else 0.0))
		else:_hold(h,{"seat":0.62,"way":[_door(d.x,2.1,roof),out] as Array[Vector3],"exit":true,"to":roof})
	return found

func _apply_doors()->void:
	for key in _doors:
		var parts:=String(key).split(":");var end:=int(parts[0]);var side:=float(parts[1])
		var open:float=_door_amount if (end<0)==at_roof else 0.0
		# The leaf folds up against its jamb, so an open door does not stick out of the cabin.
		var node:Node3D=_doors[key];var wide:=lerpf(1.0,0.32,open);node.scale.x=wide;node.position.x=side*(1.21-0.60*wide)
		_bar(_slide[key],open<0.6)
	for roof:bool in _gates:
		var open:float=_door_amount if roof==at_roof else 0.0
		for leaf:MeshInstance3D in _gates[roof].leaves:leaf.scale.x=lerpf(1.0,0.13,smoothstep(0.0,1.0,open))
		_bar(_gates[roof].shape,open<0.6)
func _bar(sh:CollisionShape3D,shut:bool)->void:
	if sh.disabled==shut:sh.set_deferred("disabled",not shut)

func _status()->void:
	if controller!=self:return
	var high:=roundi(cabin.global_position.y-_ground.y);var now:=high*256+int(phase)*16+int(at_roof)*8+int(goal_roof)*4+int(calls.has(true))*2+int(calls.has(false))
	if now==_shown:return
	_shown=now;var tall:=roundi(_top.y-_ground.y)
	for roof:bool in [false,true]:
		var end:=other if roof else self
		if end==null:continue
		var coming:=calls.has(roof) or (phase==Phase.TRAVEL and goal_roof==roof)
		var here:=at_roof==roof and phase!=Phase.TRAVEL
		var now_:Array=[["HERE",GREEN]] if here else [["COMING",AMBER],[str(absi((tall if roof else 0)-high)),AMBER],["m",AMBER,0.2]] if coming else [["GONE DOWN" if roof else "GONE UP",GREY]]
		Signs.say(end._panel,[[["LIFT",WHITE],["down" if roof else "up",AMBER if roof else GREEN,0.4],["STREET" if roof else "ROOF",WHITE,0.4]],now_]);end._light(coming)
	for screen in _inside:Signs.say(screen,[[["up" if goal_roof else "down",GREEN if goal_roof else AMBER],["ROOF" if goal_roof else "STREET",WHITE,0.4],[str(high),WHITE],["m",WHITE,0.2]]])

func _physics_process(dt:float)->void:
	if controller!=self or not is_instance_valid(cabin):return
	for h in passengers.duplicate():
		if not is_instance_valid(h) or h.city_lift!=self:passengers.erase(h);_board.erase(h)
	var near:=Human.all.any(func(h:Human)->bool:var d:=_in(h.global_position-_ground);return absf(d.x)<2.0 and absf(d.z)<2.2)
	if phase==Phase.CLOSED and not near and calls.is_empty() and passengers.is_empty():return
	var strayed:=near and _stray();var standing:Array[Human]=[]
	if near:standing=_standing()
	match phase:
		Phase.CLOSED:
			# Nobody is ever shut in: the doors open again by themselves.
			if not standing.is_empty() or (not calls.is_empty() and calls[0]==at_roof):phase=Phase.OPENING
			elif not calls.is_empty():goal_roof=calls[0];phase=Phase.TRAVEL;_speed=0.0
		Phase.OPENING:
			_door_amount=minf(1.0,_door_amount+dt*1.8);_apply_doors()
			if _door_amount>=1.0:
				phase=Phase.OPEN;_timer=WAIT if not calls.has(at_roof) else WAIT+2.0;_warned=false
				for h in passengers:
					if _board[h].to==at_roof:_step_out(h)
		Phase.OPEN:_wait(dt,standing)
		Phase.CLOSING:
			_door_amount=maxf(0.0,_door_amount-dt*1.8);_apply_doors()
			if not standing.is_empty() or calls.has(at_roof):phase=Phase.OPENING
			elif _door_amount<=0.0:
				if goal_roof==at_roof:phase=Phase.CLOSED
				else:phase=Phase.TRAVEL;_speed=0.0
		Phase.TRAVEL:
			if strayed or passengers.any(func(h:Human)->bool:return _board[h].exit):_speed=0.0
			else:_travel(dt)
	for h in passengers.duplicate():_carry(h,dt)
	_status()

func _wait(dt:float,standing:Array[Human])->void:
	calls.erase(at_roof);_timer-=dt
	if passengers.any(func(h:Human)->bool:return not (_board[h].way as Array).is_empty()):_timer=maxf(_timer,0.35)		# somebody is still on the way in or out
	var wanted:=calls.has(not at_roof) or passengers.any(func(h:Human)->bool:return not _board[h].exit)
	if not standing.is_empty():
		if not wanted:_timer=maxf(_timer,1.2);_warned=false
		elif not _warned:
			_warned=true;_timer=maxf(_timer,3.0)
			for h in standing:said.emit(h,"The lift is wanted %s. Stay in and ride along, or step out."%("down in the street" if at_roof else "up on the roof"))
	if _timer>0.0:return
	if wanted and not standing.is_empty():
		for h in standing:
			if not _take(h):_timer=4.0;said.emit(h,"Out of the lift with that, please. Somebody is waiting.")
	else:goal_roof=at_roof!=wanted;phase=Phase.CLOSING

func _travel(dt:float)->void:
	var target_y:float=_top.y if goal_roof else _ground.y
	var gap:=target_y-cabin.global_position.y
	var desired:=minf(MAX_SPEED,sqrt(2.0*ACCEL*absf(gap)))
	_speed=move_toward(_speed,desired,ACCEL*dt)
	var step:=minf(absf(gap),_speed*dt)
	cabin.global_position.y+=signf(gap)*step
	if absf(gap)<=0.025:
		cabin.global_position.y=target_y;_speed=0.0;at_roof=goal_roof;phase=Phase.OPENING;Sfx.play("pop",cabin.global_position,-6.0,1.5)

func _carry(h:Human,dt:float)->void:
	var e:Dictionary=_board[h];var way:Array=e.way;var was:=h.global_position;var face:=yaw+(0.0 if not e.to else PI)
	if way.is_empty():h.global_position=cabin.global_transform*Vector3(e.seat,0.04,0.0);h.velocity=Vector3.ZERO
	else:
		var step:=PACE*dt
		while step>0.0 and not way.is_empty():
			var d:Vector3=way[0]-h.global_position;var far:=d.length()
			if far<=step:h.global_position=way.pop_front();step-=far
			else:h.global_position+=d/far*step;step=0.0
		h.velocity=(h.global_position-was)/maxf(dt,0.001)
		if Vector2(h.velocity.x,h.velocity.z).length()>0.5:face=atan2(h.velocity.x,h.velocity.z)
	h.heading=lerp_angle(h.heading,face,1.0-exp(-dt*9.0));h.pull=Vector3.ZERO
	if e.exit and way.is_empty():var v:=h.velocity;detach(h);h.velocity=v;h.last_safe=h.global_position

func detach(h:Human)->void:
	passengers.erase(h);_board.erase(h)
	if is_instance_valid(h):
		h.city_lift=null;h.state=Human.WALK;h.collision_layer=2|8;h.collision_mask=1|4|16;h.velocity=Vector3.ZERO


## Nobody has called it and nobody is in it: then it may sleep while nobody is about (Slumber). What it is made of stays as solid as it was, and the box says where it is, from the street to the roof.
func idle()->bool:return phase==Phase.CLOSED and calls.is_empty() and passengers.is_empty()
func sleepy()->AABB:
	for b:CollisionObject3D in find_children("*","CollisionObject3D",true,false):b.disable_mode=CollisionObject3D.DISABLE_MODE_MAKE_STATIC if b is AnimatableBody3D else CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE
	if other:other.set_physics_process(false)
	return AABB(_ground,Vector3.ZERO).expand(_top).expand(_roof_exit).expand(_street_exit).grow(1.0)
