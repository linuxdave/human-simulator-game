extends Node
var passed := 0
var failed := 0
func check(ok: bool,t: String) -> void:
	print("MAP_SAVE ", "PASS " if ok else "FAIL ",t)
	if ok:passed+=1
	else:failed+=1
func fixture(version: String, d: Dictionary, backup:=false) -> String:
	var folder: String = Save.root.path_join(version)
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("game.json"+(".bak" if backup else ""))
	var f:=FileAccess.open(path,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close()
	return path
func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--test-save"):get_tree().quit(2);return
	Save.root="user://map-migration-%d"%Time.get_ticks_usec()
	Save.folder=Save.root.path_join("0.19.0")
	var v18:=Save.fresh()
	v18.stats.jumps=87
	v18.items.append("hat_city_rotor")
	v18.muse_city={"active":{"0":"scavenger"},"progress":{"0":{"scavenger":2}}}
	v18.dyes={"hat_city_rotor":"pink"}
	v18.dyes2={"style_tee_dots":"yellow"}
	v18.outfit.hat="hat_city_rotor"
	v18.outfit2.top="style_tee_dots"
	v18.missions={"city_landing":{"done":true,"count":3,"best":0.0},"neighborhood_hello":{"done":false,"count":1,"best":0.0}}
	v18.areas.append("friend_hello:kieran")
	v18.home.palette={"siding":"mint","roof":"blue"}
	v18.settings.giant_ocean="asleep"
	v18.settings.giant_forest="asleep"
	v18.at=[-520.0,3.25,-440.0,1.57]
	v18.pets=["gnome"];v18.company=["gnome"];v18.pet="gnome"
	v18.hour=20.0
	var p18:=fixture("0.18.0",v18,true)
	var v17:=Save.fresh();v17.stats.jumps=42;var p17:=fixture("0.17.1",v17)
	var h18:=FileAccess.get_sha256(p18);var h17:=FileAccess.get_sha256(p17)
	Save.load_game()
	check(Save.state.stats.jumps==87 and Save.state.missions.city_landing.done and Save.state.muse_city.progress["0"].scavenger==2,"prior V18 backup first, city mission data retained")
	check(Save.state.items.has("hat_city_rotor") and Save.state.settings.map_show_0 and Save.state.settings.map_zoom_1==0,"clothes + new compatible map defaults")
	check(Save.state.outfit.hat=="hat_city_rotor" and Save.state.dyes.hat_city_rotor=="pink" and Save.state.outfit2.top=="style_tee_dots" and Save.state.dyes2.style_tee_dots=="yellow","both independent outfits and dyes migrated")
	check(Save.state.home.palette.siding=="mint" and Save.state.home.palette.roof=="blue","house palette migrated")
	check(Save.state.areas.has("friend_hello:kieran") and Save.state.missions.neighborhood_hello.count==1,"friend visits and mission migrated")
	check(Save.state.settings.giant_ocean=="asleep" and Save.state.settings.giant_forest=="asleep","both giant settings migrated")
	check(Save.state.at==v18.at and Save.state.hour==20.0 and Save.state.pet=="gnome" and Save.state.company.has("gnome"),"saved primary position, heading, clock and pets retained")
	Save.state.settings.map_show_1=false;Save.state.settings.map_zoom_0=2;Save.store();Save.load_game()
	check(Save.state.settings.map_zoom_0==2 and not Save.state.settings.map_show_1,"map preferences persisted in new V19")
	check(Save.state.outfit.hat==v18.outfit.hat and Save.state.outfit2.top==v18.outfit2.top and Save.state.at==v18.at and Save.state.muse_city.progress["0"].scavenger==2,"V19 subsequent reload retains both outfits, position and city progress")
	check(FileAccess.get_sha256(p18)==h18 and FileAccess.get_sha256(p17)==h17,"old save files untouched")
	var saved_new := FileAccess.get_sha256(Save.path())
	Save.load_game();check(FileAccess.get_sha256(Save.path())==saved_new and Save.state.stats.jumps==87,"existing valid new save wins without rewrite")
	DirAccess.remove_absolute(Save.path());DirAccess.remove_absolute(p18)
	Save.load_game();check(Save.state.stats.jumps==42,"fallback V17.1 when V18 absent")
	var p170:=fixture("0.17.0",Save.fresh())
	DirAccess.remove_absolute(p17);Save.load_game();check(Save.state.stats.jumps==0,"fallback V17.0")
	# Malformed V19 exists -> since 0.21.0 the newest whole older game comes along, and the malformed file stays as it is. (Until 0.20.0 this meant starting from zero.)
	var torn:=fixture("0.19.0",{"invalid":true});var torn_hash:=FileAccess.get_sha256(torn);v17.stats.jumps=99;var p171:=fixture("0.17.1",v17);var h171:=FileAccess.get_sha256(p171)
	Save.load_game();check(Save.state.stats.jumps==99 and Save.notice.contains("0.17.1"),"malformed V19 without a backup goes on from V17.1, and says so")
	check(FileAccess.get_sha256(torn)==torn_hash and FileAccess.get_sha256(p171)==h171,"neither the malformed V19 nor V17.1 is changed by that")
	# A valid new backup still wins over all older compatible versions.
	var backup:=Save.fresh();backup.stats.jumps=333;fixture("0.19.0",backup,true)
	Save.load_game();check(Save.state.stats.jumps==333,"existing valid V19 backup wins over older progress")
	print("MAP_SAVE_RESULT %d/%d"%[passed,passed+failed])
	get_tree().quit(0 if failed==0 else 1)
