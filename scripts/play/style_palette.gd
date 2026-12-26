class_name StylePalette extends RefCounted
## Named colors, swatches and the dye policy. Color keys are stable in saves.
const COLORS := {
	"red": ["Cherry", "#d82342"], "orange": ["Orange", "#ff8c22"], "yellow": ["Sunshine", "#fbd644"],
	"green": ["Grass", "#4ebd46"], "mint": ["Mint", "#37d7b5"], "sky": ["Sky", "#62baff"],
	"blue": ["Ocean", "#315cdf"], "purple": ["Grape", "#9f64e8"], "pink": ["Bubblegum", "#f48acb"],
	"white": ["Snow", "#f0f3ec"], "black": ["Night", "#303343"], "brown": ["Chocolate", "#855b3f"]
}
const HOUSE_PARTS := {"siding": "Outside walls", "roof": "Roof", "trim": "Trim", "door": "Door", "inside": "Inside walls"}
const PART_ICONS := {"siding": "house", "roof": "roof", "trim": "paint", "door": "door", "inside": "house"}
const SLOT_ICONS := {"body": "body", "top": "shirt", "bottom": "shorts", "hat": "hat", "face": "glasses", "shoes": "shoe", "hair": "hair", "hand": "hand", "extra": "bow", "company": "pet"}
const LABELS := {"body": "Body", "top": "Shirts", "bottom": "Shorts / trousers", "hat": "Hats", "face": "Glasses & faces", "shoes": "Shoes", "hair": "Hair", "hand": "Toys", "extra": "Accessories", "company": "Pets"}
const SLOTS := ["top", "bottom", "hat", "face", "shoes", "hair", "extra", "hand", "body", "company"]

static func valid(key: String) -> bool:
	return key == "" or COLORS.has(key)

static func color(key: String) -> Color:
	return Color(COLORS[key][1]) if COLORS.has(key) else Color.WHITE

static func name_of(key: String) -> String:
	return COLORS[key][0] if COLORS.has(key) else "Original"

static func dyeable(id: String) -> bool:
	if id == "body": return true
	if not Data.items.has(id): return false
	var w: Dictionary = Data.items[id].wear
	# Cloth, simple real mesh garments, hats, wigs, frames, shoes. Keep live
	# animals, lamps, animated props and their original material/shaders intact.
	return w.has("cloth") or (w.has("mesh") and not w.has("beast") and not w.has("light") and Data.items[id].slot in ["hat", "hair", "face", "shoes", "extra"])
