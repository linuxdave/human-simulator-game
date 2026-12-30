class_name MuseTraffic extends Node3D
## One lane goes round every block, and one the other way round outside them all (tools/city_dress/survey.py): they drive on the right, and no lane ever crosses another. That last one goes over the bridge to the old town and back as well (OverTheBridge).
## Whoever is near a player is a car with a body that looks and brakes for itself; the others only glide along their lane. How many there are does not change.
var cars: Array[MuseRoadCar]=[]
var lanes: Array[Lane]=[]
var kerb: MuseKerb
const ROAD_Y := MuseCityConfig.STREET_Y+0.01
const MANY := 70				# so many cars go round, each lane according to its length
const NOBODY := 200.0			# a lane shorter than this has one car at most
const NEAR := 70.0				# from here on a car drives with its body
const GONE := 130.0				# and from here on it has none at all, for nobody can touch it
const SHOWN := 275.0				# further off none of them is drawn
var _held := {}					# crossings with somebody on them -> until when
var _since := {}					# -> since when without a break
var _full := {}					# those over which many have gone one after the other: then it is the turn of the cars
var _now := 0.0
var _tick := 0
var _unseen := PackedByteArray()		# which of the cars nobody can see just now


## A way round, closed, and all who go there. No car overtakes another, so the order stays as it is until one of them leaves or comes back.
class Lane extends RefCounted:
	var points: PackedVector2Array
	var sums := PackedFloat32Array()		# from the start to the end of each piece
	var total := 0.0
	var stops := PackedFloat32Array()		# where the middle of a car is when it waits before a crossing
	var which := PackedInt32Array()		# and which crossing that is
	var cars: Array[MuseRoadCar]=[]
	var going: Array[MuseRoadCar]=[]		# those of them that nobody has taken, one behind the other
	var changed := true
	# Only the one that goes over the bridge:
	var high := PackedFloat32Array()		# how high the road is at each point,
	var pace := PackedFloat32Array()		# how much faster than in town one drives there,
	var gates: Array[Vector2]=[]			# where one waits for the drawbridge, there and back: at the line, and right before the leaves,
	var away := Vector2.ZERO				# and from where to where it is out of town
	func _init(p:PackedVector2Array,waits:Array=[])->void:
		points=p
		for i in p.size():total+=p[i].distance_to(p[(i+1)%p.size()]);sums.append(total)
		for q:Array in waits:stops.append(q[0]);which.append(int(q[1]))
	func at(d:float)->Vector2:
		d=fposmod(d,total);var i:=mini(sums.bsearch(d),points.size()-1);var from:=sums[i-1] if i>0 else 0.0
		return points[i].lerp(points[(i+1)%points.size()],(d-from)/maxf(sums[i]-from,0.001))
	func road(d:float)->Vector2:		# how high the road is there, and how fast one may go
		if high.is_empty():return Vector2(ROAD_Y,1.0)
		d=fposmod(d,total);var i:=mini(sums.bsearch(d),points.size()-1);var j:=(i+1)%points.size();var from:=sums[i-1] if i>0 else 0.0;var t:=(d-from)/maxf(sums[i]-from,0.001)
		return Vector2(lerpf(high[i],high[j],t),lerpf(pace[i],pace[j],t))
	func outside(d:float)->bool:return d>away.x and d<away.y
	func on_leaves(d:float)->bool:return gates.any(func(g:Vector2)->bool:return d>g.x-6.0 and d<g.y+40.0)
	func nearest(p:Vector3,d:float)->float:		# where along it that is, close to where it has been
		var best:=d;var least:=INF;for k in range(-80,81):var m:=at(d+k*0.5).distance_squared_to(Vector2(p.x,p.z));if m<least:least=m;best=d+k*0.5
		return fposmod(best,total)
	func stop_after(d:float)->Vector2:		# how far it is to the next crossing, and which one that is
		if stops.is_empty():return Vector2(INF,-1)
		var i:=stops.bsearch(d)
		return Vector2(stops[i]-d,which[i]) if i<stops.size() else Vector2(stops[0]+total-d,which[0])
	func measure()->void:
		if changed:
			changed=false;going=cars.filter(func(c:MuseRoadCar)->bool:return c.ai);going.sort_custom(func(a:MuseRoadCar,b:MuseRoadCar)->bool:return a.distance_along<b.distance_along)
		var n:=going.size()
		for i in n:going[i].ahead=INF if n<2 else fposmod(going[(i+1)%n].distance_along-going[i].distance_along,total)


## On the asphalt, and so far from its kerb. The bridge is a road as well.
static func on_road(p:Vector3,margin:=0.0)->bool:return MuseCityConfig.kerb(p)<=-margin and MuseCityConfig.in_bounds(p,margin) or MuseBridge.distance_to_path(p)<=MuseBridge.WIDTH*0.5-margin


## Which crossing this is, or -1: the stripes that are painted on the road (shaders/city_ground.gdshader), as they are numbered on the plan.
static var _stripes := {}			# 16 m of city -> the crossings near there: number, middle, along the road, half the road
static func crossing(p:Vector2,more:=0.0)->int:
	if _stripes.is_empty():
		var z:Array=MuseCityPlan.read().zebras
		for i in z.size():
			var at:=Vector2(z[i].at[0],z[i].at[1]);var yaw:float=z[i].yaw;var q:=[i,at,Vector2(cos(yaw),-sin(yaw)),float(z[i].half)];var c:=_cell(at)
			for x in range(-1,2):for y in range(-1,2):(_stripes.get_or_add(c+Vector2i(x,y),[]) as Array).append(q)
	for q:Array in _stripes.get(_cell(p),[]):
		var o:Vector2=p-q[1];var along:Vector2=q[2];if absf(o.dot(along))<STRIPES+more and absf(o.dot(Vector2(-along.y,along.x)))<q[3]+more:return q[0]
	return -1
const STRIPES := 1.55			# half as long as they are, along the road
static func _cell(p:Vector2)->Vector2i:return Vector2i(floori(p.x/16.0),floori(p.y/16.0))


func _ready()->void:
	var n:=0;var ways:Array=MuseCityPlan.read().lanes;var all:=0.0;var made:Array[Lane]=[]
	for q:Dictionary in ways:
		var p:=PackedVector2Array();for v:Array in q.line:p.append(Vector2(v[0],v[1]))
		var lane:=Lane.new(p,q.stops);made.append(lane);all+=lane.total
	for way in made:
		var some:=maxi(1,roundi(MANY*way.total/all)) if way.total>NOBODY else 1;var lane:=OverTheBridge.lay(way);if lane!=way:some+=OverTheBridge.MORE
		lanes.append(lane)
		for j in some:
			var car:=MuseRoadCar.new();car.cruise=7.0+float(j%3)*0.35;car.traffic=self
			car.setup(Vector3(0,ROAD_Y,0),0.0,MuseCars.pick(n+100,false),lane,float(j)/some+fposmod(n*0.37,0.4)/some);n+=1
			add_child(car);cars.append(car);lane.cars.append(car)
		lane.measure()
	kerb=MuseKerb.new();kerb.name="Kerb";kerb.traffic=self;add_child(kerb)


func _physics_process(dt:float)->void:
	_tick+=1;_now+=dt
	if _tick%12==0:_look_round()
	if _tick%4==0:for lane in lanes:lane.measure()
	for i in range(posmod(-_tick,4),cars.size(),4):		# every fourth tick it is their turn to think; behind everybody's back every twelfth will do, and then they also go on by so much
		var car:=cars[i];if not (car.far and car.ai):continue
		if _unseen[i]==0:car.glide(dt*4.0)
		elif (_tick+i)%12==0:car.glide(dt*12.0);car.roll_on(dt*12.0)

## Those far away that somebody can see go on with every picture.
func _process(dt:float)->void:
	for i in mini(_unseen.size(),cars.size()):if _unseen[i]==0 and cars[i].far and cars[i].ai:cars[i].roll_on(dt)


## Ten times a second: who is near whom, and who sees whom.
func _look_round()->void:
	var at:Array[Vector3]=[];for h in Human.all:at.append(h.global_position)
	var eyes:=_eyes();if _unseen.size()!=cars.size():_unseen.resize(cars.size())
	for i in cars.size():
		var car:=cars[i]
		var d:=INF;var p:=car.global_position;for q in at:d=minf(d,q.distance_squared_to(p))
		car.bare=car.far and car.ai and d>GONE*GONE;_unseen[i]=int(car.far and not _sees(eyes,p))
		var reach:=d<196.0
		if car.lane and reach!=car.is_in_group("usable"):
			if reach:car.add_to_group("usable")
			else:car.remove_from_group("usable")
		if not car.ai:car.far=false;continue
		var far:=d>(NEAR+10.0)*(NEAR+10.0) if not car.far else d>NEAR*NEAR
		if far!=car.far:car.far=far;car.set_physics_process(not far)
	for h in Human.all:		# a player on foot on the stripes: everybody waits
		if h.state!=Human.WALK or absf(h.global_position.y-ROAD_Y)>1.5:continue
		var c:=crossing(Vector2(h.global_position.x,h.global_position.z),0.6);if c>=0:hold(c)

## All the eyes there are: where, which way, and how narrow what they see is (the cosine to its corners, and a good bit more in case they turn).
func _eyes()->Array:
	var out:=[];var cams:Array[Camera3D]=[];var first:=get_viewport().get_camera_3d();if first:cams.append(first)
	for h in Human.all:if h.camera and h.camera.cam and not cams.has(h.camera.cam):cams.append(h.camera.cam)
	for c in cams:out.append([c.global_position,-c.global_basis.z.normalized(),cos(minf(acos(clampf(-c.project_local_ray_normal(Vector2.ZERO).z,-1.0,1.0))+0.5,PI))])
	return out
func _sees(eyes:Array,p:Vector3)->bool:
	if eyes.is_empty():return true
	for e:Array in eyes:var to:Vector3=p-e[0];var l:=to.length();if l<SHOWN and to.dot(e[1])>l*float(e[2]):return true
	return false

func hold(which:int,secs:=0.5)->void:
	if not held(which):_since[which]=_now
	_held[which]=_now+secs
func held(which:int)->bool:return _held.get(which,-1.0)>_now

## May somebody at the kerb stop the cars? Not when others have done so for a while: first the cars go on for a few seconds.
func ask(which:int)->bool:
	if held(which):
		if _now-float(_since.get(which,_now))>6.0:_full[which]=true
	elif _full.has(which) and _now-float(_held[which])>5.0:_full.erase(which)
	return not _full.has(which)

## Somebody on foot wants to go: no car is on the stripes, and none so near that it could not stop any more.
var _passes := {}				# crossing -> [lane, where it waits]
func may_cross(which:int)->bool:
	if _passes.is_empty():
		for lane in lanes:for i in lane.which.size():(_passes.get_or_add(lane.which[i],[]) as Array).append([lane,lane.stops[i]])
	for q:Array in _passes.get(which,[]):
		var lane:Lane=q[0]
		for car in lane.going:
			var d:=fposmod(q[1]-car.distance_along,lane.total)
			if d>lane.total-8.6 or (car.speed>0.6 and d<car.speed*car.speed/7.0+1.2):return false
	var z:Dictionary=MuseCityPlan.read().zebras[which];var at:=Vector3(z.at[0],ROAD_Y,z.at[1])
	for car in cars:if car.driver and absf(car.speed)>1.5 and car.global_position.distance_to(at)<10.0+absf(car.speed):return false
	return true
