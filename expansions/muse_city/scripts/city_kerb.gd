class_name MuseKerb extends Node3D
## The cars that stand along the streets, in the spaces that are painted there. Each is one picture and two boxes, and costs nothing while it stands.
## Whoever gets in gets a real car in its place (MuseRoadCar), and when that one is back in its space, empty, it is a parked one again.
const MOST := 6					# so many may be away from their spaces at a time
const FULL := 0.62				# how many of the spaces are taken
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


## Where the spaces are: in front of every side of a block, as they are painted (shaders/city_street.gdshader). They stand on the right, with the nose the way that lane goes.
## The plots along the quays have no street on their outer side.
static func painted(gx:int,gz:int)->Array[Transform3D]:
	var out:Array[Transform3D]=[];var x:=MuseCityPlan.HALF.x+1.06;var z:=MuseCityPlan.HALF.y+1.03
	for d:float in [-12.0,-6.0,6.0,12.0]:
		if gz<3:out.append(Transform3D(Basis(Vector3.UP,PI*0.5),Vector3(d,0,z)))
		if gz>MuseCityPlan.LOW:out.append(Transform3D(Basis(Vector3.UP,-PI*0.5),Vector3(d,0,-z)))
	for d:float in [-6.0,0.0,6.0]:
		if gx<3:out.append(Transform3D(Basis(Vector3.UP,PI),Vector3(x,0,d)))
		if gx>MuseCityPlan.LOW:out.append(Transform3D(Basis(),Vector3(-x,0,d)))
	return out


func _ready()->void:
	var dice:=RandomNumberGenerator.new();dice.seed=20261227;var c:=MuseCityConfig.CENTER;var n:=0;var shapes:={}
	var plots:Array[Vector2i]=[];for gx in range(-3,4):for gz in range(-3,4):plots.append(Vector2i(gx,gz))
	for i in range(MuseCityPlan.LOW,4):plots.append(Vector2i(MuseCityPlan.LOW,i))		# and those along the west and the north quay
	for i in range(MuseCityPlan.LOW+1,4):plots.append(Vector2i(i,MuseCityPlan.LOW))
	for plot in plots:
		var gx:=plot.x;var gz:=plot.y;var body:=StaticBody3D.new();body.name="Parked%d_%d"%[gx+3,gz+3];body.position=Vector3(c.x+gx*60.0+30.0,MuseTraffic.ROAD_Y,c.z+gz*50.0+25.0);body.collision_layer=1|4;body.collision_mask=0;add_child(body)
		for t in painted(gx,gz):
			n+=1;if dice.randf()>FULL:continue
			var s:=Space.new();s.kind=MuseCars.pick(n*3+1);s.body=body;s.at=Transform3D(t.basis,body.position+t.origin+t.basis*Vector3(dice.randf_range(-0.05,0.05),0,dice.randf_range(-0.25,0.25)));var make:int=s.kind[0];var i:=spaces.size()
			s.shown=MeshInstance3D.new();s.shown.mesh=MuseCars.made(make,s.kind[3]).still;s.shown.transform=s.at;s.shown.visibility_range_end=170.0;s.shown.visibility_range_end_margin=10.0;s.shown.set_instance_shader_parameter("paint",s.kind[1]);s.shown.set_instance_shader_parameter("roof",s.kind[2]);add_child(s.shown)
			if not shapes.has(make):shapes[make]=MuseCars.boxes(make).map(func(q:Array)->BoxShape3D:var b:=BoxShape3D.new();b.size=q[1];return b)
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
	_make_room();var car:=MuseRoadCar.new();car.place=i;car.traffic=traffic;car.setup(s.at.origin+Vector3.UP*0.04,s.at.basis.get_euler().y,s.kind);s.car=car;_show(s,false)
	traffic.add_child(car);traffic.cars.append(car);var city:=traffic.get_parent() as MuseCityAdapter;if city:car.said.connect(city.say)
	return car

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
	for s:Space in out:
		if not s.car._near_any(12.0):var car:=s.car;car._recover(true);back(car);return
