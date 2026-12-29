class_name UnStory
## What has happened in The Unplace so far, what is still being waited for, and who has what to say about it. There is one story for everybody at this screen, as there is one bay.
##
## Before there was a bay, somebody rehearsed one. Hills, a moon, cattle, aunts, a Tuesday. Then the bay opened somewhere else, and nobody thought of telling the ones who were waiting in the wings.
## So they are still waiting, politely, for their Cue. A moment lasts nine thousand years in here. They do not mind. They have brought cake.

const CUE := "un_cue"
const CALVES := "un_calves"
const TEA := "un_tea"
const OPENING := "un_opening"
const DAYS := "un_tuesdays"
const FIRST := [CUE, CALVES, TEA]		# all of this has to be in order before the moon can go on
const JOBS := {
	"un_cue": ["The Cue", "Wake the five mouths in the cliffs. Each has one note left.", "That was the Cue! Everybody heard it. Nobody moved.", 5, "hat_horn", "Right-hand carpet, to the end. Lick them on the tongue. They started it."],
	"un_calves": ["Three Stray Footstools", "Old Tuffet is three calves short. A footstool follows anybody with feet.", "All home. Listen. That is the sound of nobody standing up.", 3, "hat_stool", "The pasture is at the end of the left-hand carpet. The calves are not."],
	"un_tea": ["Three Lumps Too Many", "The sugar has grown wings. Catch three lumps with your tongue.", "Perfect. It is still too hot. It has been too hot since the beginning.", 3, "hat_cosy", "On the table in the milk. Hop over the saucers."],
	"un_opening": ["The Opening", "Everybody is ready. Pull the rope by the big bed three times.", "It is open! It has never been open before. It rather suits it.", 3, "hat_moon", "The rope hangs beside the big bed. First there has to be a Cue, a herd and a cup of tea."],
	"un_tuesdays": ["Seven Spare Tuesdays", "Somebody has put up seven spare Tuesdays in jars. Find them all.", "That is a whole week, if you like Tuesdays.", 7, "hat_tuesday", "One is at the front of the queue. One is behind the sky. The rest are where nobody would put a Tuesday."] }
const HATS := {
	"hat_horn": ["The Soloist", "It only knows one note, but it is yours.", "Somebody in a cliff has one to spare."],
	"hat_stool": ["The Retired Calf", "Do not sit down. It wants to be asked.", "A herd that nobody has ever sat on gives them away."],
	"hat_cosy": ["Tea for Your Head", "Your thoughts will stay warm until Thursday.", "Three aunts are waiting for sugar."],
	"hat_moon": ["The Spare Moon", "In case of the other one.", "For whoever helps somebody very large get out of bed."],
	"hat_tuesday": ["A Tuesday, Preserved", "Best before Wednesday.", "Somebody has been putting days up in jars."] }
static var place: Unplace			# where all of this is; nothing when only the scenery is being looked at
static var _next := {}				# who -> which of their sayings is next


# ---- what is remembered -------------------------------------------------------------------------------------------------------
static func fresh() -> Dictionary: return { "met": [], "un_cue": [], "un_calves": [], "un_tea": [], "un_opening": [], "un_tuesdays": [], "up": false }
static func kept() -> Dictionary:
	if not (Save.state.get("unplace") is Dictionary) or not Save.state.unplace.has("met"): Save.state["unplace"] = clean(Save.state.get("unplace"))
	return Save.state.unplace
## Whatever a file says, there are only lists of names in here, and each name is in its list once.
static func clean(d: Variant) -> Dictionary:
	var s := fresh(); if not d is Dictionary: return s
	for k: String in s:
		if s[k] is Array and d.get(k) is Array: for q: Variant in d[k]: if q is String and q.length() < 24 and not s[k].has(q) and s[k].size() < 24: s[k].append(q)
	s.up = d.get("up") == true and s.un_opening.size() >= 3; return s
static func has(job: String, what: String) -> bool: return (kept()[job] as Array).has(what)
static func count(job: String) -> int: return (kept()[job] as Array).size()
static func done(job: String) -> bool: return count(job) >= int(JOBS[job][3])
static func ready() -> bool: return FIRST.all(done)
static func met(who: String) -> bool: return (kept().met as Array).has(who)


## One more of them. Whoever did it gets what there is to get, and hears about it.
static func add(job: String, what: String, h: Human) -> bool:
	if has(job, what) or done(job): return false
	(kept()[job] as Array).append(what); Save.touch(); var all: int = JOBS[job][3]; var n := count(job); Save.state.missions[job] = { "done": n >= all, "count": n, "best": 0.0 }; if place: place.noted(job)
	if n >= all: _finish(job, h)
	return true
static func _finish(job: String, h: Human) -> void:
	if place == null: return
	if h: Fx.confetti(place, h.global_position + Vector3.UP * 2.0); place.main.give(JOBS[job][4], h)
	all(String(JOBS[job][2]), 6.0); if place.main.house: place.main.house.deliver(job)
	if job in FIRST and ready(): place.later(6.5, func() -> void: all("Everything is ready. Somebody ought to pull the rope by the big bed.", 7.0))


## The things one can earn in here, for the wardrobe and the list of things to do. They have to be known before either is built.
static func register_data() -> void:
	for id: String in JOBS: var d: Array = JOBS[id]; Data.missions[id] = { "id": id, "name": d[0], "ask": d[1], "done": d[2], "count": d[3], "reward": d[4], "kind": "unplace", "place": "unplace", "where": d[5] }
	for id: String in HATS:
		if Data.items.has(id): continue
		var i: Dictionary = Data.items["hat_crown"].duplicate(true); i.id = id; i.name = HATS[id][0]; i.joke = HATS[id][1]; i.hint = HATS[id][2]; i.wear = { "pack": "unplace", "mesh": id, "at": UnKit.WORN[id][1], "k": UnKit.WORN[id][2], "turn": UnKit.WORN[id][3], "bone": "head" }; Data.items[id] = i; Data.item_order.append(id)


# ---- who hears what -------------------------------------------------------------------------------------------------------------
static func nearest(at: Vector3, far: float) -> Human:
	var best: Human = null; for h: Human in Human.all: var d := h.global_position.distance_to(at); if d < far and Unplace.holds(h.global_position) == Unplace.holds(at): far = d; best = h
	return best
## For whoever is not in here, or not yet.
static func said(m: Main, h: Human, text: String, secs := 4.0) -> void: if m and m.ui: m.ui.tell(h.player, text, secs)
## Said to somebody, and to whoever stands beside them.
static func tell(h: Human, who: String, text: String, secs := 4.0) -> void:
	if place == null or text == "": return
	for o: Human in place.players(): if o == h or o.global_position.distance_to(h.global_position) < 9.0: place.main.ui.tell(o.player, (who + ":  " if who != "" else "") + text, secs)
static func all(text: String, secs := 4.0) -> void: if place: for o: Human in place.players(): place.main.ui.tell(o.player, text, secs)
static func voice(_n: Node, kind: String, at: Vector3) -> void: Sfx.play("un_say_%s_%d" % [kind, randi_range(1, 4)], at, 5.0, randf_range(0.96, 1.05))


# ---- what they say ------------------------------------------------------------------------------------------------------------------
## The first time a greeting, then in turns what is going on just now and something about life in here.
static func next(who: String, hello: Array, now: String, chat: Array) -> String:
	var first := not met(who); if first: kept().met.append(who); Save.touch(); _next[who] = -int(hello.size())
	var n: int = _next.get(who, 0); _next[who] = n + 1; if n < 0: return hello[n + hello.size()]
	return now if n % 2 == 0 and now != "" else chat[(n / 2 if now != "" else n) % chat.size()]


static func usher(_h: Human) -> String:
	var now := "So that was the Opening. We never thought about what comes after. What does one wear?"
	if not done(OPENING):
		if ready(): now = "That is everybody! Please pull the rope by the big bed. Three times. Twice is only a rumour."
		elif not done(CUE): now = "The choir has lost its Cue. It is five notes long. Take the right-hand carpet, and look in their mouths."
		elif not done(CALVES): now = "Old Tuffet is short of three calves. They have legs. That was the mistake."
		else: now = "The Aunts are waiting for sugar. The sugar is waiting for them to blink."
	return next("usher", ["Ah. The Audience. You are early. Or we are late. Both are allowed.", "I am Mr. Presently. The Opening is in a moment. It has been in a moment for nine thousand years."], now, [
		"Please follow the carpet. If the carpet follows you, let it.", "I have torn your ticket. You did not have one, so I tore somebody else's.", "Behind the sky? There is nothing behind the sky. It is through the gap on the right.",
		"The door is just where you left it. It is very loyal.", "We were told to wait here. By whom? By the sign. Who wrote the sign? We were busy waiting.", "Row five is being digested. Please choose another row."])


static func tuffet(_h: Human) -> String:
	var n := count(CALVES); var now: String = "All home. Listen. That is the sound of nobody standing up." if n >= 3 else ["Three of my calves have walked off. Look where nobody sits. A footstool follows anybody with feet.", "One is back. Two are still out there, being stepped over.", "Two are back. The last one is the clever one. Look very low, or very high."][n]
	return next("tuffet", ["Shh. They are grazing. The carpet is fresh today.", "Tuffet is the name. My father herded wardrobes. They kick."], now, [
		"That one is Gerald. He was a sofa once. No, wait. He is a sofa now.", "You may ride them. Sit down slowly. They like to be believed in.", "The bull used to work in a hairdresser's. Do not mention fringes.",
		"At night they turn back into furniture. It has never been night, so nobody knows.", "A chair only runs for one reason: somebody else is about to sit on it.", "Nan is the rocking chair. She has been getting up for six hundred years."])


static func paint(_h: Human) -> String:
	return next("paint", ["Mind the sky, dear. It is wet.", "Madame Undercoat. I do all the tomorrows. This one was ordered with clouds."], "" if not kept().up else "You have switched the evening on! I had to paint it from memory. Nobody had one.", [
		"Yesterday is over there, leaning against the wall. Please do not knock it over.", "I ran out of blue in the middle of Thursday. Nobody noticed.", "Those? Spare moons. One always keeps a few. They go off.",
		"The horizon is only pinned on. I would not lean on it.", "Do you want a bird in tomorrow? Too late. I have put in two.", "People say it looks painted. I say: thank you."])


static func moon(_h: Human) -> String:
	var s := kept(); if s.up: return next("moon_up", [], "", ["I can see you! I can see everybody! Hello, everybody!", "Is this what shining is? It tickles.", "I can see all the way to the edge. There is a lady with a brush. She waved.", "Do I look round? I have been practising round."])
	if done(OPENING): return next("moon_after", [], "", ["Again? Already? Just pull the rope. I shall be amazing.", "I dreamt that I was up. And then I was!"])
	if ready(): return "Is it... is it my turn? Is it really? Somebody has to pull the rope. Three times. I counted it in my sleep."
	return next("moon", ["Mmh... is it... my turn...?"], "", ["Zzz... I know all my lines... there is only one... it is 'shine'...", "Zzz... not yet... first the Cue... then the cattle... then the tea... zzz...", "Zzz... I am only the spare one... but I am very round...", "Zzz... five more minutes... or years... I forget which is longer..."])


const AUNTS := [["Aunt Hem", "We would love to pour the tea, but it is not Tuesday."], ["Aunt Haw", "It was nearly Tuesday once. We wore gloves."], ["Aunt Um", "Um."],
	["Aunt Hem", "Sit up straight, all of you. Even the milk."], ["Aunt Haw", "You are very small. Have you been washed too hot?"], ["Aunt Um", "Um. I had a thought in here somewhere."],
	["Aunt Hem", "In my day the sky was ironed twice a week."], ["Aunt Haw", "In my day there was no sky. We made do with a tablecloth."], ["Aunt Um", "Um. The tablecloth is still up there."]]
const SWEET := [["Aunt Hem", "Three lumps of sugar have grown wings."], ["Aunt Haw", "We said: help yourself. They did."], ["Aunt Um", "Um. Use your tongue, dear. We always do."]]
const AFTER := [["Aunt Hem", "Perfect. It is still too hot."], ["Aunt Haw", "It has been too hot since the beginning."], ["Aunt Um", "Slurp."]]
## The three of them take turns, and none of them listens. -> [which one, who, what]
static func aunts() -> Array:
	var n: int = _next.get("aunts", 0); _next["aunts"] = n + 1; var list: Array = (AFTER if done(TEA) else SWEET) + AUNTS; var q: Array = list[n % list.size()]; return [n % 3, q[0], q[1]]


const MOUTHS := [["doh", "Doh", ["Is it now?", "Doh! That is me. That is all of me."]], ["ray", "Ray", ["It was now. You missed it.", "I had a long note once. I am still holding it."]], ["me", "Me Too", ["Me too.", "Whatever they said: me too."]], ["far", "Far", ["I sing the far one. Can you hear it from there?", "How far? Yes."]], ["gladys", "Gladys", ["I am Gladys.", "There has to be a Gladys, or it falls over."]]]
const QUEUE := [["The Clock", "NEXT. Not you. The next next."], ["The Suitcase", "I am holding a place for somebody. I do hope it is me."], ["The Vase", "Is this the queue for the end of the queue?"], ["The Lamp", "No pushing. That is what the front is for."], ["The Television", "And now the weather. It is behind us."]]
