extends Node
const Town:=preload("res://tests/city_v24/town.gd")
var main:Main
var total:=0
var bad:=0
func check(ok:bool,label:String)->void:
	total+=1;print("CITY_QUALITY ","PASS " if ok else "FAIL ",label)
	if not ok:bad+=1
func ticks(n:int)->void:
	for i in n:await get_tree().physics_frame
func until(fn:Callable,n:int)->bool:
	for i in n:
		if fn.call():return true
		await get_tree().physics_frame
	return false
func near(h:Human,c:MuseRoadCar)->void:
	h.put(c._door_pos(h)+Vector3.UP*0.35);h.puppet={"move":Vector3.ZERO};await until(func()->bool:return h.is_on_floor(),100)
func walk_to(h:Human,target:Vector3,n:int)->bool:
	for i in n:
		var d:=target-h.global_position;d.y=0
		if d.length()<1.0:
			h.puppet={"move":Vector3.ZERO}
			return h.is_on_floor()
		h.puppet={"move":d.normalized()}
		await get_tree().physics_frame
	h.puppet={"move":Vector3.ZERO}
	return false
func lift_near(h:Human,e:MuseElevator,roof:bool)->void:
	h.put((e._roof_exit if roof else e._street_exit)+Vector3.UP*0.2);h.puppet={"move":Vector3.ZERO};await until(func()->bool:return h.is_on_floor(),120)
func board(h:Human,e:MuseElevator,roof:bool)->bool:
	var end:=e.other if roof else e
	end.use(h)
	if h.city_lift==null:
		var opened:=await until(func()->bool:return e.at_roof==roof and e.phase==MuseElevator.Phase.OPEN,4000)
		if not opened:return false
		end.use(h)
	return h.city_lift==e
func _ready()->void:
	if not OS.get_cmdline_user_args().has("--test-save"):get_tree().quit(2);return
	Save.state=Save.fresh();Save.state.settings.mood="morning";Save.state.settings.snow="off";Save.state.settings.giant_ocean="asleep";Save.state.settings.giant_forest="asleep"
	main=(load("res://scenes/main.tscn") as PackedScene).instantiate();add_child(main)
	while not main.ready_to_play:await get_tree().process_frame
	main.play();await ticks(60)
	var city:=main.muse_city;var p1:=main.human
	var traffic:=city.traffic.cars.filter(func(c:MuseRoadCar)->bool:return c.ai)
	var kerb:=city.traffic.kerb;var plan:=Town.plan();var heart:=Town.heart()
	check(traffic.size()>=MuseTraffic.MANY-8 and traffic.size()<=MuseTraffic.MANY+8 and kerb.spaces.size()>plan.spaces.size()*0.6,"%d cars in %d lanes, and %d in the spaces at the kerbs"%[traffic.size(),city.traffic.lanes.size(),kerb.spaces.size()])
	var old:Dictionary={};var moved:Dictionary={};var lane_ok:=true;var gap_ok:=true;var any_hit:=false
	for c:MuseRoadCar in traffic:old[c]=c.global_position;moved[c]=0.0
	for i in 26400:
		await get_tree().physics_frame
		if i%20!=0:continue
		for car:MuseRoadCar in traffic:
			lane_ok=lane_ok and MuseTraffic.on_road(car.global_position,1.05)
			for x in [-0.92,0.92]:
				for z in [-2.1,2.1]:
					lane_ok=lane_ok and MuseTraffic.on_road(car.global_transform*Vector3(x,0,z),0.03)
			moved[car]+=car.global_position.distance_to(old[car]);old[car]=car.global_position
			for c:MuseRoadCar in traffic:
				if c!=car and c.global_position.distance_to(car.global_position)<2.5:gap_ok=false
	check(lane_ok,"220s sampled all traffic on actual generated road pavement with curb clearance")
	check(gap_ok,"traffic separation maintained in all the lanes")
	# Round nearly all of its lane; the way round the whole island is a mile, and there it is enough to have come as far as the others.
	var short:=traffic.filter(func(c:MuseRoadCar)->bool:return moved[c]<minf(c.route_total*0.97,900.0))
	check(short.is_empty(),"every AI car completes its loop, or 900 m of a long one, over all crossings (%s)"%str(short.map(func(c:MuseRoadCar)->Array:return [roundi(c.route_total),roundi(moved[c])])))
	print("CITY_TRAFFIC_DISTANCES ",moved.values().map(func(x:float)->int:return roundi(x)))
	# From spaces all over the town a car that is taken drives forward out of its space and into the lane beside it. Use physical car input and collision, not teleport.
	var bay_ok:=true
	for i in 10:
		var car:MuseRoadCar=kerb.take(i*kerb.spaces.size()/10);var s:=kerb.spaces[car.place]
		await near(p1,car);main._find_use();main.use(p1);await ticks(75)
		if p1.city_car!=car:bay_ok=false;print("BAD_SPACE ",s.at.origin," nobody can get in");break
		p1.puppet={"drive":Vector2(0,-1)}
		var reached:=await until(func()->bool:return MuseTraffic.on_road(car.global_position,1.0) and car.global_position.distance_to(s.at.origin)>7.0,1800)
		p1.puppet={"drive":Vector2.ZERO,"flop":1};await ticks(75)
		if not reached:print("BAD_SPACE ",s.at.origin," at ",car.global_position)
		bay_ok=bay_ok and reached
		p1.put(Main.START_AT+Vector3.UP*0.3);car._recover(true);await ticks(4);if is_instance_valid(car):kerb.back(car)
	check(bay_ok,"cars from ten spaces all over the town come out into the traffic road")
	# P1 and P2 drive separately in actual host use system.
	var street:Transform3D=Town.straights(66.0)[0];var car1:=Town.from_kerb(kerb,street.origin);var car2:=Town.from_kerb(kerb,heart+Vector3(0,0,60))
	await near(p1,car1);main._find_use();check(main._usable.get(0)==car1,"P1 actual nearby use prompt points to car")
	main.use(p1);await ticks(45);check(p1.city_car==car1 and car1.driver==p1 and p1.state==Human.CITY_CAR,"P1 real car boarded")
	if not is_instance_valid(car2):car2=Town.from_kerb(kerb,heart+Vector3(0,0,60))		# one that nobody gets into is a parked one again after three seconds
	main.duo.start();var p2:=main.duo.guest;await near(p2,car2);main._find_use();check(main._usable.get(1)==car2,"P2 actual nearby use prompt")
	main.use(p2);await ticks(45);check(p2.city_car==car2 and car2.driver==p2,"P2 independently boarded")
	main.ui.toast("old walk lesson","help",30.0);main.ui.toast2("old P2 walk lesson",30.0,true)
	await ticks(8)
	check(not main.ui.toasts.get_children().any(func(n:Control)->bool:return n.get_meta("walk_tutorial",false) and n.visible) and not main.ui.toasts2.get_children().any(func(n:Control)->bool:return n.get_meta("walk_tutorial",false) and n.visible),"irrelevant walking tutorial hidden for both occupied players")
	check("WASD drive" in main._offer(p1)[1] and "Arrows drive" in main._offer(p2)[1],"truthful keyboard hints respect player ownership")
	Controls.pretend=[0,1];Controls.share(true)
	var je:=InputEventJoypadButton.new();je.device=1;je.button_index=JOY_BUTTON_X;je.pressed=true;Controls._input(je)
	check("Left stick drive" in main._offer(p2)[1] and "B brake" in main._offer(p2)[1],"actual controller hints use assigned stick and brake")
	Controls.pretend=[];Controls.share(true)
	var a:=car1.global_position;var b:=car2.global_position
	# Use the actual gameplay InputMap actions (keyboard and controller both
	# map here); two players' action names are independent.
	p1.puppet={};p2.puppet={}
	Input.action_press(p1.act("forward"));Input.action_press(p2.act("forward"))
	await ticks(150)
	for i in 1800:		# whoever pulls out of a space at the kerb waits until the others have gone by
		if car1.global_position.distance_to(a)>4.0 and car2.global_position.distance_to(b)>4.0:break
		await get_tree().physics_frame
	Input.action_release(p1.act("forward"));Input.action_release(p2.act("forward"))
	check(car1.global_position.distance_to(a)>4.0 and car2.global_position.distance_to(b)>4.0,"both cars move independently under player throttle")
	check(p1.global_position.distance_to(car1.global_position)<1.2 and p2.global_position.distance_to(car2.global_position)<1.2,"players continuously follow their respective cars")
	var before_yaw:=car1.rotation.y
	p1.puppet={"drive":Vector2(0.8,-0.65)};await ticks(65);check(absf(wrapf(car1.rotation.y-before_yaw,-PI,PI))>0.15,"steering changes physical vehicle heading")
	p1.puppet={"drive":Vector2.ZERO,"flop":1};p2.puppet={"drive":Vector2.ZERO,"flop":1}
	await until(func()->bool:return absf(car1.speed)<1.0 and absf(car2.speed)<1.0,180)
	check(absf(car1.speed)<1.0 and absf(car2.speed)<1.0,"brake stops both cars")
	main._find_use();main.use(p1);main.use(p2);await until(func()->bool:return p1.city_car==null and p2.city_car==null,180)
	check(p1.state==Human.WALK and p2.state==Human.WALK and p1.collision_layer==(2|8) and p2.collision_layer==(2|8),"safe exits restore both player collision")
	# Stopped autonomous traffic is interactable and physically yields.
	var ai_car:MuseRoadCar=traffic[0]
	var approach:=ai_car.global_position+ai_car._front()*3.6
	p1.put(approach+Vector3.UP*0.15);p1.puppet={"move":Vector3.ZERO}
	check(await until(func()->bool:return ai_car.speed<0.1,180),"AI stops for nearby walking human")
	await near(p1,ai_car);main._find_use();check(main._usable.get(0)==ai_car,"stopped traffic can be used")
	main.use(p1);await ticks(80);check(p1.city_car==ai_car and not ai_car.ai,"AI traffic becomes real player car")
	p1.put(heart+Vector3(14,0,13));check(ai_car.driver==null and p1.city_car==null and p1.rig.visible,"relocation detaches car and restores visible human")
	# Explicit real collision against a solid temporary test-world obstacle.
	Town.hush(city.traffic);var car3:=Town.from_kerb(kerb,street.origin);await near(p1,car3);main._find_use();main.use(p1);await ticks(75)
	var from:=street*Vector3(0,0.09,-2.0);car3.global_transform=Transform3D(street.basis,from);car3._parked=false;car3.reset_physics_interpolation()
	var wall:=MuseMeshFactory.solid_box(main.world,Vector3(5.0,2.1,0.6),street*Vector3(0,1.06,-14.0),MuseMaterialFactory.quay());wall.global_transform=Transform3D(street.basis,street*Vector3(0,1.06,-14.0))
	p1.puppet={"drive":Vector2(0,-1)};await ticks(300)
	check((car3.global_position-from).dot(-street.basis.z)<10.0 and (car3.global_position-from).dot(-street.basis.z)>5.0 and absf(car3.speed)<1.0,"real collision stops car at wall without penetration")
	p1.put(heart+Vector3(14,0,13));car3._recover(false);wall.queue_free()
	check(car3.global_position.distance_to(car3.home.origin)<0.08 and car3.driver==null,"recovery returns empty car to its space");Town.hush(city.traffic,false)
	# Actual two separate lifts, no instantaneous travel.
	var e1:=city.gen.elevators[0];var e2:=city.gen.elevators[1]
	await lift_near(p1,e1,false);await lift_near(p2,e2,false)
	check(await board(p1,e1,false),"P1 actual lift call/board")
	check(await board(p2,e2,false),"P2 independent lift call/board")
	var y1:=e1.cabin.global_position.y;var y2:=e2.cabin.global_position.y
	var roof1:=e1._top.y;var roof2:=e2._top.y
	await ticks(45);check(e1.cabin.global_position.y<roof1-0.5 and e2.cabin.global_position.y<roof2-0.5,"no instant roof jump")
	var bad_motion:=false;var saw_motion:=false
	y1=e1.cabin.global_position.y;y2=e2.cabin.global_position.y
	for i in 4200:
		await get_tree().physics_frame
		var n1:=e1.cabin.global_position.y;var n2:=e2.cabin.global_position.y
		if absf(n1-y1)>0.005 or absf(n2-y2)>0.005:saw_motion=true
		if absf(n1-y1)>0.35 or absf(n2-y2)>0.35:bad_motion=true
		y1=n1;y2=n2
		if p1.city_lift==null and p2.city_lift==null and e1.at_roof and e2.at_roof:break
	check(saw_motion and not bad_motion,"continuous cabin travel observed, no discontinuity")
	check(p1.city_lift==null and p2.city_lift==null and e1.at_roof and e2.at_roof and absf(p1.global_position.y-roof1)<1.5 and absf(p2.global_position.y-roof2)<1.5,"both arrive at independent roof landings")
	await ticks(45);check(p1.is_on_floor() and p2.is_on_floor(),"both rooftop landings have solid collision")
	check(await walk_to(p1,e1.roof_pos,900),"actual walking route from cabin catwalk to existing roof")
	# First to where the ramp begins, as anybody would: near a corner the lift does not stand in the middle of its roof, and a straight line ends at the handrail.
	await walk_to(p1,e1.roof_pos+e1._way(Vector3(e1._in(e1._ground-e1.roof_pos).x,0,0)),900)
	check(await walk_to(p1,e1._roof_exit,900),"actual walking route back up roof access ramp")
	await lift_near(p1,e1,true);check(await board(p1,e1,true),"real roof call and reboard")
	check(await until(func()->bool:return p1.city_lift==null and not e1.at_roof,4000),"cabin descends to street")
	await ticks(45);check(p1.is_on_floor() and absf(p1.global_position.y-e1._ground.y)<0.8,"street platform safe exit")
	# Both players can actually board and ride the same cabin.
	await lift_near(p1,e1,false);await lift_near(p2,e1,false)
	check(await board(p1,e1,false) and await board(p2,e1,false),"two players board one physical cabin")
	check(e1.passengers.size()==2,"separate passenger slots")
	check(await until(func()->bool:return p1.city_lift==null and p2.city_lift==null and e1.at_roof,4000),"both safely ride shared cabin to roof")
	# Repositioning/rejoin does not strand passengers.
	await lift_near(p1,e1,true);await board(p1,e1,true)
	p1.put(heart+Vector3(14,0,13));check(p1.city_lift==null and not e1.passengers.has(p1),"rescue clears lift ownership")
	main.duo.stop()
	check(main.ui.minimaps.size()==2 and main.ui.minimaps[0].atlas!=null,"V19 minimap retained")
	print("CITY_QUALITY_RESULT %d/%d"%[total-bad,total])
	get_tree().quit(1 if bad else 0)
