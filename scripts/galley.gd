extends Node
## Cooking. Fish and foes give you things to put in a pot, and any pot over a fire in
## the isles will take them. You can carry three meals, and one at a time will do you
## some good for a few minutes.

const FOOD := {
	"sardine": ["sardine", "sardines"], "snapper": ["red snapper", "red snappers"], "moonfish": ["moonfish", "moonfish"], "galefish": ["golden galefish", "golden galefish"],
	"toadleg": ["toad leg", "toad legs"], "claw": ["crab claw", "crab claws"], "egg": ["egg", "eggs"], "honey": ["honeycomb", "honeycombs"], "puffcap": ["puffcap", "puffcaps"],
	"fine": ["fine fish", "fine fish"], "bone": ["marrow bone", "marrow bones"], "hardtack": ["hardtack", "hardtack"], "bread": ["warm loaf", "warm loaves"],
}
# what a foe leaves behind: [what, chance]
const DROPS := {"spinejack": ["egg", 0.4], "burrowmaw": ["bone", 0.5], "hushlight": ["puffcap", 0.5], "powdermonkey": ["hardtack", 0.6], "enemy": ["toadleg", 0.35], "crab": ["claw", 0.5], "divebird": ["egg", 0.6], "sporeling": ["puffcap", 0.3], "rimewolf": ["bone", 0.6], "pirate": ["hardtack", 0.35], "musketeer": ["hardtack", 0.45], "shellback": ["claw", 0.4], "drummer": ["hardtack", 0.6], "lateshift": ["bone", 0.4]}
# gives: edge, powder, soak, reload, sail, leak and luck are multipliers; hearts are extra health;
# mend is seconds for each point of health back; proof shrugs off frost and fire; feather gets you up once.
const MENU := [
	{"id": "sardines", "name": "Fried Sardines", "need": {"sardine": 2}, "mins": 4.0, "gives": {"mend": 14.0}, "what": "Slowly puts you back together.", "say": "Crunchy. Some of that is even fish."},
	{"id": "bun", "name": "Toad in a Bun", "need": {"toadleg": 2, "hardtack": 1}, "mins": 5.0, "gives": {"edge": 1.2}, "what": "Your blade hits a fifth harder.", "say": "It kicks. Literally, the first bite kicks."},
	{"id": "chowder", "name": "Crab Chowder", "need": {"claw": 2, "sardine": 1}, "mins": 6.0, "gives": {"hearts": 4}, "what": "Four more health than you'd usually have.", "say": "Thick enough to patch a hull with."},
	{"id": "pie", "name": "Snapper Pie", "need": {"snapper": 1, "egg": 1}, "mins": 5.0, "gives": {"soak": 0.75}, "what": "Blows cost you a quarter less.", "say": "You feel padded."},
	{"id": "eggs", "name": "Gunner's Eggs", "need": {"egg": 2}, "mins": 5.0, "gives": {"reload": 0.7, "powder": 1.15}, "what": "Guns reload faster and hit harder.", "say": "Your hands stop shaking. You hadn't noticed they were."},
	{"id": "puffcap", "name": "Puffcap Soup", "need": {"puffcap": 2, "hardtack": 1}, "mins": 6.0, "gives": {"proof": 1}, "what": "Burning ground and freezing air don't bother you.", "say": "Your ears go hot and your feet go cold, and they meet in the middle."},
	{"id": "broth", "name": "Bone Broth", "need": {"bone": 2, "puffcap": 1}, "mins": 6.0, "gives": {"mend": 9.0, "hearts": 2}, "what": "Mends you quicker, and two more health.", "say": "It tastes like being told off by somebody who loves you."},
	{"id": "hash", "name": "Sailor's Hash", "need": {"hardtack": 2, "toadleg": 1}, "mins": 8.0, "gives": {"sail": 1.15, "leak": 0.5}, "what": "Sails faster, leaks half as fast.", "say": "Nobody asks what's in hash."},
	{"id": "moonfish", "name": "Moonfish Supper", "need": {"moonfish": 1, "claw": 1}, "mins": 10.0, "gives": {"feather": 1}, "what": "If you're knocked down, it gets you up again. Once.", "say": "It glows a bit on the way down."},
	{"id": "stew", "name": "Fisherman's Stew", "need": {"fine": 2, "claw": 1}, "mins": 8.0, "gives": {"luck": 1.5}, "what": "Half as many doubloons again, and foes leave more to cook.", "say": "Everything in it came from somewhere different. You feel well travelled."},
	{"id": "cake", "name": "Honey Cake", "need": {"honey": 1, "egg": 1}, "mins": 6.0, "gives": {"luck": 1.5, "edge": 1.1}, "what": "More doubloons in everything, and a bit more behind your blade.", "say": "You're humming. You don't know the tune. They do."},
	{"id": "pudding", "name": "Bread and Butter Pudding", "need": {"bread": 2, "egg": 1}, "mins": 9.0, "gives": {"mend": 11.0, "soak": 0.85}, "what": "Mends you as you go, and blows cost you a bit less.", "say": "It's holding you together from the inside. You could be dropped."},
	{"id": "feast", "name": "Galefish Feast", "need": {"galefish": 1, "egg": 1, "claw": 1}, "mins": 8.0, "gives": {"hearts": 6, "edge": 1.2, "powder": 1.2, "mend": 14.0}, "what": "All of it, all at once.", "say": "You could fight the sea. You could win."},
]

var main: Node
var larder := {}               # food: how many
var bag: Array = []            # meals packed, by id
var eaten := ""                # what's doing you good now
var left := 0.0
var mend_t := 0.0
var cooked: Array = []         # every recipe you've made


static func dish(id: String) -> Dictionary:
	for d in MENU:
		if d.id == id:
			return d
	return {}


func gives(what: String, none := 1.0) -> float:
	return float(dish(eaten).gives.get(what, none)) if eaten != "" else none


func hearts() -> int:
	return int(gives("hearts", 0.0))


# ---------------------------------------------------------------- getting it

func put_by(food: String, n := 1) -> void:
	larder[food] = int(larder.get(food, 0)) + n
	main.hud.toast("%s for the pot  (%d)" % [str(FOOD[food][0]).capitalize(), larder[food]], "meal", 3.0)
	if main.might.told("larder"):
		main.hud.toast("Cook at any pot over a fire. There's one by the well on Home Isle.", "quest", 9.0)


func butcher(foe: Node3D) -> void:
	## Called when something you hit goes down.
	if foe.has_meta("carved"):
		return
	foe.set_meta("carved", true)
	main.favours.felled(main.might._kind(foe))
	var d: Array = DROPS.get(main.might._kind(foe), [])
	if not d.is_empty() and randf() < d[1] * gives("luck"):
		put_by(d[0])


# ---------------------------------------------------------------- the pot

func pot(at: Vector3, yours := Callable()) -> void:
	if yours.is_valid():
		main.add_interactable(at + Vector3(0, 0.5, 0), 2.0, "E  Cook something", look, yours)
	else:
		main.add_interactable(at + Vector3(0, 0.5, 0), 2.3, "E  Cook something", look)


func enough(d: Dictionary) -> bool:
	return d.need.keys().all(func(f): return int(larder.get(f, 0)) >= int(d.need[f]))


static func _list(need: Dictionary) -> String:
	return ", ".join(need.keys().map(func(f): return "%d %s" % [need[f], FOOD[f][0 if int(need[f]) == 1 else 1]]))


func look() -> void:
	_counter(["A pot, a fire, and nobody watching what goes in." if cooked.is_empty() else "The pot's bubbling. What's it to be?"])


func _counter(pages: Array) -> void:
	var rows: Array = []
	for d in MENU:
		var short: Array = d.need.keys().filter(func(f): return int(larder.get(f, 0)) < int(d.need[f]))
		var note: String = d.what
		if not short.is_empty():
			note += "  You've %s." % ", ".join(short.map(func(f): return "%d %s" % [int(larder.get(f, 0)), FOOD[f][0 if int(larder.get(f, 0)) == 1 else 1]]))
		rows.append({"text": d.name, "extra": _list(d.need), "note": note, "can": short.is_empty()})
	rows.append("Leave it to simmer")
	main.open_dialog("Cook Pot", pages, rows, func(c: int):
		if c >= MENU.size():
			return
		_cook(MENU[c]))


func _cook(d: Dictionary) -> void:
	if not enough(d):
		_counter(["That wants %s." % _list(d.need)])
		return
	if bag.size() >= main.homestead.bag():
		_counter(["You've %s meals packed already. Eat one first. (%s)" % ["five" if main.homestead.bag() == 5 else "three", ", ".join(bag.map(func(id): return dish(id).name))]])
		return
	for f in d.need:
		larder[f] = int(larder[f]) - int(d.need[f])
	bag.append(d.id)
	if not cooked.has(d.id):
		cooked.append(d.id)
	main.play_sfx("splash")
	main.play_sfx("chime")
	main.renown.count("meals")
	main.save_game()
	var key: String = main.KeyNames.one("T", false)
	_counter(["%s, wrapped and packed. (%d of %d)\nPress %s on foot to eat it when you need it." % [d.name, bag.size(), main.homestead.bag(), key], "Anything else?"])


# ---------------------------------------------------------------- eating

func eat_something() -> void:
	if bag.is_empty():
		main.hud.show_message("Nothing packed to eat. Any pot over a fire will do.", 2.5)
		return
	var kinds: Array = []
	for id in bag:
		if not kinds.has(id):
			kinds.append(id)
	var full: bool = eaten != "" and left > 20.0
	if kinds.size() == 1 and not full:
		eat(kinds[0])
		return
	var rows: Array = kinds.map(func(id): return {"text": dish(id).name, "extra": "x%d" % bag.count(id) if bag.count(id) > 1 else "", "note": dish(id).what, "can": true})
	rows.append("Not hungry")
	var asks := "What have you got?"
	if full:
		asks = "You're still full of %s, for another %s. Anything on top of that takes its place." % [dish(eaten).name, "minute or so" if left < 90.0 else "%d minutes" % roundi(left / 60.0)]
	main.open_dialog("", [asks], rows, func(c: int):
		if c < kinds.size():
			eat(kinds[c]))


func eat(id: String) -> void:
	bag.erase(id)
	var d := dish(id)
	eaten = id
	left = float(d.mins) * 60.0 * main.homestead.savour() * (1.5 if main.lease.ours("Breezy Isle") else 1.0)
	mend_t = 0.0
	main.crew.refresh()
	main.play_sfx("heart")
	main.spawn_burst(main.player.global_position + Vector3.UP * 1.3, Color(1.0, 0.86, 0.5), 14, 0.14)
	main.hud.show_message("%s. %s" % [d.name, d.say], 3.0)
	main.save_game()


func revive() -> bool:
	if gives("feather", 0.0) < 1.0:
		return false
	_done()
	main.player.health = maxi(main.player.max_health / 2, 2)
	main.player.invuln = 2.5
	main.play_sfx("heart")
	main.hud.flash(Color(0.85, 0.8, 1.0, 0.7), 0.8)
	main.hud.show_message("The moonfish won't have it. Up you get.", 2.6)
	return true


func _done() -> void:
	eaten = ""
	left = 0.0
	main.crew.refresh()


func _process(delta: float) -> void:
	if eaten == "" or main.state != "play":
		return
	left -= delta
	if left <= 0.0:
		main.hud.toast("The %s has worn off." % dish(eaten).name, "meal", 4.0)
		_done()
		return
	var every := gives("mend", 0.0)
	if every > 0.0 and main.player.health > 0 and main.player.health < main.player.max_health:
		mend_t += delta
		if mend_t >= every:
			mend_t = 0.0
			main.player.heal(1)


func pack() -> Dictionary:
	return {"larder": larder, "bag": bag, "eaten": eaten, "left": left, "cooked": cooked}


func unpack(d: Dictionary) -> void:
	larder = {}
	var l: Dictionary = d.get("larder", {})
	for f in l:
		if FOOD.has(f):
			larder[f] = int(l[f])
	bag = Array(d.get("bag", [])).filter(func(id): return not dish(id).is_empty())
	eaten = str(d.get("eaten", ""))
	if dish(eaten).is_empty():
		eaten = ""
	left = float(d.get("left", 0.0))
	cooked = d.get("cooked", [])
