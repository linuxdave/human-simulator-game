extends Node
## Data (autoload): the game's tables. Everything has a stable id that never changes meaning, shared with the browser version.
var items := {}
var item_order: Array[String] = []
var pets := {}
var missions := {}
var crates: Array = []
var areas: Array = []
var music := {}
const SLOTS := ["hat", "hair", "face", "top", "bottom", "shoes", "hand", "extra"]
var style_rewards := {}
const SLOT_NAMES := { "hat": "Hat", "hair": "Hair", "face": "Face", "top": "Top", "bottom": "Bottom", "shoes": "Shoes", "hand": "Hand", "extra": "Extra" }


func _enter_tree() -> void:
	for i: Dictionary in read("items").items: items[i.id] = i; item_order.append(i.id)
	for i: Dictionary in read("style_items").items:
		items[i.id] = i
		item_order.append(i.id)
		if i.has("mission"):
			if not style_rewards.has(i.mission): style_rewards[i.mission] = []
			style_rewards[i.mission].append(i.id)
	for p: Dictionary in read("pets").pets: pets[p.id] = p
	for m: Dictionary in read("missions").missions: missions[m.id] = m
	crates = read("crates").crates; areas = read("areas").areas; music = read("music")


static func read(n: String) -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % n))


func in_slot(slot: String) -> Array[String]:
	var out: Array[String] = []
	for id in item_order: if items[id].slot == slot: out.append(id)
	return out
