extends Node
## Actual game host, not standalone mocks. Uses --test-save only.
var main: Main
var host: GiantsHost
var p1: Human
var p2: Human
var fails := 0
var passes := 0
const OUT := Vector3(0.8660254,0,-0.5)

func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--test-save"):
		push_error("Require --test-save"); get_tree().quit(2); return
	Save.state = Save.fresh()
	Save.state.settings.mood = "morning"
	Save.state.settings.snow = "off"
	Save.state.settings.giant_ocean = "awake"
	Save.state.settings.giant_forest = "awake"
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	while not main.ready_to_play: await get_tree().process_frame
	main.play()
	await ticks(12)
	host = main.giants
	p1 = main.human
	check(is_instance_valid(host) and host.get_controller(0).is_host_valid(),"actual world binds P1")
	main.duo.start()
	await ticks(12)
	p2 = main.duo.guest
	var c1 = host.get_controller(0)
	var c2 = host.get_controller(1)
	check(is_instance_valid(c2) and c2.is_host_valid(),"actual split-screen host binds P2")
	# Being swallowed by Tidecrown used to flash. It is asleep, whatever a save says, until that has been measured on the computer it is played on.
	swim(p1,245)
	check(Save.state.settings.giant_ocean == "awake" and not host._ocean_on() and not c1.ocean_enabled and not c2.ocean_enabled and not host.reserves_lane(p1),"Tidecrown is asleep although the save says awake")
	check(not c1.trigger_encounter("ocean") and c1.get_active_encounter()=="none","nothing can bring it on")
	if DisplayServer.get_name() != "headless":
		push_error("This test wakes Tidecrown, and nobody may see that: run it headless."); get_tree().quit(2); return
	GiantsHost.woken_by_a_test = true
	host._apply_settings()
	host.set_physics_process(false)
	# Assert the explicit reservation begins before the deeper encounter. Old
	# Enormouth remains active elsewhere, e.g. directly south of the bay.
	swim(p1,212)
	check(host.reserves_lane(p1) and host.leeway(p1)>Deep.ROOM,"dedicated offshore lane exceeds old leeway")
	check(not c1.check_ocean_eligibility().eligible,"no encounter before deeper trigger radius")
	swim(p1,245)
	check(c1.check_ocean_eligibility().eligible,"real 11.4m depth and dedicated lane eligible")
	check(main.deep.hunt(p1)._busy(),"old Enormouth yields to reserved lane")
	check(not c1.check_forest_eligibility().eligible,"water / daylight excludes forest")
	swim(p2,245)
	p2.global_position += Vector3(3,0,5)
	check(c2.check_ocean_eligibility().eligible,"second actual swimmer independently eligible")
	p2.put(main._floor(90,45)+Vector3.UP*0.12)
	p2.state = Human.WALK
	check(not c2.check_ocean_eligibility().eligible,"dry land never triggers ocean")
	# Existing actual pet and actual physics prop.
	var pet := main.pet
	pet.human = p1
	pet.home(p1.global_position+Vector3(1,0,1),0)
	pet.follow(true)
	var pet_mode := pet.process_mode
	var prop := Prop.make("toy_car",Transform3D(Basis(),p1.global_position+Vector3(1,1,0)))
	main.world.props.add_child(prop)
	prop.sleeping = false
	prop.linear_velocity = Vector3(1,0,0)
	var layer := prop.collision_layer
	var mask := prop.collision_mask
	p1.tongue._stick(prop,prop.global_position)
	var old_safe := p1.last_safe
	var old_state := p1.state
	var old_pos := p1.global_position
	var friend_nodes := get_tree().get_nodes_in_group("friend_visitors")
	check(friend_nodes.size()>=2,"actual friend visitors exist in world")
	var friend_positions: Array[Vector3] = []
	for n in friend_nodes:
		if n is Node3D: friend_positions.append(n.global_position)
	c1.set_config({"ocean_silhouette_duration_s":0.1,"ocean_approach_duration_s":0.1,"ocean_gulp_duration_s":0.4,"ocean_spit_duration_s":0.3,"audio_enabled":false})
	check(c1.trigger_encounter("ocean"),"real host starts Tidecrown")
	for i in range(8): 
		c1.step(0.06)
		if p1.giant_locked: break
	check(p1.giant_locked and p1.state==Human.PREY,"P1 locked as PREY")
	check(not p2.giant_locked and p2.state==Human.WALK,"P2 remains in independent play")
	check(pet.process_mode==Node.PROCESS_MODE_DISABLED,"actual pet physics paused only during capture")
	check(prop.freeze and prop.collision_layer==0 and prop.collision_mask==0,"actual held rigid prop frozen and collision suspended")
	check(host.protect_duo(),"Duo leash protected during active encounter")
	host.cancel_player(p1,"test_cancel")
	check(not p1.giant_locked and p1.state==old_state and p1.last_safe==old_safe and p1.global_position.distance_to(old_pos)<0.1,"cancel restores real swimmer position/state/last_safe")
	check(pet.process_mode==pet_mode and pet.following,"cancel restores active pet")
	check(not prop.freeze and prop.collision_layer==layer and prop.collision_mask==mask,"cancel restores rigid prop freeze/collision")
	check(p1.tongue.holding()==null,"prop no longer held after safe cancellation")
	# Full encounter and dry release.
	c1.clear_cooldowns()
	p1.tongue._stick(prop,prop.global_position)
	check(c1.trigger_encounter("ocean"),"ocean encounter can repeat after cooldown")
	for i in range(50):
		c1.step(0.06)
		if c1.get_active_encounter()=="none": break
	check(c1.get_active_encounter()=="none" and not p1.giant_locked and p1.state==Human.WALK,"Tidecrown completes actual safe release")
	check(p1.global_position.y>main.world.terrain.sea and p1.last_safe.distance_to(p1.global_position)<0.1,"dry shore returned and last-safe location updated")
	check(pet.process_mode==pet_mode and pet.global_position.distance_to(p1.global_position)<4.0,"real pet follows onto shore")
	check(prop.collision_layer==layer and prop.collision_mask==mask and not prop.freeze,"rigid prop returned with physics properties restored")
	# Both actual players may now be targeted at the same time. Cancel P2
	# only; P1 keeps the encounter, pet and tongue state.
	swim(p1,245)
	swim(p2,255)
	p2.global_position += Vector3(0,0,1.5)
	c1.clear_cooldowns()
	c2.clear_cooldowns()
	c2.set_config({"ocean_silhouette_duration_s":0.1,"ocean_approach_duration_s":0.1,"ocean_gulp_duration_s":0.4,"ocean_spit_duration_s":0.3,"audio_enabled":false})
	check(c1.trigger_encounter("ocean") and c2.trigger_encounter("ocean"),"both real swimmers enter independent giant encounters")
	for i in range(8):
		c1.step(0.06); c2.step(0.06)
		if p1.giant_locked and p2.giant_locked: break
	check(p1.giant_locked and p2.giant_locked,"both real players simultaneously captured independently")
	check(pet.has_meta("_giants_captured_by_owner"),"P1 actual pet captured by only one host")
	host.cancel_player(p2,"test_p2_only")
	check(p1.giant_locked and not p2.giant_locked and c1.get_active_encounter()=="ocean","cancel P2 never unlocks or relocates P1")
	check(pet.process_mode==Node.PROCESS_MODE_DISABLED,"P2 cancellation does not release P1 pet")
	host.cancel_player(p1,"test_p1_only")
	check(not p1.giant_locked and not p2.giant_locked and pet.process_mode==pet_mode,"both recover independently")
	# External player disappearance while locked (Duo.stop) unbinds first,
	# retaining P1 and reverting P2 lock before hidden guest reuse.
	c2.clear_cooldowns()
	check(c2.trigger_encounter("ocean"),"P2 restarts encounter for leave test")
	for i in range(8):
		c2.step(0.06)
		if p2.giant_locked: break
	check(p2.giant_locked,"guest locked before split-screen removal")
	main.duo.stop()
	check(not p2.giant_locked and host.get_controller(1)==null and not main.duo.on(),"stop split-screen cancels and unbinds captured guest")
	main.duo.start()
	host._mind()
	p2=main.duo.guest
	c2=host.get_controller(1)
	check(is_instance_valid(c2) and c2.is_host_valid() and not p2.giant_locked,"guest rejoins cleanly")
	# A forest encounter can independently run while the sea setting is off.
	Save.state.settings.deep = "asleep"
	host._apply_settings()
	check(not host.reserves_lane(p1) and not c1.ocean_enabled and c1.forest_enabled,"old deep opt-out disables new sea beast, not forest")
	p1.put(main._floor(-90,142)+Vector3.UP*0.1)
	check(not c1.check_forest_eligibility().eligible,"guardian not active by day")
	main.world.mood.apply("night")
	check(c1.check_forest_eligibility().eligible,"actual Night mode and woodland reserve eligible")
	c1.set_config({"forest_lurk_duration_s":0.1,"forest_stalk_duration_s":0.1,"forest_tumble_duration_s":0.35,"forest_teleport_duration_s":0.3,"audio_enabled":false})
	check(c1.trigger_encounter("forest"),"Briarstride starts on actual woods")
	for i in range(50):
		c1.step(0.06)
		if c1.get_active_encounter()=="none": break
	check(c1.get_active_encounter()=="none" and not p1.giant_locked and p1.state==Human.WALK and p1.global_position.y>main.world.terrain.sea,"Briarstride safe dry release")
	Save.state.settings.giant_forest = "asleep"
	host._apply_settings()
	check(not c1.forest_enabled and not c2.forest_enabled,"independent forest opt-out applies both players")
	for i in range(friend_positions.size()):
		check(friend_nodes[i].global_position==friend_positions[i],"friend NPC unchanged")
	prop.queue_free()
	main.queue_free()
	await ticks(2)
	print("GIANTS ACTUAL HOST: %d pass / %d fail" % [passes,fails])
	get_tree().quit(1 if fails else 0)

func swim(h: Human,r:float) -> void:
	var p := Vector3(40,main.world.terrain.sea-0.5,10)+OUT*r
	h.put(p)
	h.state = Human.SWIM
	h.last_safe = Vector3(76,2,12)
	h.velocity = Vector3.ZERO
	h.puppet = {"move":Vector3.ZERO}

func ticks(n:int) -> void:
	for i in n: await get_tree().physics_frame

func check(ok: bool,what:String) -> void:
	if ok: passes += 1; print("[PASS] ",what)
	else: fails += 1; print("[FAIL] ",what)
