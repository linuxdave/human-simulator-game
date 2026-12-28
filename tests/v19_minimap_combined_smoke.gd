extends Node
var main: Main
var total := 0
var failed := 0

func check(value: bool, label: String) -> void:
	total += 1
	if not value: failed += 1
	print("%s %s" % ["PASS" if value else "FAIL",label])

func tick(n := 4) -> void:
	for i in n: await get_tree().process_frame

func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--test-save"): get_tree().quit(2); return
	Save.state = Save.fresh()
	Save.state.settings.mood = "morning"; Save.state.settings.snow = "off"
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(main)
	await tick()
	while not main.ready_to_play: await tick()
	main.play(); await tick(12)
	check(main.muse_city != null and is_instance_valid(main.world.get_node_or_null("FriendVisitors")) and main.deep != null, "native Main starts city, visitors and original deep together")
	var item_keys := {}
	for id: String in Data.item_order: item_keys[id] = true
	check(item_keys.size() == Data.items.size() and Data.item_order.size() == item_keys.size() and Data.items.size() >= 64, "all original and added clothing keys unique in ordered catalog")
	for id: String in ["city_landing","city_mail","city_scout",FriendVisitors.ID]:
		check(Data.missions.has(id) and main.house.plan.gifts.has(id), "%s has independent mission and home gift definition" % id)
	var journal := main.ui._everything()
	var journal_names := journal.map(func(row: Array) -> String: return String(row[1]))
	check(journal_names.any(func(t: String) -> bool: return t.contains("New Nibbling")) and journal_names.any(func(t: String) -> bool: return t.contains("Neighborhood Hello")), "journal contains city and friend goals")
	Save.unlock("hat_city_scout"); Save.wear("hat", "hat_city_scout"); Save.dye("hat_city_scout", "pink")
	check(main.human.rig.worn.has("hat") and Save.dye_for("hat_city_scout") == "pink", "city reward is wearable and recolorable in new wardrobe")
	main.house.paint_choice("siding", "mint"); main.house.paint_choice("roof", "blue")
	Save.state.muse_city = {"active": {"0": "scavenger"}, "progress": {"0": {"scavenger": 2}}}
	Save.state.missions.city_landing = {"done": true, "count": 3, "best": 0.0}
	Save.state.areas.append("friend_hello:kieran")
	Save.state.missions[FriendVisitors.ID] = {"done": false, "count": 1, "best": 0.0}
	# Both player styles and friends/city state share the same real save file.
	main.duo.start(); await tick()
	Save.wear("top","style_tee_dots",1); Save.dye("style_tee_dots","yellow",1)
	check(Save.store(), "combined V18 state stores")
	var state := Save.clean(JSON.parse_string(FileAccess.get_file_as_string(Save.path())))
	check(state.muse_city.get("progress",{}).get("0",{}).get("scavenger",0)==2 and state.missions.city_landing.done, "city mission progress preserved through clean/reload")
	check(state.areas.has("friend_hello:kieran") and state.missions[FriendVisitors.ID].count==1, "friendly visit progress preserved")
	check(state.dyes.hat_city_scout=="pink" and state.outfit.hat=="hat_city_scout" and state.dyes2.style_tee_dots=="yellow" and state.outfit2.top=="style_tee_dots", "city clothing and independent player dyes round-trip")
	check(state.home.palette.siding=="mint" and state.home.palette.roof=="blue", "house customization preserved with city and friend progress")
	# The build under test, whichever it is: the same number to the last digit in the project, in the corner of the picture and in both places of the Windows file.
	var build := str(ProjectSettings.get_setting("application/config/version")); var digits := Array(build.split(".")).map(func(q: String) -> int: return int(q)); var presets := ConfigFile.new(); check(presets.load("res://export_presets.cfg")==OK, "Windows export preset is readable")
	check(digits.size()==3 and ".".join(digits)==build and digits>=[0,19,0] and main.ui.version.text=="v"+build, "actual native build and HUD version exact")
	for key: String in ["application/file_version","application/product_version"]: check(str(presets.get_value("preset.0.options",key,""))==build+".0", "Windows %s matches the build exactly" % key.get_file())
	main.duo.stop(); main.queue_free(); await tick(20)
	print("V18_INTEGRATION_SMOKE %d/%d" % [total-failed,total])
	get_tree().quit(1 if failed else 0)
