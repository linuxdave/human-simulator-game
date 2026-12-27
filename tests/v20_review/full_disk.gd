extends Node
## A save that is cut off half way, as on a full disk. run_probes.sh starts this one with a limit on the size of files (ulimit -f), so the write really does end early.
func _ready() -> void:
	var dir := "user://test-saves"; DirAccess.make_dir_recursive_absolute(dir); Save.state = Save.fresh(); Save.state.stats.rides = 7; for end: String in ["", ".bak"]: var f := FileAccess.open(Save.path() + end, FileAccess.WRITE); f.store_string(JSON.stringify(Save.state, "\t")); f.close()
	for i in 400: Save.state.items.append("thing_%d" % i)		# meanwhile it has grown, and does not fit any more
	var before := [FileAccess.get_sha256(Save.path()), FileAccess.get_sha256(Save.path() + ".bak")]; for i in 3: Save.state.stats.rides = 100 + i; Save.store()
	var cut := FileAccess.get_file_as_string(Save.path() + ".new").length(); var whole := JSON.stringify(Save.state, "\t").length(); print("FULLDISK | cut off after | %d of %d characters" % [cut, whole])
	var ok := cut < whole and before == [FileAccess.get_sha256(Save.path()), FileAccess.get_sha256(Save.path() + ".bak")]; Save.load_game(); print("FULLDISK | %s | three saves that did not fit leave the last good save and its copy alone | rides %s" % ["PASS" if ok and int(Save.state.stats.rides) == 7 else "FAIL", Save.state.stats.rides]); get_tree().quit(0)
