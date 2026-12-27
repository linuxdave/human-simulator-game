extends Node
var total := 0
var failures := 0
var base: String

func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--test-save"):
		get_tree().quit(2)
		return
	base = "user://menu-migration-qa-%d" % Time.get_ticks_usec()
	# Written for the hotfix 0.17.1, which was the only version to take a game over. Since 0.21.0 every later version does, so the same cases hold for all of them.
	var build := Save.numbers(str(ProjectSettings.get_setting("application/config/version")),true)
	check(build.size() == 3 and build >= [0,17,1],"test runs with the hotfix or a later version")
	var old := progress()
	use_folder("full")
	var previous := Save.root.path_join("0.17.0/game.json")
	write(previous,JSON.stringify(old))
	write(previous+".bak",JSON.stringify(old.duplicate(true)))
	var hash := FileAccess.get_sha256(previous)
	var hash_backup := FileAccess.get_sha256(previous+".bak")
	check(not FileAccess.file_exists(Save.path()),"target initially absent")
	Save.load_game()
	check(Save.has("hat_cone") and Save.state.outfit.hat == "hat_cone","owned clothes and P1 outfit migrate")
	check(Save.state.outfit2.hat == "hat_cone","P2 outfit migrates")
	check(Save.state.pets.has("gnome") and Save.state.company.has("gnome"),"pet and company migrate")
	check(Save.state.missions.get("fish_home",{}).get("done",false) and Save.state.missions.fish_home.count==5,"mission completion migrates")
	check(Save.state.at == old.at and Save.state.hour == old.hour and Save.state.home.wall == old.home.wall,"position, clock and home migrate")
	check(Save.state.settings.edges == "msaa" and Save.state.stats.jumps == 41,"settings and statistics migrate")
	check(Save.state.crates == old.crates and Save.state.areas == old.areas and Save.state.opened == old.opened,"exploration progress migrates")
	check(not FileAccess.file_exists(Save.path()),"nothing is written while it loads")
	check(Save.store() and FileAccess.file_exists(Save.path()),"separate hotfix game file created by the first save")
	check(FileAccess.get_sha256(previous)==hash and FileAccess.get_sha256(previous+".bak")==hash_backup,"source primary and backup untouched byte for byte")
	Save.unlock("hat_pilot")
	Save.store()
	Save.load_game()
	check(Save.has("hat_pilot") and Save.has("hat_cone"),"existing hotfix wins on next launch")
	check(FileAccess.get_sha256(previous)==hash,"old file still unchanged")
	# Valid current file wins, even if previous game differs.
	use_folder("current")
	write(Save.root.path_join("0.17.0/game.json"),JSON.stringify(old))
	var current := Save.fresh()
	current.items.append("hat_pilot")
	write(Save.path(),JSON.stringify(current))
	var current_hash := FileAccess.get_sha256(Save.path())
	Save.load_game()
	check(Save.has("hat_pilot") and not Save.has("hat_cone"),"existing valid hotfix save wins")
	check(FileAccess.get_sha256(Save.path())==current_hash,"existing hotfix file not rewritten during load")
	# Broken old primary uses validated old backup.
	use_folder("backup")
	previous = Save.root.path_join("0.17.0/game.json")
	write(previous,"{broken")
	write(previous+".bak",JSON.stringify(old))
	hash = FileAccess.get_sha256(previous)
	hash_backup = FileAccess.get_sha256(previous+".bak")
	Save.load_game()
	check(Save.has("hat_cone") and Save.store() and FileAccess.file_exists(Save.path()),"invalid prior primary falls back to valid prior backup")
	check(FileAccess.get_sha256(previous)==hash and FileAccess.get_sha256(previous+".bak")==hash_backup,"invalid prior primary and valid backup remain untouched")
	# Incompatible old save is not a migration source.
	use_folder("bad-source")
	previous = Save.root.path_join("0.17.0/game.json")
	old.v = 99
	write(previous,JSON.stringify(old))
	write(previous+".bak","{broken")
	Save.load_game()
	check(not Save.has("hat_cone") and not FileAccess.file_exists(Save.path()),"incompatible previous schema never copied")
	# Corrupt hotfix file is not overwritten by older progress.
	use_folder("bad-current")
	old.v = Save.VERSION
	write(Save.root.path_join("0.17.0/game.json"),JSON.stringify(old))
	write(Save.path(),"{broken current")
	current_hash = FileAccess.get_sha256(Save.path())
	Save.load_game()
	check(FileAccess.get_sha256(Save.path())==current_hash,"existing corrupt hotfix was not overwritten by migration")
	check(Save.has("hat_cone") and Save.notice.contains("0.17.0"),"older progress is found instead of lost, and the player is told")
	check(Save.store() and FileAccess.get_sha256(Save.path()+".damaged")==current_hash,"corrupt hotfix is kept beside the new save")
	# Valid hotfix backup is always preferred over prior version.
	use_folder("current-backup")
	write(Save.root.path_join("0.17.0/game.json"),JSON.stringify(old))
	write(Save.path(),"{broken current")
	write(Save.path()+".bak",JSON.stringify(current))
	Save.load_game()
	check(Save.has("hat_pilot") and not Save.has("hat_cone"),"current backup wins over old progress")
	# Any other later version takes everything over too; the folder for tests never does.
	use_folder("other")
	write(Save.root.path_join("0.17.0/game.json"),JSON.stringify(old))
	Save.folder = Save.root.path_join("0.18.0")
	Save.load_game()
	check(Save.has("hat_cone") and Save.state.missions.fish_home.done and Save.state.at == old.at and Save.state.settings.edges=="msaa","new content version inherits progress and settings")
	check(not FileAccess.file_exists(Save.path()),"and writes nothing while it loads")
	Save.folder = base.path_join("other-tests")
	Save.load_game()
	check(not Save.has("hat_cone") and Save.older_versions().is_empty(),"a folder outside the versions takes nothing over")
	print("MENU_SAVE_MIGRATION: %d/%d checks passed" % [total-failures,total])
	get_tree().quit(1 if failures else 0)

func use_folder(tag: String) -> void:
	Save.root=base.path_join(tag)
	Save.folder=Save.root.path_join("0.17.1")
func progress() -> Dictionary:
	var d := Save.fresh()
	d.items.append("hat_cone")
	d.outfit.hat = "hat_cone"
	d.outfit2.hat = "hat_cone"
	d.pets.append("gnome")
	d.company.append("gnome")
	d.pet = "gnome"
	d.missions["fish_home"]={"done":true,"count":5,"best":3.5}
	d.at=[7.0,2.0,8.0,1.0]
	d.hour=19.0
	d.home.wall=3
	d.settings.edges="msaa"
	d.stats.jumps=41
	d.crates.append("parcel_a")
	d.areas.append("old_town")
	d.opened.append("drain")
	return d
func write(p: String,s: String) -> void:
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	var f := FileAccess.open(p,FileAccess.WRITE)
	f.store_string(s)
	f.close()
func check(ok: bool,t: String) -> void:
	total+=1
	if not ok: failures+=1
	print("PASS " if ok else "FAIL ",t)
