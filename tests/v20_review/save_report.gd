extends Node
## Which progress does this version start with? Uses Save itself through the ordinary start-up path, without --test-save, so run it only with a throwaway HOME (run_probes.sh does).
func _ready() -> void:
	var v := str(ProjectSettings.get_setting("application/config/version")); print("SAVEREPORT | version %s starts with | items %d, pets %d, missions %s, map zoom %s (folder %s)" % [v, Save.state.items.size(), Save.state.pets.size(), Save.state.missions.keys(), Save.state.settings.get("map_zoom_0"), Save.folder]); get_tree().quit(0)
