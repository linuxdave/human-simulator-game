extends Node
const Town:=preload("res://tests/city_v24/town.gd")
var main:Main
var out:String
func _ready()->void:
	var a:=OS.get_cmdline_user_args()
	if not a.has("--test-save"):get_tree().quit(2);return
	out=a[a.find("--test-save")+1]
	Save.folder="user://city-quality-preview";Save.state=Save.fresh();Save.state.settings.mood="morning";Save.state.settings.snow="off";Save.state.settings.fullscreen=false;Save.state.settings.quality="high";Save.state.settings.music=0.0;Save.state.settings.sfx=0.0
	Quality.hold=true;get_window().size=Vector2i(1280,720);get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	main=(load("res://scenes/main.tscn") as PackedScene).instantiate();add_child(main)
	while not main.ready_to_play:await get_tree().process_frame
	main.play();main.ui.loader.hide()
	var p:=main.human;var city:=main.muse_city
	var car:MuseRoadCar=city.traffic.cars.filter(func(c:MuseRoadCar)->bool:return not c.ai)[2]
	p.put(car._door_pos(p)+Vector3.UP*0.15);p.puppet={"move":Vector3.ZERO}
	await ticks(80)
	main.camera.view({"from":car.global_position+Vector3(-5,3,6),"to":car.global_position+Vector3(0,0.7,0),"fov":55.0});main.camera._blend=1.0
	await shot("car-parked")
	main.camera.view({});main.camera._blend=1
	car.use(p);await ticks(80);p.puppet={"drive":Vector2(0,-1)}
	RenderingServer.render_loop_enabled=false
	for i in 420:
		if MuseTraffic.on_road(car.global_position,1.0):break
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled=true
	p.puppet={"drive":Vector2(0,-0.30)}
	print("DRIVE_ON_ROAD ",MuseTraffic.on_road(car.global_position,1.0)," actual ",car.global_position)
	await shot("driving")
	p.puppet={"drive":Vector2.ZERO,"flop":1};await ticks(140);p.put(Town.heart(3.6)+Vector3(0,0,14));p.puppet={"move":Vector3.ZERO}
	var ai_car:=city.traffic.cars[2]
	var v:=ai_car.global_position
	main.camera.view({"from":v+Vector3(-4,3.4,8),"to":v+Vector3(0,0.7,0),"fov":58.0});main.camera._blend=1.0
	await shot("traffic-lane")
	var e:=city.gen.elevators[0];p.put(e._street_exit+Vector3.UP*0.15);p.puppet={"move":Vector3.ZERO};await ticks(60)
	e.use(p)
	if p.city_lift==null:
		RenderingServer.render_loop_enabled=false
		for i in 3000:
			if e.phase==MuseElevator.Phase.OPEN and not e.at_roof:break
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled=true
		main.camera.view({"from":e._ground+Vector3(5.2,3.1,7),"to":e._ground+Vector3(0,1.1,0),"fov":54.0});main.camera._blend=1.0
		await shot("street-cabin")
		e.use(p)
	RenderingServer.render_loop_enabled=false
	for i in 1600:
		if e.cabin.global_position.y>e._ground.y+minf(12.0,(e._top.y-e._ground.y)*0.5):break
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled=true
	var cab:=e.cabin.global_position
	main.camera.view({"from":cab+Vector3(6,3.2,7.5),"to":cab+Vector3(0,1.2,0),"fov":58.0});main.camera._blend=1.0
	await shot("moving-cabin")
	RenderingServer.render_loop_enabled=false
	for i in 5000:
		if e.at_roof and p.city_lift==null:break
		await get_tree().physics_frame
	RenderingServer.render_loop_enabled=true
	main.camera.view({"from":e._top+Vector3(7,4,9),"to":e._roof_exit,"fov":60.0});main.camera._blend=1.0
	await shot("roof-cabin")
	get_tree().quit(0)
func ticks(n:int)->void:
	RenderingServer.render_loop_enabled=false
	for i in n:await get_tree().physics_frame
	RenderingServer.render_loop_enabled=true
func shot(n:String)->void:
	for i in 15:await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image();img.save_png(out+"/"+n+".png")
	print("CITY_QA_RENDER ",n," ",img.get_size()," drawcalls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
