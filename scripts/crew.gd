extends Node3D
## The hands who sail with you. Each is met somewhere, asks to come along, takes
## one of two berths and is good at one thing. They talk while you sail, and the
## longer they're aboard the more they'll tell you when you're back on Home Isle.

const Land = preload("res://scripts/land.gd")
const Fighter = preload("res://scripts/fighter.gd")
const SubtitlesScript = preload("res://scripts/subtitles.gd")

const BERTHS := 2
const TALE_TIME := 300.0
const HANDS := {
	"bex": {"name": "Bex Thorn", "job": "gunner", "perk": "loads the cannon a quarter faster", "vet": "the cannon loads twice as fast", "act": "lookout", "spot": Vector3(0.60, 0.62, -1.95), "yaw": -0.5, "bench": Vector3(11.0, 1.39, 5.6)},
	"pike": {"name": "Dunmore Pike", "job": "lookout", "perk": "calls out sails, stars and big fish", "vet": "sees twice as far", "act": "lookout", "spot": Vector3(0.0, 6.16, -0.42), "yaw": 0.0, "bench": Vector3(12.4, 0.96, 4.2)},
	"mags": {"name": "Mags Underhill", "job": "bosun", "perk": "sails set twice as fast, tighter turns", "vet": "and a tenth more speed", "act": "idle", "spot": Vector3(-0.62, 0.62, 0.05), "yaw": 0.7, "bench": Vector3(9.6, 1.39, 7.8)},
	"pudding": {"name": "Pudding", "job": "cook", "perk": "hot dinners: two more health while he's aboard", "vet": "four more health", "act": "sit", "spot": Vector3(-0.62, 1.02, 0.80), "yaw": 1.2, "bench": Vector3(6.6, 1.85, 8.4)},
	"ines": {"name": "Ines Quayle", "job": "surgeon", "perk": "patches you up as you sail", "vet": "and brings you round once a voyage", "act": "idle", "spot": Vector3(0.62, 0.62, -0.35), "yaw": -1.0, "bench": Vector3(13.2, 0.88, 1.2)},
}
const ORDER := ["mags", "pike", "bex", "pudding", "ines"]

const MEET := {
	"mags": {"isle": "Driftmarket", "at": Vector3(2.6, 1.35, -7.8), "yaw": 2.9, "act": "idle", "need": "always",
		"pages": ["\"You've got a boat. I can smell a boat on a person. Rope, tar and bad decisions.\"",
			"\"Mags Underhill. Bosun, thirty-nine years. I'd still be one, only my last ship and I had a disagreement about a reef, and the reef won.\"",
			"\"Trouble is, the landlord's holding my sea chest against a tab. Sixty doubloons. Settle it and I'll have your sails up before you've finished asking.\""],
		"options": ["Settle her tab  (60 doubloons)", "Maybe later"], "cost": 60, "yes": "\"Ha! Right then. First rule: nobody touches my marlinspike. Second rule: we sing.\""},
	"pike": {"isle": "Home Isle", "at": Vector3(17.4, 0.75, -0.3), "yaw": 1.6, "act": "wave", "need": "home",
		"pages": ["\"You're the one. With the table. I saw it from here. You shoved a man, and he went in the SEA, and he had a BADGE on.\"",
			"\"Pike. Dunmore Pike. I'm a lookout, which is awkward, because I don't care for heights. But I care for not-seeing-things a good deal less.\"",
			"\"I could sit in your crow's nest and shout. I'm very good at shouting. I've been told it's mostly what I do.\""],
		"options": ["Climb aboard, Pike", "Not just now"], "cost": 0, "yes": "\"Oh. Oh good. Is it, er. Is it a tall one?\""},
	"bex": {"isle": "", "at": Vector3.ZERO, "yaw": 0.0, "act": "idle", "need": "prize",
		"pages": [], "options": [], "cost": 0, "yes": ""},
	"pudding": {"isle": "Brawler's Ring", "at": Vector3(-8.0, 1.85, 7.0), "yaw": 0.4, "act": "idle", "need": "arena",
		"pages": ["The biggest man you have ever seen is holding a very small teacup.",
			"\"I saw you win. I fought in that ring once. I said sorry to the crab and then it was all a bit difficult.\"",
			"\"I'm really a cook. People don't let you say that, when you're this shape. Do you have a galley? It can be a bucket. I've worked with a bucket.\""],
		"options": ["You're hired, Pudding", "Let me think about it"], "cost": 0, "yes": "\"Oh, that's lovely. I'll bring my ladle. I've got the one.\""},
	"ines": {"isle": "Wreckers' Reach", "at": Vector3(-7.0, 1.85, 8.2), "yaw": -0.6, "act": "lookout", "need": "reach",
		"pages": ["A woman with a copper collar is looking at the sea the way other people look at a closed door.",
			"\"You cleared out the wreckers. Good. They charged me forty doubloons to be told there was nothing down there.\"",
			"\"Ines Quayle. I'm a surgeon. I also dive, which is the opposite of a surgeon: you go into something and hope nothing comes out. I'd like to be further out than this. Could you use a doctor?\""],
		"options": ["We could always use a doctor", "Not today"], "cost": 0, "yes": "\"Thank you. I'll need boiled water, clean linen, and for you to stop running into rocks.\""},
}

const TALES := {
	"mags": [
		"\"You want to know about the reef? Everyone does. The Merry Widow, she was called. Forty-foot ketch. I had the watch.\nI'd told the captain there was no reef there. I was very firm about it.\"",
		"\"I lost her at dice, you know. Not to the reef. That's the story I tell. Bo had two sixes and a face like a boiled sweet.\nI walked home along the bottom of the harbour so nobody would see me crying.\"",
		"Mags is holding something the size of a shoe. It's a ship. It has little brass guns.\n\"I went back and played him for her. Turns out it was never the real one he won, it was the model off the captain's desk. The real one's hauling turnips.\nI've been sad about turnips for nine years. Pass me that rope.\""],
	"pike": [
		"\"When I was six I saw a light, far out, under the water. Green. It went along beside the ferry for an hour. I told everyone.\nThey've called me Lanterns ever since. My own mother.\"",
		"\"I went up a mast to look for it again. That's the only reason I ever learned to climb. I look down once a day, to be polite, and then I'm sick in my hat.\"",
		"\"I saw it. Last night, off the bow, while you were steering. Same green. I didn't shout.\nI thought, no. This one's just for me. ...I did tell Pudding. Pudding cried. It was very nice.\""],
	"bex": [
		"\"You keep looking at the scarf. It's Redsail red, yes. I was on their books from when I was nine. Carrying powder.\nDon't make a face. They fed us.\"",
		"\"There was a boat, a fishing smack. She'd struck her colours. I'd already lit the fuse. The officer said it was good shooting.\nHe gave me a medal for it. I've still got it. I keep it so I don't forget what they give medals for.\"",
		"The scarf is gone. Her neck looks cold.\n\"I found him. The one who lived. He's got a bakery on Breezy. I said who I was and he looked at me for a long time and then he gave me a bun.\nI don't know what it means. It was a good bun. I tied the scarf to his gate.\nThe Admiral's my mother, by the way. In case it comes up.\""],
	"pudding": [
		"\"They called me the Wall. I'd stand there and people would run at me and fall down, and everybody clapped.\nI used to help them up after. You're not supposed to.\"",
		"\"My mam made a soup. I can't get it right. I've tried it with the ribbon-kelp and the little orange crabs and a boot.\nThe boot was a mistake but it was closer than you'd think.\"",
		"Pudding puts a bowl in front of you. He is watching you very carefully.\nIt is, without question, the worst soup you have ever tasted.\n\"That's it,\" he says, and his whole face goes. \"That's the one. She was a terrible cook.\""],
	"ines": [
		"\"My brother had the bell and I had the hose. That's how it works: one goes down, one stays up and counts.\nI'm very good at counting.\"",
		"\"Four hundred and eleven. That's when it stopped pulling. I still do it, on the edge of sleep. I get as far as four hundred and I wake up.\"",
		"\"I went over the side at dawn while you were all snoring. Just the collar and a rope, off Coilwater way. I found the bell.\nHe'd got out. The hatch was open from the inside. There were his initials on it, and underneath, NOT YOUR FAULT, IDIOT.\nSo he's alive, or he was, and he's annoyed with me. I slept nine hours. Did I miss anything?\""],
}

# event: lines. {isle} and {side} are filled in.
const BANTER := {
	"isle": {"mags": ["{isle}. I was married there once. Briefly.", "There's {isle}. Mind the shallows, they don't mind you."], "pike": ["{isle}! Off the {side}! Lovely and flat, that one.", "That's {isle}. I can see somebody's washing."],
		"bex": ["{isle}. We never took {isle}. Too many geese.", "Somebody on {isle} is waving. Is that friendly waving?"], "pudding": ["Ooh, {isle}. They do a nice cheese.", "Can we stop at {isle}? No? No, that's all right."], "ines": ["{isle}. Good water off there. Clear to twelve fathoms.", "Is anyone on {isle} ill? I'm only asking."]},
	"night": {"mags": ["Stars are out. If you're lost, ask Pike. If Pike's lost, ask me."], "pike": ["I like the dark. You can't see how high up you are."], "bex": ["Night like this, a gun flash shows for five miles. Just so you know."], "pudding": ["There's cocoa. It's mostly cocoa."], "ines": ["Quiet, isn't it. It's never quiet underneath."]},
	"rain": {"mags": ["Bit of rain never hurt anybody. Bit of lightning, now."], "pike": ["I'm WET. I'm wet and I'm HIGH UP."], "bex": ["Keep that powder covered!"], "pudding": ["That's the washing-up done, then."], "ines": ["If anybody sneezes, I want to know about it."]},
	"squall": {"mags": ["HOLD ON TO SOMETHING! NOT ME!"], "pike": ["Can I come down? I'd like to come down."], "bex": ["I've been shot at in better weather than this!"], "pudding": ["The soup! Somebody hold the soup!"], "ines": ["One hand for yourself, one for the ship!"]},
	"holed": {"mags": ["Water's meant to stay OUTSIDE, skipper!"], "pike": ["We appear to be getting shorter!"], "bex": ["That's gone right through! I can see a fish!"], "pudding": ["My galley's floating. It's not meant to do that."], "ines": ["Plug the hole! I'll count the seconds."]},
	"bump": {"mags": ["That was an island. They're the ones that don't move."], "pike": ["I did say. I said ROCK. I said it twice."], "bex": ["Were we aiming for that?"], "pudding": ["Sorry! Oh. That was you. Sorry anyway."], "ines": ["I'd prefer to treat injuries, not collect them."]},
	"fight": {"mags": ["Redsails! Get us side-on, and mind my paintwork!"], "pike": ["Red sails! That's bad! That's the bad colour!"], "bex": ["I know that rig. They always shoot high. Get in close."], "pudding": ["I'll put the good plates away."], "ines": ["I'm laying out bandages. No reason."]},
	"sunk": {"mags": ["Down she goes! Hats off, everyone. Not yours, Pudding, it's raining."], "pike": ["They've got boats! They're all in the boats! I counted!"], "bex": ["Good. Clean. Nobody lit a fuse they didn't have to."], "pudding": ["Shall I throw them some biscuits?"], "ines": ["Everyone out? Everyone out. Good."]},
	"fish": {"mags": ["Now THAT'S a supper!"], "pike": ["It looked at me. All the way up."], "bex": ["Bigger than my first boat."], "pudding": ["Oh, you beauty. I've got just the bucket."], "ines": ["Fascinating. May I have the liver?"]},
	"star": {"mags": ["Make a wish. I always wish for rope."], "pike": ["STARBOARD! No! PORT! No! It's landed!"], "bex": ["Never get used to that."], "pudding": ["Is it hot? Don't lick it, Pike."], "ines": ["They fizz when they touch the water. I'd like to know why."]},
	"calm": {"mags": ["Bit slack, that sheet. I'm only saying."], "pike": ["Nothing! I can see absolutely nothing! It's going very well!"], "bex": ["Quiet. I don't trust quiet."], "pudding": ["Does anybody want a biscuit? They're only a bit wet."], "ines": ["You're favouring your left arm. Come and see me."]},
}

var main: Node
var subs: CanvasLayer
var hired: Array = []
var aboard: Array = []
var time_with := {}
var told := {}
var figures := {}
var deck := {}
var said := {}
var quiet := 20.0
var heal_t := 0.0
var call_t := 6.0
var called := {}
var saved_once := false
var last := {"night": false, "rain": false, "squall": false, "holes": 0, "isle": "", "fight": false}
var calm_t := 60.0


func build() -> void:
	subs = SubtitlesScript.new()
	add_child(subs)
	for id in ORDER:
		var h: Dictionary = HANDS[id]
		# Where they're first met.
		var m: Dictionary = MEET[id]
		if m.isle != "":
			var at: Vector3 = _isle_pos(m.isle) + m.at
			_stand(id, "meet", at, m.yaw, m.act)
			main.add_interactable(at, 2.8, "E  Talk to the stranger", _meet.bind(id), func(): return not hired.has(id) and _ready_to_meet(id))
		# Where they wait on Home Isle.
		_stand(id, "bench", h.bench, atan2(h.bench.x, h.bench.z) + PI * 0.5, "idle" if h.act != "sit" else "lookout")
		main.add_interactable(h.bench, 2.6, "E  Talk to " + str(h.name), _talk.bind(id), func(): return hired.has(id) and not aboard.has(id))
	refresh()


func _isle_pos(n: String) -> Vector3:
	for isl in main.islands:
		if isl.name == n:
			return isl.pos
	return Vector3.ZERO


func _stand(id: String, where: String, at: Vector3, yaw: float, act: String) -> void:
	var f = Fighter.crew(self, id, act, at, yaw, 0.96)
	f.visible = false
	f.set_process(false)
	figures[id + ":" + where] = f


func _ready_to_meet(id: String) -> bool:
	match MEET[id].need:
		"always": return true
		"home": return main.lease.ours("Home Isle")
		"arena": return main.arena_won
		"reach": return main.reach_cleared
	return false


func has(id: String) -> bool:
	return aboard.has(id)


func veteran(id: String) -> bool:
	return int(told.get(id, 0)) >= 3


func reload_mult() -> float:
	return (0.5 if veteran("bex") else 0.75) if has("bex") else 1.0


func extra_health() -> int:
	return (4 if veteran("pudding") else 2) if has("pudding") else 0


# ------------------------------------------------------------------ hiring

func _meet(id: String) -> void:
	var m: Dictionary = MEET[id]
	main.open_dialog(HANDS[id].name if id != "pudding" else "Pudding", m.pages, m.options, func(c):
		if c != 0:
			return
		if main.glass < int(m.cost):
			main.open_dialog(HANDS[id].name, ["\"That's not sixty. I can count, you know. It's most of the job.\""])
			return
		main.glass -= int(m.cost)
		join(id, m.yes))


func join(id: String, words: String) -> void:
	hired.append(id)
	var h: Dictionary = HANDS[id]
	var berth := ""
	if aboard.size() < BERTHS:
		aboard.append(id)
		berth = "%s takes a berth aboard." % h.name
	else:
		berth = "Both berths are full, so %s will wait on Home Isle. Swap hands there any time." % h.name
	refresh()
	main.play_sfx("heart")
	main.save_game()
	main.open_dialog(h.name, [words, "%s has joined your crew!\n%s: %s.\n%s" % [str(h.name).to_upper(), str(h.job).capitalize(), h.perk, berth]])


func _talk(id: String) -> void:
	var h: Dictionary = HANDS[id]
	var pages: Array = []
	var n := int(told.get(id, 0))
	if n < 3 and float(time_with.get(id, 0.0)) >= TALE_TIME * (n + 1):
		pages.append(TALES[id][n])
		told[id] = n + 1
		if n + 1 == 3:
			pages.append("%s has found their feet.\nNow: %s." % [h.name, h.vet])
			main.play_sfx("heart")
			main.call_deferred("save_game")
	else:
		pages.append({"mags": "\"Ready when you are. I've been ready since breakfast.\"", "pike": "\"I've been practising. On a chair.\"", "bex": "\"Guns are clean. Your floor isn't.\"",
			"pudding": "\"I made you a sandwich. I made everyone a sandwich.\"", "ines": "\"Pulse is fine. Mine, I mean. I haven't checked yours.\""}[id])
	var opts: Array = []
	var acts: Array = []
	if aboard.size() < BERTHS:
		opts.append("Come aboard, %s  (%s)" % [str(h.name).split(" ")[0], h.vet if veteran(id) and id != "mags" and id != "ines" else h.perk])
		acts.append("")
	else:
		for other in aboard:
			opts.append("Take %s's berth" % str(HANDS[other].name).split(" ")[0])
			acts.append(other)
	opts.append("See you later")
	main.open_dialog(h.name, pages, opts, func(c):
		if c >= acts.size():
			return
		if acts[c] != "":
			aboard.erase(acts[c])
		aboard.append(id)
		refresh()
		main.play_sfx("chime")
		main.hud.show_message("%s is aboard." % h.name, 2.0)
		main.save_game())


func revive() -> bool:
	## Ines, once she's settled in, gets you back on your feet one time per voyage.
	if not has("ines") or not veteran("ines") or saved_once:
		return false
	saved_once = true
	main.player.health = maxi(main.player.max_health / 2, 2)
	main.player.invuln = 2.5
	main.play_sfx("heart")
	main.hud.flash(Color(0.6, 1.0, 0.9, 0.7), 0.8)
	subs.line("Ines", "Not today. Up you get. That's your one.")
	return true


func refresh() -> void:
	## Puts everyone where they should be.
	for id in ORDER:
		var f: Node3D = figures.get(id + ":meet")
		if f:
			f.visible = not hired.has(id) and _ready_to_meet(id)
		figures[id + ":bench"].visible = hired.has(id) and not aboard.has(id)
	for id in deck.keys():
		if not aboard.has(id):
			deck[id].queue_free()
			deck.erase(id)
	for id in aboard:
		if not deck.has(id) and main.boat:
			var h: Dictionary = HANDS[id]
			var s := 0.80 if id == "pudding" else 0.90
			deck[id] = Fighter.crew(main.boat.visual, id, h.act, h.spot, h.yaw, s)
	var p = main.player
	if p:
		var want: int = 6 + main.heart_upgrades * 2 + extra_health() + (4 if main.lease.ours("The Mainland") else 0) + main.galley.hearts() + main.homestead.hearts() + main.works.hearts()
		if p.max_health != want:
			p.health += maxi(want - p.max_health, 0)
			p.max_health = want
			p.health = mini(p.health, want)


# ------------------------------------------------------------------ at sea

func _process(delta: float) -> void:
	if main.player == null or main.cam_rig == null:
		return
	var at: Vector3 = main.cam_rig.global_position
	for k in figures:
		var f: Node3D = figures[k]
		if f.visible:
			var near := f.global_position.distance_squared_to(at) < 3600.0
			if f.is_processing() != near:
				f.set_process(near)
	if fmod(main.time, 2.0) < delta:
		for id in ORDER:
			var mf: Node3D = figures.get(id + ":meet")
			if mf and not mf.visible and not hired.has(id) and _ready_to_meet(id):
				mf.visible = true
	if main.state != "play" or not main.player.in_boat or aboard.is_empty():
		return
	for id in aboard:
		time_with[id] = float(time_with.get(id, 0.0)) + delta
	if has("ines") and main.player.health < main.player.max_health:
		heal_t += delta
		if heal_t > (9.0 if veteran("ines") else 14.0):
			heal_t = 0.0
			main.player.health += 1
			main.play_sfx("heart")
	_events(delta)
	if has("pike"):
		_lookout(delta)


func _events(delta: float) -> void:
	quiet = maxf(quiet - delta, 0.0)
	calm_t -= delta
	var night: bool = main.night > 0.6
	if night and not last.night:
		say("night")
	last.night = night
	var wet: bool = main.rain > 0.5
	if wet and not last.rain:
		say("rain")
	last.rain = wet
	var sq: bool = main.squall_at(main.boat.global_position) > 0.4
	if sq and not last.squall:
		say("squall", true)
	last.squall = sq
	if main.boat.holes.size() > last.holes:
		say("holed", main.boat.holes.size() >= 2)
	last.holes = main.boat.holes.size()
	var fight := false
	for s in get_tree().get_nodes_in_group("sloops"):
		if s.engaged:
			fight = true
			break
	if fight and not last.fight:
		say("fight", true)
	last.fight = fight
	var close := ""
	for isl in main.islands:
		if isl.name != "" and Vector2(isl.pos.x - main.boat.global_position.x, isl.pos.z - main.boat.global_position.z).length() < Land.reach(isl, main.boat.global_position) + 34.0:
			close = isl.name
			var side: float = main.boat.forward().cross(isl.pos - main.boat.global_position).y
			if close != last.isle and close != "Home Isle":
				say("isle", false, {"isle": close, "side": "port" if side > 0.0 else "starboard"})
	if close == "Home Isle":
		saved_once = false
	last.isle = close
	if calm_t <= 0.0:
		calm_t = randf_range(70.0, 130.0)
		if not fight and not sq:
			say("calm")


func say(event: String, urgent := false, fill := {}) -> void:
	## One of the hands speaks up. Never too often, never the same line twice.
	if aboard.is_empty() or not BANTER.has(event) or main.state != "play" or not main.player.in_boat:
		return
	if quiet > 0.0 and not (urgent and quiet < 30.0):
		return
	var pool: Array = []
	for id in aboard:
		for line in BANTER[event].get(id, []):
			if not said.has(line):
				pool.append([id, line])
	if pool.is_empty():
		return
	var pick: Array = pool[randi() % pool.size()]
	said[pick[1]] = true
	quiet = 42.0
	calm_t = maxf(calm_t, 45.0)
	subs.line(str(HANDS[pick[0]].name).split(" ")[0], str(pick[1]).format(fill))
	if deck.has(pick[0]) and is_instance_valid(deck[pick[0]]):
		deck[pick[0]].rig.mat.set_shader_parameter("talk", 1.0)
		var f = deck[pick[0]]
		get_tree().create_timer(3.0).timeout.connect(func():
			if is_instance_valid(f):
				f.rig.mat.set_shader_parameter("talk", 0.0))


func _lookout(delta: float) -> void:
	call_t -= delta
	if call_t > 0.0:
		return
	call_t = 2.5
	var reach := 170.0 if veteran("pike") else 95.0
	var here: Vector3 = main.boat.global_position
	for kind in [["sloops", "Red sails"], ["fallen_stars", "Star down"], ["biggame", "Big fish"], ["merchants", "A merchant"], ["flotsam", "Something floating"]]:
		for n in get_tree().get_nodes_in_group(kind[0]):
			var id: int = n.get_instance_id()
			if called.has(id):
				continue
			var d: Vector3 = n.global_position - here
			d.y = 0.0
			if d.length() < reach and d.length() > 26.0:
				called[id] = true
				subs.line("Pike", "%s, %s!" % [kind[1], bearing(d)])
				call_t = 9.0
				quiet = maxf(quiet, 8.0)
				return


func bearing(d: Vector3) -> String:
	var a: float = rad_to_deg(main.boat.forward().signed_angle_to(d.normalized(), Vector3.UP))
	if absf(a) < 25.0:
		return "dead ahead"
	if absf(a) > 150.0:
		return "astern"
	var side := "port" if a > 0.0 else "starboard"
	return ("off the %s bow" if absf(a) < 65.0 else ("to %s" if absf(a) < 115.0 else "off the %s quarter")) % side


# ------------------------------------------------------------------ keeping

func pack() -> Dictionary:
	return {"hired": hired, "aboard": aboard, "time": time_with, "told": told}


func unpack(d: Dictionary) -> void:
	hired = d.get("hired", []).filter(func(i): return HANDS.has(i))
	aboard = d.get("aboard", []).filter(func(i): return hired.has(i))
	time_with = d.get("time", {})
	told = d.get("told", {})
