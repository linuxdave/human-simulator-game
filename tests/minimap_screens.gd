extends Node
## Actual native Forward+ frame captures, isolated QA namespace only.
const Town := preload("res://tests/city_v24/town.gd")
var main: Main
var out: String
func _ready() -> void:
	var args:=OS.get_cmdline_user_args()
	if not args.has("--test-save"):get_tree().quit(2);return
	out=args[args.find("--test-save")+1]
	Save.folder="user://minimap-render-test"; Save.state=Save.fresh()
	Save.state.settings.mood="morning"; Save.state.settings.snow="off"; Save.state.settings.fullscreen=false; Save.state.settings.quality="high"; Save.state.settings.music=0.0; Save.state.settings.sfx=0.0
	Quality.hold=true
	get_window().size=Vector2i(1280,720)
	get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	main=(load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	while not main.ready_to_play: await get_tree().process_frame
	main.play(); main.ui.loader.hide()
	main.human.put(Town.heart(4.0)+Vector3(0,0,14),PI); main.human.puppet={"move":Vector3.ZERO}
	for i in 100:await get_tree().process_frame
	await shot("city-near")
	main.ui.minimaps[0].cycle()
	await shot("city-region")
	main.ui.minimaps[0].cycle()
	await shot("world")
	main.duo.start()
	main.duo.guest.put(Vector3(594,3,12),0.0);main.duo.guest.puppet={"move":Vector3.ZERO}
	main.ui.minimaps[0].mode=1; main.ui.minimaps[1].mode=0
	await shot("split")
	get_tree().quit(0)
func shot(n:String) -> void:
	for i in 22:await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	img.save_png(out+"/"+n+".png")
	var a:=main.ui.minimaps[0];var b:=main.ui.minimaps[1]
	print("MAP_RENDER ",n," ",img.get_size()," markers ",a._marker_count,"/",b._marker_count," other ",a._other_count,"/",b._other_count," drawcalls ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
