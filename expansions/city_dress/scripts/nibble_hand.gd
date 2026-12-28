class_name NibbleHand extends Node3D
## The hand of one player in New Nibbling: it hangs over the nearest thing that answers, a door, a bin, a bench, and offers it on the button. One for each player, so that two can read two different things.

const HIGH := 1.6				# so far above its thing: a car, a lift or a board right beside it is nearer, and goes first
var who := 0
var talk: NibbleTalk
var thing: NibbleTalk.Thing
var _tick := 0


func _ready() -> void: add_to_group("usable")
func _physics_process(_dt: float) -> void:
	_tick += 1; if _tick % 3 != who: return
	var h := talk.fun.human(who); thing = null; if h == null: return
	if h.state == Human.WALK: thing = talk.reach(h)
	global_position = thing.at + Vector3.UP * HIGH if thing else h.global_position + Vector3.UP * HIGH


func can_use(h: Human) -> bool: return h.player == who and (h.state == Human.SIT or (h.state == Human.WALK and thing != null))
func use_text() -> String: var h := talk.fun.human(who); return "Get up" if h and h.state == Human.SIT else talk.ask(thing) if thing else ""
func use(h: Human) -> void:
	if h.state == Human.SIT: h.stand_up()
	elif thing: talk.answer(h, thing)
