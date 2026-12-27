extends Node
var main: Main
var failures: Array[String] = []
var checks := 0
func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--test-save"): get_tree().quit(2); return
	Save.state=Save.fresh(); Save.state.settings.mood="morning"; Save.state.settings.snow="off"
	main=(load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	for i in 3000:
		if main.ready_to_play: break
		await get_tree().process_frame
	if not main.ready_to_play: check(false,"Main readiness"); finish();return
	main.play(); await ticks(30); await test_all();finish()
func ticks(n:int) -> void:
	for i in n: await get_tree().physics_frame
func check(v:bool,label:String) -> void:
	checks += 1
	print("PASS " if v else "FAIL ",label)
	if not v: failures.append(label)
func finish() -> void:
	print("CITY_INTEGRATION ",checks-failures.size(),"/",checks," ",failures)
	get_tree().quit(0 if failures.is_empty() else 1)
func move_to(h:Human,p:Vector3,n:int) -> bool:
	for i in n:
		var gap := p-h.global_position;gap.y=0
		if gap.length()<1.1:
			h.puppet={"move":Vector3.ZERO}
			return true
		h.puppet={"move":gap.normalized(),"run":1}
		await get_tree().physics_frame
	h.puppet={"move":Vector3.ZERO}
	print("movement stopped at ",h.global_position," target ",p)
	return false
func wait_until(fn:Callable,n:int) -> bool:
	for i in n:
		if fn.call(): return true
		await get_tree().physics_frame
	return false
func get_near(h:Human,heli:MuseHelicopter) -> void:
	h.put(heli.global_position+Vector3(2.3,0.5,0))
	h.puppet={"move":Vector3.ZERO}
	await wait_until(func()->bool:return h.is_on_floor(),120)
func use_craft(h:Human,heli:MuseHelicopter) -> bool:
	main._find_use()
	if main._usable.get(h.player)!=heli:
		print("offered ",main._usable.get(h.player)," distance ",h.global_position.distance_to(heli.global_position))
		return false
	main.use(h)
	return true
func test_all() -> void:
	var c := main.muse_city
	var p1 := main.human
	check(c.gen.stats.buildings>=45 and c.gen.helipads.size()>=6, "new city populated")
	check(c.helis.size()==3, "mainland starter and two city helicopters")
	check(main.world.districts.has("mooring") and main.world.districts.has("sweltering") and main.deep!=null, "existing island/monster retained")
	# Full bridge walk from real V17 promenade. Raycast solid at each ~2m, verify P1 can walk end-to-end.
	p1.put(MuseBridge.PATH[0]+Vector3.UP*0.4);p1.puppet={"move":Vector3.ZERO};await ticks(30)
	var walked:=true
	for wp:Vector3 in MuseBridge.PATH.slice(1):
		if not await move_to(p1,wp,2400): walked=false; break
		if p1.global_position.y<MuseCityConfig.SEA_LEVEL or p1.state!=Human.WALK: walked=false;break
	check(walked and MuseCityConfig.is_city_solid(p1.global_position.x,p1.global_position.z),"actual Human traverses bridge all the way")
	check(main.world.bed(Vector3(-520,3,-490))>=3.0 and main.deep.water(Vector3(-520,3,-490)).zone=="land","city bed and deep-safe mask")
	check(main.deep.water(Vector3(30,0,-180)).zone=="shallow","bridge corridor is safe water")
	# Separate helicopters in real split player state, both control independently
	var heli1:=c.helis[0]; var heli2:=c.helis[1]
	# inspect actual starter platform and spawn placement
	await get_near(p1,heli1); check(p1.is_on_floor() and p1.global_position.distance_to(heli1.global_position)<3.5,"starter platform reachable, safe boarding point")
	c.start_for(p1,"landing_school")
	check(use_craft(p1,heli1) and p1.helicopter==heli1 and p1.state==Human.HELICOPTER and p1.collision_layer==0,"P1 Main use boards real Human and changes state")
	main.duo.start(); var p2:=main.duo.guest; await get_near(p2,heli2)
	check(use_craft(p2,heli2) and p2.helicopter==heli2,"P2 independently boards city helicopter")
	var y1:=heli1.global_position.y;var y2:=heli2.global_position.y
	p1.puppet={"move":Vector3.ZERO,"jump":1};p2.puppet={"move":Vector3.ZERO,"jump":1}
	check(await wait_until(func()->bool:return heli1.global_position.y>y1+9.0 and heli2.global_position.y>y2+9.0,900),"both pilots ascend independently")
	check(p1.global_position.distance_to(heli1.global_position)<3.5 and p2.global_position.distance_to(heli2.global_position)<3.5 and p1.global_position.distance_to(p2.global_position)>100.0,"seats follow, Duo leash does not yank pilot")
	p1.puppet={"move":Vector3.ZERO,"flop":1};p2.puppet={"move":Vector3.ZERO,"flop":1}
	check(await wait_until(func()->bool:return heli1.phase in [MuseHelicopter.Phase.PARKED,MuseHelicopter.Phase.TOUCHDOWN] and heli2.phase in [MuseHelicopter.Phase.PARKED,MuseHelicopter.Phase.TOUCHDOWN],1200),"both independently land")
	check(int(c.missions.progress[0].landing_school)==1,"actual touchdown advances landing school once")
	p1.puppet={"move":Vector3.ZERO};p2.puppet={"move":Vector3.ZERO}
	check(use_craft(p1,heli1) and p1.helicopter==null and p1.state==Human.WALK,"Main use dismount restores state")
	check(use_craft(p2,heli2) and p2.helicopter==null and p2.collision_layer==(2|8),"P2 dismount restores collision")
	await ticks(45);check(p1.is_on_floor() and p2.is_on_floor(),"safe real Human ground exits")
	# Real timed lift, street/roof endpoints plus an actual collidable landing.
	var el: MuseElevator=c.gen.elevators[0]
	p1.put(el._street_exit+Vector3.UP*0.4);p1.puppet={"move":Vector3.ZERO};await wait_until(func()->bool:return p1.is_on_floor(),120)
	var lower:=p1.global_position.y
	el.use(p1)
	if p1.city_lift==null:
		await wait_until(func()->bool:return el.phase==MuseElevator.Phase.OPEN and not el.at_roof,1800)
		el.use(p1)
	await ticks(45)
	check(p1.city_lift==el and p1.global_position.y<lower+4,"boards actual cabin without roof warp")
	check(await wait_until(func()->bool:return p1.city_lift==null and el.at_roof and p1.is_on_floor(),3600) and p1.global_position.y>lower+4,"elevator street to collidable roof")
	var roof: MuseElevator=el.other
	check(roof!=null and roof.can_use(p1),"roof elevator endpoint proximity")
	if roof:
		roof.use(p1)
		await wait_until(func()->bool:return p1.city_lift==null and not el.at_roof and p1.is_on_floor(),3600)
	check(p1.global_position.y<lower+4,"elevator roof to street")
	# Exercise real mission stars & shared wardrobe unlock.
	c.start_for(p1,"scavenger")
	for i in 6:
		var pos:Vector3=c.missions.current_target[0].pos
		p1.put(pos);await ticks(4)
		if not c.missions.current_target.has(0):break
	check(Save.has("hat_city_scout") and Save.state.missions.get("city_scout",{}).get("done",false),"the stars of the hunt grant real wearable")
	check(Save.state.missions.get("city_scout",{}).get("done",false) and not c.missions.current_target.has(0),"completed mission does not double-award")
	check(Save.state.home.given.has("city_scout") and main.house.plan.gifts.has("city_scout"),"city mission sends a real home gift")
	check(main.crowd.lines.has("hat_city_rotor") and main.crowd.lines.has("hat_city_scout"),"existing citizens comment on new hats")
	main.duo.stop();p1.put(Main.START_AT+Vector3(0,25,0));await ticks(15)
	check(MuseVehicleRegistry.vehicle_of(p1)==null,"registry clear after dismount and guest disconnect")
