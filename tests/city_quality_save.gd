extends Node
var pass_count:=0
var total:=0
func check(ok:bool,msg:String)->void:
	total+=1;print("V20_SAVE ","PASS " if ok else "FAIL ",msg)
	if ok:pass_count+=1
func fixture(version:String,d:Dictionary,backup:=false)->String:
	var folder:=Save.root.path_join(version);DirAccess.make_dir_recursive_absolute(folder)
	var p:=folder.path_join("game.json"+(".bak" if backup else ""))
	var f:=FileAccess.open(p,FileAccess.WRITE);f.store_string(JSON.stringify(d));f.close();return p
func _ready()->void:
	if not OS.get_cmdline_user_args().has("--test-save"):get_tree().quit(2);return
	Save.root="user://v20-save-qa-%d"%Time.get_ticks_usec();Save.folder=Save.root.path_join("0.20.0")
	var v19:=Save.fresh();v19.items.append("hat_city_rotor");v19.outfit.hat="hat_city_rotor";v19.dyes={"hat_city_rotor":"mint"};v19.outfit2.top="style_tee_dots";v19.dyes2={"style_tee_dots":"yellow"};v19.settings.map_zoom_0=2;v19.settings.map_show_1=false;v19.settings.giant_ocean="asleep";v19.settings.giant_forest="asleep";v19.home.palette={"roof":"blue"};v19.areas.append("friend_hello:kieran");v19.missions={"neighborhood_hello":{"done":false,"count":1,"best":0.0}};v19.muse_city={"progress":{"0":{"scavenger":2}}};v19.at=[-520.0,3.6,-440.0,0.0];v19.stats.rides=37
	var p19:=fixture("0.19.0",v19,true);var h19:=FileAccess.get_sha256(p19)
	var older:=Save.fresh();older.stats.rides=16;var p18:=fixture("0.18.0",older)
	var h18:=FileAccess.get_sha256(p18)
	Save.load_game()
	check(Save.state.stats.rides==37 and Save.state.at==v19.at,"V19 backup adopted first, city position and rides")
	check(Save.state.settings.map_zoom_0==2 and not Save.state.settings.map_show_1,"per-player map settings retained")
	check(Save.state.outfit.hat=="hat_city_rotor" and Save.state.dyes.hat_city_rotor=="mint" and Save.state.outfit2.top=="style_tee_dots" and Save.state.dyes2.style_tee_dots=="yellow","both outfits and dyes retained")
	check(Save.state.home.palette.roof=="blue" and Save.state.muse_city.progress["0"].scavenger==2 and Save.state.areas.has("friend_hello:kieran") and Save.state.missions.neighborhood_hello.count==1,"house/friend/city retained")
	check(Save.state.settings.giant_ocean=="asleep" and Save.state.settings.giant_forest=="asleep","giant controls retained")
	Save.state.stats.rides=38;Save.store();Save.load_game();check(Save.state.stats.rides==38,"new V20 state wins on next load")
	check(FileAccess.get_sha256(p19)==h19 and FileAccess.get_sha256(p18)==h18,"unchanged prior save hashes")
	DirAccess.remove_absolute(Save.path());DirAccess.remove_absolute(p19);Save.load_game();check(Save.state.stats.rides==16,"fallback V18 when V19 absent")
	# Until 0.20.0 a damaged save meant starting from zero, on purpose. Since 0.21.0 the newest whole older game comes along instead, the player is told, and the damaged file is kept.
	var torn:=fixture("0.20.0",{"invalid":true});var torn_hash:=FileAccess.get_sha256(torn);Save.load_game();check(Save.state.stats.rides==16 and Save.notice.contains("0.18.0"),"damaged V20 without a backup goes on from V18, and says so")
	check(FileAccess.get_sha256(torn)==torn_hash and FileAccess.get_sha256(p18)==h18,"loading changes neither the damaged V20 file nor V18")
	Save.store();check(FileAccess.get_sha256(torn+".damaged")==torn_hash,"the first save keeps the damaged V20 file under another name")
	fixture("0.20.0",{"invalid":true});var valid:=Save.fresh();valid.stats.rides=91;fixture("0.20.0",valid,true);Save.load_game();check(Save.state.stats.rides==91,"valid V20 backup takes precedence")
	print("V20_SAVE_RESULT %d/%d"%[pass_count,total]);get_tree().quit(0 if pass_count==total else 1)
