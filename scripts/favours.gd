extends Node
## Favours. Once somebody knows you well enough to nod at, they'll ask you for something:
## a bit of supper, a bone, or for a few of whatever's been keeping them up to be made to
## stop. There's a mark over their head when they've something to say about it.

const GalleyScript = preload("res://scripts/galley.gd")
# who, what they want (food, meal, beat, tally, or a fact with a task to describe it), what they give, what they say when they
# ask and when you've done it. "after" is something on main that has to be true first.
const LIST := [
	{"id": "brine_sardines", "who": "Captain Brine", "meal": "sardines", "gives": {"coin": 40, "tonic": 1},
		"ask": ["You wouldn't be cooking, would you? Only I've a fancy for FRIED SARDINES. The way they used to do them. On fire, mostly.", "There's a pot by the well. You catch the fish off the end of my dock. I'd do it myself but I'm guarding this barrel."],
		"done": ["Is that...? It IS. Oh, that's terrible. That's exactly how I remember it.", "Here. I was saving this tonic for a rainy day, but it's rained every day since."]},
	{"id": "pell_claws", "who": "Pell the Trader", "food": {"claw": 2}, "gives": {"coin": 70},
		"ask": ["I've a customer wants something nautical for his wall. I said, you live on an island. He said, MORE nautical.", "Two crab claws. Matching, if the crabs will cooperate."],
		"done": ["Lovely. One's a bit bigger than the other. I'll tell him it's coming towards him."]},
	{"id": "wren_eggs", "who": "Old Wren", "food": {"egg": 2}, "gives": {"coin": 80},
		"ask": ["Divebirds. Dreadful parents. They drop their eggs on people and then act surprised.", "Bring me two, would you? Not to EAT. I'm going to put them back and have words with somebody."],
		"done": ["Still warm! I shall find out whose these are. There can't be many who'd lay one this ugly."]},
	{"id": "quill_spines", "who": "Professor Quill", "beat": ["spinejack", 3], "gives": {"coin": 110, "iron": 1},
		"ask": ["Spinejacks! Nobody knows why they've spines. Defence? Display? I've a third theory but it's only a joke.", "Beat three of them, would you, and tell me whether they seemed to mind."],
		"done": ["They DID mind? Extraordinary. That's the whole of chapter four gone.", "Take this. I found it in a rock and it hums."]},
	{"id": "clinker_broth", "who": "Ma Clinker", "meal": "broth", "gives": {"iron": 3},
		"ask": ["WHAT? No, listen. It's my chest. Forty years of soot. My mother swore by BONE BROTH.", "Wolves' bones are best. Get them from a wolf that's finished with them."],
		"done": ["HAH! That'd stand up on its own. I can feel it going round corners.", "Take some iron. I'd only trip over it."]},
	{"id": "marlo_pirates", "who": "Marlo", "beat": ["pirate", 8], "gives": {"coin": 100, "iron": 2},
		"ask": ["There's Redsails going about saying my ring's for SHOW. For SHOW!", "Knock eight of them down. Tell each one Marlo says hello. Do it in that order, or they won't hear you."],
		"done": ["Eight! And did you say hello? ...You forgot. It's fine. It's FINE. They'll have worked it out."]},
	{"id": "grett_chowder", "who": "Grett the Weighmaster", "meal": "chowder", "gives": {"coin": 90, "plank": 4},
		"ask": ["All day I weigh fish. You know what I never want to see on a plate? That's right.", "CRAB CHOWDER. That's different. That's a crab. One bowl, and I'll see you right for planks."],
		"done": ["Oh, now. Oh, that's got weight to it. Three pound two. I'm not joking, I can tell."]},
	{"id": "fitch_bones", "who": "Fitch the Carver", "food": {"bone": 3}, "gives": {"star": 3},
		"ask": ["Wood's lovely, but it's always got opinions. Bone does as it's told.", "Three good marrow bones. Wolves have them. So do those things that come up out of the ground, if you can get them to hold still."],
		"done": ["Look at the grain on that! I'm going to make a very small ship. Then a smaller one to go in it.", "Here's some star iron. It's no good to me, it blunts the chisels."]},
	{"id": "zuzu_monkeys", "who": "Zuzu Sparks", "beat": ["powdermonkey", 3], "gives": {"coin": 120, "bomb": 5},
		"ask": ["Those little Redsails with the kegs. Do you know whose recipe that is? MINE. They came round the front and one of them went round the back.", "See to three of them. And if a keg goes off, tell me what COLOUR it was."],
		"done": ["Orange! ORANGE! They've left out the copper! Oh, that's made my week. Amateurs.", "Have some proper ones."]},
	{"id": "morel_lights", "who": "Morel the Lamplighter", "beat": ["hushlight", 3], "gives": {"coin": 120, "iron": 2},
		"ask": ["You'll have seen the ones with wings. Hushlights. They were mine, once. Lamps. I left them out one winter and they learned to manage.", "They're not happy. You can tell by how they shine. Put out three of them for me? Kindly, if it comes up."],
		"done": ["Three. Thank you. It's easier to sleep when it's dark where it ought to be.", "I kept the frames. There's always a bit of something in the bottom."]},
	{"id": "halla_soup", "who": "Halla the Harpooner", "meal": "puffcap", "gives": {"coin": 80, "iron": 2},
		"ask": ["You know what grows up here? Ice. You know what you can make with it? Water.", "They say there's a soup, from down in the marsh. PUFFCAP. They say your ears go hot. Bring me one. I haven't felt my ears since autumn."],
		"done": ["...", "I can hear my EARS. Is that right? Is that what's meant to happen? It's wonderful. Go away before I cry, it'll freeze."]},
	{"id": "tess_pie", "who": "Skipper Tess", "meal": "pie", "gives": {"fire": 6}, "after": "fort_freed",
		"ask": ["Eight months in that cage. Do you know what they fed me? Hardtack. Do you know what WITH? More hardtack.", "I used to lie there thinking about SNAPPER PIE. With the egg in. If you ever find yourself near an oven."],
		"done": ["Don't talk to me. Don't talk to me. Mmf.", "...Right. That's eight months sorted out. I took these off the fort on my way out. Fire shot. They'd only have used it on somebody."]},
	{"id": "tamsin_teeth", "who": "Tamsin the Shipwright", "beat": ["burrowmaw", 3], "gives": {"coin": 90, "plank": 6}, "after": "reach_cleared",
		"ask": ["Best nail in the world's a Burrowmaw's tooth. Goes in easy and won't come out for anyone. That's how I lost my good hammer.", "Drop three of them and I'll pick over what's left. They won't miss them. Well, they will."],
		"done": ["Beautiful. Look at that barb. I could nail a boat to the SEA with these.", "Take some planks, you'll have earned a few holes."]},
	{"id": "wren_crabs", "who": "Old Wren", "beat": ["crab", 6], "gives": {"coin": 90}, "then": "wren_eggs",
		"ask": ["I put the eggs back. A crab took one. I put it back again. A crab took the other one.", "I'm a gentle soul. Six crabs, please."],
		"done": ["Peace. Listen to that. Just wind and screaming. The nice sort, from birds."]},
	{"id": "pell_hardtack", "who": "Pell the Trader", "food": {"hardtack": 4}, "gives": {"coin": 60, "tonic": 1}, "then": "pell_claws",
		"ask": ["He loved the claws. Now he wants somewhere to SIT. Nautical.", "Four bits of hardtack. The Redsails carry it. I'm going to varnish it."],
		"done": ["Solid as a rock. Lighter than a rock. I should sell these as rocks.", "Have a tonic. Call it a commission."]},
	{"id": "quill_supper", "who": "Professor Quill", "meal": "moonfish", "gives": {"coin": 130, "iron": 2}, "then": "quill_spines",
		"ask": ["I've started chapter four again. Nights are best for it. The trouble with nights is that one falls asleep in them.", "A MOONFISH SUPPER would do it. They only bite after dark, and the ones off the dock are small enough to argue with."],
		"done": ["Remarkable. I'm awake in places I didn't know could sleep.", "Third theory's looking stronger, by the way. It might not be a joke."]},
	{"id": "halla_wolves", "who": "Halla the Harpooner", "beat": ["rimewolf", 4], "gives": {"coin": 110, "iron": 2}, "then": "halla_soup",
		"ask": ["The wolves can smell the soup on me. They sit outside. All night. BREATHING.", "Four of them. Or tell them there's none left, if you've a way with wolves."],
		"done": ["Quiet. Just the ice now, and it only creaks. Thank you."]},
	{"id": "clinker_regards", "who": "Ma Clinker", "beat": ["apprentice", 4], "gives": {"iron": 5}, "after": "ember_solved", "then": "clinker_broth",
		"ask": ["There's a forge under that volcano. The Windsmiths'. I applied there as a girl. You know what they said? TOO LOUD.", "They'd rather have those tin things. Go and give four of them my regards. With something heavy."],
		"done": ["Did they say anything? No. They wouldn't. Never did have any conversation.", "That's done me more good than the broth."]},
	{"id": "marlo_grudges", "who": "Marlo", "tally": ["grudges", 2], "gives": {"coin": 150, "iron": 3}, "then": "marlo_pirates",
		"ask": ["I've got a STACK of these letters. Great foes, all wanting another go. If I don't put somebody on, there'll be a queue, and I've only the one bench.", "Settle two of them for me. In the ring, mind. With people watching."],
		"done": ["That's what I'm TALKING about! Bench is clear. Somebody's bled on it, but it's clear."]},
	{"id": "brine_feast", "who": "Captain Brine", "meal": "feast", "gives": {"coin": 200, "iron": 5}, "then": "brine_sardines",
		"ask": ["It's my birthday. Might be. It's somebody's.", "There's a thing they used to do in the big harbours. GALEFISH FEAST. You'd need a golden one, and they come once in a blue moon. I'm not saying. I'm just saying."],
		"done": ["You never. You NEVER. A whole one!", "Sit down. No, sit. Nobody eats this on their own. ...Happy birthday, whoever it is."]},
	{"id": "brine_race", "who": "Captain Brine", "fact": ["race", "harbour", 2], "task": "come first or second in the Harbour Dash", "gives": {"coin": 110}, "then": "brine_sardines",
		"ask": ["You've met Tibbs? Big flags, small boat. He takes bets. I may have placed one. On you. I may have said you'd WON one before.", "The HARBOUR DASH. First or second. If you come third I'll have to move house, and it's a nice house."],
		"done": ["HA! I saw it from the barrel! I shouted the whole way round! Did you hear me? I was very encouraging.", "Here's your half. It's a bit more than half. Don't tell the barrel."]},
	{"id": "pell_pike", "who": "Pell the Trader", "fact": ["fish", "icepike", 1], "task": "catch an Icicle Pike off Rimehold", "gives": {"coin": 160}, "then": "pell_hardtack",
		"ask": ["He's got claws on the wall and he's sitting on biscuits. Now he wants a LIGHT. Something that hangs down and catches the sun.", "There's a fish up at Rimehold that's mostly icicle. You see where I'm going with this. Just tell me when you've got one, I'll send the boy."],
		"done": ["It drips on him, he says. It drips, and it's CROSS. He's never been happier.", "That's the lot. He's stopped answering the door. Best customer I ever had."]},
	{"id": "quill_pages", "who": "Professor Quill", "fact": ["pages", "", 4], "task": "find four pages of the Windsmiths' daybook", "gives": {"coin": 120, "iron": 1}, "then": "quill_spines",
		"ask": ["Have you seen any paper about? Old paper, torn on one side, terrible handwriting?", "It's a daybook. The Windsmiths kept one. I've had the cover for thirty years and I'd very much like to know what goes in it. Four pages would be a START."],
		"done": ["Let me see. Let me SEE. \"It is extremely keen.\" What's extremely keen? Oh, this is dreadful, it's wonderful.", "Keep them safe. Keep LOOKING. And take this, I was using it as a bookmark for a book I didn't have."]},
	{"id": "grett_eel", "who": "Grett the Weighmaster", "fact": ["fish", "glasseel", 1], "task": "catch a Glass Eel off Lenswick", "gives": {"coin": 150, "plank": 3}, "then": "grett_chowder",
		"ask": ["There's an eel, off Lenswick, you can see straight through. A man put one on my scale once. Scale went down. Nothing on it. I didn't sleep.", "Catch one. Tell me it's REAL. That's all I want."],
		"done": ["Real. You've had one in your HANDS. So it weighs something, and it's there, and I'm not...", "Right. Good. I'm going to have a sit down. Take some planks. Take the scale. No, leave the scale."]},
	{"id": "morel_lens", "who": "Morel the Lamplighter", "fact": ["lens", "", 3], "task": "light the three crystals on Lenswick", "gives": {"iron": 4}, "then": "morel_lights",
		"ask": ["There's a woman's workshop out on Lenswick. Ada, she was called. She made the glass for every lamp I've ever lit.", "She left a beam on when she went. It's been shining at nothing for two hundred years. Would you turn it to where it was going?"],
		"done": ["All three. I saw it from here. I thought it was the dawn, and then I thought, no. That's hers.", "She'd have offered you tea. She took my good kettle, so I can't."]},
	{"id": "fitch_plot", "who": "Fitch the Carver", "fact": ["built", "", 3], "task": "put up three things on your Plot", "gives": {"star": 2, "coin": 80}, "after": "plot_owned", "then": "fitch_bones",
		"ask": ["You've bought an ISLE? With nothing on it? And you didn't come to ME?", "Well, get three things up on it. Anything. I can't put a carving on a view. Then come and tell me, and I'll not charge you for the advice."],
		"done": ["Three! Standing? All of them? Upright?", "Then you're doing better than I did. Mine's a boat now. It was meant to be a shed. Here, for the doorknobs."]},
	{"id": "zuzu_fuse", "who": "Zuzu Sparks", "fact": ["hunt", "fusewick", 1], "task": "see to Little Fusewick, off the hunt board", "gives": {"coin": 130, "bomb": 5}, "then": "zuzu_monkeys",
		"ask": ["You remember my recipe got out the back? I know who carried it. LITTLE FUSEWICK. He's on that board of Ma Clinker's, at the forge.", "He used to work here. He was my best student. He was my ONLY student. He took the fringe off my good curtains for wicks."],
		"done": ["Did he go off like a rocket or like a squib? ...Rocket. That's my boy.", "I'm not crying, it's sulphur. Take these, he'd only have wasted them."]},
	{"id": "tess_needle", "who": "Skipper Tess", "fact": ["race", "needle", 1], "task": "come first in the Needle", "gives": {"coin": 140, "iron": 3}, "after": "fort_freed", "then": "tess_pie",
		"ask": ["Before the fort, I held the record for the NEEDLE. All corners, that one. I held it nine years. Then I was in a cage for eight months and Ferris Quick got it.", "FERRIS. He eats while he steers. Go and beat him for me."],
		"done": ["First! And what was he eating? ...PIE? He was eating pie at me?", "It's all right. You won. It's all right. Here. I'll have the record off you next year."]},
	{"id": "wren_fine", "who": "Old Wren", "food": {"fine": 2}, "gives": {"coin": 110, "tonic": 1}, "then": "wren_crabs",
		"ask": ["The eggs have hatched! They're the ugliest things I've ever loved. And they've VIEWS. They won't touch a sardine.", "Two really good fish, please. From somewhere that isn't a dock. They can tell."],
		"done": ["Look at them go. No manners at all. That one's going to eat somebody important one day.", "Thank you, dear. Have a tonic. I was going to give it to the birds."]},
]
const ENOUGH := 20             # favours done before everybody clubs together for a sail
const BEASTS := {"spinejack": "Spinejacks", "pirate": "Redsails", "powdermonkey": "Powder Monkeys", "hushlight": "Hushlights", "burrowmaw": "Burrowmaws", "crab": "crabs", "rimewolf": "rimewolves", "apprentice": "Apprentices"}
const SULK := 240.0            # seconds before somebody you turned down asks again

var main: Node
var done: Array = []
var active := {}               # id: how many so far
var met := {}                  # who: how often you've talked
var asked_at := {}
var next := {}                 # what somebody means to bring up once you've finished talking
var near := Vector3.ZERO
var pause := 0.0


static func info(id: String) -> Dictionary:
	for f in LIST:
		if f.id == id:
			return f
	return {}


func _short(who: String) -> String:
	return who.get_slice(" the ", 0)


func goal(f: Dictionary) -> int:
	return int(f.beat[1]) if f.has("beat") else int(f.tally[1]) if f.has("tally") else 1


func so_far(f: Dictionary) -> int:
	if f.has("tally"):
		return int(main.renown.counts.get(f.tally[0], 0)) - int(active.get(f.id, 0))
	return int(active.get(f.id, 0))


func ready(f: Dictionary) -> bool:
	if f.has("food"):
		return f.food.keys().all(func(k): return int(main.galley.larder.get(k, 0)) >= int(f.food[k]))
	if f.has("meal"):
		return main.galley.bag.has(f.meal)
	if f.has("fact"):
		return _true(f.fact)
	return so_far(f) >= goal(f)


func _true(q: Array) -> bool:
	## Things that are simply so, or not yet.
	match q[0]:
		"race": return int(main.regatta.best.get(q[1], 9)) <= int(q[2])
		"fish": return main.fish_log.has(q[1])
		"pages": return main.pages.size() >= int(q[2])
		"lens": return main.lens_lit.size() >= int(q[2])
		"built": return main.homestead.built.size() >= int(q[2])
		"hunt": return main.hunts.done.has(q[1]) or main.hunts.ever.has(q[1])
	return false


func wants(f: Dictionary) -> String:
	## What's still to do, in a few words.
	if f.has("food"):
		return "bring " + GalleyScript._list(f.food)
	if f.has("meal"):
		return "cook %s" % GalleyScript.dish(f.meal).name
	if f.has("fact"):
		return f.task
	if f.has("tally"):
		return "settle grudges in the ring (%d of %d)" % [clampi(so_far(f), 0, goal(f)), goal(f)]
	return "beat %s (%d of %d)" % [BEASTS[f.beat[0]], mini(so_far(f), goal(f)), goal(f)]


func line(f: Dictionary) -> String:
	return "%s: %s" % [_short(f.who), "go and tell them it's done" if ready(f) and (f.has("beat") or f.has("tally") or f.has("fact")) else "take it to them" if ready(f) else wants(f)]


func lines() -> Array:
	return LIST.filter(func(f): return active.has(f.id)).map(line)


func offer_from(who: String) -> Dictionary:
	for f in LIST:
		if f.who != who or done.has(f.id) or active.has(f.id):
			continue
		if f.has("after") and not bool(main.get(f.after)) or f.has("then") and not done.has(f.then):
			continue
		return f
	return {}


func due_to(who: String) -> Dictionary:
	for f in LIST:
		if f.who == who and active.has(f.id) and ready(f):
			return f
	return {}


func nod(who: String) -> String:
	## The mark over their head: something to hand over, something to ask, or nothing.
	if not due_to(who).is_empty():
		return "!"
	if int(met.get(who, 0)) >= 1 and _willing(who) and not offer_from(who).is_empty():
		return "?"
	return ""


func _willing(who: String) -> bool:
	return main.playtime - float(asked_at.get(who, -SULK)) >= SULK


func talk(who: String, usual: Callable) -> void:
	## Everybody's "E Talk to" goes through here first.
	var was := int(met.get(who, 0))
	met[who] = was + 1
	if main.attic.due(who) >= 0:
		main.attic.hand_back(who)
		return
	var f := due_to(who)
	if not f.is_empty():
		_hand_over(f)
		return
	for a in LIST:
		if a.who == who and active.has(a.id):
			main.hud.toast(line(a), "letter", 5.0)
	usual.call()
	f = offer_from(who)
	next = f if was >= 1 and not f.is_empty() and _willing(who) else {}
	near = main.player.global_position
	pause = 0.35


func _process(delta: float) -> void:
	## Business first. Then, as you turn to go: "One more thing."
	if next.is_empty() or main.state == "dialog":
		pause = 0.35
		return
	if main.state != "play" or main.player.in_boat or main.arena.active or main.raid_state == "on" or main.player.global_position.distance_to(near) > 5.0:
		next = {}
		return
	pause -= delta
	if pause <= 0.0:
		var f := next
		next = {}
		_offer(f)


func _offer(f: Dictionary) -> void:
	asked_at[f.who] = main.playtime
	main.open_dialog(f.who, f.ask, ["I'll see to it", "Not now"], func(c: int):
		if c == 0:
			take(f.id))


func take(id: String) -> void:
	var f := info(id)
	active[id] = int(main.renown.counts.get(f.tally[0], 0)) if f.has("tally") else 0
	main.play_sfx("tick")
	main.hud.toast("A favour for %s: %s." % [_short(f.who), wants(f)], "letter", 7.0)
	main.save_game()


func felled(kind: String) -> void:
	for f in LIST:
		if f.has("beat") and f.beat[0] == kind and active.has(f.id) and so_far(f) < goal(f):
			active[f.id] = so_far(f) + 1
			main.hud.toast(line(f), "letter", 3.5)


func _hand_over(f: Dictionary) -> void:
	if f.has("food"):
		for k in f.food:
			main.galley.larder[k] = int(main.galley.larder[k]) - int(f.food[k])
	if f.has("meal"):
		main.galley.bag.erase(f.meal)
	active.erase(f.id)
	done.append(f.id)
	asked_at[f.who] = main.playtime - SULK + 45.0      # give them a moment before the next
	var got: Array = []
	for k in f.gives:
		var n := int(f.gives[k])
		match k:
			"coin":
				main.glass += n
				got.append("%d doubloons" % n)
			"iron":
				main.might.iron += n
				got.append("%d storm iron" % n)
			"tonic":
				main.tonics = mini(main.tonics + n, 2)
				got.append("a Revive Tonic")
			"plank":
				main.planks = mini(main.planks + n, main.plank_cap())
				got.append("%d planks" % n)
			"bomb":
				main.bombs = mini(main.bombs + n, main.bomb_cap()) if main.has_bombs else main.bombs
				got.append("%d bombs" % n)
			"star":
				main.star_iron += n
				got.append("%d star iron" % n)
			"fire":
				main.fire_shot += n
				got.append("%d fire shot" % n)
	main.play_sfx("pearl")
	main.renown.count("favours")
	var pages: Array = f.done.duplicate()
	pages[-1] += "\n(+ %s)" % ", ".join(got)
	if done.size() == ENOUGH:
		pages.append("(Word's got about. Somebody's left a sail on your boat, sewn out of a bit of everyone's. Ask Pell to put it up.)")
	main.save_game()
	main.open_dialog(f.who, pages)


func pack() -> Dictionary:
	return {"done": done, "active": active, "met": met}


func unpack(d: Dictionary) -> void:
	done = Array(d.get("done", [])).filter(func(id): return not info(id).is_empty())
	active = {}
	var a: Dictionary = d.get("active", {})
	for id in a:
		if not info(id).is_empty():
			active[id] = int(a[id])
	met = d.get("met", {})
