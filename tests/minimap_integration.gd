extends Node
## Real Main + real GameUI. Safe isolated --test-save mandatory.
var main: Main
var passed := 0
var failed := 0
func check(v: bool,t: String) -> void:
	print("MAP ", "PASS " if v else "FAIL ",t)
	if v: passed+=1
	else: failed+=1
func wait(n:=8) -> void:
	for i in n: await get_tree().process_frame
func key(k: Key) -> void:
	var e := InputEventKey.new(); e.physical_keycode = k; e.pressed=true
	main.ui._input(e)
func pad(b: JoyButton, device: int) -> void:
	var e := InputEventJoypadButton.new(); e.device=device; e.button_index=b; e.pressed=true
	main.ui._input(e)
func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--test-save"): get_tree().quit(2); return
	Save.folder="user://map-qa"; Save.state=Save.fresh()
	Save.state.settings.music=0.0; Save.state.settings.sfx=0.0; Save.state.settings.fullscreen=false
	Quality.hold=true
	main=(load("res://scenes/main.tscn") as PackedScene).instantiate()
	add_child(main)
	while not main.ready_to_play: await get_tree().process_frame
	check(main.ui.minimaps.size()==2,"two UI views on real Main")
	var a := main.ui.minimaps[0]; var b := main.ui.minimaps[1]
	check(a.atlas!=null and b.atlas==a.atlas and a.atlas.get_size()==Vector2(3120,2080),"shared atlas actual pixels")
	check(not a.visible and not b.visible,"hidden at title")
	main.play(); main.ui.loader.hide()
	await wait(20)
	check(a.visible and not b.visible,"single player map only")
	check(a.fixed_markers.filter(func(m:Dictionary)->bool:return m.kind=="helipad").size()==main.muse_city.gen.helipads.size(),"all actual helipads included")
	check(a.fixed_markers.any(func(m:Dictionary)->bool:return m.kind=="home"),"home icon")
	check(not a.fixed_markers.any(func(m:Dictionary)->bool:return "monster" in String(m.label).to_lower() or "deep" in String(m.label).to_lower()),"no creature secrets")
	check(a.fixed_markers.any(func(m:Dictionary)->bool:return m.label=="Farm") and a.fixed_markers.any(func(m:Dictionary)->bool:return m.label=="Lighthouse"),"island POI")
	main.human.put(Vector3(-520,4,-440),PI/2)
	check(main.human.facing().x>0.99,"heading uses actual actor forward")
	key(KEY_N); check(a.mode==1,"P1 keyboard zoom")
	key(KEY_N); check(a.mode==2,"world zoom")
	key(KEY_N); check(a.mode==0,"zoom cycle")
	key(KEY_B); await wait(); check(not a.visible and not a.enabled,"keyboard hide")
	key(KEY_N); await wait();check(a.visible and a.enabled and a.mode==1,"zoom can recover hidden map")
	# Two controllers + keyboard, independent per-view toggles.
	Controls.pretend=[0,1]
	main.duo.start();main.duo.guest.put(Vector3(594,3,12),0.0)
	await wait(20)
	check(a.visible and b.visible,"two player UI visible")
	check(absf(a.position.x-b.position.x)>main.ui.hud.size.x*0.4 and a.position.x+a.size.x<=b.position.x,"nonoverlapping viewport placement")
	check(a.mode==1 and b.mode==0,"independent zoom state")
	key(KEY_O);check(a.mode==1 and b.mode==1,"P2 keyboard mapping")
	pad(JOY_BUTTON_DPAD_UP,0);check(a.mode==2 and b.mode==1,"P1 assigned controller zoom")
	pad(JOY_BUTTON_DPAD_UP,1);check(a.mode==2 and b.mode==2,"P2 assigned controller zoom")
	pad(JOY_BUTTON_DPAD_DOWN,1);await wait();check(a.visible and not b.visible,"P2 assigned controller hide independent")
	pad(JOY_BUTTON_DPAD_UP,1);await wait();check(b.visible and b.mode==0,"P2 assigned controller recover")
	var old:=a.mode
	main.ui.pause()
	pad(JOY_BUTTON_DPAD_UP,0)
	check(a.mode==old and not main.ui.hud.visible,"pause menu owns D-pad, no map conflict")
	main.ui.close(); await wait()
	main.duo.shown=1
	await wait()
	check(not a.visible and b.visible and b.position.x<30,"P2 temporary whole view")
	main.duo.shown=-1
	await wait()
	check(a.visible and b.visible,"both restored after whole view")
	var clean:=Save.clean(Save.state)
	check(int(clean.settings.map_zoom_0)==a.mode and int(clean.settings.map_zoom_1)==b.mode and bool(clean.settings.map_show_1)==b.enabled,"independent map preferences survive Save.clean")
	# Real actual atlas landmarks: sample terrain and city road pixels from exact bake.
	var im:=a.atlas.get_image()
	var land:=im.get_pixelv(Vector2i((Vector2(-520,-490)-HumanMinimap.ORIGIN)*2.0))
	var sea:=im.get_pixelv(Vector2i((Vector2(100,-550)-HumanMinimap.ORIGIN)*2.0))
	check(land!=sea,"actual city and ocean differ")
	for p in [Vector2(594,12),Vector2(330,-420),Vector2(30,-160),Vector2(0,0)]:
		check(im.get_pixelv(Vector2i((p-HumanMinimap.ORIGIN)*2.0))!=sea,"atlas coverage %s"%p)
	main.duo.stop(); await wait(); check(a.visible and not b.visible,"guest departure hides its map")
	print("MAP_RESULT %d/%d" % [passed,passed+failed])
	get_tree().quit(0 if failed==0 else 1)
