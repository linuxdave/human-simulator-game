class_name Castaway extends Person
## Captain Crumb. He sailed out past the buoys on purpose. He has been in here ever since, and has got used to it.

var belly: Belly
var home := Vector3.ZERO			# where he stands, on his own deck
var _calls := []					# what he is going to shout across the lake: [after how many seconds, the words, for how long]
var _clock := 0.0


static func board(b: Belly) -> Castaway:
	var c := Castaway.new(); var d: Dictionary = b.words.who.duplicate(true); var size: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/people.json")); c.belly = b; b.wreck.add_child(c); c.setup(b.main.crowd, d, size[d.who]); c.name = "Captain"
	c.home = Wreck.SEAT; c.position = c.home; c.yaw = 0.0; c._home_yaw = 0.0; c._then = BUSY; c._pin(); c._go(BUSY, 0.0); Beard.hang(c.sk, "head", "captain"); return c


func _pin() -> void: _home = get_parent().global_transform * home; _floor = _home.y
func _process(dt: float) -> void:
	_pin(); if state in [BUSY, PAUSE, WATCH, SIT, ANIMAL]: position = home
	_clock += dt; if _calls.size() and _clock > float(_calls[0][0]): var q: Array = _calls.pop_front(); shout(q[1], q[2])
	super(dt)
func _face(to: Vector3, k: float) -> void: super(get_parent().global_basis.inverse() * to, k)		# he turns on a deck that is not level
func _set_off() -> void: global_position = _home; position = home; _go(BUSY, 0.0)
func _home_again() -> void: _set_off()
func begin() -> void: pass
func can_use(h: Human) -> bool: return calm() and h.state in [Human.WALK, Human.SWIM] and _quiet <= 0.0 and h.global_position.distance_to(global_position) < 2.6


# ---- what he has to say ----------------------------------------------------------------------------------------------------
func _pick(k: String) -> String: var a: Array = belly.words[k]; return a[randi() % a.size()]
## Whoever is too far away to read what he says gets it in their own part of the picture.
func shout(t: String, secs := 5.0) -> void:
	say(t, secs); for h: Human in belly.players(): if h.global_position.distance_to(global_position) > 7.5: belly.main.ui.tell(h.player, "Captain Crumb:  " + t, secs + 0.5)
## The first time he explains how one gets out. After that he only says hello.
func greet(visit: int) -> void:
	var first: Array = belly.words.first; _clock = 0.0; _own = 1; d.own = first if visit <= 1 else belly.words.again; _calls = [[2.4, first[0], 5.0], [9.5, first[2], 6.0], [17.5, first[3], 6.5], [26.0, first[4], 6.0]] if visit <= 1 else [[2.4, _pick("again"), 5.0]]
func comment(fed: int) -> void: _calls.clear(); d.own = belly.words["fed%d" % clampi(fed, 1, 3)]; _own = 1; shout(d.own[0], 5.0); if calm(): play("scared" if fed < 3 else "laugh_big", 0.2)
func help() -> void: shout(_pick("help"), 5.0)
