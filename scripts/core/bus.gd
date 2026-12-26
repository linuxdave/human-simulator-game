extends Node
## Bus (autoload): the few announcements that different parts of the game listen for.
signal rode(scooter, on: bool)
signal toast(text: String, kind: String)
signal area_entered(id: String, name: String)
signal item_unlocked(id: String)
signal outfit_changed(who: int)
signal pet_changed(id: String)
signal mission_changed(id: String)
signal prompt(text: String)
signal prompt2(text: String)		# for the second player
signal pair_changed(two: bool)
signal hands_changed				# who holds what, while two are playing
signal settings_changed
signal saved
signal bowled(person)
signal animal(clip: String, name: String, person, fresh: bool)
signal hat(person, id: String)
signal animal_ridden(kind: String, beast)
signal bounced_on(beast)
signal greeted(person)
signal adopted(beast)
signal beast_licked(beast)
signal beast_washed(beast)
signal met_turtle(turtle)
signal nap(who)
signal swallowed(who)			# a firefly
