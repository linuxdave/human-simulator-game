extends Node
## Where a QA build begins (tests/qa_export.sh makes one). It is the game itself, unless one of the tests is asked for by name:
##   "Human Simulator QA.exe" -- --test-save --qa adaptive_music_live --part hear --scene long
## An exported game does not take a scene from the command line, so somebody has to open it.

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var i := a.find("--qa"); var to := "res://scenes/main.tscn" if i < 0 or i + 1 >= a.size() else "res://tests/%s.tscn" % a[i + 1]
	if ProjectSettings.get_setting("application/config/custom_user_dir_name") == "HumanSimulatorNative": print("This would use the saves of the real game. Make the QA build with tests/qa_export.sh."); get_tree().quit(2); return
	if not ResourceLoader.exists(to): print("There is no %s in here." % to); get_tree().quit(2); return
	get_tree().change_scene_to_file.call_deferred(to)
