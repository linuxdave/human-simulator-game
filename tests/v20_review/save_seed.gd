extends Node
## Writes a played save for the running version. Only with a throwaway HOME (run_probes.sh does that).
func _ready() -> void:
	Save.state = Save.fresh(); for id: String in Data.item_order.slice(0, 20): if not Save.state.items.has(id): Save.state.items.append(id)
	Save.state.pets = ["gnome"]; Save.state.missions["city_landing"] = {"done": true, "count": 3, "best": 0.0}; Save.state.settings.map_zoom_0 = 2; print("SAVEREPORT | played save written | %s, items %d, %s" % [Save.store(), Save.state.items.size(), Save.path()]); get_tree().quit(0)
