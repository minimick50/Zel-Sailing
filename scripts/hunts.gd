extends Node
## The hunt board on Clinker's Rock: named beasts, each with an address, a price and
## something unpleasant about it. You take one paper at a time. This also seeds the
## wilder isles with tougher versions of ordinary foes.

const TraitsScript = preload("res://scripts/traits.gd")
const GuardScript = preload("res://scripts/guard.gd")
const PirateScript = preload("res://scripts/pirate.gd")
const WolfScript = preload("res://scripts/rimewolf.gd")
const MusketeerScript = preload("res://scripts/musketeer.gd")

# id, name, what it is, isle, where on the isle, danger, traits, size, colour, storm iron, doubloons, the paper, what it does when it sees you, needs
const LIST := [
	{"id": "wartface", "name": "Old Wartface", "what": "toad", "isle": "Breezy Isle", "at": Vector3(-6, 3, 5), "danger": 1, "traits": ["giant"], "size": 1.25, "color": Color(0.80, 0.64, 0.24), "iron": 2, "pay": 60,
		"paper": "TOAD, LARGE. Sat on my picnic and will not get off it.", "cry": "Old Wartface looks up from somebody's sandwiches."},
	{"id": "pinch", "name": "Mister Pinch", "what": "crab", "isle": "Stone Isle", "at": Vector3(5, 3, 5), "danger": 2, "traits": ["iron", "giant"], "size": 1.0, "color": Color.WHITE, "iron": 3, "pay": 80,
		"paper": "CRAB. Shell like a stove. Has had two of my toes and wants the set.", "cry": "Mister Pinch clicks. It sounds like somebody locking a door."},
	{"id": "scold", "name": "The Scold", "what": "bird", "isle": "Gull Rock", "at": Vector3(4, 6, 5), "danger": 2, "traits": ["swift", "giant"], "size": 1.0, "color": Color.WHITE, "iron": 3, "pay": 80,
		"paper": "BIRD. Shouts at boats, then at the people in them, then at the bits.", "cry": "The Scold has seen you, and has opinions."},
	{"id": "pincushion", "name": "Pincushion", "what": "spine", "isle": "Breezy Isle", "at": Vector3(7, 3, 6), "danger": 2, "traits": ["swift"], "size": 1.0, "color": Color.WHITE, "iron": 3, "pay": 90,
		"paper": "SPINEJACK. Do not hug. Do not PUNCH. Has been mistaken for a cushion, once.", "cry": "Pincushion rattles all over, like a drawer full of forks."},
	{"id": "fusewick", "name": "Little Fusewick", "what": "monkey", "isle": "Clinker's Rock", "at": Vector3(-5, 3, 5), "danger": 3, "traits": ["volatile", "swift"], "size": 1.0, "color": Color.WHITE, "iron": 4, "pay": 120,
		"paper": "MONKEY. Been at my stores. You walked past him on your way up here.", "cry": "Little Fusewick is holding something behind his back. It's fizzing."},
	{"id": "headstone", "name": "The Headstone", "what": "moss", "isle": "Ruin Isle", "at": Vector3(-7, 3, 6), "danger": 3, "traits": ["warded"], "size": 1.4, "color": Color.WHITE, "iron": 4, "pay": 110,
		"paper": "WALKING STATUE. Something keeps the first few blows off it. Keep hitting.", "cry": "A piece of the ruin stands up."},
	{"id": "blunt", "name": "Bosun Blunt", "what": "pirate", "isle": "Hookspire", "at": Vector3(-6, 3, 5), "danger": 3, "traits": ["swift"], "size": 1.0, "color": Color.WHITE, "iron": 4, "pay": 120, "gift": "Boarding Axe",
		"paper": "PIRATE. Quicker than he looks, and he looks quick.", "cry": "\"Right,\" says Bosun Blunt, rolling up his other sleeve."},
	{"id": "cinderbelly", "name": "Cinderbelly", "what": "toad", "isle": "Emberwick Isle", "at": Vector3(-7, 3, 7), "danger": 3, "traits": ["burning", "volatile"], "size": 1.9, "color": Color(0.42, 0.20, 0.16), "iron": 4, "pay": 120,
		"paper": "TOAD, ON FIRE. Leaves it about the place. Do NOT stand near it at the end.", "cry": "Cinderbelly hiccups, and a bush goes up."},
	{"id": "twotonne", "name": "Two-Tonne", "what": "shell", "isle": "Windspire Islet", "at": Vector3(-3, 3, 4), "danger": 3, "traits": ["iron", "giant"], "size": 1.2, "color": Color.WHITE, "iron": 4, "pay": 130,
		"paper": "SHELLBACK. Two tonnes. We didn't weigh it, it told us.", "cry": "The ground shuffles along a bit to make room for Two-Tonne."},
	{"id": "quarter", "name": "The Quartermaster", "what": "pirate", "isle": "Redsail Fort", "at": Vector3(0, 3, -4), "danger": 4, "traits": ["iron", "volatile"], "size": 1.0, "color": Color.WHITE, "iron": 5, "pay": 160, "needs": "fort_freed",
		"paper": "PIRATE. Came back for the powder. Is wearing it.", "cry": "The Quartermaster pats his waistcoat. It rattles."},
	{"id": "meg", "name": "Long Meg", "what": "gun", "isle": "Wreckers' Reach", "at": Vector3(7, 3, -3), "danger": 4, "traits": ["storm"], "size": 1.0, "color": Color.WHITE, "iron": 5, "pay": 170,
		"paper": "MUSKETEER. Tall. Weather follows her about.", "cry": "Long Meg licks a finger, holds it up, and smiles."},
	{"id": "auntie", "name": "Auntie Croak", "what": "toad", "isle": "Lanternmire", "at": Vector3(7, 3, 8), "danger": 4, "traits": ["brood", "leech"], "size": 2.0, "color": Color(0.36, 0.52, 0.30), "iron": 5, "pay": 180,
		"paper": "TOAD, ELDERLY. Very fond of family. Fonder of blood.", "cry": "Auntie Croak wants to know if you've eaten. She hasn't."},
	{"id": "undertaker", "name": "The Undertaker", "what": "maw", "isle": "Wreckers' Reach", "at": Vector3(-6, 3, 5), "danger": 4, "traits": ["giant", "leech"], "size": 1.0, "color": Color.WHITE, "iron": 5, "pay": 180,
		"paper": "BURROWMAW. Comes up underneath you. We're not burying them, he's doing it himself.", "cry": "A long heap of sand shifts over, politely, to let you stand on it."},
	{"id": "maggie", "name": "Gravel Maggie", "what": "moss", "isle": "The Mainland", "at": Vector3(-34, 11.6, 38), "danger": 4, "traits": ["giant", "iron"], "size": 1.0, "color": Color.WHITE, "iron": 5, "pay": 190,
		"paper": "STANDING STONE. Go up on the moor and count them. Nine? There's meant to be nine. Now count them again.", "cry": "One of the stones wasn't a stone."},
	{"id": "trimmer", "name": "The Lamp Trimmer", "what": "hush", "isle": "The Mainland", "at": Vector3(-41, 16.2, -13), "danger": 5, "traits": ["swift", "leech"], "size": 1.0, "color": Color.WHITE, "iron": 6, "pay": 220,
		"paper": "HUSHLIGHT. Somebody keeps the lamps lit in that tunnel under the tor. Nobody's asked who. I asked.", "cry": "The lamps lean over, all together, to have a look at you."},
	{"id": "nightlight", "name": "Nightlight", "what": "hush", "isle": "Lenswick", "at": Vector3(-4, 3, 8), "danger": 5, "traits": ["warded", "storm"], "size": 1.0, "color": Color.WHITE, "iron": 6, "pay": 210,
		"paper": "HUSHLIGHT. Pretty thing. Everyone who's said so has stopped saying anything.", "cry": "It goes very quiet, and very bright."},
	{"id": "landlord", "name": "The Landlord", "what": "spine", "isle": "The Plot", "at": Vector3(4, 3, -3), "danger": 5, "traits": ["giant", "iron"], "size": 1.0, "color": Color.WHITE, "iron": 6, "pay": 230, "needs": "plot_owned",
		"paper": "SPINEJACK, LARGE. Says your isle's his. Says he was there first. Has a list of damages.", "cry": "The Landlord would like a word about the state of the grass."},
	{"id": "reckoning", "name": "Dead Reckoning", "what": "rime", "isle": "The Calving", "at": Vector3(2, 3, 3), "danger": 5, "traits": ["frost", "warded"], "size": 1.0, "color": Color.WHITE, "iron": 6, "pay": 220,
		"paper": "NAVIGATOR, DECEASED. Still taking bearings. Cold hands, cold everything.", "cry": "Dead Reckoning checks a chart that isn't there, and turns to face you."},
	{"id": "sorrow", "name": "Sorrow", "what": "wolf", "isle": "Wolf Skerry", "at": Vector3(-2, 3, 3), "danger": 5, "traits": ["swift", "frost"], "size": 1.0, "color": Color.WHITE, "iron": 6, "pay": 240,
		"paper": "WOLF. You'll hear her before you see her. You won't hear her after.", "cry": "The howling stops. That's worse."},
	{"id": "understudy", "name": "The Understudy", "what": "toad", "isle": "Storm Isle", "at": Vector3(0, 4, 0), "danger": 7, "traits": ["storm", "brood"], "size": 2.5, "color": Color(0.26, 0.24, 0.42), "iron": 9, "pay": 400, "needs": "boss_defeated",
		"paper": "TOAD. Says there's a vacancy. Has been practising the leap.", "cry": "The Understudy has the crown on backwards."},
	{"id": "nobody", "name": "Captain Nobody", "what": "rime", "isle": "Home Isle", "at": Vector3(2, 3, 9), "danger": 7, "traits": ["warded", "swift", "leech"], "size": 1.0, "color": Color.WHITE, "iron": 10, "pay": 500, "needs": "boss_defeated",
		"paper": "There is nothing on this paper. It is very cold.", "cry": "There's nobody on the dock. He's looking straight at you."},
]
const WILD := ["iron", "swift", "burning", "frost", "volatile", "brood", "warded", "leech"]
const COMMON := ["spinejack", "burrowmaw", "hushlight", "powdermonkey", "enemy", "crab", "shellback", "mossguard", "pirate", "musketeer", "rimewolf"]
const WILD_ODDS := 0.14

var main: Node
var done: Array = []           # papers handed in since the board was last wiped
var ever: Array = []           # everyone you've ever brought down, whatever's on the board now
var total := 0
var active := ""
var beast: Node3D
var top := 1
var look_t := 1.0
var up := 0.0


static func info(id: String) -> Dictionary:
	for h in LIST:
		if h.id == id:
			return h
	return {}


func open_to_you(h: Dictionary) -> bool:
	return not h.has("needs") or bool(main.get(h.needs))


func danger(h: Dictionary) -> int:
	return int(h.danger) + main.might.raised


func too_much(h: Dictionary) -> bool:
	## Ma won't hand you a paper that's two flags over your head.
	return danger(h) > main.might.ready_for() + 1


func where(h: Dictionary) -> Vector3:
	for isl in main.islands:
		if isl.name == h.isle:
			return isl.pos + h.at
	return Vector3.ZERO


func read_board() -> void:
	var rows: Array = []
	var list: Array = LIST.filter(func(h): return open_to_you(h))
	for h in list:
		var note: String = h.paper
		var extra := "danger %d   %s" % [danger(h), h.isle]
		var can := true
		if done.has(h.id):
			extra = "done"
			can = false
		elif active == h.id:
			extra = "you've got this one"
		elif too_much(h):
			note = "Somebody's written YOU MUST BE JOKING across this in charcoal. (Your blade and coat are good for danger %d.)" % main.might.ready_for()
			can = false
		rows.append({"text": h.name, "extra": extra, "price": 0, "note": note, "can": can})
	rows.append("Leave them up")
	var left: int = list.filter(func(h): return not done.has(h.id)).size()
	var pages := ["The hunt board. Every paper has a name, a place and a stain.%s" % ("" if active == "" else "\nYou're after %s, on %s." % [info(active).name, info(active).isle])]
	if left == 0:
		pages = ["Every paper's been torn down. Somebody's pinned up a note: \"WELL. NOW WHAT.\"" + ("\n(Raise a storm signal with Captain Brine and the board fills up again, worse than before.)" if main.boss_defeated else "\n(More papers go up once the Squall King's been dealt with.)")]
	main.open_dialog("Hunt Board", pages, rows, func(c: int):
		if c >= list.size():
			return
		var h: Dictionary = list[c]
		if done.has(h.id):
			main.hud.show_message("That one's been dealt with.", 2.0)
		elif too_much(h):
			main.hud.show_message("%s is danger %d. Get your blade and coat seen to first." % [h.name, danger(h)], 3.5)
		else:
			take(h.id))


func take(id: String) -> void:
	_clear()
	active = id
	var h := info(id)
	main.play_sfx("tick")
	main.hud.show_message("You take the paper down.\n%s, on %s. %d storm iron and %d doubloons%s." % [h.name, h.isle, pay_iron(h), h.pay, "" if not h.has("gift") or main.might.arms.has(h.gift) else ", and he won't be needing that axe"], 4.5)
	if h.isle in main.CHART_ISLES and not main.visited.has(h.isle) and not main.rumours.has(h.isle):
		main.rumours.append(h.isle)
	main.save_game()


func pay_iron(h: Dictionary) -> int:
	return int(h.iron) + 2 * main.might.raised


func _clear() -> void:
	if is_instance_valid(beast):
		beast.queue_free()
	beast = null
	if up > 0.0:
		up = 0.0
		main.hud.set_boss("", 0.0)


func objective() -> String:
	return "" if active == "" else "Hunt %s on %s" % [info(active).name, info(active).isle]


func target() -> Array:
	if active == "":
		return []
	var h := info(active)
	return [beast.global_position if is_instance_valid(beast) else where(h), h.name, false]


func _process(delta: float) -> void:
	look_t -= delta
	if look_t <= 0.0:
		look_t = 0.8
		if main.state == "play":
			_hand_downs()
		_season()
	if active == "" or main.state == "title":
		return
	var h := info(active)
	var at := where(h)
	var p: Vector3 = main.player.global_position
	if beast == null:
		if p.distance_to(at) < 48.0 and not main.in_cave and main.state == "play":
			_raise(h, at)
		return
	if not is_instance_valid(beast) or beast.get("dead") == true:
		_won(h)
		return
	var near: bool = not main.player.in_boat and p.distance_to(beast.global_position) < 21.0 and main.player.health > 0
	if near:
		if up <= 0.0:
			main.hud.show_message(h.cry, 3.5)
			main.play_sfx("roar" if h.what in ["toad", "moss", "shell"] else "snarl")
			for k in h.traits:
				if main.might.told("trait_" + k):
					main.hud.toast(TraitsScript.SAY[k], "c_hunt", 8.0)
		up = 1.0
		main.hud.set_boss(h.name, float(beast.health) / top)
	elif up > 0.0:
		up = 0.0
		main.hud.set_boss("", 0.0)
	if p.distance_to(at) > 90.0:
		_clear()


func _raise(h: Dictionary, at: Vector3) -> void:
	var isl: Vector3 = at - h.at
	# Out past the green, home is where you found it.
	var home := isl + Vector3(0, 1.85, 0) if Vector2(h.at.x, h.at.z).length() < 16.0 else at - Vector3(0, 0.9, 0)
	var r := 9.0
	for i in main.islands:
		if i.name == h.isle:
			r = i.r * 0.62
	match h.what:
		"toad": beast = main.spawn_enemy(at, home, r, h.color, h.size)
		"crab": beast = main.spawn_crab(at, home, r)
		"shell": beast = main.spawn_shellback(at, home, r)
		"moss": beast = main.spawn_mossguard(at, home, r)
		"bird": beast = main.spawn_divebird(isl + Vector3(h.at.x, 0, h.at.z), r * 0.6)
		"spine", "maw", "hush", "monkey":
			beast = main.STRAY_SCRIPTS[h.what].new()
			beast.main = main
			beast.home = home
			beast.home_radius = r
			beast.position = at
			main.add_child.call_deferred(beast)
		_:
			beast = {"pirate": PirateScript, "rime": PirateScript, "gun": MusketeerScript, "wolf": WolfScript}[h.what].new()
			if h.what == "rime":
				beast.frozen_crew = true
			beast.main = main
			beast.home = home
			beast.home_radius = r
			beast.position = at
			main.add_child.call_deferred(beast)
	top = 13 + 4 * int(h.danger)
	beast.health = top
	if not beast.is_node_ready():
		# Some of them set out their own stall when they arrive.
		beast.ready.connect(func(): beast.health = top, CONNECT_ONE_SHOT)
	beast.set_meta("danger", int(h.danger))
	beast.set_meta("looked", true)
	beast.set_meta("hunt", h.id)
	beast.add_to_group("always_awake")
	if h.what in ["pirate", "rime", "gun", "wolf", "monkey", "spine", "hush"] and not "giant" in h.traits:
		beast.scale = Vector3.ONE * 1.28
	TraitsScript.put(main, beast, h.traits)
	if int(h.danger) >= 3:
		GuardScript.put(main, beast, h.name, 5.0 + 1.6 * h.danger, 4.0)
	main.spawn_burst(at, Color(0.9, 0.85, 0.7), 24, 0.2)


func _won(h: Dictionary) -> void:
	done.append(h.id)
	if not ever.has(h.id):
		ever.append(h.id)
	total += 1
	active = ""
	beast = null
	up = 0.0
	main.hud.set_boss("", 0.0)
	main.glass += int(h.pay)
	main.play_sfx("pearl")
	main.shake_camera(0.4)
	main.hud.show_card(h.name, "One less paper on the board.", "+%d doubloons" % h.pay)
	main.might.earn(pay_iron(h), h.name)
	if h.has("gift"):
		main.might.give_arm(h.gift)
	main.renown.count("hunts")
	main.save_game()


func wipe() -> void:
	## A storm signal went up: the board fills again.
	done.clear()


func _hand_downs() -> void:
	## Papers taken down before anybody thought to leave something behind.
	for id in done:
		var h := info(id)
		if h.has("gift"):
			main.might.give_arm(h.gift)


func _season() -> void:
	## Out on the rougher isles, some of the ordinary foes aren't.
	if main.playtime < 90.0 or main.state != "play" or main.arena.active:
		return
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.has_meta("looked") or not is_instance_valid(e):
			continue
		e.set_meta("looked", true)
		var kind: String = main.might._kind(e)
		if not kind in COMMON or e.is_in_group("boarders") or e.is_in_group("always_awake") or main.might.danger_of(e) < 3 or randf() > WILD_ODDS:
			continue
		var k: String = WILD[randi() % WILD.size()]
		e.set_meta("danger", main.might.danger_of(e) - main.might.raised)
		e.set_meta("wild", k)
		e.health = int(ceil(e.health * 1.6))
		TraitsScript.put(main, e, [k])


func on_foe_down(e: Node3D) -> void:
	if e.has_meta("wild"):
		main.might.earn(1, "something in its gizzard")


func pack() -> Dictionary:
	return {"done": done, "ever": ever, "total": total, "active": active}


func unpack(d: Dictionary) -> void:
	done = d.get("done", [])
	ever = d.get("ever", done.duplicate())
	total = int(d.get("total", 0))
	active = str(d.get("active", ""))
