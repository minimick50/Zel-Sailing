extends Node3D
## Who lives where. They're all somebody: every one has a name, and the same patch it had yesterday.
## Meet enough of them and word gets about.

const Land = preload("res://scripts/land.gd")
const AnimalScript = preload("res://scripts/animal.gd")

# form: how it's put together. stand: how high its middle is. room: how far it strays. shy: how near is too near.
# bolt: how it leaves, if it leaves. voice, and about how often. pats: what comes of it.
const KINDS := {
	"sheep": {"form": "quad", "stand": 0.36, "walk": 0.7, "run": 4.2, "room": 5.0, "shy": 1.5, "voice": "baa", "every": 16.0, "name": "sheep",
		"coats": [{}, {0: Color(0.90, 0.84, 0.72)}, {}, {0: Color(0.36, 0.32, 0.32), 2: Color(0.16, 0.13, 0.14)}],
		"pats": ["It's mostly wool. You can't find where it starts.", "It goes on chewing, but it's a different sort of chewing.", "Warm. Slightly damp. Hums a bit."]},
	"cow": {"form": "quad", "stand": 0.62, "walk": 0.6, "run": 3.2, "room": 6.0, "shy": 0.0, "voice": "moo", "every": 22.0, "name": "cow",
		"coats": [{}, {0: Color(0.42, 0.24, 0.14)}, {0: Color(0.92, 0.76, 0.50)}, {0: Color(0.20, 0.15, 0.15)}],
		"pats": ["There's an eye in there somewhere. It's a kind one.", "It breathes on you. It's like being next to a kettle.", "You've been leaned on by a cow. You'll know about that tomorrow."]},
	"pig": {"form": "quad", "stand": 0.24, "walk": 0.8, "run": 4.4, "room": 4.0, "shy": 0.0, "voice": "oink", "every": 11.0, "graze": 0.55, "name": "pig",
		"coats": [{}, {0: Color(0.72, 0.50, 0.42), 1: Color(0.84, 0.62, 0.54)}, {2: Color(0.96, 0.66, 0.62)}],
		"pats": ["It's checking your pockets. It's very thorough.", "Bristly. Like a friendly broom.", "It looks at you as if you'd said something clever."]},
	"deer": {"form": "quad", "stand": 0.68, "walk": 0.9, "run": 7.5, "room": 8.0, "shy": 8.0, "bolts_for": 3.6, "voice": "bark", "every": 34.0, "name": "deer",
		"coats": [{}, {0: Color(0.62, 0.36, 0.20)}],
		"pats": ["You don't breathe. It doesn't either. Then it does.", "Its nose is cold and it's got very good manners.", "It'll tell the others about this. They won't believe it."]},
	"fox": {"form": "quad", "stand": 0.27, "walk": 1.3, "run": 6.5, "room": 9.0, "shy": 6.5, "bolt": "hole", "bolts_for": 2.8, "voice": "yip", "every": 26.0, "graze": 0.4, "sleeps": false, "name": "fox",
		"coats": [{}, {0: Color(0.72, 0.30, 0.12)}],
		"pats": ["You're missing a button now. You'll find that out later.", "It sits on your foot. That's a compliment, probably.", "It lets you, on the understanding that nobody hears about it."]},
	"cat": {"form": "quad", "stand": 0.20, "walk": 0.9, "run": 5.5, "room": 5.0, "shy": 0.0, "voice": "miaow", "purr": "purr", "every": 19.0, "graze": 0.12, "sleeps": false, "follows": true, "name": "cat",
		"coats": [{}, {0: Color(0.16, 0.14, 0.17), 1: Color(0.20, 0.18, 0.21), 2: Color(0.95, 0.80, 0.26)}, {0: Color(0.62, 0.62, 0.66)}, {0: Color(0.95, 0.92, 0.86), 2: Color(0.45, 0.72, 0.95)}, {0: Color(0.46, 0.34, 0.26)}],
		"pats": ["Permitted.", "It's decided you live here now.", "That's enough. ...No, go on. ...That's ENOUGH."]},
	"rabbit": {"form": "hop", "stand": 0.115, "walk": 1.2, "run": 6.0, "room": 5.0, "shy": 5.0, "bolt": "hole", "bolts_for": 1.6, "voice": "thump", "every": 20.0, "name": "rabbit",
		"coats": [{}, {0: Color(0.86, 0.80, 0.72)}, {0: Color(0.36, 0.30, 0.28)}, {0: Color(0.72, 0.56, 0.38)}],
		"pats": ["It's going at about nine hundred beats a minute. It's having a lovely time.", "Softer than anything. It knows.", "It washes its ears afterwards. Don't take it personally."]},
	"frog": {"form": "hop", "stand": 0.09, "size": 1.35, "walk": 1.1, "run": 4.0, "room": 3.5, "shy": 2.6, "bolt": "sea", "bolts_for": 1.8, "voice": "ribbit", "every": 7.0, "sleeps": false, "where": "wet", "name": "frog",
		"coats": [{}, {0: Color(0.56, 0.46, 0.22)}, {0: Color(0.22, 0.58, 0.46)}, {0: Color(0.72, 0.68, 0.24)}],
		"pats": ["Wet. You were warned by the look of it.", "It blinks one eye at a time. Showing off.", "It's thinking about flies. It's always thinking about flies."]},
	"seal": {"form": "seal", "stand": 0.20, "size": 1.15, "walk": 0.7, "run": 3.4, "room": 3.0, "shy": 4.2, "bolt": "sea", "bolts_for": 3.0, "voice": "arf", "every": 14.0, "where": "beach", "name": "seal",
		"coats": [{}, {0: Color(0.72, 0.70, 0.66)}, {0: Color(0.32, 0.32, 0.36)}],
		"pats": ["It claps. You feel you've done something.", "It's like patting a wet boot that loves you.", "It smells of absolutely everything it's ever eaten."]},
	"hen": {"form": "bird", "stand": 0.16, "size": 1.15, "walk": 0.8, "run": 3.8, "room": 3.5, "shy": 1.2, "voice": "cluck", "every": 8.0, "name": "hen",
		"coats": [{}, {0: Color(0.95, 0.93, 0.88), 2: Color(0.86, 0.84, 0.80)}, {0: Color(0.28, 0.22, 0.24), 2: Color(0.16, 0.24, 0.22)}],
		"pats": ["She'd like you to know she was going that way anyway.", "She sits down at once. That's the button, apparently.", "Indignant, but not indignant enough to leave."]},
	"duck": {"form": "bird", "stand": 0.13, "size": 1.25, "walk": 0.7, "run": 3.0, "room": 5.0, "shy": 1.6, "voice": "quack", "every": 12.0, "where": "water", "waddle": 0.2, "name": "duck",
		"coats": [{}, {2: Color(0.50, 0.38, 0.26), 0: Color(0.60, 0.48, 0.36), 4: Color(0.66, 0.52, 0.38), 3: Color(0.80, 0.52, 0.24)}],
		"pats": ["Waterproof. You can see it being pleased about that.", "It bites you, but as a friend.", "It's been laughing at something since before you got here."]},
	"penguin": {"form": "bird", "stand": 0.10, "size": 1.2, "walk": 0.8, "run": 4.4, "room": 5.0, "shy": 0.0, "voice": "honk", "every": 15.0, "waddle": 0.24, "graze": 0.0, "follows": true, "name": "penguin",
		"coats": [{}, {4: Color(0.98, 0.54, 0.24)}],
		"pats": ["It bows. You bow. It bows. This could take all day.", "It gives you a stone. It's a good stone. It takes it back.", "It falls in behind you, as if there'd been a meeting about it."]},
	"puffin": {"form": "bird", "stand": 0.10, "size": 1.35, "walk": 0.7, "run": 2.5, "room": 3.0, "shy": 3.4, "bolt": "fly", "voice": "purrr", "every": 13.0, "where": "high", "waddle": 0.2, "graze": 0.25, "name": "puffin",
		"pats": ["It looks as though it's about to cry, but that's just its face.", "It's got six fish in there. It isn't sharing.", "It makes a noise like a very small chainsaw. That's good."]},
	"heron": {"form": "bird", "stand": 0.62, "walk": 0.5, "run": 2.5, "room": 3.0, "shy": 7.0, "bolt": "fly", "voice": "kraak", "every": 38.0, "where": "shallow", "graze": 0.8, "name": "heron",
		"pats": ["It allows it, from a great height.", "It was busy. It's still busy.", "Like stroking an umbrella that disapproves of you."]},
	"newt": {"form": "newt", "stand": 0.075, "size": 1.5, "walk": 0.9, "run": 4.0, "room": 3.5, "shy": 2.4, "bolt": "hole", "bolts_for": 1.6, "voice": "hiss", "every": 18.0, "sleeps": false, "name": "newt",
		"coats": [{}, {4: Color(1.0, 0.80, 0.20, 0.9)}, {4: Color(1.0, 0.30, 0.16, 0.9)}],
		"pats": ["Hot. HOT. Ow. Lovely, though.", "It's asleep. It's asleep on your HAND.", "It shuts its eyes and goes a bit brighter."]},
}
# On each isle: what, how many, and if it matters, where from the middle of it.
const WHO := {
	"Home Isle": [["hen", 3, Vector2(9.5, -7.0)], ["cat", 1, Vector2(4.0, 3.5)], ["duck", 2], ["sheep", 2], ["rabbit", 2]],
	"Breezy Isle": [["sheep", 5], ["rabbit", 3]],
	"Stone Isle": [["deer", 2], ["fox", 1], ["rabbit", 2]],
	"Ruin Isle": [["deer", 3], ["fox", 1], ["rabbit", 2], ["heron", 1]],
	"Gull Rock": [["puffin", 5], ["seal", 2]],
	"Clinker's Rock": [["cat", 1], ["hen", 2]],
	"Windspire Islet": [["puffin", 4]],
	"The Plot": [["rabbit", 2], ["duck", 2], ["frog", 2]],
	"Hookspire": [["puffin", 4], ["seal", 2]],
	"Emberwick Isle": [["newt", 5]],
	"Redsail Fort": [["pig", 2], ["hen", 2]],
	"Wreckers' Reach": [["seal", 3], ["heron", 1]],
	"Lanternmire": [["frog", 6], ["heron", 2], ["duck", 2]],
	"Lenswick": [["deer", 2], ["fox", 1], ["frog", 2]],
	"The Mainland": [["cow", 5], ["sheep", 6], ["deer", 3], ["pig", 2], ["rabbit", 3], ["fox", 1]],
	"Brawler's Ring": [["hen", 1], ["pig", 1]],
	"Rimehold": [["penguin", 6], ["seal", 3]],
	"Wolf Skerry": [["penguin", 3]],
	"The Calving": [["seal", 3], ["penguin", 3]],
	"Driftmarket": [["cat", 3]],
}
const NAMES := ["Gerald", "Susan", "Other Gerald", "Brenda", "Keith", "Marjorie", "Clive", "Councillor Webb", "Pam", "Derek", "Little Pam", "Nigel", "Auntie Jean", "Trevor", "Mr. Button", "Sheila",
	"Alan", "Doreen", "Ron", "The Colonel", "Beryl", "Norman", "Tuesday", "Maureen", "Ken", "Dot", "Barry", "Glenda", "Roy", "Mrs. Poole", "Graham", "Winnie", "Stan", "Biscuit", "Hilda", "Neville",
	"Joyce", "Len", "Gravy", "Edna", "Cyril", "Mavis", "Humphrey", "Ethel", "Colin", "Pudding", "Vera", "Bernard", "Elsie", "Duncan", "Peg", "Horace", "Rita", "Wilf", "Ivy", "Desmond", "Olive", "Percy",
	"Enid", "Sidney", "Mabel", "Eric", "Flo", "Albert", "Nora", "Ernest", "Gladys", "Leonard", "Myrtle", "Arthur", "Queenie", "Bert", "Sylvia", "Frank", "Audrey", "Walter", "Phyllis", "Stanley the Second",
	"Muriel", "Reg", "Constance", "Harold", "Mildred", "Cecil", "Agnes", "Maurice", "Thelma", "Dennis", "Hazel", "Raymond", "Bess", "Gordon", "Lettuce", "Victor", "Ruby", "Clifford", "Iris", "Malcolm",
	"Freda", "Lionel", "Pearl (No Relation)", "Douglas", "Betty", "Hubert", "Irene", "Sir", "Nancy", "Rodney", "Poppy", "Vincent", "Daphne", "Bramwell", "Connie", "Oswald", "Millicent", "Basil", "Joan",
	"Rupert", "Tilly", "Angus", "Prudence", "Jim", "Dilys", "Fergus", "Nan", "Hamish", "Moira", "Bill", "Agatha", "Lesley", "Quentin", "Gwen", "Monty", "Kevin's Mum", "Sprout", "Todd", "Ursula", "Half a Dozen", "Bob"]
const NEAR := 62.0
const NOWHERE := Vector3(9000, 0, 9000)
const HAT := "Woolly Hat"

var main: Node
var met: Array = []
var eggs := {}
var here: Array = []           # who's about
var of := ""                   # which isle they're on
var still := 0.0               # how long you've stood where you are
var stood := Vector3.ZERO
var trail: Array = []
var queue: Array = []
var ask := {}
var near: Node3D
var look_t := 0.0
var names := {}                # by id
var total := 0
var told_shy := false
var to_come: Array = []        # who's still on their way, a sort at a time
var asks: Array = []           # things people press E on, round here. Nobody stands on those
var rest := 0


func build() -> void:
	var i := 0
	var deck: Array = NAMES.duplicate()
	var g := RandomNumberGenerator.new()
	g.seed = 41
	for n in range(deck.size() - 1, 0, -1):
		var j := g.randi_range(0, n)
		var was: String = deck[n]
		deck[n] = deck[j]
		deck[j] = was
	for isle in WHO:
		for q in WHO[isle]:
			for n in q[1]:
				names["%s:%s:%d" % [isle, q[0], n]] = deck[i % deck.size()]
				i += 1
	total = i
	main.add_interactable(NOWHERE, 2.1, "E  Pat", _pat, func(): return near != null and is_instance_valid(near) and near.visible)
	ask = main.interactables.back()


func _process(delta: float) -> void:
	if main.player == null or main.cam_rig == null or names.is_empty():
		return
	var p: Vector3 = main.player.global_position
	var busy: bool = main.player.attack_timer > 0.0 or main.player.roll_timer > 0.0 or main.player.in_boat
	still = still + delta if p.distance_to(stood) < 0.12 and not busy else 0.0
	if still <= 0.0:
		stood = p
	if trail.is_empty() or p.distance_to(trail[0]) > 0.45:
		trail.push_front(p)
		if trail.size() > 60:
			trail.pop_back()
	look_t -= delta
	if look_t <= 0.0:
		look_t = 0.6
		_who_is_about(p)
	rest -= 1
	if rest <= 0 and not to_come.is_empty():
		_get_on(1500)
	near = null
	var best := 1.95
	for a in here:
		if a.state in ["away", "up", "flee"]:
			continue
		var d: float = Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length() - float(a.k.stand) * 0.5
		if d < best and absf(a.global_position.y - p.y) < 1.8:
			best = d
			near = a
	if near != null:
		ask.pos = near.global_position
		ask.prompt = "E  Say hello to %s" % near.title if met.has(near.id) else "E  Pat the %s" % near.k.name
	else:
		ask.pos = NOWHERE


func _who_is_about(p: Vector3) -> void:
	var want := ""
	var best := NEAR
	if not main.in_cave and main.state != "title" and p.y < 60.0:
		# Whichever's nearest, and a bit of loyalty to the one you're on.
		for isl in main.islands:
			if WHO.has(isl.name):
				var d := Vector2(p.x - isl.pos.x, p.z - isl.pos.z).length() - Land.reach(isl, p) - (16.0 if of == isl.name else 0.0)
				if d < best:
					best = d
					want = isl.name
	if want == of:
		return
	for a in here:
		a.queue_free()
	here.clear()
	queue.clear()
	near = null
	of = want
	to_come.clear()
	if want != "":
		for isl in main.islands:
			if isl.name == want:
				_move_in(isl)
				if best < 6.0:
					# You've been put down in the middle of them. No time to be tactful.
					while not to_come.is_empty(): _one_more()


func _move_in(isl: Dictionary) -> void:
	## Who's coming. Deciding where a cow would like to stand means trying ninety places, and a cow's a lot of bones, so it's
	## done a bit at a time while you're still sailing up. All at once, the whole world stopped for a third of a second.
	asks = []
	for it in main.interactables:
		if it != ask and Vector2(it.pos.x - isl.pos.x, it.pos.z - isl.pos.z).length() < float(isl.r) * 3.0 + 40.0:
			asks.append(it)
	for q in WHO[isl.name]:
		var g := RandomNumberGenerator.new()
		g.seed = hash(isl.name + q[0])
		var c := Vector2(isl.pos.x, isl.pos.z)
		var land: Dictionary = isl.get("land", {})
		to_come.append({"isl": isl, "kind": q[0], "k": KINDS[q[0]], "g": g, "many": q[1], "n": 0, "go": 90 if q.size() > 2 else 0,
			"best": c + q[2] if q.size() > 2 else c, "score": -99.0, "rings": Land.coasts(land) if not land.is_empty() else []})


func _get_on(most: int) -> void:
	## As much of it as fits in that many millionths of a second.
	var began := Time.get_ticks_usec()
	while not to_come.is_empty() and Time.get_ticks_usec() - began < most:
		if _one_more():
			rest = 3
			return


func _one_more() -> bool:
	## One more place tried, or one more of them through the door, which is a bigger job: true for that.
	var q: Dictionary = to_come[0]
	if q.go < 90:
		_try_a_place(q)
		q.go += 1
		return false
	if q.n < q.many:
		_let_in(q)
		q.n += 1
		return true
	to_come.pop_front()
	return false


func _let_in(q: Dictionary) -> void:
	var g: RandomNumberGenerator = q.g
	var id := "%s:%s:%d" % [q.isl.name, q.kind, q.n]
	var at := Vector3.INF
	for go in 30:
		var r := g.randf() * TAU
		var out := Vector2(cos(r), sin(r)) * (0.8 + g.randf() * (float(q.k.room) * 0.8 + go * 0.15))
		at = _stand(q.isl, q.k, q.best + out)
		if at != Vector3.INF:
			break
	if at == Vector3.INF:
		return
	var a := AnimalScript.new()
	a.main = main
	a.fauna = self
	a.kind = q.kind
	a.k = q.k
	a.id = id
	a.title = names[id]
	a.isl = q.isl
	a.home = at
	add_child(a)
	here.append(a)


func _try_a_place(q: Dictionary) -> void:
	## Looking for the middle of where they like to be. It comes out the same every time.
	var g: RandomNumberGenerator = q.g
	var isl: Dictionary = q.isl
	var where: String = q.k.get("where", "")
	var c := Vector2(isl.pos.x, isl.pos.z)
	var at := c + Vector2(g.randf_range(-1, 1), g.randf_range(-1, 1)) * (float(isl.r) * 1.7 + 12.0)
	if where in ["water", "shallow", "beach", "wet"] and not q.rings.is_empty():
		var ring: PackedVector2Array = q.rings[g.randi() % q.rings.size()]
		if ring.is_empty():
			return
		var e: Vector2 = ring[g.randi() % ring.size()]
		at = c + e + e.normalized() * {"water": 5.0, "shallow": -0.1, "beach": -1.5, "wet": -2.0}[where]
	var h := _stand(isl, q.k, at)
	if h == Vector3.INF:
		return
	var s := g.randf()
	if where == "high":
		s += h.y * 0.5
	# Room for the rest of them.
	for i in 6:
		if _stand(isl, q.k, at + Vector2(cos(i * 1.05), sin(i * 1.05)) * 2.4) != Vector3.INF:
			s += 0.5
	if s > q.score:
		q.score = s
		q.best = at


func _limits(k: Dictionary) -> Vector2:
	match k.get("where", ""):
		"beach": return Vector2(0.10, 1.8)
		"wet": return Vector2(0.15, 3.2)
		"shallow": return Vector2(-0.20, 0.45)
	return Vector2(0.75, 60.0)


func _stand(isl: Dictionary, k: Dictionary, at: Vector2) -> Vector3:
	## Where that is, if it's anywhere it would stand.
	var land: Dictionary = isl.get("land", {})
	if k.get("where", "") == "water":
		if not land.is_empty() and Land.y_at(land, at.x - isl.pos.x, at.y - isl.pos.z) > -0.45:
			return Vector3.INF
		return Vector3(at.x, 0.0, at.y)
	var top := 30.0
	var low := 99.0                # not on top of anything, only on the ground
	if not land.is_empty():
		var y := Land.y_at(land, at.x - isl.pos.x, at.y - isl.pos.z)
		if y < -5.0:
			return Vector3.INF
		top = maxf(y, 0.0) + 3.2
		if Vector2(at.x - isl.pos.x, at.y - isl.pos.z).length() < float(isl.r) * 0.72:
			y = maxf(y, 1.9)
		low = y + 0.75
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, top, at.y), Vector3(at.x, -1.5, at.y), 1))
	var lim := _limits(k)
	if hit.is_empty() or hit.normal.y < 0.82 or hit.position.y < lim.x or hit.position.y > lim.y or hit.position.y > low:
		return Vector3.INF
	for it in asks:
		if Vector2(it.pos.x - at.x, it.pos.z - at.y).length_squared() < 2.2:
			return Vector3.INF
	return hit.position


func footing(a: Node3D, to: Vector3, stood := INF, steepest := 0.66) -> Vector3:
	## The next place to put its feet, or nowhere. stood: how high up it is now, if that's not where it is.
	var y0: float = a.global_position.y if stood == INF else stood
	if a.k.get("where", "") == "water":
		var land: Dictionary = a.isl.get("land", {})
		if not land.is_empty() and Land.y_at(land, to.x - a.isl.pos.x, to.z - a.isl.pos.z) > -0.25 or to.distance_to(a.home) > 16.0:
			return Vector3.INF
		return Vector3(to.x, main.wave_height(to.x, to.z), to.z)
	var up := 0.9 + float(a.k.stand) * 0.5
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(to.x, y0 + up, to.z), Vector3(to.x, y0 - 1.7, to.z), 1))
	if hit.is_empty() or hit.normal.y < steepest:
		return Vector3.INF
	var low := _limits(a.k).x
	if a.state == "flee" and a.k.get("bolt", "") == "sea":
		low = -1.2
	if hit.position.y < low and y0 >= low:
		return Vector3.INF
	return hit.position


func blocked(from: Vector3, way: Vector3, reach: float) -> bool:
	## Is there something in the way? A bank it could walk up isn't something in the way.
	var at := from + Vector3.UP * 0.45
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + way * reach, 1))
	return not hit.is_empty() and hit.normal.y < 0.66


func way_to(a: Node3D, to: Vector3, near_enough := 2.1, shun: Array = []) -> Array:
	## Round whatever's in the way, a stride at a time, or as near as it can get. shun: where it's tried already, and couldn't.
	## Nothing at all, if that's no nearer than it is.
	const STRIDE := 1.0
	var from := a.global_position
	var room := 0.35 + float(a.k.stand) * 0.5
	var been := {Vector2i.ZERO: [from, null, 0.0]}      # where that is, where from, how far
	var left := (from - to).length()
	var open := [[left, Vector2i.ZERO]]
	var best := Vector2i.ZERO
	var least := left - 1.0
	var tries := 0
	while not open.is_empty() and tries < 300:
		tries += 1
		var low := 0
		for i in open.size():
			if open[i][0] < open[low][0]: low = i
		var cell: Vector2i = open[low][1]
		open.remove_at(low)
		var here_: Vector3 = been[cell][0]
		left = (here_ - to).length()
		if left < least:
			least = left
			best = cell
			if left < near_enough:
				break
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var next: Vector2i = cell + d
			var far: float = been[cell][2] + Vector2(d).length() * STRIDE
			if been.has(next) and been[next][2] <= far + 0.01:
				continue
			var way := Vector3(d.x, 0, d.y).normalized()
			var at := footing(a, Vector3(from.x + next.x * STRIDE, 0, from.z + next.y * STRIDE), here_.y)
			if at == Vector3.INF or blocked(here_, way, Vector2(d).length() * STRIDE + room):
				continue
			if shun.any(func(q): return Vector2(q.x - at.x, q.z - at.z).length() < 0.7):
				continue
			# It's got to get there, as well as be there.
			var half := footing(a, Vector3((here_.x + at.x) * 0.5, 0, (here_.z + at.z) * 0.5), here_.y, 0.1)
			if half == Vector3.INF or absf(half.y - here_.y) > 0.9:
				continue
			been[next] = [at, cell, far]
			open.append([far + 1.5 * (at - to).length(), next])
	var out: Array = []
	while best != Vector2i.ZERO:
		out.push_front(been[best][0])
		best = been[best][1]
	return out


func off_patch(a: Node3D) -> bool:
	return Vector2(a.global_position.x - a.isl.pos.x, a.global_position.z - a.isl.pos.z).length() > Land.reach(a.isl, a.global_position) + 12.0


# ---------------------------------------------------------------- manners

func shyness(a: Node3D) -> float:
	if still > 1.6:
		return 0.0
	var s: float = a.k.shy
	if a.state in ["nosy", "follow"]:
		s *= 0.35
	if met.has(a.id):
		s *= 0.5
	if met.size() >= 10:
		s *= 0.6
	if main.player.velocity.length() < 3.2:
		s *= 0.6
	return s


func alarm(a: Node3D) -> void:
	## One goes, they all go.
	for b in here:
		if b == a or b.kind == a.kind and b.global_position.distance_to(a.global_position) < 7.5:
			b.scare()
	if not told_shy and float(a.k.shy) > 3.0 and main.might.told("shy"):
		told_shy = true
		main.hud.toast("It's gone. Stand still for a bit. They can't help coming to see.", "quest", 5.0)


func behind(place: int) -> Vector3:
	var i := mini(3 + place * 2, trail.size() - 1)
	return trail[i] if i >= 0 else main.player.global_position


func join_queue(a: Node3D) -> void:
	queue = queue.filter(func(b): return is_instance_valid(b) and b != a and b.state == "follow")
	queue.append(a)
	for i in queue.size():
		queue[i].place = i


func _pat() -> void:
	var a := near
	if a == null or not is_instance_valid(a):
		return
	var fresh: bool = not met.has(a.id)
	a.pat()
	var says: Array = a.k.pats
	var line: String = says[absi((a.id + str(main.day_count)).hash()) % says.size()]
	if fresh:
		met.append(a.id)
		main.glass += 3
		main.hud.show_message("This is %s.\n%s" % [a.title, line], 3.4)
		main.hud.toast("Acquaintances: %d of %d.  (+3 doubloons)" % [met.size(), total], "quest", 3.5)
		_word_gets_about()
		main.save_game()
	else:
		main.hud.show_message("%s.\n%s" % [a.title, line], 2.6)
	if a.kind == "hen" and int(eggs.get(a.id, -9)) != main.day_count:
		eggs[a.id] = main.day_count
		main.galley.put_by("egg")
		main.hud.toast("%s has laid an egg. She'd like you to have it. She'd like you to go away with it." % a.title, "quest", 4.5)


func _word_gets_about() -> void:
	match met.size():
		10:
			main.hud.toast("Word's got about. The shy ones will let you a bit closer now.", "quest", 7.0)
		30:
			if not main.hats_owned.has(HAT):
				main.hats_owned.append(HAT)
			main.play_sfx("win")
			main.hud.show_message("Thirty of them! Somebody's knitted you something.\n(One WOOLLY HAT. It's got a bit of everybody in it.)", 6.0)
		60:
			main.might.iron += 6
			main.play_sfx("win")
			main.hud.show_message("Sixty! They've been bringing things and leaving them in a heap.\n(+6 storm iron. One bit's got teeth marks.)", 6.0)
		_:
			if met.size() == total:
				main.heart_upgrades += 1
				main.player.max_health += 2
				main.player.health = main.player.max_health
				main.play_sfx("cheer")
				main.hud.show_message("That's EVERYBODY. You know everybody.\n(It\'s a VIGOR CHARM. Gerald had it. The other Gerald.)", 7.0)


# ---------------------------------------------------------------- keeping it

func pack() -> Dictionary:
	return {"met": met, "eggs": eggs}


func unpack(d: Dictionary) -> void:
	met = []
	var list: Variant = d.get("met", [])
	if typeof(list) == TYPE_ARRAY:
		for v in list:
			var q := str(v).split(":")
			if q.size() == 3 and WHO.has(q[0]) and KINDS.has(q[1]) and not met.has(str(v)):
				met.append(str(v))
	var e: Variant = d.get("eggs", {})
	eggs = e if typeof(e) == TYPE_DICTIONARY else {}
