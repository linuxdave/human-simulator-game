class_name Conductor extends Node
## Knows what the players are really doing, and tells Music how the theme should sound: guitar and bass nearly everywhere, the whole band and the singer for whoever is aboard the ship or in a helicopter, and from far above for whoever is under the street or inside the whale.
## And who is in The Unplace, which has music of its own: while anybody is in there, that is what this screen plays.
## It only looks on. Nothing in the game changes because of it, and no recording ever starts again.

const LOOK := 0.1				# seconds between two looks
const HOLD := { "ride": 0.5, "under": 0.4, "area": 2.5 }		# how long something has to be true before it counts. Whoever goes to and fro across a border is somewhere else each time, and changes nothing
const FAREWELL := 2.0			# how long somebody has to be off the ship or out of the helicopter: a hop over the rail is not a farewell
const HOME := "headland"		# where the title picture is, and the first day
var main: Main
var minds := {}					# Human -> what has been true of them for long enough
var _since := 0.0


func setup(m: Main) -> void: main = m; _sign()


## Somebody has started all over again: this world is on its way out, and the next one begins at home.
func _notification(what: int) -> void: if what == NOTIFICATION_DISABLED: Music.visit(""); Music.play_as(Music.everyday(HOME), 0.0)


func _process(dt: float) -> void:
	_since += dt; if _since < LOOK: return
	look(_since); _since = 0.0


func look(dt: float) -> void:
	for h in minds.keys(): if not main.playing or not is_instance_valid(h) or not Human.all.has(h): minds.erase(h)		# whoever has stopped playing may be gone altogether by now
	if main.playing: for h: Human in Human.all: _follow(h, dt)
	_sign()


## What is true of this one right now. Not what it says on the map: whose wheel it holds, whose deck it stands on, which machine it sits in, and whether there is a street or a whale above it.
func seen(h: Human) -> Dictionary:
	var p := h.global_position; var under := "unplace" if Unplace.holds(p) else "belly" if main.deep and main.deep.inside(h) else "drains" if main.drains and main.drains.holds(p) and h.state != Human.PREY else ""
	var ride := h.helicopter != null or h.ship != null or h.aboard is Ship or (h.state in [Human.MOUNT, Human.DRIVE, Human.BEHIND, Human.NAP] and main.ship != null and main.ship.holds(p))		# whoever sits on something is not standing on the deck, but is aboard all the same
	return { "ride": ride and under == "", "under": under, "area": main.area_at(p).get("id", "") if under == "" else "" }


func _follow(h: Human, dt: float) -> void:
	var is_ := seen(h); if not minds.has(h): is_.maybe = {}; minds[h] = is_; return		# somebody new is taken as they are
	var m: Dictionary = minds[h]; _settle(m, "under", is_.under, HOLD.under, dt)
	if h.state == Human.PREY or h.giant_locked: return		# in the hands of something very large. That is not a journey: up here it goes on as it was
	_settle(m, "ride", is_.ride, HOLD.ride if is_.ride else FAREWELL, dt)
	if is_.area != "": _settle(m, "area", is_.area, HOLD.area, dt)		# between two areas, and below, the last one still counts


func _settle(m: Dictionary, what: String, x: Variant, hold: float, dt: float) -> void:
	if x == m[what]: m.maybe.erase(what); return
	var q: Array = m.maybe.get(what, [x, 0.0]); if q[0] != x: q = [x, 0.0]
	q[1] += dt; m.maybe[what] = q; if q[1] >= hold: m[what] = x; m.maybe.erase(what)


## There is one song for everybody at this screen. Whoever is above the ground and has the most going on decides how it is played. It only comes from above when all of them are below, and then as clearly as it reaches the one who hears it best.
## Whoever is in The Unplace has no say in that. If nobody is left out here, the song waits just as it was.
func _sign() -> void:
	var here := minds.values().filter(func(m: Dictionary) -> bool: return m.under != "unplace"); Music.visit("" if here.size() == minds.size() else "unplace")
	if minds.is_empty(): Music.play_as(Music.everyday(HOME), 0.0); return
	if here.is_empty(): return
	var up := here.filter(func(m: Dictionary) -> bool: return m.under == "")
	if up.any(func(m: Dictionary) -> bool: return m.ride): var all: Dictionary = Music.aboard(); Music.play_as(all.arrangement, all.opera); return
	var most := 0.0; for m: Dictionary in (up if up.size() else here): if m.area != "": most = maxf(most, Music.everyday(m.area))
	Music.play_as(most if most > 0.0 else Music.everyday(HOME), 0.0, "" if up.size() else Music.clearest(here.map(func(m: Dictionary) -> String: return m.under)))
