class_name MuseTraffic extends Node3D
## Roads are generated at CENTER+60*i (north/south) and CENTER+50*i (east/west).
## Two separated right-hand loops follow those exact centerlines; corners round
## inside the junction instead of cutting the sidewalk. One goes round the city, the other past the plaza.
var cars: Array[MuseRoadCar]=[]
const LANE := 2.7
const RADIUS := 4.0
const ROAD_Y := MuseCityConfig.DECK_Y+0.32
static func lane_loop(x0:float,x1:float,z0:float,z1:float)->PackedVector2Array:
	var points:=PackedVector2Array()
	var lo:=Vector2(x0+LANE,z0+LANE);var hi:=Vector2(x1-LANE,z1-LANE)
	for corner in 4:
		var center:Vector2=[Vector2(hi.x-RADIUS,lo.y+RADIUS),Vector2(hi.x-RADIUS,hi.y-RADIUS),Vector2(lo.x+RADIUS,hi.y-RADIUS),Vector2(lo.x+RADIUS,lo.y+RADIUS)][corner]
		var a:float=-PI/2.0+corner*PI/2.0
		for j in 9:
			var t:=a+float(j)/8.0*PI/2.0
			points.append(center+Vector2(cos(t),sin(t))*RADIUS)
	return points
static func on_road(p:Vector3,margin:=0.0)->bool:
	var c:=MuseCityConfig.CENTER
	if not MuseCityConfig.in_bounds(p,margin):return false
	for i in range(-3,4):
		if absf(p.x-(c.x+i*60.0))<=7.0-margin and absf(p.z-c.z)<MuseCityConfig.SIZE.y/2.0-8.0-margin:return true
		if absf(p.z-(c.z+i*50.0))<=6.0-margin and absf(p.x-c.x)<MuseCityConfig.SIZE.x/2.0-8.0-margin:return true
	return false
func _ready()->void:
	var c:=MuseCityConfig.CENTER
	for i in 2:
		var r:int=[3,1][i]
		var path:=lane_loop(c.x-r*60.0,c.x+r*60.0,c.z-r*50.0,c.z+r*50.0)
		for j in 7:
			var car:=MuseRoadCar.new()
			car.cruise=7.0+float(j%3)*0.35
			car.setup(Vector3(c.x,ROAD_Y,c.z),0.0,float(j+i*7)/14.0,path,float(j)/7.0)
			add_child(car);cars.append(car)
	# Ten asphalt pullouts face the road, with actual collision and a gentle
	# rise from road to parking slab. Parked cars drive forward into the lane
	# rather than having to steer across a pedestrian plot.
	for j in 10:
		var x:=c.x-150.0+(j%5)*60.0
		var road_z:=c.z+(1.0 if j<5 else -1.0)*50.0
		# The walk-in Skyglass lobby occupies this first-row plot: use the next clear block.
		if j==4:road_z=c.z+100.0
		var z:=road_z+10.2
		var start_z:=road_z+5.4;var end_z:=road_z+13.6
		var start_y:=MuseCityConfig.DECK_Y+0.31;var end_y:=MuseCityConfig.DECK_Y+0.46
		var rise:=end_y-start_y;var run:=end_z-start_z
		var bay:=Node3D.new();bay.name="ParkingBay%d"%j;bay.position=Vector3(x,(start_y+end_y)*0.5,(start_z+end_z)*0.5);bay.rotation.x=-atan2(rise,run);add_child(bay)
		MuseMeshFactory.solid_box(bay,Vector3(4.65,0.22,sqrt(run*run+rise*rise)),Vector3(0,-0.11,0),MuseMaterialFactory.asphalt())
		var local_z:=z-(start_z+end_z)*0.5
		var stripe_mat:=MuseMaterialFactory.mat("parkstripe",Color(0.92,0.88,0.66),0.85)
		for dx in [-1.32,1.32]:
			var stripe:=MuseMeshFactory.box(Vector3(0.12,0.028,5.35),stripe_mat);stripe.position=Vector3(dx,0.022,local_z);bay.add_child(stripe)
		var back:=MuseMeshFactory.box(Vector3(2.64,0.028,0.12),stripe_mat);back.position=Vector3(0,0.022,local_z+2.66);bay.add_child(back)
		var car_y:=lerpf(start_y,end_y,(z-start_z)/run)+0.04
		var car:=MuseRoadCar.new();car.setup(Vector3(x,car_y,z),0.0,float(j)/10.0)
		add_child(car);cars.append(car)
