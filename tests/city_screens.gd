extends Node
## Isolated QA rendering only. Args: --test-save <outputDir>
const Town:=preload("res://tests/city_v24/town.gd")
var main:Main
var out:String
func _ready() -> void:
	var args:=OS.get_cmdline_user_args()
	if not args.has("--test-save"):get_tree().quit(2);return
	out=args[args.find("--test-save")+1]
	Save.folder="user://city-render-test"
	Save.state=Save.fresh();Save.state.settings.mood="morning";Save.state.settings.snow="off";Save.state.settings.fullscreen=false;Save.state.settings.quality="high";Save.state.settings.music=0.0;Save.state.settings.sfx=0.0
	Quality.hold=true
	get_window().size=Vector2i(1280,720)
	get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	main=(load("res://scenes/main.tscn") as PackedScene).instantiate();get_tree().root.add_child.call_deferred(main);await get_tree().process_frame
	while not main.ready_to_play:await get_tree().process_frame
	main.play()
	var h:=main.human
	h.put(Town.heart(3.5)+Vector3(0,0,14));h.puppet={"move":Vector3.ZERO}
	await ticks(50)
	for i in 120:await get_tree().process_frame
	main.camera.view({"from":Town.heart(5.7)+Vector3(0,0,24),"to":Town.heart(7.0)+Vector3(0,0,-40),"fov":70.0});main.camera._blend=1.0
	await shot("street")
	main.camera.view({"from":Vector3(-270,190,-220),"to":Vector3(-520,42,-490),"fov":65.0});main.camera._blend=1.0
	await shot("skyline")
	main.camera.view({});main.camera._blend=1.0
	var heli:=main.muse_city.helis[1];h.put(heli.global_position+Vector3(2.3,0.5,0));await ticks(80)
	heli.use(h);h.puppet={"move":Vector3.ZERO,"jump":1}
	await ticks(500)
	h.puppet={"move":Vector3(0.78,0.0,0.62)};await ticks(75)
	h.puppet={"move":Vector3.ZERO};main.camera.pitch=-0.22;main.camera.yaw=atan2(-0.78,-0.62);main.camera._idle=0.0; main.camera._arm=25.0
	await shot("helicopter")
	main.duo.start();main.duo.guest.put(Town.heart(3.5)+Vector3(0,0,14));main.duo.guest.puppet={"move":Vector3.ZERO};main.duo.rig.yaw=0.0
	await ticks(60);main.camera.yaw=atan2(-0.78,-0.62);main.camera._idle=0.0;await shot("split")
	main.duo.stop();main.world.mood.show_hour(20.8,true)
	h.put(Town.heart(3.5)+Vector3(0,0,14));h.puppet={"move":Vector3.ZERO}
	main.camera.view({"from":Vector3(-280,180,-230),"to":Vector3(-520,42,-490),"fov":65.0});main.camera._blend=1.0
	await shot("night")
	get_tree().quit(0)
func ticks(n:int) -> void:
	RenderingServer.render_loop_enabled=false
	for i in n:await get_tree().physics_frame
	RenderingServer.render_loop_enabled=true
func shot(n:String) -> void:
	for i in 12:await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	img.save_png(out+"/"+n+".png")
	print("CAPTURE ",n," ",img.get_size()," drawcalls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," helicopter/actor ",main.human.global_position)
