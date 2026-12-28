class_name MuseTraffic extends Node3D
## Roads are generated at CENTER+60*i (north/south) and CENTER+50*i (east/west).
## Six lanes go round the city, one inside the other: three circles, each in both directions. They drive on the right, and no lane ever crosses another.
## Whoever is near a player is a car with a body that looks and brakes for itself; the others only glide along their lane. How many there are does not change.
var cars: Array[MuseRoadCar]=[]
var lanes: Array[Lane]=[]
var kerb: MuseKerb
const LANE := 2.7
const RADIUS := 4.0
const WIDE := 8.0				# the bend on the outer side
const ROAD_Y := MuseCityConfig.DECK_Y+0.32
const BAY := 13.7				# a parked car stands so far from the middle of its block: behind the pavement, in front of the tower
const LANES := [[3,false,7],[1,false,7],[2,false,11],[3,true,13],[2,true,11],[1,true,7]]		# which circle, the other way round, how many cars
const NEAR := 70.0				# from here on a car drives with its body
var _held := {}					# crossings with somebody on them -> until when
var _since := {}					# -> since when without a break
var _full := {}					# those over which many have gone one after the other: then it is the turn of the cars
var _now := 0.0
var _tick := 0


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
	func _init(p:PackedVector2Array)->void:
		points=p
		for i in p.size():total+=p[i].distance_to(p[(i+1)%p.size()]);sums.append(total)
		var was:=MuseTraffic.crossing(at(-0.25))
		for i in int(total*4.0):
			var c:=MuseTraffic.crossing(at(i*0.25))
			if c>=0 and c!=was:stops.append(i*0.25-3.0);which.append(c)
			was=c
	func at(d:float)->Vector2:
		d=fposmod(d,total);var i:=mini(sums.bsearch(d),points.size()-1);var from:=sums[i-1] if i>0 else 0.0
		return points[i].lerp(points[(i+1)%points.size()],(d-from)/maxf(sums[i]-from,0.001))
	func stop_after(d:float)->Vector2:		# how far it is to the next crossing, and which one that is
		var i:=stops.bsearch(d)
		return Vector2(stops[i]-d,which[i]) if i<stops.size() else Vector2(stops[0]+total-d,which[0])
	func measure()->void:
		if changed:
			changed=false;going=cars.filter(func(c:MuseRoadCar)->bool:return c.ai);going.sort_custom(func(a:MuseRoadCar,b:MuseRoadCar)->bool:return a.distance_along<b.distance_along)
		var n:=going.size()
		for i in n:going[i].ahead=INF if n<2 else fposmod(going[(i+1)%n].distance_along-going[i].distance_along,total)


static func lane_loop(x0:float,x1:float,z0:float,z1:float,back:=false)->PackedVector2Array:
	var points:=PackedVector2Array();var out:=-LANE if back else LANE;var r:=WIDE if back else RADIUS
	var lo:=Vector2(x0+out,z0+out);var hi:=Vector2(x1-out,z1-out)
	for corner in 4:
		var center:Vector2=[Vector2(hi.x-r,lo.y+r),Vector2(hi.x-r,hi.y-r),Vector2(lo.x+r,hi.y-r),Vector2(lo.x+r,lo.y+r)][corner]
		var a:float=-PI/2.0+corner*PI/2.0
		for j in 9:
			var t:=a+float(j)/8.0*PI/2.0
			points.append(center+Vector2(cos(t),sin(t))*r)
	if back:points.reverse()
	return points
static func on_road(p:Vector3,margin:=0.0)->bool:
	var c:=MuseCityConfig.CENTER
	if not MuseCityConfig.in_bounds(p,margin):return false
	for i in range(-3,4):
		if absf(p.x-(c.x+i*60.0))<=7.0-margin and absf(p.z-c.z)<MuseCityConfig.SIZE.y/2.0-8.0-margin:return true
		if absf(p.z-(c.z+i*50.0))<=6.0-margin and absf(p.x-c.x)<MuseCityConfig.SIZE.x/2.0-8.0-margin:return true
	return false

## Which crossing this is, or -1: the stripes that are painted on the road (shaders/city_street.gdshader), four at every junction.
static func crossing(p:Vector2,more:=0.0)->int:
	var o:=p-Vector2(MuseCityConfig.CENTER.x,MuseCityConfig.CENTER.z);var i:=roundi(o.x/60.0);var j:=roundi(o.y/50.0)
	if absi(i)>3 or absi(j)>3:return -1
	var q:=o-Vector2(i*60.0,j*50.0);var arm:=-1
	if absf(q.x)<7.0+more and absf(q.y)>6.6-more and absf(q.y)<9.7+more:arm=0 if q.y<0.0 else 2
	elif absf(q.y)<6.0+more and absf(q.x)>7.6-more and absf(q.x)<10.7+more:arm=3 if q.x<0.0 else 1
	return -1 if arm<0 else ((i+3)*7+j+3)*4+arm


func _ready()->void:
	var c:=MuseCityConfig.CENTER;var n:=0
	for q:Array in LANES:
		var lane:=Lane.new(lane_loop(c.x-q[0]*60.0,c.x+q[0]*60.0,c.z-q[0]*50.0,c.z+q[0]*50.0,q[1]));lanes.append(lane)
		for j:int in q[2]:
			var car:=MuseRoadCar.new()
			car.cruise=7.0+float(j%3)*0.35;car.traffic=self
			car.setup(Vector3(c.x,ROAD_Y,c.z),0.0,MuseCars.pick(n+100,false),lane,float(j)/q[2]);n+=1
			add_child(car);cars.append(car);lane.cars.append(car)
		lane.measure()
	# Ten of them stand in a gap between the houses, behind the pavement, with the nose to the road.
	for j in 10:
		var x:=c.x-150.0+(j%5)*60.0
		var road_z:=c.z+(1.0 if j<5 else -1.0)*50.0
		# The walk-in Skyglass lobby occupies this first-row plot: use the next clear block.
		if j==4:road_z=c.z+100.0
		var car:=MuseRoadCar.new();car.traffic=self;car.setup(Vector3(x,MuseBlock.STREET+0.04,road_z+25.0-BAY),0.0,MuseCars.pick(j+40));add_child(car);cars.append(car)
	kerb=MuseKerb.new();kerb.name="Kerb";kerb.traffic=self;add_child(kerb)


func _physics_process(dt:float)->void:
	_tick+=1;_now+=dt
	if _tick%12==0:_look_round()
	if _tick%4==0:for lane in lanes:lane.measure()
	for i in cars.size():
		var car:=cars[i]
		if car.far and car.ai and (_tick+i)%4==0:car.glide(dt*4.0)


## Ten times a second: who is near whom.
func _look_round()->void:
	var at:Array[Vector3]=[];for h in Human.all:at.append(h.global_position)
	for car in cars:
		var d:=INF;var p:=car.global_position;for q in at:d=minf(d,q.distance_squared_to(p))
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
	var j:=which/4;var arm:=which%4;var c:=MuseCityConfig.CENTER;var at:=Vector3(c.x+(j/7-3)*60.0+[0.0,9.15,0.0,-9.15][arm],ROAD_Y,c.z+(j%7-3)*50.0+[-8.15,0.0,8.15,0.0][arm])
	for car in cars:if car.driver and absf(car.speed)>1.5 and car.global_position.distance_to(at)<10.0+absf(car.speed):return false
	return true
