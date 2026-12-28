extends Node
var main:Main
var ok_count:=0
var failed:Array[String]=[]
func until(fn:Callable,n:int)->bool:
	for i in n:
		if fn.call():return true
		await get_tree().physics_frame
	return false
func walk(h:Human,p:Vector3,n:int)->bool:
	for i in n:
		var d:=p-h.global_position;d.y=0
		if d.length()<1.0:
			h.puppet={"move":Vector3.ZERO}
			return h.is_on_floor()
		h.puppet={"move":d.normalized()}
		await get_tree().physics_frame
	h.puppet={"move":Vector3.ZERO}
	return false
func _ready()->void:
	if not OS.get_cmdline_user_args().has("--test-save"):get_tree().quit(2);return
	Save.state=Save.fresh();Save.state.settings.mood="morning";Save.state.settings.snow="off";main=(load("res://scenes/main.tscn") as PackedScene).instantiate();add_child(main)
	while not main.ready_to_play:await get_tree().process_frame
	main.play();var h:=main.human
	# "--part 2/4" looks at every fourth lift from the second on, so four of them can run side by side. Without it: all of them.
	var args:=OS.get_cmdline_user_args();var part:=args[args.find("--part")+1].split("/") if args.has("--part") else PackedStringArray(["1","1"])
	var lifts:=main.muse_city.gen.elevators.filter(func(e:MuseElevator)->bool:return main.muse_city.gen.elevators.find(e)%int(part[1])==int(part[0])-1)
	for e:MuseElevator in lifts:
		h.put(e._street_exit+Vector3.UP*0.30);h.puppet={"move":Vector3.ZERO}
		var floor_ok:=await until(func()->bool:return h.is_on_floor(),120)
		e.use(h)
		if h.city_lift==null:
			await until(func()->bool:return e.phase==MuseElevator.Phase.OPEN and not e.at_roof,2000)
			e.use(h)
		var boarded:=h.city_lift==e
		var arrived:=false
		if boarded:arrived=await until(func()->bool:return h.city_lift==null and e.at_roof and h.is_on_floor(),4800)
		var to_roof:=false;var back:=false
		if arrived and absf(h.global_position.y-e._top.y)<2.0:
			to_roof=await walk(h,e.roof_pos,1400)
			# Back by way of the place straight before the bridge: near a corner the lift does not stand in the middle of its roof, and the ramp has a railing on both sides.
			if to_roof:back=await walk(h,e.roof_pos+e._way(Vector3(e._in(e._ground-e.roof_pos).x,0,0)),1400) and await walk(h,e._roof_exit,1400)
		var result:=floor_ok and boarded and arrived and to_roof and back and e.other.can_use(h)
		print("LIFT_AUDIT ","PASS " if result else "FAIL ", e.building_name, " floor/board/arrive/walk/back ",[floor_ok,boarded,arrived,to_roof,back]," pos ",h.global_position," roof ",e.roof_pos," height ",e._top.y-e._ground.y)
		if result:ok_count+=1
		else:failed.append(e.building_name)
	print("LIFT_AUDIT_RESULT ",ok_count,"/",lifts.size()," ",failed)
	get_tree().quit(0 if failed.is_empty() else 1)
