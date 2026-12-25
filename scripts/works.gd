extends Node3D
## What an isle does with itself once it's its own again. Win one, and somebody puts up a board with
## an idea on it. Pay for the idea and it gets built, and every one of them is for something: they
## bake, or fling you, or pass laws. If the Redsails get the isle back they shut it, for inspection.
## This finds each of them somewhere to stand and looks after who's on what. What each one is is in work_*.gd.

const Toon = preload("res://scripts/toon.gd")
const Land = preload("res://scripts/land.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Kit = preload("res://scripts/hud_kit.gd")
const Keys = preload("res://scripts/key_names.gd")
const Rig = preload("res://scripts/rig.gd")
const KINDS := {"museum": preload("res://scripts/work_museum.gd"), "bakehouse": preload("res://scripts/work_bakehouse.gd"), "skim": preload("res://scripts/work_skim.gd"),
	"gullpost": preload("res://scripts/work_gullpost.gd"), "skittles": preload("res://scripts/work_skittles.gd"), "reading": preload("res://scripts/work_reading.gd"),
	"swing": preload("res://scripts/work_swing.gd"), "longline": preload("res://scripts/work_longline.gd"), "baths": preload("res://scripts/work_baths.gd"),
	"tug": preload("res://scripts/work_tug.gd"), "market": preload("res://scripts/work_market.gd"), "scope": preload("res://scripts/work_scope.gd"),
	"claw": preload("res://scripts/work_claw.gd"), "goats": preload("res://scripts/work_goats.gd"), "slide": preload("res://scripts/work_slide.gd"), "audrey": preload("res://scripts/work_audrey.gd")}
const MEDALS := ["", "Bronze", "Silver", "Gold"]
# on: "land" wants a round flat bit, r metres; "shore" wants to stick out over the water, "long" metres of it, "wide" across.
# want: about where (land), or about which way out to sea, in degrees (shore).
const LIST := [
	{"id": "museum", "isle": "Home Isle", "name": "The Museum of Things They Left", "short": "a museum", "on": "shore", "want": 60.0, "long": 5.2, "wide": 7.4, "clear": 12.0, "coin": 50, "plank": 3, "iron": 0, "who": "Captain Brine",
		"ask": ["(It's a plank with writing on. It's been written on with a boat hook.)\n\"WANTED. SOMEWHERE TO PUT ALL THIS.\"", "\"They leave in a hurry and they don't take their THINGS. I've a clerk's hat in my kitchen. I've a clerk's LUNCH. I want a shelf, and I want a label on it. - BRINE\""],
		"say": "It's got a roof, two shelves, and a tin for the money."},
	{"id": "bakehouse", "isle": "Breezy Isle", "name": "The Bakehouse", "short": "a bakehouse", "on": "land", "r": 2.1, "level": 0.95, "want": [22.0, 8.0], "coin": 90, "plank": 4, "iron": 0, "who": "Farmer Oatley",
		"ask": ["\"WANTED: AN OVEN. We've got the mill. We've got the flour. What we've got at the moment is a very large bag of flour.\"", "\"Four kinds of loaf. A different four, most mornings. You'd get yours at cost. - Oatley. P.S. the hens did the footprints.\""],
		"say": "You can smell it from the boat. The boat's leaning."},
	{"id": "skim", "isle": "Stone Isle", "name": "The Skimming Stone", "short": "somewhere to skim", "on": "shore", "want": 200.0, "long": 5.0, "wide": 4.0, "clear": 170.0, "coin": 110, "plank": 6, "iron": 0, "who": "the quarry",
		"ask": ["\"Twelve thousand people have stood on this beach and skimmed a stone. Not one of them's asked how the stone feels.\"", "\"WANTED: two trestles, a pole, something heavy, and a volunteer. The volunteer should be about your height. - THE QUARRY\""],
		"say": "You're the stone. That's the whole idea."},
	{"id": "gullpost", "isle": "Gull Rock", "name": "The Gull Post", "short": "a post office", "on": "land", "r": 1.7, "level": 0.8, "want": [12.0, 6.0], "coin": 100, "plank": 4, "iron": 0, "who": "Mr Plover",
		"ask": ["\"The gulls carry off everything anybody puts down. Yesterday it was a boot. It was found on Lenswick, by the boot's owner's sister.\"", "\"It occurs to me that this is a POSTAL SERVICE, and all it wants is a cupboard. - Plover\""],
		"say": "One letter a day. If it's a long letter, two gulls."},
	{"id": "skittles", "isle": "Clinker's Rock", "name": "Iron Skittles", "short": "a skittle alley", "on": "shore", "want": 60.0, "long": 15.0, "wide": 3.6, "clear": 26.0, "coin": 120, "plank": 6, "iron": 2, "who": "Ma Clinker",
		"ask": ["\"I'VE MADE TEN OF THEM. THEY'RE CLERKS. THEY'RE IRON. I DID THE HATS SEPARATE.\"", "\"NOW I WANT SOMEWHERE LONG TO STAND THEM, WITH NOTHING BEHIND IT BUT SEA. YOU BRING THE SHOULDER. - MA. (SHE SAID TO WRITE IT BIG. - ASH)\""],
		"say": "Ten clerks at the end of a pier, and a ball the size of a pig."},
	{"id": "reading", "isle": "Ruin Isle", "name": "The Reading Room", "short": "a reading room", "on": "land", "r": 2.4, "level": 0.9, "want": [-12.0, 8.0], "coin": 160, "plank": 5, "iron": 0, "who": "Professor Lintel",
		"ask": ["\"I have been through the Redsails' records. They wrote EVERYTHING down. Where they put it, who saw them, and what they had for lunch on the way back.\"", "\"Give me a desk and a globe, and once a day I'll look something up for you. Something you've walked straight past. You do, you know.\""],
		"say": "Ask, once a day, what you've walked past."},
	{"id": "swing", "isle": "Windspire Islet", "name": "The Long Swing", "short": "a swing", "on": "shore", "want": 150.0, "long": 6.0, "wide": 4.6, "clear": 30.0, "coin": 150, "plank": 8, "iron": 1, "who": "the children of Windspire",
		"ask": ["(It's in chalk, and quite low down.)\n\"WE WANT A SWING. A BIG ONE. NOT A SENSIBLE ONE.\"", "\"GRAN SAYS NOBODY CAN GO ALL THE WAY OVER THE TOP. GRAN SAYS SOMEBODY DID ONCE AND THEY'RE STILL GOING.\""],
		"say": "Five metres of frame. Gran's come to watch."},
	{"id": "longline", "isle": "Hookspire", "name": "The Long Line", "short": "a very long wire", "on": "land", "r": 1.9, "level": 1.1, "want": [14.0, -8.0], "coin": 260, "plank": 10, "iron": 3, "who": "Joan Halyard",
		"ask": ["\"We've four hundred metres of wire and it's all in one place. That's not what it's FOR.\"", "\"Give me a tower and I'll run a line to the next isle, and the one after. You'd sit in half a barrel. It's quicker than a boat, and there's nothing to steer. - Joan H.\""],
		"say": "Half a barrel, on a wire, over the sea. There's a cushion."},
	{"id": "baths", "isle": "Emberwick Isle", "name": "The Baths", "short": "a hot bath", "on": "land", "r": 3.5, "level": 1.1, "want": [14.0, 8.0], "coin": 300, "plank": 6, "iron": 3, "who": "Ines",
		"ask": ["\"There's hot water coming out of this mountain day and night and all anybody's done about it is fall in.\"", "\"Put a WALL round it. Put a STEP on it. We've already got the toad. - Ines\""],
		"say": "It's exactly as hot as you'd like, and then slightly hotter."},
	{"id": "tug", "isle": "Brawler's Ring", "name": "Heave", "short": "a rope and some water", "on": "shore", "want": 20.0, "long": 6.0, "wide": 4.0, "clear": 30.0, "coin": 280, "plank": 8, "iron": 2, "who": "Bettina Odds",
		"ask": ["\"Eleven wrestlers want something to do on a Sunday that isn't each other.\"", "\"One pier. One raft. One rope. Whoever's on the wrong end of it gets a bath. I'll do the odds. - Bettina\""],
		"say": "Five teams. One of them's a horse."},
	{"id": "market", "isle": "Lanternmire", "name": "The Night Market", "short": "a night market", "on": "shore", "want": 0.0, "long": 11.0, "wide": 7.0, "clear": 20.0, "coin": 300, "plank": 8, "iron": 2, "who": "Morel",
		"ask": ["\"There are three people on this marsh who only come out at night. They've all got something to sell. None of them will say where they got it.\"", "\"All they want is somewhere to tie up. I'd do the lamps. - Morel\""],
		"say": "Open from dusk. Don't ask what's in the bag. That's the point of the bag."},
	{"id": "scope", "isle": "Lenswick", "name": "The Long Look", "short": "a proper telescope", "on": "land", "r": 3.5, "level": 1.0, "want": [30.0, 6.0], "coin": 380, "plank": 6, "iron": 4, "who": "the lens-grinder",
		"ask": ["\"The one indoors looks at STARS. Stars don't do anything. I've had one in view for nineteen years and it's just stayed there.\"", "\"I want one to point at the sea. There are things out there, past the edge of the chart. I've seen one of them wave.\""],
		"say": "You can see every isle from here, and eight things that aren't isles."},
	{"id": "claw", "isle": "Wreckers' Reach", "name": "The Grabber", "short": "a crane", "on": "shore", "want": 100.0, "long": 9.0, "wide": 4.2, "clear": 24.0, "coin": 360, "plank": 8, "iron": 4, "who": "Tamsin",
		"ask": ["\"Every wreck there's ever been ends up in the hole off the end of this beach. I can SEE a safe down there.\"", "\"What I want is a crane with a claw on it. It won't work very well. That's how you charge for it. - Tamsin\""],
		"say": "Three goes for fifteen. It's not fixed. It's just not very good."},
	{"id": "goats", "isle": "The Mainland", "name": "The House of Goats", "short": "a parliament", "on": "land", "r": 4.2, "level": 1.2, "want": [-14.0, 14.0], "coin": 460, "plank": 10, "iron": 2, "who": "Auntie Flo",
		"ask": ["\"We elected six goats and we've nowhere to put them. They're in the porch. They've passed a motion about the porch.\"", "\"They want benches, and something for the Speaker to stand on and eat. Then they'll do us one law a day. - Auntie Flo\""],
		"say": "One law a day, till they get hungry. Last week they made it Thursday twice."},
	{"id": "slide", "isle": "Rimehold", "name": "The Tea Tray", "short": "an ice slide", "on": "run", "want": [0.0, 0.0], "coin": 520, "plank": 10, "iron": 4, "who": "Ragna",
		"ask": ["\"My grandfather came down this hill on a shield. My mother came down it on a door. I have a TRAY.\"", "\"It's a good tray. It says REDSAIL on the bottom. Dig me a run from the top to the sea, and we'll see who's frightened of a tray. - Ragna\""],
		"say": "From the top of the hill to the sea, on something for biscuits."},
	{"id": "audrey", "isle": "Redsail Fort", "name": "Big Audrey", "short": "a use for the big gun", "on": "land", "r": 3.2, "level": 1.1, "want": [12.0, -4.0], "coin": 600, "plank": 8, "iron": 6, "who": "Tess",
		"ask": ["\"That's Audrey, down in the store. Biggest gun they ever cast. They fired her once. They're still looking for the ball.\"", "\"It strikes me that somebody could sit in there. With a cushion. You'd be on any isle you liked before the bang got there. - Tess\""],
		"say": "Any isle you like, one way, quite quickly. There IS a cushion."},
]

var main: Node
var up := {}                   # id: the day it went up
var best := {}                 # id: 1 to 3
var marks := {}                # id: the best you've done at it
var kept := {}                 # id: whatever it wants to remember
var today := {}                # what's going on till morning: what, and which
var day := -1
var sites := {}                # id: {at, yaw, isl, stakes}
var works := {}                # id: the thing itself
var asks: Array = []           # their lines in main.interactables
var game: Node3D = null        # whichever one you're on, while you're on it
var rest := 0.0                # a moment after one of them, so the same press doesn't do something else as well
var carry := false             # it's got hold of you
var cam: Camera3D
var told := false
var tick := 0.0
var ready_to_build := false


static func info(id: String) -> Dictionary:
	for q in LIST:
		if q.id == id:
			return q
	return {}


static func of_isle(isle: String) -> Dictionary:
	for q in LIST:
		if q.isle == isle:
			return q
	return {}


func has(id: String) -> bool:
	return up.has(id)


func open(id: String) -> bool:
	return up.has(id) and main.lease.ours(info(id).isle)


func count() -> int:
	return up.size()


func on() -> bool:
	return game != null


# ---------------------------------------------------------------- finding somewhere for it

func mark_out(places: Node, p: RefCounted) -> void:
	## Called as each isle's laid out, last of all, so these go where nothing else has.
	for k in main.camps.sites:
		# Nobody wants to be next door to them.
		var c: Vector3 = main.camps.sites[k].at - p.here
		if Vector2(c.x, c.z).length() < 90.0:
			p.busy.append([Vector2(c.x, c.z), 9.0])
	for q in LIST:
		if q.isle != p.isl.name:
			continue
		var s := {}
		match q.on:
			"land": s = _flat_bit(places, p, q)
			"shore": s = _shore(places, p, q)
			"run": s = KINDS[q.id].site(self, p)
		if s.is_empty():
			places.dropped.append([q.isle, "work " + q.id, 0, 0, places.why])
			continue
		s["isl"] = p.isl
		sites[q.id] = s


func _flat_bit(places: Node, p: RefCounted, q: Dictionary) -> Dictionary:
	var how := {"r": float(q.r), "level": float(q.level)}
	var want := Vector2(q.want[0], q.want[1])
	# In front of it can be the path. That's what a path's for.
	var step := {"r": 0.9, "level": 0.9, "way": true, "low": 1.2}
	for easy in [0.0, 0.5, 1.1, 1.9]:
		var d := 0.0
		while d < 46.0:
			var n := 1 if d == 0.0 else int(6.0 + d * 2.0)
			for i in n:
				var at := want + Vector2.from_angle(i * TAU / n + d) * d
				how.level = float(q.level) + easy
				var y: float = places._suits(p, at, how.r, how)
				if y < -8.0:
					continue
				var level: float = places.top
				# It faces whoever's coming, and they'll be coming from the middle.
				for turn in [0.0, 0.6, -0.6, 1.2, -1.2, 2.0, -2.0, PI]:
					var look := (-at.normalized() if at.length() > 4.0 else Vector2(0, 1)).rotated(turn)
					var front: float = places._suits(p, at + look * (how.r + 1.2), 0.9, step)
					if front < -8.0 or absf(front - level) > 1.2:
						continue
					p.busy.append([at, how.r])
					p.busy.append([at + look * (how.r + 1.0), 1.3])
					return {"at": p.here + Vector3(at.x, level, at.y), "yaw": atan2(-look.x, -look.y), "r": how.r, "drop": level - y}
			d += 1.0
	return {}


func _shore(places: Node, p: RefCounted, q: Dictionary) -> Dictionary:
	## Out over the water, from the nearest bit of edge to where it was wanted.
	var land: Dictionary = p.isl.get("land", {})
	var keep_off: Array = []
	var s: Dictionary = main.lease.sites.get(p.isl.name, {})
	if s.has("stop"):
		keep_off.append([s.stop - p.here, 6.0])
		keep_off.append([main.lease.berth(p.isl.name) - p.here, 11.0])
	var trial: Dictionary = main.TrialsScript.at_isle(p.isl.name)
	if trial.has("sea"):
		keep_off.append([Vector3(trial.sea[0], 0, trial.sea[1]), 15.0])
	var way: Array = main.falls.WAYS.get(land.get("key", ""), [])
	if not way.is_empty():
		keep_off.append([Vector3(way[-1][0], 0, way[-1][2]), 9.0])
	keep_off.append([main.BOAT_DOCK - p.here, 20.0])
	var half: float = q.wide * 0.5
	for low in [0.95, 0.60]:
		for k in 61:
			var a: float = deg_to_rad(q.want) + (k + 1) / 2 * 0.1025 * (1 if k % 2 == 0 else -1)
			var d := Vector2(cos(a), sin(a))
			# In from the sea, till there's something to stand on.
			var r: float = Land.reach(p.isl, p.here + Vector3(d.x, 0, d.y) * 100.0) + 14.0
			while r > 6.0 and places._floor(p, d * r) < low:
				r -= 0.4
			if r <= 6.0:
				continue
			var root := d * (r - 0.6)
			var y: float = places._floor(p, root)
			if y > 2.4:
				continue
			var side := d.orthogonal()
			var fits := true
			for w in [0.0, -half, half]:
				for m in [3.2, 5.0, 7.5, q.long * 0.7, q.long, q.long + 4.0]:
					if m <= q.long + 4.1 and places._floor(p, d * (r - 0.6 + m) + side * w) > 0.55:
						fits = false
			if not fits or not _clear_sea(places, p, d, r + q.long, q.clear):
				continue
			for o in p.busy:
				var near := Geometry2D.get_closest_point_to_segment(o[0], root - d * 1.6, root + d * q.long)
				if near.distance_to(o[0]) < float(o[1]) * 0.7 + half:
					fits = false
					break
			for o in keep_off:
				var spot := Vector2(o[0].x, o[0].z)
				if Geometry2D.get_closest_point_to_segment(spot, root, root + d * (q.long + 4.0)).distance_to(spot) < float(o[1]) + half * 0.5:
					fits = false
					break
			if not fits:
				continue
			var top := maxf(y + 0.12, 1.05)
			if _in_the_way(p, root, d, top, q):
				continue
			for m in int(q.long / 3.0) + 2:
				p.busy.append([root + d * (m * 3.0 - 1.0), half + 0.6])
			return {"at": p.here + Vector3(root.x, top, root.y), "yaw": atan2(-d.x, -d.y), "r": half, "land": false}
	return {}


func _in_the_way(p: RefCounted, root: Vector2, d: Vector2, top: float, q: Dictionary) -> bool:
	## Anything already stood where the planks would go, or on the way on to them.
	var ask := PhysicsShapeQueryParameters3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(q.wide + 0.2, 1.7, q.long)
	ask.shape = b
	ask.collision_mask = 1
	var mid: Vector2 = root + d * (q.long * 0.5 + 0.4)
	ask.transform = Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.y)), p.here + Vector3(mid.x, top + 1.5, mid.y))
	var solid := func(h): return h.collider is StaticBody3D and not h.collider is AnimatableBody3D
	if p.space.intersect_shape(ask, 4).any(solid):
		return true
	# Nor where you'd stand to read about it.
	var c := BoxShape3D.new()
	c.size = Vector3(1.3, 1.2, 1.3)
	ask.shape = c
	ask.transform.origin = p.here + Vector3(root.x - d.x, top + 1.4, root.y - d.y)
	return p.space.intersect_shape(ask, 4).any(solid)


func _clear_sea(places: Node, p: RefCounted, d: Vector2, from: float, far: float) -> bool:
	var land: Dictionary = p.isl.get("land", {})
	var m := from
	while m < from + far:
		var at := d * m
		if Land.y_at(land, at.x, at.y) > -0.4 or places._floor(p, at) > -0.5:
			return false
		m += 4.0
	return true


# ---------------------------------------------------------------- putting it up

func build() -> void:
	## Once the isles are laid out and everybody knows whose is whose.
	ready_to_build = true
	day = main.day_count
	for id in sites:
		var s: Dictionary = sites[id]
		main.add_interactable(s.at + _front(s, 1.2) + Vector3.UP * 0.5, 2.4, "E  Read the board", _read.bind(id), func(): return _wanted(id))
	look_round()


func _front(s: Dictionary, more := 0.0) -> Vector3:
	## In front of it, if it's on land; at the shore end, if it isn't.
	var ahead := Basis(Vector3.UP, s.yaw) * Vector3(0, 0, -1)
	return ahead * (float(s.r) + more) if s.get("land", true) else -ahead * 1.0


func _wanted(id: String) -> bool:
	return not up.has(id) and main.lease.ours(info(id).isle) and main.state == "play" and not main.player.in_boat and game == null


func look_round() -> void:
	## Makes everything look as it ought to: a board, a building, or a building with tape on.
	if not ready_to_build:
		return
	for id in sites:
		var s: Dictionary = sites[id]
		var is_ours: bool = main.lease.ours(info(id).isle)
		if up.has(id) and not works.has(id):
			_put_up(id)
		if works.has(id):
			works[id].opened(is_ours)
		if is_ours and not up.has(id) and not s.has("board"):
			_board(id, s)
		elif s.has("board") and (up.has(id) or not is_ours):
			s.board.queue_free()
			s.erase("board")


func _board(id: String, s: Dictionary) -> void:
	var q := info(id)
	var n := Node3D.new()
	n.position = s.at
	n.rotation.y = s.yaw
	add_child(n)
	s["board"] = n
	var at := Vector3(0, 0, -float(s.r) - 0.4) if q.on != "shore" else Vector3(1.5, -0.1, 0.9)
	if q.on == "shore":
		at.y = _ground(n.to_global(at)) - s.at.y
	var b := Beasts._scenery(n, "isle", DressScript.BASE, "ls_board", at, 0.0 if q.on != "shore" else PI, 0.92, {7: Color(0.16, 0.42, 0.50)})
	b.visibility_range_end = 150.0
	if q.on == "land":
		# Four pegs and some string: that much is always done straight away.
		var w: float = float(s.r) * 0.72
		var c := [Vector3(-w, 0, -w), Vector3(w, 0, -w), Vector3(w, 0, w), Vector3(-w, 0, w)]
		for i in 4:
			c[i].y = _ground(n.to_global(c[i])) - s.at.y
		for i in 4:
			Toon.add(n, Toon.cyl(0.035, 0.05, 0.7, 5), Color(0.52, 0.38, 0.25), c[i] + Vector3(0, 0.28, 0), Vector3(4 * sin(i * 3.0), 0, 5 * cos(i * 2.0)))
			var a: Vector3 = c[i] + Vector3(0, 0.5, 0)
			var e: Vector3 = c[(i + 1) % 4] + Vector3(0, 0.5, 0)
			var line := Toon.add(n, Toon.cyl(0.014, 0.014, a.distance_to(e), 4), Color(0.88, 0.80, 0.60), (a + e) * 0.5)
			line.basis = Basis(Quaternion(Vector3.UP, (e - a).normalized()))


func _ground(at: Vector3) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 6.0, at + Vector3.DOWN * 6.0, 1))
	return hit.position.y if not hit.is_empty() else at.y


func coin(q: Dictionary) -> int:
	return int(q.coin * (0.75 if main.managers.has("approval") else 1.0))


func _cost(q: Dictionary) -> String:
	return "%d planks%s" % [q.plank, "" if int(q.iron) == 0 else ", %d iron" % q.iron]


func _read(id: String) -> void:
	var q := info(id)
	var short: Array = []
	if main.planks < q.plank:
		short.append("%d planks" % main.planks)
	if main.might.iron < q.iron:
		short.append("%d storm iron" % main.might.iron)
	var can: bool = short.is_empty() and main.glass >= coin(q)
	main.open_dialog("", q.ask, [{"text": "Build it", "price": coin(q), "extra": _cost(q), "note": q.name + ". " + q.say + ("" if short.is_empty() else "  You've %s." % " and ".join(short)), "can": can}, "Not today"], func(c: int):
		if c == 0:
			raise_(id))


func raise_(id: String) -> bool:
	var q := info(id)
	if up.has(id):
		return false
	if main.glass < coin(q) or main.planks < q.plank or main.might.iron < q.iron:
		main.hud.show_message("That wants %d doubloons, %s." % [coin(q), _cost(q)], 3.0)
		return false
	main.glass -= coin(q)
	main.planks -= q.plank
	main.might.iron -= q.iron
	up[id] = main.day_count
	look_round()
	var n: Node3D = works[id]
	main.play_sfx("boom")
	main.shake_camera(0.3)
	main.spawn_burst(n.global_position + Vector3.UP * 0.8, Color(0.80, 0.72, 0.56), 50, 0.35)
	for i in 6:
		get_tree().create_timer(0.16 * i).timeout.connect(func(): main.play_sfx("hammer" if i % 2 else "hit"))
	n.grow()
	main.meadow.again(sites[id].isl.get("land", {}).get("key", ""))
	main.renown.count("works")
	main.hud.show_card(q.name, q.say, "Built  %d of %d" % [count(), LIST.size()])
	if count() == LIST.size():
		get_tree().create_timer(6.0).timeout.connect(func():
			main.glass += 500
			main.hud.toast("That's something on every isle. They've had a whip-round. +500 doubloons, and a button.", "coin", 9.0))
	main.crew.refresh()
	main.save_game()
	return true


func _put_up(id: String) -> void:
	var q := info(id)
	var s: Dictionary = sites[id]
	var w: Node3D = KINDS[id].new()
	w.main = main
	w.works = self
	w.id = id
	w.spec = q
	w.site_ = s
	w.position = s.at
	w.rotation.y = s.yaw
	add_child(w)
	works[id] = w
	w.build()
	if float(s.get("drop", 0.0)) > 0.55:
		w.footing(float(s.drop))


# ---------------------------------------------------------------- a day at a time

func note(id: String) -> Dictionary:
	if not kept.has(id):
		kept[id] = {}
	return kept[id]


func used(id: String) -> bool:
	## Whether it's done its bit today.
	return int(note(id).get("day", -9)) == main.day_count


func use(id: String) -> void:
	note(id)["day"] = main.day_count


func loaf() -> String:
	return str(today.get("loaf", ""))


func law() -> String:
	return str(today.get("law", ""))


func legs() -> float:
	return 1.14 if loaf() == "runner" else 1.0


func arm() -> float:
	return 1.15 if loaf() == "long" else 1.0


func hearts() -> int:
	return 3 if loaf() == "cob" else 0


func grip() -> float:
	return 1.4 if loaf() == "bun" else 1.0


func found() -> float:
	return (1.35 if loaf() == "lucky" else 1.0) * (1.5 if law() == "found" else 1.0)


func shove() -> float:
	return (1.5 if law() == "shove" else 1.0) * (1.25 if main.managers.has("stoutly") else 1.0)


func bang() -> float:
	return 1.5 if law() == "bang" else 1.0


func trudge() -> float:
	## Redsails, on foot.
	return 0.75 if law() == "slow" else 1.0


func hop() -> float:
	return 1.32 if law() == "jump" else 1.0


func _morning() -> void:
	day = main.day_count
	var was := law()
	today = {}
	if was != "":
		main.hud.toast("The goats' law ran out at breakfast. So did breakfast.", "quest", 5.0)
		if works.has("goats"):
			works.goats.repeal(was)
	main.crew.refresh()
	for id in works:
		works[id].morning()


# ---------------------------------------------------------------- being on one

func begin(w: Node3D, pose := "") -> void:
	## It's got you.
	game = w
	carry = true
	var p: CharacterBody3D = main.player
	main.rope.cancel()
	p.controls_enabled = false
	p.velocity = Vector3.ZERO
	p.knock = Vector3.ZERO
	p.clear_buffers()
	p.posed = pose
	main.hud.set_prompt("")


func finish(at := Vector3.INF, yaw := INF) -> void:
	rest = 0.3
	## And now it hasn't.
	if game == null:
		return
	game = null
	carry = false
	unview()
	var p: CharacterBody3D = main.player
	p.posed = ""
	p.tumble = 0.0
	p.controls_enabled = main.state == "play"
	p.input_lock = 0.25
	p.clear_buffers()
	if at != Vector3.INF:
		p.global_position = at
		p.velocity = Vector3.ZERO
		main.cam_rig.snap()
	if yaw != INF:
		main.cam_rig.yaw = yaw
		p.facing = Vector3(-sin(yaw), 0, -cos(yaw))
		main.cam_rig.snap()


func view(eye: Vector3, at: Vector3, delta: float, fov := 58.0, quick := 5.0) -> void:
	## Somewhere to watch from.
	if cam == null:
		cam = Camera3D.new()
		cam.far = 1500.0
		add_child(cam)
		cam.global_transform = main.cam_rig.cam.global_transform
		cam.fov = main.cam_rig.cam.fov
		cam.make_current()
		main.cam_rig.set_process(false)
	var to := Transform3D(Basis.IDENTITY, eye)
	if eye.distance_to(at) > 0.05:
		to = to.looking_at(at, Vector3.UP)
	var k := 1.0 if quick <= 0.0 else 1.0 - exp(-delta * quick)
	cam.global_transform = cam.global_transform.interpolate_with(to, k)
	cam.fov = lerpf(cam.fov, fov, k)
	main.cam_rig.global_position = cam.global_position


func unview() -> void:
	if cam == null:
		return
	cam.queue_free()
	cam = null
	main.cam_rig.set_process(true)
	main.cam_rig.snap()
	main.cam_rig.cam.make_current()


func medal(w: Node3D, m: int, line: String, score: String, pays: int) -> void:
	## The best only, and it only pays for getting better.
	var id: String = w.id
	var was := int(best.get(id, 0))
	if m > was:
		best[id] = m
		var pay := 0
		for k in range(was + 1, m + 1):
			pay += int(pays * [0.0, 0.5, 0.7, 1.0][k])
		main.glass += pay
		main.play_sfx("win" if m == 3 else "chime")
		if m == 3:
			main.sounds.at("fanfare", main.player.global_position, 2.0)
		main.hud.show_card("%s: %s" % [w.spec.name, MEDALS[m]], line, "%s      +%d doubloons" % [score, pay])
		main.renown.count("work_medals")
	else:
		main.play_sfx("chime" if m > 0 else "groan")
		main.hud.show_message("%s\n%s" % [line, score], 3.4)
	main.save_game()


func record(id: String, x: float) -> bool:
	if x > float(marks.get(id, 0.0)):
		marks[id] = x
		return true
	return false


func line() -> String:
	return game.line() if game != null else ""


func paint(ci: Control) -> void:
	if game != null and main.state == "play":
		game.paint(ci)


func draw_on_chart(l: Control, to_map: Callable, font: Font) -> void:
	## The Professor's ring, if there's one out.
	if not works.has("reading") or works.reading.pin.is_empty():
		return
	var c: Vector2 = to_map.call(works.reading.pin.at)
	var red := Color(0.72, 0.10, 0.12)
	l.draw_arc(c, 13.0 + 1.5 * sin(main.time * 4.0), 0.0, TAU, 28, red, 2.5)
	l.draw_string(font, c + Vector2(-70, 30), "The Professor says look here", HORIZONTAL_ALIGNMENT_CENTER, 140, 12, red)


func _process(delta: float) -> void:
	rest = maxf(rest - delta, 0.0)
	if not ready_to_build or main.state == "title":
		return
	if day != main.day_count:
		_morning()
	tick -= delta
	Rig.heads = move_toward(Rig.heads, 1.75 if law() == "heads" else 1.0, delta * 0.9)
	if tick <= 0.0:
		tick = 0.6
		look_round()
		if works.has("reading"):
			works.reading.check()
	if works.has("baths") and main.state == "play":
		works.baths.soak(delta)
	if law() == "wind" and main.player.in_boat:
		main.wind_angle = lerp_angle(main.wind_angle, main.boat.heading + PI, clampf(delta * 3.0, 0.0, 1.0))
		main.wind_target = main.wind_angle
	for id in works:
		var w: Node3D = works[id]
		w.near = w.global_position.distance_to(main.player.global_position)
		if w.near < 170.0:
			w.idle(delta)


func _physics_process(delta: float) -> void:
	if game == null:
		return
	var p: CharacterBody3D = main.player
	if p.health <= 0 or main.in_cave or main.state == "title" or p.in_boat:
		game.stop()
		finish()
		return
	if main.state != "play":
		return
	if carry:
		p.controls_enabled = false
		p.invuln = maxf(p.invuln, 0.15)
	game.play(delta)


# ---------------------------------------------------------------- remembering it

func _exit_tree() -> void:
	Rig.heads = 1.0


func pack() -> Dictionary:
	return {"up": up, "best": best, "marks": marks, "kept": kept, "today": today}


func unpack(d: Dictionary) -> void:
	for k in ["up", "best", "marks", "kept", "today"]:
		var v: Variant = d.get(k, {})
		var out := {}
		if typeof(v) == TYPE_DICTIONARY:
			for id in v:
				if k == "today":
					out[str(id)] = str(v[id])
				elif not info(str(id)).is_empty():
					out[str(id)] = v[id] if k == "kept" else float(v[id]) if k == "marks" else int(v[id])
		set(k, out)
	for id in kept.keys():
		if typeof(kept[id]) != TYPE_DICTIONARY:
			kept.erase(id)
	day = main.day_count
	for q in asks:
		main.interactables.erase(q)
	asks = []
	for id in works:
		works[id].queue_free()
	works = {}
	look_round()
