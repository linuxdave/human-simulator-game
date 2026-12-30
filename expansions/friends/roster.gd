class_name FriendRoster extends RefCounted
## Otto's friends, all six of them: what they are called and which shop they keep. It is all in data/friends/friends.json, in one place, so that a name can be spelled differently tomorrow.
const FILE := "res://data/friends/friends.json"
static var _all := {}


static func all() -> Dictionary:
	if _all.is_empty(): _all = JSON.parse_string(FileAccess.get_file_as_string(FILE)).friends
	return _all
static func called(id: String) -> String: return all()[id].name if all().has(id) else ""
static func painted(id: String) -> String: return all()[id].sign if all().has(id) else ""


## Is that one of them? They are guests of honour: no car, no helicopter, no bang and nothing that flies about ever knocks them over, wherever they stand.
static func safe(n: Node) -> bool: return n is Person and all().has(n.d.get("who", ""))
