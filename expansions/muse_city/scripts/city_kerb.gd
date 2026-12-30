class_name MuseKerb extends Node3D
## The cars that stand along the streets, in the spaces that are painted there. Each is one picture and two boxes, and costs nothing while it stands.
## Whoever gets in gets a real car in its place (MuseRoadCar), and when that one is back in its space, empty, it is a parked one again.
const MOST := 6					# so many may be away from their spaces at a time
const FULL := 0.70				# how many of the spaces are taken
var traffic: MuseTraffic
var spaces: Array[Space]=[]
var _cells := {}				# 20 m of city -> numbers of spaces
var _handles: Array[Handle]=[]
var _tick := 0

class Space extends RefCounted:
	var at: Transform3D
	var kind: Array
	var shown: MeshInstance3D
	var body: StaticBody3D
	var owners := PackedInt32Array()
	var car: MuseRoadCar


## What a player is offered beside a parked car. There is one for each of them, and it goes along with them.
class Handle extends Node3D:
	var kerb: MuseKerb
	var player := 0
	var which := -1
	func can_use(h:Human)->bool:return h.player==player and which>=0 and kerb.spaces[which].car==null and h.state==Human.WALK and h.is_on_floor() and kerb.reach(which,h)<2.3
	func use_text()->String:return "Get in as driver"
	func use(h:Human)->void:
		if can_use(h):kerb.take(which).use(h)


## Where they are is on the plan: along the kerbs, on the right, with the nose the way that lane goes, and none near a crossing, a corner or a lift.
func _ready()->void:
	var dice:=RandomNumberGenerator.new();dice.seed=20261227;var n:=0;var shapes:={};var bodies:={}
	for q:Array in MuseCityPlan.read().spaces:
		n+=1;if dice.randf()>FULL:continue
		var t:=Transform3D(Basis(Vector3.UP,float(q[2])-PI*0.5),Vector3(q[0],MuseTraffic.ROAD_Y,q[1]));var lot:=Vector2i(floori(q[0]/40.0),floori(q[1]/40.0))
		if not bodies.has(lot):var b:=StaticBody3D.new();b.name="Parked%d_%d"%[lot.x,lot.y];b.position=Vector3(lot.x*40.0+20.0,MuseTraffic.ROAD_Y,lot.y*40.0+20.0);b.collision_layer=1|4;b.collision_mask=0;add_child(b);bodies[lot]=b
		var body:StaticBody3D=bodies[lot];var s:=Space.new();s.kind=MuseCars.pick(n*3+1);s.body=body;s.at=Transform3D(t.basis,t.origin+t.basis*Vector3(dice.randf_range(-0.05,0.05),0,dice.randf_range(-0.25,0.25)));var make:int=s.kind[0];var i:=spaces.size()
		s.shown=MeshInstance3D.new();s.shown.mesh=MuseCars.made(make,s.kind[3]).still;s.shown.transform=s.at;s.shown.visibility_range_end=170.0;s.shown.visibility_range_end_margin=10.0;s.shown.set_instance_shader_parameter("paint",s.kind[1]);s.shown.set_instance_shader_parameter("roof",s.kind[2]);add_child(s.shown)
		if not shapes.has(make):shapes[make]=MuseCars.boxes(make).map(func(v:Array)->BoxShape3D:var b:=BoxShape3D.new();b.size=v[1];return b)
		for k in 2:
			var o:=body.create_shape_owner(body);body.shape_owner_set_transform(o,Transform3D(s.at.basis,s.at.origin-body.position)*Transform3D(Basis(),MuseCars.boxes(make)[k][0]));body.shape_owner_add_shape(o,shapes[make][k]);s.owners.append(o)
		spaces.append(s);var cell:=_cell(s.at.origin);if not _cells.has(cell):_cells[cell]=PackedInt32Array()
		_cells[cell].append(i)
	for p in 2:var h:=Handle.new();h.name="Handle%d"%p;h.kerb=self;h.player=p;add_child(h);_handles.append(h)


static func _cell(p:Vector3)->Vector2i:return Vector2i(floori(p.x/20.0),floori(p.z/20.0))
## From a player to the nearer front door.
func reach(i:int,h:Human)->float:return minf(h.global_position.distance_to(spaces[i].at*Vector3(-1.55,0.10,0.18)),h.global_position.distance_to(spaces[i].at*Vector3(1.55,0.10,0.18)))

func _physics_process(_dt:float)->void:
	_tick+=1;if _tick%6!=0:return
	for h in Human.all:
		if h.player>1:continue
		var it:=_handles[h.player];var best:=-1;var d:=6.0
		if h.state==Human.WALK and MuseCityConfig.in_bounds(h.global_position,0.0):
			var c:=_cell(h.global_position)
			for x in range(-1,2):for z in range(-1,2):for i in _cells.get(c+Vector2i(x,z),PackedInt32Array()):
				var m:=spaces[i].at.origin.distance_to(h.global_position);if m<d and spaces[i].car==null:d=m;best=i
		if best==it.which:continue
		it.which=best
		if best>=0:it.global_position=spaces[best].at.origin
		if (best>=0)!=it.is_in_group("usable"):
			if best>=0:it.add_to_group("usable")
			else:it.remove_from_group("usable")


## A real car in the place of the parked one.
func take(i:int)->MuseRoadCar:
	var s:=spaces[i];if s.car:return s.car
	_make_room();var car:=MuseRoadCar.new();car.place=i;car.aside=_aside(s.at);car.traffic=traffic;car.setup(s.at.origin+Vector3.UP*0.04,s.at.basis.get_euler().y,s.kind);s.car=car;_show(s,false)
	traffic.add_child(car);traffic.cars.append(car);var city:=traffic.get_parent() as MuseCityAdapter;if city:car.said.connect(city.say)
	return car

## How far to the left of a space its lane runs. In a street that no lane goes through: as far as one would drive there.
func _aside(at:Transform3D)->float:
	var best:=INF;var here:=Vector2(at.origin.x,at.origin.z)
	for lane in traffic.lanes:
		for i in lane.points.size():
			var a:=lane.points[i];if a.distance_squared_to(here)>900.0:continue
			best=minf(best,Geometry2D.get_closest_point_to_segment(here,a,lane.points[(i+1)%lane.points.size()]).distance_to(here))
	return best if best>1.8 and best<4.6 else 2.65

## Somebody has driven into a parked one: that is a real car from now on, with a real dent. shape: which of the shapes of that body it was.
func struck(body:StaticBody3D,shape:int)->MuseRoadCar:
	if body==null or shape<0 or shape>=PhysicsServer3D.body_get_shape_count(body.get_rid()):return null
	var o:=body.shape_find_owner(shape);for i in spaces.size():if spaces[i].body==body and spaces[i].owners.has(o) and spaces[i].car==null:return take(i)
	return null
## Something has burst there. The ones that stand right beside it get their share, no more than three of them, and none of them bursts from that.
func near_burst(at:Vector3,by:Human)->void:
	var c:=_cell(at);var n:=0
	for x in range(-1,2):for z in range(-1,2):for i in _cells.get(c+Vector2i(x,z),PackedInt32Array()):
		var off:=spaces[i].at.origin+Vector3.UP*0.5-at;if n>=3 or off.length()>5.6 or spaces[i].car!=null:continue
		n+=1;take(i).hurt(0.30*(1.0-off.length()/8.0),spaces[i].at.origin-off.normalized()*1.2+Vector3.UP*0.5,off.normalized(),by)

## It stands in its space again and nobody sits in it.
func back(car:MuseRoadCar)->void:
	var s:=spaces[car.place];if s.car!=car:return
	s.car=null;_show(s,true);traffic.cars.erase(car);car.queue_free()

func _show(s:Space,on:bool)->void:
	s.shown.visible=on;for o in s.owners:s.body.shape_owner_set_disabled(o,not on)

## Whoever has been standing about the longest goes home when there are too many.
func _make_room()->void:
	var out:=spaces.filter(func(s:Space)->bool:return s.car!=null and s.car._users().is_empty())
	if out.size()<MOST:return
	out.sort_custom(func(a:Space,b:Space)->bool:return a.car._idle>b.car._idle)
	for look:bool in [true,false]:for s:Space in out:		# best one that nobody sees
		if not s.car._near_any(12.0) and not (look and s.car._seen()):var car:=s.car;car._recover(true);back(car);return
