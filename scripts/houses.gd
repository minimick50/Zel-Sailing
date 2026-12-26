extends RefCounted
## Who lives where, what they've got, and what they want you to do about it. Every house gives you
## something for a house of your own; get all of them and there'll be a party in it.
## Four of them are in crofts.gd. Building them's in indoors.gd, and the games people play in them are in parlour.gd.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Gear = preload("res://scripts/gear.gd")
const DressScript = preload("res://scripts/dress.gd")
const DriftScript = preload("res://scripts/driftmarket.gd")
const LanternScript = preload("res://scripts/lanternmire.gd")
const RimeScript = preload("res://scripts/rimehold.gd")
const LandScript = preload("res://scripts/mainland.gd")
const HudKit = preload("res://scripts/hud_kit.gd")
const Shores = preload("res://scripts/land.gd")

# whose, what it looks like, what it's called, and what's written on the label
const GIFTS := {
	"brine": {"model": "rm_shipbottle", "name": "A Ship in a Bottle", "say": "Captain Brine made it. It's the one he sank. He says it's a different one."},
	"light": {"model": "rm_lantern", "name": "The Spare Lamp", "say": "In case the big one goes out. It's brighter than the big one. Nobody's mentioned it."},
	"mill": {"model": "rm_starter", "name": "Kevin", "say": "He's a sourdough starter. He's older than you. He's doubled in size since you last looked."},
	"pub": {"model": "rm_tankard", "name": "The Good Tankard", "say": "Won fair and square, at darts, off a man with one eye. That bit you leave out."},
	"fitch": {"model": "rm_bust", "name": "You, in Oak", "say": "It's you. Its eyes don't follow you round the room. You've checked. You've checked a lot."},
	"zuzu": {"model": "rm_firework", "name": "A Nearly Safe Firework", "say": "\"Nearly\" is written on it. In crayon. By somebody with no eyebrows."},
	"granny": {"model": "rm_cosy", "name": "A Tea Cosy (Goat)", "say": "Granny Muckle knitted it. From a goat. OF a goat. Both, probably."},
	"twins": {"model": "", "name": "A Portrait of You", "say": "You've got nine fingers on that hand, and you're bigger than the house. It's the best one there is."},
	"goats": {"model": "rm_cushion", "name": "Most of a Cushion", "say": "The rest of it's in a goat."},
	"cellar": {"model": "rm_altimeter", "name": "An Altimeter, Reading Nought", "say": "Air Commodore Loft's. He glued the needle himself. He says he's never slept better."},
	"hall": {"model": "rm_horn", "name": "A Drinking Horn", "say": "You can't put it down till it's empty. There's a stand. Using the stand's cheating."},
	"morel": {"model": "rm_jar", "name": "A Jar of Light", "say": "It hums when it thinks you've gone. You stay very still, and it hums."},
	"winnie": {"model": "rm_pans", "name": "A Set of Pans, Tuned", "say": "Every one of them's a different note. You've not got a leak. You've started hoping for one."},
	"ragna": {"model": "rm_herbs", "name": "A Birch Whisk", "say": "For hitting yourself with, in the warm. It says GUESTS on it. You've not had any takers."},
	"flo": {"model": "rm_frame", "name": "A Jigsaw of the Sea", "say": "899 pieces, and an island in the shape of a cat."},
	"joan": {"model": "rope_coil", "name": "A Rope With Nothing On It", "say": "It's never held anything. It looks relaxed."},
	"shack": {"model": "skiff", "name": "Half a Boat", "say": "Your boat, from the side. The other half's inside the wall, Bodge says. You've not looked."},
}
const COATS := {
	"walls": [["Logs", "log", Color(0.60, 0.43, 0.28)], ["Whitewash", "plaster", Color(0.90, 0.86, 0.76)], ["Sea Green", "upright", Color(0.38, 0.56, 0.52)], ["Mustard", "plaster", Color(0.84, 0.62, 0.28)], ["Rose", "plaster", Color(0.80, 0.52, 0.48)], ["Night Blue", "upright", Color(0.22, 0.30, 0.44)], ["Stone", "stone", Color(0.62, 0.59, 0.55)]],
	"floor": [["Pine", "boards", Color(0.66, 0.49, 0.32)], ["Old Oak", "boards", Color(0.40, 0.28, 0.20)], ["Slate", "flag", Color(0.40, 0.43, 0.48)], ["Painted White", "boards", Color(0.80, 0.78, 0.71)], ["Terracotta", "flag", Color(0.68, 0.38, 0.27)]],
	"cloth": [["Harbour Blue", Color(0.22, 0.42, 0.56), Color(0.90, 0.74, 0.42)], ["Redsail Red (it was on offer)", Color(0.72, 0.18, 0.16), Color(0.92, 0.86, 0.70)], ["Moss", Color(0.34, 0.48, 0.26), Color(0.88, 0.78, 0.50)], ["Plum", Color(0.46, 0.24, 0.42), Color(0.86, 0.60, 0.44)], ["Marmalade", Color(0.90, 0.52, 0.18), Color(0.24, 0.40, 0.46)]],
}
const PAINTS := 25
const NAMES := ["The Second Attempt", "Mostly Dry", "Reasonable Doubt", "Not My Fault", "Lower Your Expectations", "The Good Idea", "Somebody Else's", "Wobbles", "The Unsinkable II", "Admiral Biscuit"]
const PLACES := 17
const CroftsScript = preload("res://scripts/crofts.gd")

var main: Node
var r: Node3D                  # the builder
var crofts: RefCounted
var been: Array = []
var gifts: Array = []
var poked: Array = []          # everything you've had a nose at
var st := {}                   # what everybody's waiting for
var boat_name := ""
var partied := false
var plate: Array = []          # the name on the back of the boat
var bits := {}                 # whatever the house you're in needs to keep hold of


# ---------------------------------------------------------------- where they all are

func hang_doors() -> void:
	crofts = CroftsScript.new()
	crofts.h = self
	crofts.r = r
	crofts.main = main
	crofts.hang_doors()
	var turn := func(yaw: float, v: Vector3) -> Vector3: return Basis(Vector3.UP, yaw) * v
	var hut := deg_to_rad(-20.0)
	r.door("brine", Vector3(6, 1.85, -6) + turn.call(hut, Vector3(0, 0.45, 3.0)), turn.call(hut, Vector3(0, 0, 1)), "E  Knock at Captain Brine's")
	r.door("light", Vector3(-6, 1.85, -3.3), Vector3(0, 0, 1), "E  Go into the lighthouse")
	r.door("mill", Vector3(105 - 9, 1.85, -50 - 4 - 2.7), Vector3(0, 0, -1), "E  Go into the mill")
	for q in [["pub", Vector3(-4.0, DriftScript.DECK, -13.5), PI, 2.15, "E  Go into the Dry Dock"], ["fitch", Vector3(16.8, DriftScript.DECK, -3.6), PI * 0.5, 1.7, "E  Go into Fitch's workshop"], ["zuzu", Vector3(-16.8, DriftScript.DECK, -2.4), -PI * 0.5, 1.7, "E  Go into Zuzu's, if you must"]]:
		_boat_house(q[0], Vector3(DriftScript.POS), q[1], q[2], q[3], q[4])
	for q in [["granny", LandScript.ROOF, 2.4, 1.52, "E  Knock at Granny Muckle's"], ["twins", Vector2(9.6, 9.2), -0.9, 1.35, "E  Knock at Dougal and Morag's"], ["goats", Vector2(2.6, -14.4), 0.2, 1.25, "E  Knock at Ishbel's"]]:
		_boat_house(q[0], Vector3(LandScript.POS), Vector3(q[1].x, maxf(main.mainland.ground(q[1]), 1.86), q[1].y), q[2], q[3], q[4])
	var hole := Vector3(LandScript.POS) + Vector3(13.6, maxf(main.mainland.ground(Vector2(13.6, 5.6)), 1.8), 5.6)
	r.door("cellar", hole + turn.call(-0.7, Vector3(0, 0.1, 1.5)), turn.call(-0.7, Vector3(0, 0, 1)), "E  Down the ladder. All four rungs of it", 1.9, func(): return main.loft_beaten)
	r.door("hall", Vector3(RimeScript.POS) + Vector3(5.6, 1.85, -6.2) + turn.call(-0.42, Vector3(0, 0, 3.5)), turn.call(-0.42, Vector3(0, 0, 1)), "E  Go into the longhouse", 2.0)
	var tent := Vector3(9.5, 1.2, -6.5)
	r.door("shack", main.REACH_POS + tent + turn.call(deg_to_rad(-40.0), Vector3(0.4, 1.35, 2.5)), turn.call(deg_to_rad(-40.0), Vector3(0, 0, 1)), "E  Knock at Tamsin's", 2.6, func(): return main.reach_cleared)
	_shroom()


func _boat_house(id: String, where: Vector3, at: Vector3, yaw: float, s: float, says: String) -> void:
	var b := Basis(Vector3.UP, yaw)
	r.door(id, where + at + b * Vector3(-0.38 * s, 0.05, -0.92 * s - 0.85), b * Vector3(0, 0, -1), says)


func _shroom() -> void:
	## Morel's sister's. She had it hollowed out by a man with very small tools.
	var at := SHROOM
	var body: Node3D = main.lanternmire.isl
	var n := Node3D.new()
	n.position = Vector3(at.x, 1.80, at.z)
	n.rotation.y = SHROOM_YAW
	body.add_child(n)
	n.set_meta("fixed", true)
	Beasts._scenery(n, "room", r.PAINT, "shroom_house", Vector3.ZERO, 0.0, 1.0, {9: Color(0.66, 0.24, 0.30), 4: Color(0.90, 0.86, 0.74), 8: Color(0.24, 0.44, 0.40), 12: Color(0.86, 0.70, 0.56), 13: Color(1.0, 0.80, 0.42, 1.8)})
	main._collider(body, n.position + Vector3(0, 1.4, 0), main._cyl_shape(1.35, 2.8))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.74, 0.40)
	l.omni_range = 7.0
	l.light_energy = 0.9
	l.position = Vector3(0, 1.5, -2.2)
	n.add_child(l)
	var b := Basis(Vector3.UP, SHROOM_YAW)
	r.door("morel", Vector3(LanternScript.POS) + n.position + b * Vector3(0, 0.1, -2.5), b * Vector3(0, 0, -1), "E  Knock at the mushroom")


const SHROOM := Vector3(-11.4, 0, -4.4)
const SHROOM_YAW := 2.0


# ---------------------------------------------------------------- how each one's put together

func spec(id: String) -> Dictionary:
	match id:
		"brine": return {"title": "Captain Brine's", "line": "Wipe your feet. Not on that.", "w": 7.4, "d": 6.0, "h": 2.9, "wall": ["log", Color(0.60, 0.43, 0.28)], "floor": ["boards", Color(0.58, 0.42, 0.28)], "windows": [[0, -2.3, 1.56], [0, 2.3, 1.56], [1, 0.9, 1.56]], "curtains": Color(0.70, 0.24, 0.20)}
		"light": return {"title": "The Lighthouse", "line": "It's bigger on the inside. Nobody's looked into it.", "round": 4.0, "sides": 16, "h": 8.0, "wall": ["stone", Color(0.72, 0.68, 0.61)], "floor": ["flag", Color(0.50, 0.50, 0.52)], "windows": [[4, 0.0, 1.7, 0.72], [11, 0.0, 2.6, 0.72], [7, 0.0, 6.0, 0.72], [2, 0.0, 6.2, 0.72]], "beams": 0.0, "cam": 7.6, "tilt": -0.36, "trim": Color(0.62, 0.20, 0.16), "frame": Color(0.62, 0.20, 0.16), "start": Vector3(0, 0.1, 2.9)}
		"mill": return {"title": "The Mill, and Bakery", "line": "Bread. And a bit of the mill, usually.", "round": 4.5, "sides": 14, "h": 4.5, "wall": ["stone", Color(0.68, 0.61, 0.50)], "floor": ["boards", Color(0.62, 0.48, 0.33)], "windows": [[3, 0.0, 1.7, 0.9], [11, 0.0, 1.7, 0.9]], "beams": 1.5, "cam": 7.2, "start": Vector3(0, 0.1, 3.3), "frame": Color(0.50, 0.36, 0.24)}
		"pub": return {"title": "The Dry Dock", "line": "It's neither.", "w": 11.6, "d": 8.4, "h": 3.7, "wall": ["plaster", Color(0.76, 0.62, 0.42)], "wainscot": Color(0.36, 0.23, 0.16), "floor": ["boards", Color(0.47, 0.33, 0.22)], "windows": [[0, -3.6, 1.95], [0, 3.6, 1.95], [3, -2.4, 1.95]], "curtains": Color(0.24, 0.36, 0.28), "frame": Color(0.40, 0.26, 0.18), "beam": Color(0.26, 0.17, 0.12), "cam": 7.6, "air": Color(1.0, 0.82, 0.60), "dim": 0.92}
		"cabin": return {"title": "The Red Meridian", "line": "The Admiral's cabin. Wipe your conscience.", "w": 8.8, "d": 8.6, "h": 3.5, "wall": ["upright", Color(0.50, 0.29, 0.19)], "wainscot": Color(0.34, 0.17, 0.12), "trim": Color(0.27, 0.14, 0.10), "floor": ["boards", Color(0.56, 0.38, 0.25)], "ceiling": ["boards", Color(0.44, 0.28, 0.19)], "beam": Color(0.30, 0.17, 0.12), "beams": 1.45, "windows": [[0, -2.75, 1.96, 1.62], [0, 0.0, 1.96, 1.62], [0, 2.75, 1.96, 1.62]], "curtains": Color(0.62, 0.12, 0.13), "frame": Color(0.78, 0.57, 0.27), "door": false, "air": Color(1.0, 0.86, 0.72), "dim": 0.80, "sun": 0.42}
		"fitch": return {"title": "Fitch's Workshop", "line": "Every piece of wood has a figure in it. Most of them are otters.", "w": 7.6, "d": 6.2, "h": 3.2, "wall": ["hull", Color(0.56, 0.42, 0.30)], "floor": ["boards", Color(0.66, 0.51, 0.35)], "windows": [[1, 0.0, 1.7], [3, -0.6, 1.7]], "frame": Color(0.60, 0.22, 0.18), "trim": Color(0.42, 0.29, 0.20)}
		"zuzu": return {"title": "Zuzu's Workroom", "line": "No naked flames. No clothed ones either.", "w": 6.8, "d": 6.2, "h": 3.3, "wall": ["hull", Color(0.40, 0.33, 0.36)], "floor": ["flag", Color(0.36, 0.34, 0.38)], "windows": [[1, -0.4, 1.7], [3, 0.6, 1.7]], "frame": Color(0.44, 0.32, 0.54), "trim": Color(0.24, 0.19, 0.24), "beam": Color(0.22, 0.17, 0.20), "ceiling": ["boards", Color(0.26, 0.21, 0.24)]}
		"granny": return {"title": "Granny Muckle's", "line": "You'll have had your tea.", "w": 6.8, "d": 5.8, "h": 2.7, "wall": ["plaster", Color(0.88, 0.82, 0.68)], "floor": ["flag", Color(0.55, 0.50, 0.46)], "windows": [[0, 1.9, 1.5], [1, 0.4, 1.5]], "curtains": Color(0.52, 0.34, 0.52), "door_at": -1.0, "start": Vector3(1.0, 0.1, 1.7)}
		"twins": return {"title": "Dougal and Morag's", "line": "Mind the blocks. MIND the bl-", "w": 7.6, "d": 6.2, "h": 2.8, "wall": ["plaster", Color(0.70, 0.76, 0.70)], "wainscot": Color(0.50, 0.38, 0.26), "floor": ["boards", Color(0.60, 0.44, 0.30)], "windows": [[0, 2.3, 1.6], [1, 0.6, 1.6], [2, 0.5, 1.6]], "curtains": Color(0.86, 0.58, 0.22), "door_at": -0.8, "start": Vector3(0.8, 0.1, 1.9)}
		"goats": return {"title": "Ishbel's", "line": "It's more of a barn that Ishbel's in.", "w": 7.0, "d": 5.8, "h": 2.9, "wall": ["log", Color(0.52, 0.40, 0.28)], "floor": ["boards", Color(0.56, 0.44, 0.31)], "windows": [[0, 2.1, 1.55], [3, 0.2, 1.55]], "curtains": Color(0.62, 0.28, 0.22), "door_at": -0.8, "start": Vector3(0.8, 0.1, 1.7)}
		"cellar": return {"title": "Loft's Cellar", "line": "MUCH BETTER.", "w": 5.4, "d": 4.8, "h": 2.35, "wall": ["stone", Color(0.52, 0.49, 0.48)], "floor": ["flag", Color(0.44, 0.42, 0.42)], "windows": [], "door": false, "beams": 1.3, "cam": 5.6, "sun": 0.0, "dim": 1.25, "air": Color(1.0, 0.84, 0.66), "start": Vector3(0.0, 0.1, 1.3)}
		"hall": return {"title": "The Longhouse", "line": "Boots on. It's Rimehold.", "w": 13.8, "d": 8.6, "h": 4.8, "wall": ["upright", Color(0.42, 0.31, 0.23)], "floor": ["flag", Color(0.40, 0.40, 0.44)], "windows": [[1, 0.0, 2.6], [3, 0.0, 2.6]], "outlook": 1, "frame": Color(0.30, 0.21, 0.16), "beam": Color(0.28, 0.19, 0.14), "beams": 2.2, "cam": 8.2, "tilt": -0.42, "air": Color(1.0, 0.80, 0.62), "dim": 0.85}
		"morel": return {"title": "Inside the Mushroom", "line": "Don't lick anything.", "round": 3.7, "sides": 14, "h": 3.3, "wall": ["plaster", Color(0.70, 0.61, 0.50)], "floor": ["boards", Color(0.52, 0.42, 0.34)], "windows": [[3, 0.0, 1.55, 0.85], [11, 0.0, 1.55, 0.85]], "outlook": 2, "beams": 0.0, "ceiling": ["upright", Color(0.74, 0.54, 0.44)], "frame": Color(0.40, 0.28, 0.22), "sun": 0.35, "air": Color(0.86, 1.0, 0.88), "start": Vector3(0, 0.1, 2.5)}
		"shack": return {"title": "Tamsin's", "line": "On stilts, on purpose.", "w": 6.4, "d": 5.4, "h": 2.8, "wall": ["hull", Color(0.50, 0.40, 0.30)], "floor": ["boards", Color(0.55, 0.43, 0.31)], "windows": [[1, 0.0, 1.55], [3, 0.4, 1.55]], "frame": Color(0.26, 0.42, 0.42), "start": Vector3(-0.8, 0.1, 1.5), "door_at": 0.8}
		"own":
			var c := style("cloth")
			return {"title": "Home", "line": "Yours. All the way up to the ceiling.", "w": 8.6, "d": 6.8, "h": 3.0, "wall": [style("walls")[1], style("walls")[2]], "floor": [style("floor")[1], style("floor")[2]], "windows": [[0, -2.7, 1.6], [0, 2.7, 1.6], [1, -0.4, 1.6], [3, 1.6, 1.6]], "curtains": c[1], "cam": 7.0}
	return crofts.spec(id)


func style(what: String) -> Array:
	return COATS[what][clampi(int(st.get(what, 0)), 0, COATS[what].size() - 1)]


func build(id: String) -> void:
	bits = {}
	if has_method("_" + id):
		call("_" + id)
	else:
		crofts.build(id)


func arrive(_id: String) -> void:
	main.renown.review()


func gone(_id: String) -> void:
	main.haste = 1.0
	bits = {}


# ---------------------------------------------------------------- presents

func give(id: String, then := "") -> void:
	if gifts.has(id):
		return
	gifts.append(id)
	main.play_sfx("win")
	main.renown.review()
	var where := "It's in your cottage." if main.homestead.has("cottage") else "It'll live in the hold till you've a house to put it in."
	main.hud.toast("%s  (housewarming present %d of %d)" % [GIFTS[id].name, gifts.size(), PLACES], "quest", 6.0)
	if gifts.size() == PLACES:
		main.hud.toast("That's everybody. There's a noise coming from your cottage.", "quest", 9.0)
	elif gifts.size() == 1 or not main.homestead.has("cottage") and gifts.size() == 4:
		main.hud.toast(where + ("" if main.homestead.has("cottage") else " The Plot's for sale, if you're looking."), "quest", 8.0)
	if then != "":
		main.hud.show_message(then, 3.5)
	main.save_game()


func nosed(key: String) -> void:
	if not poked.has(key):
		poked.append(key)
		main.renown.review()


func tut(id: String) -> void:
	## You've waved a sword about in somebody's front room.
	var who: Array = r.folk.filter(func(o): return o.has("name") and not o.get("act", "") in ["sleep", "lie"])
	if id in ["own", "light"] or who.is_empty():
		return
	main.hud.show_message("\"%s\"" % ["Not in the HOUSE.", "Do you do that at home?", "That was my mother's.", "Mind the ornaments!", "Put it away. You'll have somebody's tea over.", "And what did that cupboard ever do to you?"][randi() % 6], 2.4)


func hat(wall: int, x: float, y: float, which: String, over := {}, s := 1.0) -> void:
	var n := Node3D.new()
	n.position = Vector3(-x, y - 0.06, -0.17)
	n.scale = Vector3.ONE * s * 0.62
	r.walls[wall].n.add_child(n)
	var h := Gear.make(n, which, over)
	# Hung up by the back of the crown, brim to the wall.
	h.position = Vector3(0, -0.42, 0)
	n.rotation_degrees.x = 58.0


func isle(model: String, at: Vector3, yaw := 0.0, s := 1.0, over := {}) -> MeshInstance3D:
	## Something you'd usually find outdoors.
	return Beasts._scenery(r.room, "isle", DressScript.BASE, model, at, yaw, s, over)


func pet(kind: String, at: Vector3, yaw: float, lying := true, over := {}, s := 1.0) -> Dictionary:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * s
	r.room.add_child(n)
	var rig := Beasts.make(n, kind, over)
	var one := {"n": n, "rig": rig, "kind": kind, "lie": 1.0 if lying else 0.0, "t": randf() * 20.0, "stand": 0.58 if kind == "goat" else float(main.fauna.KINDS[kind].stand), "pace": 0.0, "sat": kind == "cat" and lying}
	if not bits.has("pets"):
		bits["pets"] = []
	bits.pets.append(one)
	return one


func _pet_pose(q: Dictionary, delta: float) -> void:
	q.t += delta
	var rig: Node3D = q.rig
	var t: float = q.t
	if q.kind in ["hen", "puffin", "duck"]:
		rig.joint("head").rotation = Vector3(0.10 * sin(t * 1.3) - 0.5 * smoothstep(0.7, 0.95, sin(t * 0.6)), 0.6 * snappedf(sin(t * 0.7), 0.5), 0)
		rig.pose()
		return
	if q.sat:
		# Bolt upright, tail round the side, and pretending it's nothing to do with you.
		for s in ["l", "r"]:
			rig.joint("hind_" + s).rotation.x = -1.2
			rig.joint("hock_" + s).rotation.x = 1.6
			rig.joint("fore_" + s).rotation.x = -0.45
			rig.joint("paw_" + s).rotation.x = 0.0
		rig.joint("body").rotation.x = 0.55
		rig.joint("head").rotation = Vector3(-0.50 + 0.05 * sin(t * 0.9), 0.55 * sin(t * 0.41), 0)
		rig.joint("tail").rotation = Vector3(-0.9, 0.7 * sin(t * 1.3), 0)
		rig.pose()
		return
	var lie: float = q.lie
	for s in ["l", "r"]:
		var ph := t * 9.0 + (0.0 if s == "l" else PI)
		var go: float = q.pace
		rig.joint("fore_" + s).rotation.x = lerpf(0.6 * sin(ph) * go, 1.25, lie)
		rig.joint("paw_" + s).rotation.x = lerpf(-0.8 * maxf(cos(ph), 0.0) * go, -2.2, lie)
		rig.joint("hind_" + s).rotation.x = lerpf(-0.6 * sin(ph) * go, -1.15, lie)
		rig.joint("hock_" + s).rotation.x = lerpf(0.7 * maxf(-cos(ph), 0.0) * go, 2.1, lie)
	rig.joint("body").position.y = float(q.stand) * lerpf(1.0, 0.42, lie) * (1.0 + 0.012 * sin(t * 1.6))
	rig.joint("head").rotation = Vector3(-0.45 * lie + 0.05 * sin(t * 1.1), 0.4 * sin(t * 0.37) * (1.0 - 0.5 * lie), 0)
	rig.joint("tail").rotation = Vector3(0, 0.5 * sin(t * 1.5), 0)
	if q.kind == "goat":
		rig.joint("jaw").rotation.x = -0.10 - 0.12 * absf(sin(t * 5.0))
	rig.pose()


func live(id: String, lp: Vector3, delta: float) -> void:
	for q in bits.get("pets", []):
		_pet_pose(q, delta)
	if has_method("_live_" + id):
		call("_live_" + id, lp, delta)
	else:
		crofts.live(id, lp, delta)


# ---------------------------------------------------------------- Captain Brine's

func _brine() -> void:
	r.hearth(3, 0.0)
	r.stand("rm_armchair", Vector3(-1.75, 0, 1.25), PI * 0.42, Vector3(0.8, 0.9, 0.7), 1.05, {2: Color(0.34, 0.46, 0.40), 3: Color(0.78, 0.56, 0.36)})
	r.put("rm_rug", Vector3(-1.5, 0, 0.1), PI * 0.5, 0.95, {2: Color(0.24, 0.36, 0.48), 3: Color(0.82, 0.62, 0.34)})
	r.against(2, "rm_bed", -2.75, Vector3(1.2, 0.72, 2.15), {2: Color(0.20, 0.32, 0.50), 3: Color(0.90, 0.80, 0.56), 9: Color(0.70, 0.24, 0.20)})
	r.against(2, "rm_dresser", -0.55, Vector3(1.46, 1.0, 0.55))
	bits["pin"] = r.clock(2, 1.0, st.has("brine"))
	r.against(2, "rm_wardrobe", 2.5, Vector3(1.38, 2.05, 0.68), {0: Color(0.50, 0.33, 0.21)})
	r.stand("rm_round", Vector3(1.75, 0, 0.85), 0.0, Vector3(0.95, 0.9, 0.95))
	r.put("rm_teaset", Vector3(1.75, 0.87, 0.80), 0.7)
	for q in [[Vector3(0.85, 0, 1.1), -PI * 0.56], [Vector3(2.35, 0, 0.1), PI * 0.8]]:
		r.stand("rm_chair", q[0], q[1], Vector3(0.42, 0.9, 0.42))
	r.hang(1, "rm_pegs", -1.35, 1.86)
	for k in 4:
		hat(1, -1.35 + [-0.52, -0.17, 0.17, 0.52][k], 1.86, "hat_sailor", {}, 0.92)
	r.hang(1, "rm_shelf", 2.05, 1.72)
	r.put("rm_plant", r.on(1, 0.9, 0.0, 0.42), 0.4, 1.15)
	r.put("rm_boots", Vector3(-0.95, 0, 2.62), 0.3, 1.0, {2: Color(0.26, 0.22, 0.20)})
	r.put("rm_broom", Vector3(1.35, 0, 2.80), 0.0).rotation = Vector3(-0.12, 0.3, 0.10)
	r.picture(2, -2.75, 1.80, "THE CAPTAIN\naged 4", Color(0.62, 0.74, 0.76), Color(0.12, 0.16, 0.24), 62)
	r.picture(3, -1.95, 1.75, "NEVER\nAGAIN", Color(0.90, 0.84, 0.68), Color(0.40, 0.14, 0.12), 80)
	r.candle(r.on(3, 0.62, 1.56, 0.32), 0.45, 3)
	r.lantern(Vector3(1.6, 2.15, 0.5), 0.6)
	r.motes(Vector3(6.4, 2.4, 5.0))
	r.beds["bed_shore"] = 0.25
	r.person({"person": "wren", "name": "Old Mrs Brine", "at": Vector3(-1.72, 0.10, 1.25), "yaw": PI * 0.42, "act": "knit", "near": 1.9, "look": {1: Color(0.95, 0.94, 0.92), 2: Color(0.24, 0.32, 0.46), 12: Color(0.60, 0.24, 0.26), 9: Color(0.90, 0.82, 0.62)}, "talk": _talk_brine, "thin": true})
	r.look("hats", r.on(1, -1.35, 1.2, 0.5), 1.1, "Look at the hats", ["Forty-one captain's hats. They're all his. He's had the one boat."])
	r.look("bed", Vector3(-2.0, 0.6, -1.2), 1.1, "Look at the bed", ["There's a rail round it, and a bucket beside it. The bed is on dry land.", "There's a rail round it, and a bucket beside it, and a very small lifebelt."])
	r.look("plates", r.on(2, -0.55, 1.0, 0.8), 1.0, "Look at the good plates", ["The good plates. There's a note propped against them. It says: DON'T."])
	r.look("jars", r.on(1, 2.05, 1.1, 0.5), 0.9, "Look at the jars", ["Buttons. String. Bits of string too short to be string. A smaller jar."])
	r.look("never", r.on(3, -1.95, 1.2, 0.5), 0.9, "Look at the sampler", ["NEVER AGAIN, it says, in cross-stitch. There's an anchor in each corner. One of the anchors is crying."])
	# Somewhere safe.
	for q in [["pot", Vector3(1.75, 0.8, 0.80), 1.25, "E  Look in the teapot"], ["boots", Vector3(-0.95, 0.3, 2.45), 0.85, "E  Look in the boots"], ["plant", r.on(1, 0.9, 0.3, 0.5), 0.9, "E  Look in the plant pot"], ["pillow", Vector3(-2.0, 0.6, -2.0), 1.0, "E  Look under the pillow"]]:
		r.ask(q[1], q[2], q[3], _rummage.bind(q[0]), func(): return st.get("key", "") != "" and st.key != "found")
	r.ask(r.on(2, 1.0, 1.0, 0.75), 1.0, "E  Wind the clock", _wind, func(): return st.get("key", "") == "found")
	r.look("clock", r.on(2, 1.0, 1.0, 0.75), 0.95, "Look at the clock", ["It's stopped at twenty to four. It's been twenty to four for eleven years. It suits some people."] if not st.has("brine") else ["It's two minutes slow. Mrs Brine says no, it's everybody else."])


func _talk_brine() -> void:
	var who := "Old Mrs Brine"
	if st.has("brine"):
		main.open_dialog(who, [[
			"Is he eating? He says he's eating. He was sick on a PIER once. It wasn't moving.",
			"\"Captain\". He's never been further than the buoy, love. He waves at it and he comes home. I leave a lamp on.",
			"I like the ticking. It's like somebody else being in.",
			"His father was a real sailor. We got a postcard. That was thirty years ago. It was a nice postcard."][_next("ma", 4)]])
		return
	if st.get("key", "") == "found":
		main.open_dialog(who, ["Is that IT? Where was it? No, don't tell me, I'll only put it there again.", "Go on, then. Clockwise. It's a clock."])
		return
	if st.get("key", "") == "":
		st["key"] = ["pot", "boots", "plant", "pillow"][main.rng.randi() % 4]
		main.open_dialog(who, ["Come in, come in, you're letting the sea in. You'll be the one he's sent off to do it all for him.",
			"He's outside. He's always outside. He stands by that dock so nobody'll ask him to get on a boat.",
			"You couldn't do something for me? That clock's stopped. It wants winding, and I've put the key somewhere safe.",
			"Not SAFE safe. Somewhere I'd remember. In something. Or under it. Have a rummage, I'll not look."])
		main.save_game()
		return
	main.open_dialog(who, ["It'll be IN something. Or under it. I was holding a cup of tea at the time, if that helps. I'm usually holding a cup of tea."])


func _rummage(where: String) -> void:
	nosed("brine:" + where)
	if st.get("key", "") == where:
		st["key"] = "found"
		main.play_sfx("chime")
		main.hud.show_message({"pot": "There it is, at the bottom of the teapot. That explains the tea.", "boots": "There it is, in the left boot. So's a biscuit. You leave the biscuit.", "plant": "There it is, in with the roots. It's been watered.", "pillow": "There it is, under the pillow, where the Tooth Fairy would leave it. If she'd given up."}[where], 3.2)
		main.save_game()
		return
	main.sounds.at("wood0", main.player.global_position, -6.0)
	main.hud.show_message({"pot": "Tea.", "boots": "A sock. It's stiff. You put it back exactly as it was.", "plant": "Soil. A worm. The worm looks at you as if you've come about the key as well.", "pillow": "A book. \"Knots, and How to Feel About Them.\""}[where], 2.4)


func _wind() -> void:
	st["key"] = "used"
	st["brine"] = true
	for q in r.ticks:
		if int(q[1]) == 3:
			q[1] = 2
	main.sounds.at("clockbell", r.ORIGIN + Vector3(1.0, 1.8, -2.6), 3.0)
	main.open_dialog("Old Mrs Brine", ["Oh, LISTEN to it.", "He made these, you know. The ships in the bottles. That's as near as he'll get. He holds his breath while he does the sea.", "You have it. You'll have a mantelpiece one day. Everybody does in the end."], [], func(_c): give("brine"))


func _next(who: String, n: int) -> int:
	st["n_" + who] = int(st.get("n_" + who, -1)) + 1
	return int(st["n_" + who]) % n


# ---------------------------------------------------------------- the lighthouse

const STEPS := 24
const TURN_A := 0.62
const TURN_B := 5.20
const LOFT := 4.75

func _light() -> void:
	var wood := Color(0.50, 0.36, 0.24)
	var red := Color(0.68, 0.20, 0.16)
	# A pillar up the middle, and stairs up the outside of everything else.
	Toon.add(r.room, Toon.cyl(0.42, 0.50, LOFT + 0.05, 20), Color(0.64, 0.60, 0.53), Vector3(0, LOFT * 0.5, 0)).material_override = Toon.mat_surface(Color(0.64, 0.60, 0.53), 3)
	r.drum(Vector3.ZERO, 0.52, LOFT)
	for y in [0.5, 1.9, 3.3]:
		Toon.add(r.room, Toon.torus(0.44, 0.54), Color(0.24, 0.24, 0.28), Vector3(0, y, 0))
	var at := func(a: float, d: float, y: float) -> Vector3: return Vector3(sin(a) * d, y, cos(a) * d)
	var tris := PackedVector3Array()
	var last := []
	for k in STEPS + 1:
		var u := float(k) / STEPS
		var a := lerpf(TURN_A, TURN_B, u)
		var y := lerpf(0.0, LOFT, u)
		var now := [at.call(a, 2.55, y), at.call(a, 4.0, y)]
		if not last.is_empty():
			for v in [last[0], last[1], now[1], last[0], now[1], now[0]]:
				tris.append(v)
		last = now
		if k < STEPS:
			var mid := a + (TURN_B - TURN_A) / STEPS * 0.5
			var ty := lerpf(0.0, LOFT, (k + 1.0) / STEPS) - 0.03
			var tread := Toon.add(r.room, Toon.box(Vector3(1.42, 0.075, 0.70)), wood.darkened(0.07 * float(k % 2)), at.call(mid, 3.26, ty))
			tread.rotation.y = mid - PI * 0.5
			tread.material_override = Toon.mat_surface(wood.darkened(0.07 * float(k % 2)), 4)
			if k % 3 == 0 and k > 0:
				Toon.add(r.room, Toon.cyl(0.028, 0.034, 1.05, 7), red, at.call(mid, 2.60, ty + 0.5))
				if k > 3:
					_rope(at.call(mid - (TURN_B - TURN_A) / STEPS * 3.0, 2.60, ty + 0.98 - LOFT / STEPS * 3.0), at.call(mid, 2.60, ty + 0.98))
			elif k == 0:
				Toon.add(r.room, Toon.sphere(0.07, 10, 6), Color(0.92, 0.72, 0.32), at.call(mid, 2.60, ty + 0.55))
	# The landing, at the top, with the lamp in the middle of it.
	var ring := SurfaceTool.new()
	ring.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 14:
		var a0 := lerpf(TURN_B - 0.02, TURN_B + 1.05, k / 14.0)
		var a1 := lerpf(TURN_B - 0.02, TURN_B + 1.05, (k + 1) / 14.0)
		var q := [at.call(a0, 0.4, LOFT), at.call(a0, 4.0, LOFT), at.call(a1, 4.0, LOFT), at.call(a1, 0.4, LOFT)]
		for v in [q[0], q[1], q[2], q[0], q[2], q[3]]:
			tris.append(v)
		for v in [q[0], q[2], q[1], q[0], q[3], q[2]]:
			ring.set_normal(Vector3.UP)
			ring.add_vertex(v)
	var deck := MeshInstance3D.new()
	deck.mesh = ring.commit()
	deck.material_override = Toon.mat_double(wood)
	r.room.add_child(deck)
	for k in 9:
		var a := lerpf(TURN_B, TURN_B + 1.03, k / 8.0)
		var b := Toon.add(r.room, Toon.box(Vector3(3.3, 0.09, 0.42)), wood.darkened(0.06 * float(k % 3)), at.call(a, 2.35, LOFT - 0.03))
		b.rotation.y = a - PI * 0.5
		b.scale.z = 0.72
		b.material_override = Toon.mat_surface(wood.darkened(0.06 * float(k % 3)), 4)
	var body := StaticBody3D.new()
	body.collision_layer = 64
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(tris)
	cs.shape = shape
	body.add_child(cs)
	r.room.add_child(body)
	var lens: MeshInstance3D = r.put("rm_lens", Vector3(0, LOFT + 0.62, 0), 0.0, 0.92)
	r.turning.append([lens, Vector3.UP, 0.7, false])
	bits["beam"] = r.light(Vector3(0, LOFT + 1.3, 0), Color(1.0, 0.86, 0.58), 0.9 if st.has("light") else 0.25, 1.5 if st.has("light") else 0.5, 9.0)
	r._glow(Vector3(0, LOFT + 1.3, 0), 3.4 if st.has("light") else 1.4)
	var gate := int(round((TURN_B + 0.55) / TAU * 16.0)) % 16
	r.hang(gate, "rm_door", 0.0, LOFT, {0: red})
	r.ask(r.on(gate, 0.0, LOFT + 0.9, 0.7), 1.3, "E  Out onto the gallery", _gallery)
	# Downstairs.
	r.stand("rm_book", at.call(PI, 1.55, 0.0), 0.0, Vector3(0.5, 1.0, 0.4))
	r.stand("rm_bed", at.call(3.7, 2.0, 0.0), 3.7 + PI * 0.5, Vector3.ZERO, 0.8, {2: Color(0.60, 0.22, 0.20), 3: Color(0.90, 0.86, 0.76), 9: Color(0.24, 0.34, 0.46)})
	r.stand("rm_stool", at.call(2.55, 1.9, 0.0), 0.0, Vector3(0.4, 0.5, 0.4))
	r.put("rm_rug", at.call(0.0, 1.6, 0.0), 0.0, 0.72, {2: red, 3: Color(0.90, 0.86, 0.76), 9: Color(0.24, 0.30, 0.40)})
	isle("rope_coil", at.call(5.3, 2.0, 0.0), 0.4, 0.8)
	r.put("rm_boots", at.call(5.75, 2.2, 0.0), 1.2, 0.9, {2: Color(0.80, 0.62, 0.20)})
	r.put("rm_mugs", at.call(4.6, 1.6, 0.0), 0.0, 1.0)
	var bird := pet("puffin", at.call(2.55, 1.9, 0.51), 2.55 + PI, false, {}, 1.2)
	var cap := Gear.make(bird.rig.joint("head"), "hat_sailor", {})
	cap.scale = Vector3.ONE * 0.34
	cap.position = Vector3(0, -0.02, 0)
	r.ask(at.call(2.55, 1.9, 0.5), 1.5, "E  Talk to the Assistant Keeper", _talk_keeper)
	r.look("log", at.call(PI, 1.4, 0.9) + Vector3(0, 0, -0.5), 1.3, "Read the keeper's log", [])
	r.asks.back().action = _log
	r.look("cot", at.call(3.9, 1.6, 0.5), 0.9, "Look at the cot", ["It's been made, very neatly, by somebody with a beak."])
	r.look("mugs", at.call(4.6, 1.5, 0.3), 0.9, "Look at the mugs", ["Three mugs. The milk's been put in. The milk's been in a while."])
	# Oil, from down here, for up there.
	bits["can"] = _can(at.call(1.75, 1.9, 0.0))
	bits.can.visible = not st.has("light") and st.get("oil", "") != "got"
	r.ask(at.call(1.75, 1.9, 0.3), 1.2, "E  Pick up the oil can", func():
		st["oil"] = "got"
		bits.can.visible = false
		main.play_sfx("clang")
		main.hud.show_message("One oil can. The lamp's at the top. It would be.", 2.6), func(): return st.get("oil", "") != "got" and not st.has("light"))
	r.ask(at.call(TURN_B + 0.5, 1.5, LOFT + 0.6), 1.5, "E  Fill the lamp", _oil, func(): return st.get("oil", "") == "got" and not st.has("light"))
	r.look("lamp", at.call(TURN_B + 0.5, 1.4, LOFT + 0.6), 1.3, "Look into the lamp", ["Forty of you look back. They've all got something in their teeth."])
	r.motes(Vector3(5.0, 7.0, 5.0), 34)
	r.beds["bed_shore"] = 0.35
	r.beds["bed_high"] = 0.25


func _rope(a: Vector3, b: Vector3) -> void:
	var rod := Toon.add(r.room, Toon.cyl(0.014, 0.014, a.distance_to(b), 5), Color(0.82, 0.72, 0.50), (a + b) * 0.5)
	rod.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized()))


func _can(at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = at
	r.room.add_child(n)
	var brass := Color(0.86, 0.62, 0.28)
	Toon.add(n, Toon.cyl(0.13, 0.17, 0.26, 14), brass, Vector3(0, 0.13, 0))
	Toon.add(n, Toon.cyl(0.03, 0.13, 0.12, 14), brass, Vector3(0, 0.32, 0))
	Toon.add(n, Toon.cyl(0.014, 0.026, 0.40, 8), brass, Vector3(0.20, 0.34, 0), Vector3(0, 0, -48))
	Toon.add(n, Toon.torus(0.09, 0.115), Color(0.30, 0.22, 0.18), Vector3(-0.15, 0.24, 0), Vector3(90, 0, 0))
	return n


func _talk_keeper() -> void:
	main.sounds.at("purrr", main.player.global_position + Vector3.UP, 0.0)
	var who := "Assistant Keeper"
	if st.has("light"):
		main.open_dialog(who, [["(It looks at the lamp. It looks at you. It stands up a bit straighter.)", "(It salutes. It has to put down a fish to do it.)", "(It's filling in the log. It's very careful round the edges.)"][_next("bird", 3)]])
	elif st.get("oil", "") == "got":
		main.open_dialog(who, ["(It looks at the oil can. It looks at the stairs. It looks at its feet, which are about an inch off the ground.)", "(It looks at you.)"])
	else:
		main.open_dialog(who, ["(There's a puffin on the stool. It's wearing a cap. It's a bit big.)", "(It looks at an oil can, over by the wall. It looks all the way up the stairs. It looks at you.)", "(It does it again, slower, in case you're new.)"])


func _log() -> void:
	nosed("light:log")
	main.open_dialog("Keeper's Log", ["\"Lit at dusk. Out at dawn. Wind south-west. Out of milk.\"",
		"\"Lit at dusk. Gone for milk. Back in a minute. E.\"\n(That's dated eleven years ago last Tuesday.)",
		"(After that the handwriting changes. It's mostly footprints. Small ones, three toes each, very neat.)",
		"(One for every night. There isn't a night missing.)",
		"(The last one's a bit of a smear, going towards the oil can.)"])


func _oil() -> void:
	st["light"] = true
	main.play_sfx("whirr")
	main.play_sfx("win")
	main.hud.flash(Color(1.0, 0.9, 0.6, 0.6), 0.9)
	for q in r.lamps:
		if q[0] == bits.beam:
			q[1] = 0.9
			q[2] = 1.5
	r._glow(Vector3(0, LOFT + 1.3, 0), 3.4)
	main.open_dialog("Assistant Keeper", ["(It's come all the way up. You can hear it breathing.)", "(It looks at the lamp for a long time.)", "(Then it goes and gets the spare one, and puts it down by your boot, and pushes it at you with its foot.)"], [], func(_c): give("light"))


func _gallery() -> void:
	## Out at the top, which is what everybody goes up a lighthouse for.
	var lh := Vector3(-6, 1.85, -6)
	var face := Vector3(-lh.x, 0, -lh.z + 10.0).normalized()
	r.out = {"id": "light", "at": lh + face.rotated(Vector3.UP, -0.9) * 2.15 + Vector3(0, 7.65, 0), "away": face.rotated(Vector3.UP, -0.9)}
	r.leave()


# ---------------------------------------------------------------- the mill

func _mill() -> void:
	var at := func(a: float, d: float, y := 0.0) -> Vector3: return Vector3(sin(a) * d, y, cos(a) * d)
	var stones: Vector3 = at.call(1.9, 2.1)
	r.stand("rm_millstone", stones)
	r.drum(stones, 0.98, 1.0)
	var run: MeshInstance3D = r.put("rm_runner", stones + Vector3(0, 0.815, 0))
	r.turning.append([run, Vector3.UP, 1.5, true])
	r.put("rm_hopper", stones + Vector3(0, 1.62, 0), 0.4, 0.95)
	var iron := {}
	for k in 16:
		iron[k] = Color(0.42, 0.32, 0.24).darkened(0.07 * float(k % 5))
	iron.merge({0: Color(0.44, 0.32, 0.22), 1: Color(0.30, 0.28, 0.30), 6: Color(0.36, 0.34, 0.36), 7: Color(0.70, 0.52, 0.28), 8: Color(0.40, 0.30, 0.22), 11: Color(0.32, 0.30, 0.32), 3: Color(0.44, 0.32, 0.22)}, true)
	var big: MeshInstance3D = r.put("fg_gear", stones + Vector3(0, 3.55, 0), 0.0, 1.05, iron)
	big.rotation.x = PI * 0.5
	r.turning.append([big, Vector3.BACK, 1.5, true])
	var small: MeshInstance3D = r.put("fg_gear", stones + Vector3(-1.05, 3.02, 0.15), PI * 0.5, 0.62, iron)
	r.turning.append([small, Vector3.BACK, -2.6, true])
	Toon.add(r.room, Toon.cyl(0.07, 0.07, 3.4, 8), Color(0.40, 0.29, 0.20), stones + Vector3(-1.9, 3.02, 0.15), Vector3(0, 0, 90))
	var hot: Vector3 = at.call(4.05, 2.95)
	r.stand("rm_oven", hot, 4.05, Vector3(2.0, 1.4, 1.3), 0.95, {9: Color(0.58, 0.33, 0.25)})
	bits["mouth"] = Transform3D(Basis(Vector3.UP, 4.05), hot)
	r.fire(hot + Basis(Vector3.UP, 4.05) * Vector3(0.0, 0.98, -0.66), 0.50, 0.55, 5.0)
	var bench: Vector3 = at.call(5.3, 2.35)
	r.stand("rm_table", bench, 5.3 + PI, Vector3(1.6, 0.9, 0.85))
	var top := Transform3D(Basis(Vector3.UP, 5.3 + PI), bench)
	r.put("rm_loaf", top * Vector3(-0.45, 0.88, 0.1), 5.6)
	r.put("rm_loaf", top * Vector3(-0.35, 0.88, -0.22), 5.1, 0.85)
	r.put("rm_buns", top * Vector3(0.35, 0.87, 0.0), 5.3 + PI, 0.95, {0: Color(0.84, 0.56, 0.27)})
	r.put("dg_sacks", at.call(2.75, 3.3), 2.6, 0.9, {0: Color(0.82, 0.74, 0.58), 1: Color(0.70, 0.60, 0.44), 2: Color(0.82, 0.74, 0.58), 3: Color(0.74, 0.65, 0.48)})
	r.block(at.call(2.75, 3.3, 0.5), Vector3(1.4, 1.0, 0.9), 2.6)
	r.put("rm_broom", at.call(0.75, 3.95), 0.4).rotation = Vector3(0.10, 0.7, 0.05)
	r.hang(8, "rm_pans", 0.0, 2.25)
	r.lantern(Vector3(-0.6, 2.5, 0.8), 1.6)
	r.candle(top * Vector3(0.70, 0.87, 0.28))
	if int(main.crew.told.get("bex", 0)) >= 3:
		# She tied it to his gate. It rained.
		var scarf := Toon.add(r.walls[12].n, Toon.box(Vector3(0.10, 0.62, 0.05)), Color(0.74, 0.14, 0.13), Vector3(0.38, 1.46, -0.12), Vector3(0, 0, 4))
		scarf.material_override = Toon.mat_surface(Color(0.74, 0.14, 0.13), 0)
		r.look("scarf", r.on(12, -0.45, 1.2, 0.5), 0.7, "Look at the scarf", ["A red scarf. It's been washed, and dried, and hung up next to the coat with the hole in it.\nHobb sees you looking. \"It's a good scarf,\" he says. \"Somebody'll want that back.\""])
	r.hang(12, "rm_pegs", 0.0, 1.78, {}, 0.7)
	r.hang(12, "rm_coat", 0.12, 1.80, {2: Color(0.86, 0.82, 0.72), 3: Color(0.80, 0.72, 0.56), 7: Color(0.60, 0.42, 0.26)}, 0.85)
	r.person({"person": "ollie", "name": "Hobb the Baker", "at": at.call(4.75, 1.75), "yaw": 4.75 + PI, "act": "stir", "thin": true, "path": [at.call(4.75, 1.75), at.call(4.25, 1.55), at.call(5.15, 1.40)], "pace": 0.9, "size": 1.02, "look": {0: Color(0.88, 0.66, 0.54), 1: Color(0.78, 0.76, 0.74), 2: Color(0.92, 0.89, 0.82), 5: Color(0.44, 0.40, 0.38), 12: Color(0.78, 0.76, 0.74)}, "talk": _talk_hobb})
	r.look("stones", stones + Vector3(-1.1, 0.9, 0.5), 1.2, "Look at the millstones", ["Round and round. The harder it blows, the finer the flour. There's a gale in some of those loaves.", "Hobb's written \"MIND YOUR\" on the casing, and then he must have been called away."])
	r.look("coat", r.on(12, 0.0, 1.2, 0.5), 1.0, "Look at the coat", ["A fisherman's coat, with a hole in it the size of a fist, and a very neat patch.\nThere's flour on the shoulders. It's a baker's coat now."])
	r.look("bread", top * Vector3(-0.4, 0.8, -0.6), 1.0, "Look at the bread", ["It's still warm. It's got a bit of grit in it. Everything on Breezy's got a bit of grit in it. You stop noticing about the third week."])
	r.motes(Vector3(7.0, 3.6, 7.0), 60)
	r.beds["bed_mill"] = 0.8


func _live_mill(_lp: Vector3, _delta: float) -> void:
	r.beds["bed_mill"] = 0.35 + 0.5 * clampf(float(main.wind_strength), 0.0, 1.2)


func _talk_hobb() -> void:
	var who := "Hobb the Baker"
	var bex: bool = main.crew.hired.has("bex")
	var opts := ["Watch the oven for him", "Ask about the mill", "Leave him to it"]
	var says := "Mind the stones. The bottom one's all right."
	if not st.has("met_hobb"):
		st["met_hobb"] = true
		says = "Shut the door, you'll have the flour out! ...There. Hobb. I was a fisherman. Then there was a bit of bother with a cannonball, and now I'm a baker. It's a lot like fishing. You wait, and it smells."
	elif gifts.has("mill"):
		says = ["How's Kevin? Is he rising? Don't tell him I asked. ...Tell him I asked.", "There's a bun with your name on it. I do that now. It takes ages.", "If you see a lass in a red scarf, tell her Thursdays is currant." if bex else "Somebody keeps leaving a coin on the gate. I've never seen who. They like the currant ones."][_next("hobb", 3)]
	main.open_dialog(who, [says], opts, func(c: int):
		if c == 0:
			r.parlour.buns(_baked)
		elif c == 1:
			main.open_dialog(who, ["Windsmiths built her. She was meant for something grander than flour. All that wind they'd bottled, they had to let some of it out somewhere.", "I just put the corn in the top. She was going round anyway. I asked her if she minded."]))


func _baked(good: int, burnt: int) -> void:
	var who := "Hobb the Baker"
	var pages: Array = [["Well. They're black, and they're raw. I didn't know you could have both.", "One good one! That's one more than my first day. We'll not talk about my first day. There was a roof.", "Two out of three! I'd sell those. I'd not say who made them.", "Three for three. LOOK at them. They're the colour of a fiddle."][good]]
	if good > 0:
		var n := good
		main.galley.larder["bread"] = int(main.galley.larder.get("bread", 0)) + n
		main.hud.toast("%s for the pot  (%d)" % ["A warm loaf" if n == 1 else "%d warm loaves" % n, main.galley.larder.bread], "meal", 4.0)
		main.player.heal(good * 2)
	elif burnt > 0:
		pages.append("Don't you worry. The gulls aren't fussy. The gulls ate the shutters.")
	if good >= 2 and not gifts.has("mill"):
		pages.append("You've the knack. Here. You'd best have some of Kevin. He's a sourdough starter. My gran had him off HER gran. You feed him Tuesdays, and you say good morning.")
		main.open_dialog(who, pages, [], func(_c): give("mill"))
		return
	main.save_game()
	main.open_dialog(who, pages)


# ---------------------------------------------------------------- the Dry Dock

func _pub() -> void:
	for k in 3:
		r.stand("rm_bar", Vector3(-1.84 + 1.82 * k, 0, -2.05), PI, Vector3(1.84, 1.05, 0.62))
	r.against(2, "rm_kegs", -2.4, Vector3(2.0, 1.4, 0.85))
	r.against(2, "rm_kegs", 2.4, Vector3(2.0, 1.4, 0.85))
	for q in [[-0.55, 1.45], [0.75, 1.45], [-0.55, 2.10], [0.75, 2.10]]:
		r.hang(2, "rm_shelf", q[0], q[1], {}, 0.95) if q[1] > 2.0 else r.hang(2, "rm_bottles", q[0], q[1], {}, 1.35, 0.14)
	for q in [[-0.55, 1.43], [0.75, 1.43]]:
		r._bar(r.walls[2].n, Vector3(1.15, 0.04, 0.26), Color(0.34, 0.22, 0.15), Vector3(-q[0], q[1], -0.13))
	r.hearth(3, 0.9)
	for q in [Vector3(-3.1, 0, 1.55), Vector3(-0.75, 0, 1.15), Vector3(3.7, 0, 3.0)]:
		r.stand("rm_round", q, 0.0, Vector3(0.95, 0.9, 0.95))
	for q in [Vector3(-3.1, 0, 2.55), Vector3(-3.95, 0, 1.0), Vector3(-0.75, 0, 0.15), Vector3(-1.65, 0, 1.6), Vector3(0.2, 0, 1.7), Vector3(-4.35, 0, -1.55), Vector3(-1.6, 0, -1.25), Vector3(0.2, 0, -1.25), Vector3(1.7, 0, -1.25)]:
		r.put("rm_stool", q, q.x)
	for q in [Vector3(-3.0, 0.87, 1.45), Vector3(-0.65, 0.87, 1.05), Vector3(3.6, 0.87, 3.05), Vector3(0.6, 1.08, -2.1)]:
		r.put("rm_mugs", q, q.x * 2.0)
	r.put("rm_supper", Vector3(-3.35, 0.87, 1.85), 0.7)
	r.candle(Vector3(-0.95, 0.87, 1.4))
	r.candle(Vector3(3.95, 0.87, 2.75))
	for x in [-2.6, 2.6]:
		var w: MeshInstance3D = r.put("rm_wheel", Vector3(x, 2.72, 0.3))
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.light(Vector3(x, 2.35, 0.3), Color(1.0, 0.76, 0.44), 0.55, 1.05, 7.5)
	r.hang(1, "rm_dartboard", BOARD.x, BOARD.y, {}, 1.0)
	r._bar(r.room, Vector3(0.06, 0.012, 1.1), Color(0.90, 0.84, 0.66), Vector3(OCHE, 0.012, BOARD.x))
	r.put("rm_rug2", Vector3(0, 0, 3.0), 0.0, 0.72, {2: Color(0.46, 0.20, 0.16), 3: Color(0.80, 0.60, 0.30)})
	r.hang(3, "rm_pegs", 3.1, 1.95)
	r.hang(3, "rm_coat", 2.95, 1.94, {2: Color(0.22, 0.30, 0.36)}, 0.9)
	r.picture(2, 0.1, 2.75, "THE DRY DOCK", Color(0.24, 0.16, 0.12), Color(0.94, 0.74, 0.36), 74, 1.5)
	r.picture(0, -1.6, 2.1, "NO TAB\nNO, NOT YOU\nEITHER", Color(0.90, 0.84, 0.68), Color(0.36, 0.12, 0.10), 58)
	var hold: MeshInstance3D = r.put("rm_squeeze", Vector3(-4.02, 0.86, -1.42), 0.92, 1.05)
	bits["box"] = hold
	r.person({"person": "tamsin", "name": "Nan Tucket", "at": Vector3(-0.1, 0, -2.95), "yaw": PI, "act": "stir", "near": 2.3, "thin": true, "path": [Vector3(-1.35, 0, -2.95), Vector3(0.5, 0, -2.95), Vector3(1.45, 0, -2.95), Vector3(-0.1, 0, -2.95)], "pace": 1.0, "size": 1.02, "look": {0: Color(0.86, 0.64, 0.52), 1: Color(0.62, 0.24, 0.14), 12: Color(0.24, 0.44, 0.40), 2: Color(0.42, 0.26, 0.40), 5: Color(0.42, 0.26, 0.40), 13: Color(0.90, 0.86, 0.76)}, "talk": _talk_nan})
	r.person({"person": "ollie", "name": "One-Eyed Jem", "at": Vector3(2.9, 0, -0.55), "yaw": -PI * 0.5, "act": "idle", "look": {0: Color(0.74, 0.52, 0.40), 1: Color(0.20, 0.17, 0.17), 2: Color(0.22, 0.34, 0.30), 12: Color(0.20, 0.17, 0.17)}, "talk": _talk_jem})
	r.person({"person": "pell", "name": "Fingers", "at": Vector3(-4.35, 0.06, -1.55), "yaw": -2.2, "act": "play", "look": {0: Color(0.62, 0.42, 0.30), 1: Color(0.16, 0.12, 0.12), 12: Color(0.16, 0.12, 0.12), 2: Color(0.68, 0.30, 0.18), 9: Color(0.92, 0.72, 0.30)}, "says": ["It's about a lass, and a boat, and the boat's the one he misses.", "I know four tunes. You've heard three. We don't play the other one since the fire.", "They call me Fingers. I've ten. It's just that everybody else in the trade's got fewer."], "thin": true})
	r.person({"person": "ollie", "name": "Port", "at": Vector3(-3.1, 0.06, 2.55), "yaw": 0.0, "act": "drink", "look": {0: Color(0.90, 0.68, 0.56), 1: Color(0.72, 0.36, 0.14), 2: Color(0.70, 0.18, 0.16), 12: Color(0.72, 0.36, 0.14)}, "talk": _talk_port, "thin": true})
	r.person({"person": "ollie", "name": "Starboard", "at": Vector3(-3.95, 0.06, 1.0), "yaw": -1.9, "act": "drink", "look": {0: Color(0.90, 0.68, 0.56), 1: Color(0.72, 0.36, 0.14), 2: Color(0.20, 0.48, 0.26), 12: Color(0.72, 0.36, 0.14)}, "talk": _talk_port, "thin": true})
	r.person({"person": "redsail", "name": "", "at": Vector3(-0.75, 0.06, 0.10), "yaw": PI, "act": "sleep", "look": {2: Color(0.44, 0.40, 0.38), 3: Color(0.36, 0.32, 0.30)}, "thin": true})
	_picture_box(Vector3(5.15, 0, -0.55), PI * 0.5)
	r.look("asleep", Vector3(-0.75, 0.8, 0.0), 1.0, "Look at the man asleep", ["He's a Redsail. He's taken his hat off, turned his coat inside out and written NOT A REDSAIL on it.\nNan's put a blanket over his knees."])
	r.look("tab", r.on(0, -1.6, 1.2, 0.5), 1.0, "Read the sign", ["\"NO TAB. NO, NOT YOU EITHER.\"\nUnderneath, smaller: \"Bo owes 400.\""])
	r.motes(Vector3(10.0, 3.0, 7.0), 40)
	r.beds["bed_pub"] = 0.9


const BOARD := Vector2(1.55, 1.80)
const OCHE := 3.15


func _live_pub(_lp: Vector3, _delta: float) -> void:
	if bits.has("box") and is_instance_valid(bits.box):
		bits.box.scale.x = 1.05 * (1.0 + 0.30 * sin(r.t * 2.4))
	if float(bits.get("cheer", 0.0)) > 0.0:
		bits.cheer -= _delta
		if bits.cheer <= 0.0:
			for q in r.folk:
				if q.has("was"):
					q["act"] = q.was


func _cheer() -> void:
	bits["cheer"] = 3.2
	main.play_sfx("cheer")
	for q in r.folk:
		if q.act != "sleep" and q.name != "Nan Tucket":
			q["was"] = q.get("was", q.act)
			q["act"] = "wave"


func _talk_nan() -> void:
	var who := "Nan Tucket"
	var says: String = ["What'll it be? It'll be the brown one. There's only the brown one.", "Sit where you like. Not there. That's holding the roof up.", "It floats, it leaks, and it's got a licence. That's all a pub is, pet.", "If the otter offers to buy you a drink, it'll be your money."][_next("nan", 4)]
	main.open_dialog(who, [says], [{"text": "Half of the brown one", "price": 4, "note": "It's wet, and it's warm, and there's something at the bottom.", "can": main.glass >= 4}, {"text": "Drinks for everybody", "price": 20, "note": "People tell you things, when you're buying.", "can": main.glass >= 20}, "Just looking"], func(c: int):
		if c == 0 and main.glass >= 4:
			main.glass -= 4
			main.sounds.at("glug", main.player.global_position + Vector3.UP, 0.0)
			main.player.heal(3)
			main.hud.show_message(["It tastes of rope. You feel better. You couldn't say why.", "There's a bit in it. Everybody goes quiet while you decide what to do about the bit.", "Brown."][_next("half", 3)], 2.6)
		elif c == 1 and main.glass >= 20:
			main.glass -= 20
			_cheer()
			_gossip.call_deferred())


const TALES := {
	"Rimehold": "There's a hall up at Rimehold where the fire's never gone out, and they'll wrestle you for a horn to drink from. North. Keep going till you can't feel it.",
	"Lanternmire": "West of here's Lanternmire. The mushrooms have front doors. ONE of them has a front door.",
	"Emberwick Isle": "My brother went to Emberwick for the warmth. He says that's plenty, now.",
	"The Mainland": "You want the Mainland. It isn't, but don't say so, they've got goats.",
	"Lenswick": "There's a glass tower on Lenswick with something shut up inside the light. You can see it wave.",
	"Hookspire": "The rigger's hold on Hookspire. Bolted from the outside. You think about that.",
	"Wreckers' Reach": "Tamsin's lad'll paint a name on your boat, up at Wreckers' Reach. If there's any Reach left. If there's any wreckers left, go round.",
	"Clinker's Rock": "Get your sword seen to at Clinker's Rock. She'll be rude about it. She was rude about my spoon.",
	"Redsail Fort": "They've got a band at Redsail Fort. That's not a warning about the guns. That's about the band."}


const HINTS := {
	"brine": "Have you met Brine's mother? Go and meet Brine's mother.",
	"light": "Nobody's seen the keeper on Home Isle in years. The lamp's lit, though. So who's lighting it?",
	"mill": "Hobb wants somebody to watch his oven, up at the mill on Breezy. Somebody who can count to four.",
	"pub": "Nobody's ever taken a game off Jem. He's only got the one eye. He says it saves time.",
	"fitch": "Fitch has carved YOU, across the way. Three times. He's not happy with the ears.",
	"zuzu": "There's a red button at Zuzu's. That's all I'm saying. It's RED.",
	"granny": "If Granny Muckle offers you tea, say no. Then say no again. There's an art to it.",
	"twins": "Morag's youngest has been playing hide and seek since the spring. Nobody's told him it's over.",
	"goats": "There's a goat in Ishbel's that isn't Ishbel's. It's not anybody's. It's got its feet on the table.",
	"cellar": "That Loft's dug himself a cellar. He asks people round to check the ceiling.",
	"hall": "Big Inga. Up at the longhouse. Bring your own arm.",
	"morel": "I heard a tune coming out of a mushroom, in the mire. I hummed it back. It corrected me.",
	"shack": "What's yours called? Your boat. It's bad luck to have one with no name. Tamsin's lad'll do you one.",
	"winnie": "Winnie Thatch, up the hill on Home Isle, has a roof that leaks in tune. She's after somebody with nine buckets' worth of patience.",
	"ragna": "There's a bath-house up at Rimehold. You sit in it till you can't, and then she opens the OTHER door.",
	"flo": "Auntie Flo's doing a jigsaw, over on the Mainland. It's all sky. There's bits missing, and the cat won't look at anybody.",
	"joan": "Joan Halyard's dinner's on the end of a rope, in the rigging loft on Hookspire. There's five ropes. She's getting thin.",
}


func _gossip() -> void:
	var fresh: Array = TALES.keys().filter(func(n): return not main.visited.has(n))
	var says := ""
	if not fresh.is_empty():
		says = TALES[fresh[main.rng.randi() % fresh.size()]]
	else:
		var left: Array = GIFTS.keys().filter(func(id): return not gifts.has(id))
		if not left.is_empty():
			says = HINTS[left[main.rng.randi() % left.size()]]
		else:
			says = "You've been in everybody's house, you. We talk about it. In a nice way."
	main.open_dialog(["Port", "Starboard", "Fingers", "Somebody at the back"][main.rng.randi() % 4], [says])


func _talk_port() -> void:
	var k := _next("port", 4)
	main.open_dialog("Port and Starboard", [
		["\"It's on the left.\"", "\"It's on the LEFT if you're facing the front.\"", "\"Who faces the BACK?\"", "\"You do. You're facing the back now.\"\n(There's a long silence.)"],
		["\"We're brothers. He's Port, I'm Starboard.\"", "\"I'm Port.\"", "\"HE'S Port.\"", "\"Our mam couldn't remember either.\""],
		["\"We were on the same ship for nine years, going round and round.\"", "\"I had the left oar.\"", "\"He had the left oar.\""],
		["\"Settle something. If you're upside down...\"", "\"Don't get him started.\""]][k])


func _talk_jem() -> void:
	var who := "One-Eyed Jem"
	var won := int(st.get("darts", 0))
	var says := "Three darts each. Highest wins. I've the one eye, so I don't have to close the other. It's a professional advantage."
	if won > 0:
		says = ["Best of... no. No, let's just throw. I've been practising. I've been practising ANGRY.", "There they are. The one who beat me. I tell people you had both eyes. It's only fair they know.", "Tankard all right? I'm not upset. It's just I'd had it since I had two."][won % 3]
	main.open_dialog(who, [says], [{"text": "Play for nothing", "note": "Move the mouse or the stick to aim. It wanders. Throw with E or attack.", "can": true}, {"text": "Play for 20 doubloons", "price": 20, "note": "Winner takes forty.", "can": main.glass >= 20}, "What are the rules?", "Not today"], func(c: int):
		if c == 0:
			r.parlour.darts(0, _darted)
		elif c == 1 and main.glass >= 20:
			r.parlour.darts(20, _darted)
		elif c == 2:
			main.open_dialog.call_deferred(who, ["Red in the middle's fifty. Green round it, twenty-five. Outside red ring's double, the inside red ring's treble. White's ten, black's five. The wall's nothing. Nan's nothing, and you're barred."]))


func _darted(mine: int, his: int, stake: int) -> void:
	var who := "One-Eyed Jem"
	if mine > his:
		main.glass += stake * 2 if stake > 0 else 0
		st["darts"] = int(st.get("darts", 0)) + 1
		_cheer()
		if not gifts.has("pub"):
			main.open_dialog.call_deferred(who, ["%d. To my %d. Well, I'll go to the foot of our stairs." % [mine, his], "I've been champion of this pub since before it floated. There's a tankard. It's brass. I've had my tea in it every night for nine years.", "It's yours. That's the rule. I MADE the rule. I'd not thought it through."], [], func(_c): give("pub"))
		else:
			main.open_dialog.call_deferred(who, ["%d to %d. It's the light in here. It's got darker. Has it got darker?" % [mine, his]])
	elif mine == his:
		main.glass += stake
		main.open_dialog.call_deferred(who, ["%d each. That's never happened. Nobody's sure what we do now." % mine])
	else:
		main.open_dialog.call_deferred(who, ["%d to me, %d to you. You're gripping it. Don't grip it. Hold it like it's somebody's egg." % [his, mine]])
	st["best_darts"] = maxi(int(st.get("best_darts", 0)), mine)
	main.save_game()


# ---------------------------------------------------------------- Fitch's

func _cabin() -> void:
	## Admiral Crake's, aboard the Meridian. You never go in; you only ever see it from the cat's side of things.
	var red := Color(0.62, 0.12, 0.13)
	var gold := Color(0.90, 0.68, 0.30)
	var dark := Color(0.30, 0.16, 0.12)
	r.put("rm_rug2", Vector3(0.1, 0.01, -0.1), PI * 0.5, 1.25, {2: red, 3: gold})
	Beasts._scenery(r.room, "isle", DressScript.BASE, "captains_table", Vector3(0, 0, 1.25), 0.0, 1.25, {})
	# A seat all the way along under the windows, for looking at what you own.
	r._bar(r.room, Vector3(8.4, 0.46, 0.56), dark.lightened(0.06), Vector3(0, 0.23, 3.98))
	r._bar(r.room, Vector3(8.4, 0.05, 0.62), Color(0.46, 0.26, 0.17), Vector3(0, 0.48, 3.96))
	for x in [-3.4, -2.3, 2.1, 3.3]:
		r.put("rm_cushion", Vector3(x, 0.50, 3.92), 0.3 * sin(x * 5.0), 1.15, {2: red, 3: gold})
	for x in [-4.12, -1.375, 1.375, 4.12]:
		r._bar(r.walls[0].n, Vector3(0.24, 3.5, 0.13), dark, Vector3(x, 1.75, -0.07))
		r._bar(r.walls[0].n, Vector3(0.30, 0.10, 0.17), gold, Vector3(x, 3.10, -0.09))
		r._bar(r.walls[0].n, Vector3(0.30, 0.10, 0.17), gold, Vector3(x, 0.98, -0.09))
	r.hang(2, "rm_door", -1.9, 0.0, {0: dark.lightened(0.10), 6: gold}, 1.12)
	_wall_map(Vector2(1.55, 1.98))
	r.cling(Beasts._scenery(r.room, "isle", DressScript.BASE, "ls_shelf", r.on(3, 0.9, 0.0), r.walls[3].n.rotation.y, 1.1, {}), 3)
	r.clock(3, -1.1, true, {0: dark.lightened(0.14)})
	r.picture(3, -2.6, 1.95, "THE ADMIRAL\nBY\nTHE ADMIRAL", Color(0.16, 0.24, 0.30), gold, 60, 1.7)
	r.against(1, "rm_dresser", 1.2, Vector3(1.46, 1.0, 0.55), {0: dark.lightened(0.14), 1: dark, 8: red}, 1.1)
	r.picture(1, -0.55, 2.0, "OTHER PEOPLE'S\nISLES", Color(0.78, 0.70, 0.54), Color(0.34, 0.12, 0.10), 60, 1.5)
	r.stand("rm_kegs", Vector3(3.7, 0, -3.5), PI * 1.25, Vector3(1.0, 1.0, 0.8), 0.75)
	# Marble, with her own hat on it.
	r._bar(r.room, Vector3(0.56, 1.02, 0.56), Color(0.44, 0.40, 0.40), Vector3(-3.55, 0.51, -3.45))
	r._bar(r.room, Vector3(0.68, 0.08, 0.68), Color(0.60, 0.56, 0.55), Vector3(-3.55, 1.05, -3.45))
	r.put("rm_bust", Vector3(-3.55, 1.08, -3.45), PI * 0.78 + PI, 1.7, {0: Color(0.70, 0.68, 0.67), 1: Color(0.70, 0.68, 0.67)})
	r.stand("rm_armchair", Vector3(2.75, 0, 2.55), PI * 0.80, Vector3(0.8, 0.9, 0.7), 1.1, {2: red, 3: gold})
	r.lantern(Vector3(-2.2, 2.55, 0.5), 0.72, 0.22, 1.0, 7.0)
	r.lantern(Vector3(2.2, 2.55, -1.3), 0.72, 0.18, 1.0, 7.0)
	r.light(Vector3(0.5, 2.3, -0.9), Color(1.0, 0.86, 0.70), 0.12, 0.5, 5.0)
	r.motes(Vector3(7.0, 2.6, 7.0), 40)


func _wall_map(at: Vector2) -> void:
	## Every isle there is, and a pin in the ones they've still got. Somebody has to go round and take them out.
	const K := 0.00262
	const BIG := 3.7
	r.hang(2, "rm_frame", at.x, at.y, {0: Color(0.80, 0.58, 0.27)}, BIG)
	var n := Node3D.new()
	n.position = Vector3(-at.x, at.y, -0.03)
	n.rotation.y = PI
	r.walls[2].n.add_child(n)
	var paper := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.58, 0.44) * BIG
	paper.mesh = q
	var pm := StandardMaterial3D.new()
	pm.albedo_texture = HudKit.parchment
	pm.albedo_color = Color(1.0, 0.96, 0.88)
	pm.roughness = 1.0
	paper.material_override = pm
	n.add_child(paper)
	for isl in main.islands:
		var spot := Vector3((isl.pos.x - 8.0) * K, -(isl.pos.z + 6.0) * K, 0.0)
		if absf(spot.x) > 1.0 or absf(spot.y) > 0.76 or isl.name == "":
			continue
		var s: float = K * 0.94
		var rings: Array = Shores.coasts(isl.get("land", {}))
		for k in 2:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for ring in rings:
				var line := PackedVector2Array()
				for v in ring:
					line.append(Vector2(v.x, -v.y) * s)
				for fat in ([line] if k == 1 else Geometry2D.offset_polygon(line, 0.010, Geometry2D.JOIN_ROUND)):
					for i in Geometry2D.triangulate_polygon(fat):
						st.set_normal(Vector3.BACK)
						st.add_vertex(Vector3(fat[i].x, fat[i].y, 0.0))
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.position = spot + Vector3(0, 0, 0.003 + 0.003 * k)
			mi.material_override = Toon.mat_double(Color(0.30, 0.20, 0.15) if k == 0 else Color(0.66, 0.60, 0.38))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(mi)
		if not main.lease.sites.has(isl.name):
			continue
		if main.lease.ours(isl.name):
			Toon.add(n, Toon.sphere(0.009, 6, 4), Color(0.12, 0.07, 0.06), spot + Vector3(0, 0, 0.006))
		else:
			Toon.add(n, Toon.cyl(0.003, 0.003, 0.05, 4), Color(0.80, 0.80, 0.84), spot + Vector3(0, 0.004, 0.03), Vector3(80, 0, 0))
			Toon.add(n, Toon.sphere(0.024, 10, 6), Color(0.88, 0.13, 0.12), spot + Vector3(0, 0.010, 0.055))
	var word: Label3D = r.writing(n, "OURS", Vector3(-0.78, 0.60, 0.008), Color(0.62, 0.12, 0.10), 96)
	word.rotation = Vector3(0, 0, 0.10)


func _fitch() -> void:
	r.against(1, "rm_workbench", 1.55, Vector3(2.0, 0.92, 0.75))
	r.against(2, "rm_workbench", 2.2, Vector3(2.0, 0.92, 0.75))
	var raw := {}
	for k in 16:
		raw[k] = Color(0.74, 0.55, 0.35).darkened(0.06 * float(k % 4))
	for q in [["fig_dragon", Vector3(-3.0, 0.55, -2.3), 0.7, 1.15], ["fig_stag", Vector3(-3.05, 0.55, 0.9), 1.4, 1.1], ["fig_narwhal", Vector3(2.2, 1.02, -2.72), 0.2, 0.8]]:
		var n := Node3D.new()
		n.position = q[1]
		n.rotation.y = q[2] + PI
		r.room.add_child(n)
		Gear.make(n, q[0], raw).scale = Vector3.ONE * q[3]
		if q[1].y < 0.9:
			Toon.add(r.room, Toon.box(Vector3(0.62, 0.36, 0.62)), Color(0.46, 0.32, 0.22), Vector3(q[1].x, 0.18, q[1].z)).material_override = Toon.mat_surface(Color(0.46, 0.32, 0.22), 4)
			r.block(Vector3(q[1].x, 0.6, q[1].z), Vector3(0.75, 1.2, 0.75))
	# You, three times.
	for k in 3:
		var at := Vector3(-0.95 + 0.80 * k, 0, -1.95)
		Toon.add(r.room, Toon.cyl(0.24, 0.27, 0.92, 14), Color(0.52, 0.37, 0.25), at + Vector3(0, 0.46, 0)).material_override = Toon.mat_surface(Color(0.52, 0.37, 0.25), 4)
		r.drum(at, 0.30, 1.0)
		var b: MeshInstance3D = r.put("rm_bust", at + Vector3(0, 0.92, 0), PI + [0.25, 0.0, -0.25][k], 1.35, {0: [Color(0.76, 0.56, 0.36), Color(0.58, 0.38, 0.24), Color(0.84, 0.68, 0.48)][k]})
		b.scale = Vector3(1.35 * [0.78, 1.0, 1.32][k], 1.35 * [1.25, 1.0, 0.80][k], 1.35)
		bits["bust%d" % k] = b
	r.stand("rm_stool", Vector3(1.5, 0, 0.1), 0.0, Vector3(0.4, 0.5, 0.4))
	for q in [Vector3(-3.2, 0, 2.5), Vector3(-2.75, 0, 2.62)]:
		Toon.add(r.room, Toon.cyl(0.13, 0.15, 2.3, 9), Color(0.48, 0.34, 0.24), q + Vector3(0, 1.1, 0), Vector3(-6, 0, 5)).material_override = Toon.mat_surface(Color(0.48, 0.34, 0.24), 4)
	r.hang(3, "rm_shelf", 1.6, 1.75)
	r.picture(2, -2.6, 2.1, "OTTER\n(study)", Color(0.90, 0.84, 0.68), Color(0.30, 0.20, 0.14), 66)
	r.lantern(Vector3(0.4, 2.35, 0.1), 0.7)
	r.lantern(Vector3(2.7, 2.35, -1.4), 0.7)
	r.person({"person": "tess", "name": "Splint, the apprentice", "at": Vector3(1.55, 0, 1.0), "yaw": -0.6, "act": "hammer", "size": 0.82, "near": 1.8, "look": {0: Color(0.90, 0.70, 0.56), 1: Color(0.80, 0.56, 0.24), 12: Color(0.80, 0.56, 0.24), 2: Color(0.34, 0.44, 0.52), 9: Color(0.72, 0.30, 0.20)}, "talk": _talk_splint})
	for k in 3:
		r.ask(Vector3(-0.95 + 0.80 * k, 0.9, -1.35), 0.72, "E  \"That one.\"", _pick_me.bind(k), func(): return st.has("splint") and not gifts.has("fitch"))
	r.look("busts", Vector3(-0.15, 0.9, -1.35), 1.2, "Look at the heads", ["They're all you. One's been stood on, one's been sat on, and one's a good likeness if you'd just been told something."])
	r.look("otters", r.on(2, -2.6, 1.2, 0.6), 1.0, "Look at the drawing", ["It's an otter. It's a very good otter. It's labelled \"Study for a Mermaid\"."])
	r.look("dragon", Vector3(-2.3, 0.7, -1.7), 1.0, "Look at the dragon", ["No paint on it yet. Without the paint it looks as if it's asking for directions."])
	r.look("plank", Vector3(-2.7, 0.7, 2.0), 0.9, "Look at the timber", ["There's a chalk outline on it, and an arrow, and \"HE'S IN HERE SOMEWHERE\"."])
	r.motes(Vector3(6.8, 2.8, 5.4), 50)


func _talk_splint() -> void:
	var who := "Splint, the apprentice"
	if gifts.has("fitch"):
		main.open_dialog(who, [["Fitch says I can do a whole ear next week. On my own. Unsupervised.", "He's started another one of you. He says you've changed.", "I've had forty-one splinters. I've kept them. I'm going to make something."][_next("splint", 3)]])
		return
	st["splint"] = true
	main.open_dialog(who, ["It's YOU! Hold still. No, you're all right, we've finished. Fitch did you from memory. He saw you once, going past, quite fast.",
		"There's three. He can't tell which one's right and he won't ASK, he just stands there. Go and point at the one that's you, would you? He's not slept."])


func _pick_me(k: int) -> void:
	st["bust"] = k
	main.play_sfx("chime")
	main.open_dialog("Splint, the apprentice", [["The TALL one? Are you... no. No, that's fine. That's how you see yourself. That's lovely.", "That's the one I said! I SAID it was that one! He said the nose was \"optimistic\".", "The WIDE one? I'll be honest, that's the one we'd been keeping the door open with."][k],
		"Take it, go on. He'll only keep starting again if it's here."], [], func(_c):
			if bits.has("bust%d" % k):
				bits["bust%d" % k].visible = false
			give("fitch"))


# ---------------------------------------------------------------- Zuzu's

func _zuzu() -> void:
	r.against(2, "rm_rockets", -2.2, Vector3(1.4, 1.2, 0.5))
	r.against(2, "rm_rockets", 2.2, Vector3(1.4, 1.2, 0.5), {9: Color(0.30, 0.50, 0.72), 8: Color(0.86, 0.60, 0.20), 12: Color(0.70, 0.30, 0.52)})
	r.against(3, "rm_workbench", -1.1, Vector3(2.0, 0.92, 0.75), {0: Color(0.34, 0.28, 0.28), 1: Color(0.22, 0.18, 0.19)})
	r.against(1, "rm_shelves", 1.7, Vector3(1.3, 2.2, 0.35))
	r.stand("rm_lever", Vector3(0, 0, -1.55), PI, Vector3(0.6, 0.85, 0.5), 1.1)
	r.writing(r.room, "DO NOT", Vector3(0, 0.607, -1.35), Color(0.20, 0.10, 0.10), 62).rotation.y = 0.0
	for q in [Vector3(-2.7, 0, 2.3), Vector3(-2.05, 0, 2.55), Vector3(2.75, 0, 2.4)]:
		Toon.add(r.room, Toon.model("barrel_body"), Color(0.44, 0.24, 0.22), q + Vector3(0, 0.46, 0), Vector3(0, q.x * 40.0, 0), Vector3(0.85, 0.92, 0.85))
		Toon.add(r.room, Toon.model("barrel_hoops"), Color(0.26, 0.25, 0.28), q + Vector3(0, 0.46, 0), Vector3(0, q.x * 40.0, 0), Vector3(0.85, 0.92, 0.85))
		r.drum(q, 0.42, 0.95)
	# Where it went last time.
	for q in [[2, 0.0, 2.3, 1.5], [1, -1.9, 1.3, 1.0], [3, 2.0, 2.4, 0.9]]:
		var soot := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * q[3]
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = (Toon.soft(Color.WHITE) as StandardMaterial3D).albedo_texture
		m.albedo_color = Color(0.03, 0.02, 0.03, 0.85)
		quad.material = m
		soot.mesh = quad
		soot.position = Vector3(-q[1], q[2], -0.045)
		soot.rotation.y = PI
		r.walls[q[0]].n.add_child(soot)
	r.picture(2, 0.0, 1.95, "DAYS SINCE:\n0", Color(0.92, 0.86, 0.68), Color(0.60, 0.14, 0.12), 66, 1.15)
	r.put("rm_rug", Vector3(0, 0, 0.9), 0.0, 0.85, {2: Color(0.40, 0.26, 0.52), 3: Color(0.90, 0.60, 0.22), 9: Color(0.24, 0.20, 0.26)})
	r.lantern(Vector3(-1.4, 2.4, 0.4), 0.7, 0.5, 1.0)
	r.lantern(Vector3(1.6, 2.4, -0.6), 0.7, 0.5, 1.0)
	pet("cat", Vector3(1.55, 0.02, 1.35), 2.2, true, {0: Color(0.17, 0.15, 0.17), 1: Color(0.30, 0.27, 0.28), 2: Color(0.95, 0.72, 0.25)}, 1.15)
	r.ask(Vector3(1.55, 0.3, 1.35), 1.1, "E  Pat the cat", func():
		nosed("zuzu:cat")
		main.sounds.at("purr", main.player.global_position, 0.0)
		main.hud.show_message(["Fuse. She's called Fuse. She smells of bonfires. She doesn't so much as blink at bangs.", "Fuse has one whisker. It's a good whisker."][_next("fuse", 2)], 2.8))
	r.ask(Vector3(0, 0.9, -1.0), 1.25, "E  Press it", _press)
	r.look("days", r.on(2, 0.0, 1.2, 0.9), 0.7, "Read the sign", ["\"DAYS SINCE: 0\". There's nothing to say since what. There's a hook for bigger numbers. It's got a cobweb on it."])
	r.look("books", r.on(1, 1.7, 1.0, 0.7), 1.0, "Look at the books", ["\"Bangs for Beginners.\" \"Bangs for the Home.\" \"So You've Lost a Shed.\" The last chapter's missing from all of them. It's quite a neat hole."])
	r.look("bench", r.on(3, -1.1, 0.9, 1.0), 1.0, "Look at the bench", ["A half-built rocket, a sandwich, and a candle. You move the candle. You think about it, and you move the sandwich."])
	r.motes(Vector3(6.0, 2.8, 5.4), 24)


func _press() -> void:
	var n := int(st.get("pressed", 0)) + 1
	st["pressed"] = n
	nosed("zuzu:button")
	main.sounds.at("wood2", main.player.global_position, 0.0)
	var at: Vector3 = r.ORIGIN + Vector3(0, 1.2, -1.5)
	if n == 1:
		main.hud.show_message("Click.", 1.4)
	elif n == 2:
		main.hud.show_message("Click. Something behind the wall goes \"ooh\".", 2.0)
	elif n == 3 or (n > 3 and n % 3 == 0):
		_bang(at, n == 3)
		return
	else:
		main.play_sfx("pop")
		main.spawn_burst(at + Vector3(0, 0.6, 0), [Color(1.0, 0.4, 0.5), Color(0.5, 0.8, 1.0), Color(1.0, 0.9, 0.4)][n % 3], 26, 0.14)
		main.hud.show_message(["It says DO NOT. It couldn't be clearer.", "Fuse gets up, walks to the far corner, and sits down again."][n % 2], 2.2)


func _bang(at: Vector3, first: bool) -> void:
	r.busy = true
	main.player.controls_enabled = false
	main.play_sfx("zap")
	main.hud.show_message("Click. Fzzzzz...", 1.2)
	await main.get_tree().create_timer(1.3).timeout
	r.busy = false
	main.player.controls_enabled = true
	if r.inside != "zuzu":
		return
	main.play_sfx("boom")
	main.hud.flash(Color(1.0, 0.97, 0.90, 1), 1.1)
	main.shake_camera(1.0)
	for k in 7:
		main.spawn_burst(at + Vector3(randf_range(-2.4, 2.4), randf_range(0.2, 1.6), randf_range(-0.8, 2.6)), Color.from_hsv(randf(), 0.65, 1.0), 26, 0.16)
	main.player.velocity = Vector3(0, 5.0, 5.0)
	main.player.sooty = 14.0
	if first:
		await main.get_tree().create_timer(1.5).timeout
		if r.inside == "zuzu" and main.state == "play":
			main.open_dialog("A note, coming down slowly", ["\"THREE. You got to three. The harbour inspector got to one, and he had a clipboard.\"", "\"Take one with you. It's nearly safe. Love, Z.\""], [], func(_c): give("zuzu"))
	else:
		main.save_game()


# ---------------------------------------------------------------- Granny Muckle's

func home_by_dark() -> bool:
	## When people with any sense have gone in.
	return main.night > 0.35


func _granny() -> void:
	r.hearth(2, -0.9)
	r.stand("rm_armchair", Vector3(-2.2, 0, -1.35), -PI * 0.62 + PI, Vector3(0.8, 0.9, 0.7), 1.05, {2: Color(0.48, 0.32, 0.26), 3: Color(0.40, 0.46, 0.34)})
	r.stand("rm_armchair", Vector3(0.65, 0, -1.0), -PI * 0.72 + PI * 2.0, Vector3(0.8, 0.9, 0.7), 0.95, {2: Color(0.50, 0.36, 0.52), 3: Color(0.86, 0.72, 0.50)})
	r.put("rm_rug", Vector3(-0.8, 0, -0.55), 0.0, 0.95, {2: Color(0.52, 0.30, 0.44), 3: Color(0.86, 0.74, 0.54), 9: Color(0.34, 0.42, 0.34)})
	r.against(1, "rm_dresser", -1.75, Vector3(1.46, 1.0, 0.55), {8: Color(0.50, 0.30, 0.50)})
	r.stand("rm_table", Vector3(2.05, 0, 0.75), PI * 0.5, Vector3(1.6, 0.9, 0.85))
	bits["tea"] = r.put("rm_teaset", Vector3(2.05, 0.87, 0.65), 0.3, 1.0, {8: Color(0.50, 0.30, 0.50)})
	r.stand("rm_chair", Vector3(1.3, 0, 0.9), -PI * 0.5, Vector3(0.42, 0.9, 0.42))
	r.stand("rm_wheelspin", Vector3(-2.35, 0, 1.0), 0.9, Vector3(1.0, 1.1, 0.4))
	r.put("rm_basket", Vector3(-1.35, 0, 0.75), 0.3)
	r.hang(3, "rm_herbs", -0.4, 2.35, {}, 1.2)
	r.hang(3, "rm_shelf", 1.3, 1.65)
	r.put("rm_broom", Vector3(3.1, 0, 2.65), -0.4).rotation = Vector3(-0.10, 0.2, -0.12)
	r.picture(3, -1.7, 1.55, "A GOAT\nI KNEW", Color(0.80, 0.82, 0.70), Color(0.26, 0.22, 0.20), 70)
	r.candle(r.on(2, -0.35, 1.56, 0.32), 0.45, 2)
	r.candle(Vector3(2.15, 0.87, 1.25))
	r.lantern(Vector3(1.6, 2.0, 0.6), 0.5)
	pet("cat", Vector3(-0.75, 0.03, -0.80), 1.1, true, {0: Color(0.88, 0.86, 0.80), 2: Color(0.45, 0.72, 0.95)}, 1.1)
	r.ask(Vector3(-0.75, 0.3, -0.80), 0.8, "E  Pat the cat", func():
		nosed("granny:cat")
		main.sounds.at("purr", main.player.global_position, 0.0)
		main.hud.show_message("It's called Cat. The last one was called Cat. \"I'm not learning another one,\" says Granny Muckle.", 3.0))
	r.person({"person": "brine", "name": "Grandpa Muckle", "at": Vector3(-2.18, 0.10, -1.35), "yaw": -PI * 0.62 + PI, "act": "sleep", "look": {0: Color(0.90, 0.66, 0.54), 2: Color(0.44, 0.36, 0.28), 3: Color(0.36, 0.30, 0.24), 12: Color(0.60, 0.30, 0.24), 5: Color(0.40, 0.34, 0.32)}, "thin": true})
	r.look("grandpa", Vector3(-2.0, 0.8, -1.2), 1.1, "Look at Grandpa Muckle", ["He's asleep. There's a card on his blanket: \"ASLEEP. NOT DEAD. WE CHECK MONDAYS.\"", "He says \"left a bit\" in his sleep, quite clearly, and then he laughs."])
	if home_by_dark():
		r.person({"person": "wren", "name": "Granny Muckle", "at": Vector3(0.64, 0.08, -1.0), "yaw": -PI * 0.72 + PI * 2.0, "act": "knit", "near": 1.8, "look": {1: Color(0.93, 0.92, 0.90), 2: Color(0.36, 0.30, 0.44), 12: Color(0.58, 0.28, 0.30), 9: Color(0.86, 0.78, 0.60)}, "talk": _talk_granny, "thin": true})
	else:
		r.look("note", Vector3(1.6, 0.8, 0.5), 1.1, "Read the note", ["\"AWAY OUT. BACK AT DUSK. IF YOU'RE HERE FOR TEA, COME BACK WHEN THERE'S SOMEBODY TO OFFER YOU IT.\nIF YOU'RE HERE TO ROB US, DO THE STAIRS WHILE YOU'RE AT IT.\"\n(There aren't any stairs.)"])
	r.look("goat", r.on(3, -1.7, 1.0, 0.6), 1.0, "Look at the picture", ["It's a goat. It's signed. It's signed by the GOAT."])
	r.look("wheel", Vector3(-1.9, 0.8, 1.4), 0.9, "Look at the spinning wheel", ["Goat hair in one end, and jumpers out of the other. The goat gets the first one, for the look of the thing."])
	r.motes(Vector3(6.0, 2.2, 5.0))


const TEA := [
	["You'll have had your tea.", ["Yes, thank you", "No! I'd love one", "Oh, I couldn't possibly"], 2],
	["You'll take a wee cup, though.", ["Go on then", "No, no. You sit down", "Have you got coffee?"], 1],
	["It's MADE. It's no bother. It'll only go to waste.", ["Well. If it's made", "How many sugars?", "It's not made. I can see the kettle"], 0]]


func _talk_granny() -> void:
	if gifts.has("granny"):
		main.open_dialog("Granny Muckle", [["You've had your tea. I was there.", "He was awake on Tuesday. He asked who won. I said who won WHAT, and he said good, and went off again.", "How's the goat? Is it keeping the pot warm? It'll be after a name.", "They've a wee cellar dug, down by the shore. A grown man. He came to the door and asked me was I sure about the ground."][_next("gran", 4)]])
		return
	_pour(0)


func _pour(n: int) -> void:
	var q: Array = TEA[n]
	main.open_dialog("Granny Muckle", [q[0]], q[1], func(c: int):
		if c != int(q[2]):
			main.open_dialog.call_deferred("Granny Muckle", [["\"Aye, well.\"\n(She puts the kettle back. You've been too quick. There's an ORDER to it.)", "\"Hm.\"\n(You've said it wrong. The cat's looking at you. There are RULES.)", "\"Were you brought up on a boat?\"\n(You were a bit. You'd better start again.)"][n]])
		elif n < TEA.size() - 1:
			_pour.call_deferred(n + 1)
		else:
			main.player.heal(8)
			main.sounds.at("glug", main.player.global_position + Vector3.UP, 0.0)
			main.open_dialog.call_deferred("Granny Muckle", ["There, now. That wasn't so hard. You said no twice and yes once, and nobody's embarrassed.", "(It's the best cup of tea you've ever had. You could stand a spoon in it. Somebody has. It's still there.)", "You've manners. Not many have, that come in off the sea. Here, I'd a wee bit of goat left over."], [], func(_c): give("granny")))


# ---------------------------------------------------------------- Dougal and Morag's

const HIDES := [["wardrobe", "E  Look in the wardrobe"], ["bunk", "E  Look under the bunk"], ["curtain", "E  Look behind the curtain"], ["table", "E  Look under the table"], ["basket", "E  Look in the washing"]]

func _twins() -> void:
	r.against(2, "rm_bunk", -2.85, Vector3(1.15, 1.9, 1.95), {2: Color(0.70, 0.28, 0.22), 3: Color(0.28, 0.46, 0.56)})
	r.against(2, "rm_wardrobe", 2.75, Vector3(1.38, 2.05, 0.68))
	r.hearth(3, 1.0)
	r.stand("rm_table", Vector3(1.55, 0, 0.55), 0.1, Vector3(1.6, 0.9, 0.85))
	r.put("rm_supper", Vector3(1.2, 0.87, 0.55), 0.3)
	r.put("rm_supper", Vector3(1.95, 0.87, 0.62), 0.0)
	r.put("rm_mugs", Vector3(1.55, 0.87, 0.30), 0.5, 0.8)
	for q in [[Vector3(1.1, 0, 1.45), 0.1], [Vector3(2.0, 0, 1.40), -0.2], [Vector3(1.6, 0, -0.35), PI]]:
		r.stand("rm_chair", q[0], q[1], Vector3(0.42, 0.9, 0.42))
	r.put("rm_rug2", Vector3(-1.3, 0, 0.4), 0.0, 0.8, {2: Color(0.30, 0.48, 0.46), 3: Color(0.90, 0.68, 0.36)})
	r.stand("rm_horse", Vector3(-0.75, 0, -0.75), 0.8, Vector3(0.4, 0.8, 0.9), 0.95)
	r.put("rm_blocks", Vector3(-1.2, 0.02, 0.9), 0.4, 1.1)
	r.put("rm_blocks", Vector3(-0.35, 0.02, 1.5), 2.2, 0.8)
	r.put("rm_boots", Vector3(-0.1, 0, 2.7), 0.2)
	r.put("rm_boots", Vector3(-0.55, 0, 2.72), -0.3, 0.6, {2: Color(0.72, 0.28, 0.20)})
	r.put("rm_basket", Vector3(3.2, 0, 2.3), 0.0, 1.9, {2: Color(0.90, 0.88, 0.80), 3: Color(0.70, 0.80, 0.86), 9: Color(0.90, 0.70, 0.60)})
	r.block(Vector3(3.2, 0.3, 2.3), Vector3(0.8, 0.6, 0.8))
	r.hang(1, "rm_pans", -1.9, 2.2)
	for q in [[1, -0.85, 1.65, "MAM"], [3, -1.35, 1.6, "A HORSE\n(it is)"], [3, -2.3, 1.75, "SEA"]]:
		r.picture(q[0], q[1], q[2], q[3], Color(0.92, 0.88, 0.76), Color(0.22, 0.40, 0.56), 74, 0.75)
	r.candle(Vector3(1.55, 0.87, 0.82))
	r.lantern(Vector3(0.5, 2.1, 0.4), 0.5)
	r.motes(Vector3(7.0, 2.4, 5.6))
	var kid: Dictionary = r.person({"person": "ollie", "name": "Wee Hamish", "at": Vector3(-0.2, 0, 0.3), "yaw": PI, "act": "wave", "size": 0.56, "look": {0: Color(0.94, 0.74, 0.62), 1: Color(0.80, 0.42, 0.16), 12: Color(0.80, 0.42, 0.16), 2: Color(0.44, 0.60, 0.30)}, "talk": _talk_hamish, "thin": true})
	bits["kid"] = kid
	bits["seek"] = 0
	bits["where"] = ""
	bits["giggle"] = 2.0
	bits["spot"] = {"wardrobe": r.on(2, 2.75, 0.5, 0.95), "bunk": Vector3(-2.35, 0.4, -0.85), "curtain": r.on(1, 0.6, 0.9, 0.55), "table": Vector3(1.55, 0.4, -0.2), "basket": Vector3(2.75, 0.5, 1.9)}
	for h in HIDES:
		r.ask(bits.spot[h[0]], 1.05, h[1], _seek.bind(h[0]), func(): return int(bits.get("seek", 0)) > 0)
	r.look("horse", Vector3(-0.75, 0.6, -0.3), 0.9, "Look at the rocking horse", ["It's had one ear chewed off and glued back on. By the look of the glue, there was an argument about who did the chewing.", "You give it a push. It goes backwards. It has clearly thought about this."])
	r.look("mam", r.on(1, -0.85, 1.0, 0.6), 0.9, "Look at the drawing", ["MAM. She's got both eyes on the one side, and she's holding what's either a fish or Dougal."])
	r.look("bunks", Vector3(-2.3, 0.9, -0.7), 0.8, "Look at the bunks", ["Somebody's drawn a line down the middle of the floor in chalk, and another line, about an inch over, in different chalk."])


func _live_twins(_lp: Vector3, delta: float) -> void:
	if int(bits.get("seek", 0)) < 1:
		return
	bits.giggle -= delta
	if bits.giggle <= 0.0:
		bits.giggle = randf_range(2.6, 4.2)
		main.sounds.at("giggle", r.ORIGIN + bits.spot[bits.where], 2.0, 30.0)


func _hide() -> void:
	var where: Array = HIDES.map(func(h): return h[0]).filter(func(h): return h != bits.where)
	bits.where = where[main.rng.randi() % where.size()]
	bits.kid.f.visible = false
	bits.kid.ask.r = 0.0
	bits.giggle = 1.2
	main.hud.flash(Color(0, 0, 0, 1), 1.2)
	main.player.global_position = r.ORIGIN + Vector3(0.8, 0.1, 1.9)


func _talk_hamish() -> void:
	var again := gifts.has("twins")
	main.open_dialog("Wee Hamish", ["You're IT!" if again else "Are you a pirate? I'm a pirate. I'm not allowed out. It was only a WEE bit of paint, and it was mostly on the goat."], ["Hide and seek?", "I'm a grown-up"], func(c: int):
		if c == 0:
			bits["seek"] = 1
			main.hud.show_message("Close your eyes. Count to ten. No PEEKING.\n(Listen for him. He's not very good at quiet.)", 3.5)
			_hide()
		else:
			main.open_dialog.call_deferred("Wee Hamish", ["You're not THAT grown up. You've got a wooden sword on your belt."  if main.sword_level < 1 else "You came in to look at our HORSE."]))


func _seek(where: String) -> void:
	if where != bits.where:
		main.sounds.at("wood0", main.player.global_position, -4.0)
		main.hud.show_message({"wardrobe": "Coats. Mostly coats.", "bunk": "Half a biscuit, and a frog. The frog was here first.", "curtain": "The view. It's quite nice.", "table": "Chewing gum. Years of it. It's load-bearing.", "basket": "Socks. None of them have ever met."}[where], 1.8)
		return
	main.sounds.at("giggle", main.player.global_position, 3.0)
	bits.seek = int(bits.seek) + 1
	var kid: Dictionary = bits.kid
	if int(bits.seek) <= 3:
		main.hud.show_message(["", "", "\"That one didn't COUNT. Again! AGAIN!\"", "\"You HEARD me! I was breathing! One more. One MORE.\""][int(bits.seek)], 2.2)
		_hide()
		return
	bits.seek = 0
	kid.f.visible = true
	kid.f.position = Vector3(-0.2, 0, 0.3)
	kid.ask.r = 1.7
	main.play_sfx("chime")
	if gifts.has("twins"):
		main.open_dialog("Wee Hamish", ["Three times! You're the best at finding me. Mam stopped looking in about March."])
		return
	main.open_dialog("Wee Hamish", ["You FOUND me. Three times! Nobody ever does more than one, they go and have a sit down.", "I did a picture. It's you. You're fighting a big wave. That's your sword. That's your OTHER sword. That's the wave's sword."], [], func(_c): give("twins"))


# ---------------------------------------------------------------- Ishbel's

const PERCH := [[Vector3(1.75, 0.89, -0.35), 2.2], [Vector3(-2.45, 0.66, -1.6), 0.4], [Vector3(0.05, 0.94, -2.55), PI], [Vector3(-1.55, 0.62, 1.35), -0.9], [Vector3(2.75, 0.02, 1.7), 0.6]]

func _goats() -> void:
	r.against(2, "rm_bed", -2.45, Vector3(1.2, 0.62, 2.15), {2: Color(0.62, 0.28, 0.22), 3: Color(0.82, 0.76, 0.62), 9: Color(0.34, 0.40, 0.28), 4: Color(0.86, 0.80, 0.68)})
	r.against(2, "rm_dresser", 0.05, Vector3(1.46, 0.92, 0.55))
	r.hearth(1, 0.2)
	r.stand("rm_table", Vector3(1.75, 0, -0.35), 0.2, Vector3(1.6, 0.88, 0.85))
	r.stand("rm_armchair", Vector3(-1.55, 0, 1.35), 2.4, Vector3(0.8, 0.6, 0.7), 1.0, {2: Color(0.56, 0.50, 0.34), 3: Color(0.62, 0.28, 0.22)})
	r.put("rm_rug", Vector3(0.0, 0, 0.5), 0.0, 1.0, {2: Color(0.62, 0.28, 0.22), 3: Color(0.80, 0.70, 0.46), 9: Color(0.34, 0.40, 0.28)})
	for q in [[Vector3(-3.0, 0, 2.2), 1.2], [Vector3(-2.2, 0, 2.5), 0.9], [Vector3(2.9, 0, 2.4), 1.0]]:
		var hay := Toon.add(r.room, Toon.sphere(0.42 * q[1], 14, 7), Color(0.68, 0.53, 0.27), q[0] + Vector3(0, 0.02, 0), Vector3(0, q[0].x * 70.0, 0), Vector3(1.4, 0.62, 1.0))
		hay.material_override = Toon.mat_surface(Color(0.68, 0.53, 0.27), 8)
		for k in 16:
			var a := k * 2.4
			var up := 0.10 + 0.17 * float(k % 4) / 3.0
			var straw := Toon.add(r.room, Toon.cyl(0.008, 0.008, 0.42, 4), Color(0.84, 0.70, 0.40), q[0] + Vector3(cos(a) * (0.46 - up), up * 1.1 * q[1], sin(a) * (0.40 - up)) * Vector3(q[1], 1, q[1]), Vector3(70.0 + 20.0 * sin(a * 3.0), rad_to_deg(a) * 1.3, 0))
			straw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.put("rm_supper", Vector3(1.25, 0.87, -0.35), 1.2)
	r.put("rm_boots", Vector3(-0.35, 0, 2.55), 0.4, 1.0, {2: Color(0.40, 0.46, 0.30)})
	r.hang(3, "rm_pegs", -1.6, 1.85)
	r.hang(3, "rm_coat", -1.45, 1.84, {2: Color(0.34, 0.40, 0.28), 3: Color(0.62, 0.28, 0.22)})
	r.picture(2, 1.75, 1.75, "HERD\n6   (7?)", Color(0.90, 0.84, 0.68), Color(0.26, 0.20, 0.16), 72)
	r.candle(r.on(1, -0.45, 1.56, 0.32), 0.45, 1)
	r.lantern(Vector3(0.0, 2.2, 0.2), 0.5)
	pet("hen", Vector3(2.45, 0.02, 1.1), 1.0, false)
	pet("hen", Vector3(-3.0, 0.28, 2.2), 2.4, false, {0: Color(0.92, 0.88, 0.80), 2: Color(0.70, 0.60, 0.50)})
	r.motes(Vector3(6.4, 2.5, 5.2), 44)
	r.look("herd", r.on(2, 1.75, 1.0, 0.7), 0.9, "Read the slate", ["\"HERD: 6.\" Then \"(7?)\", and a lot of rubbing out."])
	r.look("bed", Vector3(-1.7, 0.6, -0.9), 0.9, "Look at the bed", ["There's a dent in it the shape of a person, and all round the outside of that, a dent the shape of a goat."])
	r.look("coat", r.on(3, -1.6, 1.1, 0.6), 0.9, "Look at the coat", ["It's missing a sleeve, both pockets, and any illusions."])
	r.look("hen", Vector3(2.45, 0.3, 1.1), 0.7, "Look at the hen", ["It's looking at you as if you're the one who lives with chickens."])
	if not gifts.has("goats"):
		var g := pet("goat", PERCH[0][0], PERCH[0][1], false, {0: Color(0.90, 0.86, 0.78), 1: Color(0.60, 0.40, 0.26), 2: Color(0.60, 0.40, 0.26)}, 0.92)
		bits["goat"] = g
		bits["perch"] = 0
		bits["hop"] = -1.0
		r.ask(PERCH[0][0], 0.0, "E  Shoo", func(): pass)
		bits["shoo"] = r.asks.back()
		r.ask(Vector3(1.0, 0.8, 0.7), 1.4, "E  Read the note on the table", func():
			nosed("goats:note")
			st["shoo"] = true
			main.open_dialog("Ishbel's Note", ["\"To whoever comes in. There is a goat on the furniture. It is NOT one of mine. I have six, and I've counted, and they were outside.\"", "\"If you can get it down and out of the door you can have what's left of the cushion. I've tried shouting. It likes the shouting. I.\""]))


func _live_goats(lp: Vector3, delta: float) -> void:
	if not bits.has("goat"):
		return
	var g: Dictionary = bits.goat
	var n: Node3D = g.n
	if float(bits.hop) >= 0.0:
		bits.hop = minf(float(bits.hop) + delta / 0.62, 1.0)
		var a: Vector3 = bits.from
		var b: Vector3 = bits.to
		n.position = a.lerp(b, bits.hop) + Vector3.UP * (sin(float(bits.hop) * PI) * (0.55 + maxf(b.y - a.y, 0.0) * 0.4))
		g.pace = 1.0
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-(b - a).x, -(b - a).z), clampf(delta * 14.0, 0.0, 1.0))
		if float(bits.hop) >= 1.0:
			bits.hop = -1.0
			g.pace = 0.0
			main.sounds.at("wood1", n.global_position, 0.0)
			if int(bits.perch) >= PERCH.size():
				_goat_gone(n)
		return
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-(lp - n.position).x, -(lp - n.position).z), clampf(delta * 3.0, 0.0, 1.0))
	if main.state == "play" and Vector2(lp.x - n.position.x, lp.z - n.position.z).length() < 1.55:
		bits.perch = int(bits.perch) + 1
		bits["from"] = n.position
		bits["to"] = PERCH[bits.perch][0] if int(bits.perch) < PERCH.size() else Vector3(0.8, 0.0, 2.9)
		bits.hop = 0.0
		main.sounds.at("baa", n.global_position, 2.0)
		if int(bits.perch) < PERCH.size():
			main.hud.show_message(["", "It's on the bed.", "It's on the DRESSER. It's looking at the good plates.", "It's in the armchair. It's got its feet up.", "It's down! It's by the hay. Between it and the door, now. Gently."][bits.perch], 1.8)


func _goat_gone(n: Node3D) -> void:
	n.visible = false
	bits.erase("goat")
	main.sounds.at("door_shut", r.ORIGIN + Vector3(0.8, 1.0, 2.8), 2.0)
	main.open_dialog("", ["It opens the door, with its mouth, and lets itself out. It was always able to do that.", "There's a cushion where it was. There's most of a cushion."], [], func(_c): give("goats"))


# ---------------------------------------------------------------- Loft's

func _cellar() -> void:
	r.stand("rm_ladder", Vector3(0, 0, 2.18), 0.0, Vector3.ZERO, 0.85).rotation.x = 0.10
	r.ask(Vector3(0, 0.9, 1.75), 1.1, "E  Up, and out", r.go_out)
	# Everything as low as it'll go.
	r.put("rm_skin", Vector3(-1.5, 0.0, -1.2), 0.4, 1.0)
	var mat := Toon.add(r.room, Toon.box(Vector3(1.0, 0.16, 1.9)), Color(0.88, 0.84, 0.72), Vector3(-1.9, 0.08, -1.0))
	mat.material_override = Toon.mat(Color(0.88, 0.84, 0.72))
	Toon.add(r.room, Toon.box(Vector3(1.04, 0.10, 1.3)), Color(0.72, 0.20, 0.18), Vector3(-1.9, 0.15, -0.7))
	r.block(Vector3(-1.9, 0.15, -1.0), Vector3(1.0, 0.3, 1.9))
	var low: MeshInstance3D = r.put("rm_table", Vector3(1.25, -0.42, -0.6), 0.0, 1.0)
	low.position.y = -0.42
	r.block(Vector3(1.25, 0.24, -0.6), Vector3(1.6, 0.48, 0.85))
	r.put("rm_teaset", Vector3(1.45, 0.45, -0.6), 0.8)
	bits["dial"] = r.put("rm_altimeter", Vector3(0.75, 0.45, -0.65), 0.4)
	bits.dial.visible = not gifts.has("cellar")
	r.candle(Vector3(1.75, 0.45, -0.35))
	r.lantern(Vector3(0.0, 1.62, -0.2), 0.5, 1.7, 1.7, 8.0)
	isle("dg_crates", Vector3(-1.95, 0, 1.45), 0.5, 0.62, {3: Color(0.58, 0.42, 0.27), 4: Color(0.40, 0.28, 0.19), 0: Color(0.58, 0.42, 0.27), 1: Color(0.44, 0.31, 0.21), 2: Color(0.80, 0.74, 0.60)})
	r.block(Vector3(-1.95, 0.45, 1.45), Vector3(1.0, 0.9, 1.0))
	r.hang(1, "rm_pegs", 0.9, 1.45)
	hat(1, 0.55, 1.42, "hat_flyer", {}, 0.95)
	r.picture(2, 0.4, 1.35, "THE GROUND", Color(0.44, 0.34, 0.24), Color(0.92, 0.84, 0.66), 66, 1.2)
	r.picture(3, -1.2, 1.40, "FOUR", Color(0.90, 0.84, 0.68), Color(0.60, 0.16, 0.14), 110)
	r.look("ground", r.on(2, 0.4, 0.8, 0.6), 1.0, "Look at the picture", ["It's called \"The Ground\". It's all brown. He's signed it twice."])
	r.look("four", r.on(3, -1.2, 0.8, 0.6), 0.9, "Look at the number", ["It just says FOUR. That's the rungs. It's framed."])
	r.look("table", Vector3(1.25, 0.4, 0.1), 0.9, "Look at the table", ["He's sawn the legs down so it's nearer the floor. Then he's nailed it TO the floor. Then he's written \"stay\" on it."])
	r.look("crates", Vector3(-1.4, 0.5, 1.2), 0.9, "Look at the crates", ["Eleven hundred parachutes. \"In case of stairs.\""])
	bits["jumps"] = 0
	bits["up"] = false
	if home_by_dark():
		r.person({"person": "loft", "name": "Mr Loft, retired", "at": Vector3(-0.35, 0, -1.5), "yaw": PI, "act": "idle", "size": 1.04, "talk": _talk_loft})
	else:
		r.look("note", Vector3(0.75, 0.6, 0.0), 1.0, "Read the note", ["\"Gone up for some air. NOT FAR up. Back before dark. If the ceiling has moved, please write down when. L.\""])


func _talk_loft() -> void:
	var who := "Mr Loft, retired"
	if gifts.has("cellar"):
		main.open_dialog(who, [["\"I go out in the day now. I stand in the garden. It's flat. I've had it checked.\"", "\"They've asked me to a party. It's in a HOUSE. On the GROUND FLOOR. I said I'd think about it, and I thought about it, and it was fine.\"", "\"You know what's above us? More ground. A bit. It's like being hugged by a field.\""][_next("loft", 3)]])
		return
	st["ceiling"] = true
	bits.jumps = 0
	main.open_dialog(who, ["\"You came DOWN! Isn't it marvellous? You can't fall off a cellar. I've looked into it.\"", "\"There's just the one thing. The ceiling. It's UP there. I can't look at it. Would you see if it's all right? Would you just... jump? A few times? And tell me how high you got?\""])


func _live_cellar(_lp: Vector3, _delta: float) -> void:
	if not st.has("ceiling") or gifts.has("cellar") or not home_by_dark() or main.state != "play":
		return
	var p: Node3D = main.player
	if not bits.up and p.velocity.y > 4.0:
		bits.up = true
		bits.jumps = int(bits.jumps) + 1
	elif bits.up and p.is_on_floor():
		bits.up = false
		main.sounds.at("wood1", p.global_position + Vector3.UP * 2.0, 1.0)
		if int(bits.jumps) < 3:
			main.hud.show_message(["", "Bonk.\n\"Was that you or the ceiling?\"", "Bonk.\n\"Again. I want to be SURE.\""][bits.jumps], 2.0)
		else:
			main.open_dialog("Mr Loft, retired", ["\"And you came back down? Every time?\"", "\"Every time. Well. That's the ceiling, then. That's all it is. It's a floor for somebody else.\"", "\"I shan't be needing this. It was my father's. It goes up to nine thousand feet. I've glued it. It says nought now. It'll always say nought.\""], [], func(_c):
				if bits.has("dial"):
					bits.dial.visible = false
				give("cellar"))


# ---------------------------------------------------------------- the longhouse

func _hall() -> void:
	r.stand("rm_firepit", Vector3(0, 0, -0.2), 0.0, Vector3(3.5, 0.5, 1.4))
	for x in [-1.0, 0.0, 1.0]:
		r.fire(Vector3(x, 0.20, -0.2 + 0.1 * x), 0.80 + 0.15 * (1.0 - absf(x)), 1.0 if x == 0.0 else 0.0, 11.0)
	for s in [-1.0, 1.0]:
		r.stand("rm_longtable", Vector3(4.6 * s, 0, -0.3), PI * 0.5, Vector3(3.3, 0.92, 1.0))
		for o in [-0.95, 0.95]:
			r.stand("rm_form", Vector3(4.6 * s + o, 0, -0.3), PI * 0.5)
	r.against(2, "rm_highseat", 0.0, Vector3(1.0, 1.0, 0.8), {}, 1.15)
	r.put("rm_skin", Vector3(0, 0, -2.6), 0.0, 1.3, {4: Color(0.66, 0.68, 0.74)})
	r.put("rm_skin", Vector3(-2.9, 0, 2.7), 1.0, 1.1, {4: Color(0.52, 0.42, 0.32)})
	for x in [-3.6, 3.6]:
		r.put("rm_wheel", Vector3(x, 3.5, 0.0), 0.3, 1.3).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.light(Vector3(x, 3.0, 0.0), Color(1.0, 0.74, 0.42), 0.7, 1.15, 9.0)
	var paint := [Color(0.60, 0.20, 0.17), Color(0.24, 0.38, 0.50), Color(0.84, 0.66, 0.30), Color(0.30, 0.40, 0.32)]
	var i := 0
	for q in [[2, -5.4], [2, -4.0], [2, -2.6], [2, 2.6], [2, 4.0], [2, 5.4], [0, -4.6], [0, -3.0], [0, 3.0], [0, 4.6]]:
		_shield(q[0], q[1], 2.05, paint[i % 4], paint[(i + 1) % 4])
		i += 1
	# Long cloths, off long ships.
	for q in [[2, -6.2, 0], [2, 6.2, 1], [1, -2.6, 2], [1, 2.6, 0], [3, -2.6, 1], [3, 2.6, 2]]:
		var c: Color = paint[q[2]]
		var hold: Node3D = r.walls[q[0]].n
		r._bar(hold, Vector3(1.05, 0.07, 0.07), Color(0.30, 0.21, 0.15), Vector3(-q[1], 4.05, -0.12))
		for w in [[0.92, 2.35, c, 0.0], [0.30, 2.35, c.lerp(Color(0.92, 0.88, 0.78), 0.75), 0.012]]:
			var cloth := Toon.add(hold, Toon.box(Vector3(w[0], w[1], 0.02)), w[2], Vector3(-q[1], 2.88, -0.10 - w[3]))
			cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for q in [[2, -1.55, 1.75], [2, 1.55, 1.75]]:
		for s in [-1.0, 1.0]:
			var axe := Node3D.new()
			axe.position = Vector3(-q[1], q[2] + 0.35, -0.10 - 0.05 * s)
			axe.basis = Basis(Vector3.BACK, 0.72 * s) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, PI * 0.5 * s)
			r.walls[q[0]].n.add_child(axe)
			Gear.make(axe, "arm_axe").position = Vector3(0, 0, 0.30)
	for q in [Vector3(6.2, 0, 3.4), Vector3(5.4, 0, 3.6), Vector3(-6.2, 0, 3.4)]:
		Toon.add(r.room, Toon.model("barrel_body"), Color(0.46, 0.33, 0.22), q + Vector3(0, 0.52, 0), Vector3(0, q.x * 40.0, 0), Vector3(0.95, 1.05, 0.95))
		Toon.add(r.room, Toon.model("barrel_hoops"), Color(0.26, 0.25, 0.28), q + Vector3(0, 0.52, 0), Vector3(0, q.x * 40.0, 0), Vector3(0.95, 1.05, 0.95))
		r.drum(q, 0.45, 1.05)
	for q in [Vector3(4.55, 0.89, 0.6), Vector3(4.7, 0.89, -1.0), Vector3(-4.6, 0.89, 0.9), Vector3(-4.5, 0.89, -1.2)]:
		r.put("rm_mugs", q, q.z * 3.0)
	r.put("rm_supper", Vector3(4.35, 0.89, -0.2), 0.4)
	r.put("rm_supper", Vector3(-4.38, 0.89, -0.62), 0.9)
	r.put("rm_loaf", Vector3(-4.82, 0.89, -0.42), 1.3)
	r.candle(Vector3(4.6, 0.89, 0.1))
	r.candle(Vector3(-4.65, 0.89, -0.28))
	r.person({"person": "jarl", "name": "Ulf Longwind", "at": Vector3(1.6, 0, -2.6), "yaw": PI, "act": "idle", "size": 0.86, "near": 2.2, "look": {0: Color(0.90, 0.68, 0.56), 1: Color(0.86, 0.72, 0.42), 2: Color(0.30, 0.36, 0.48), 12: Color(0.86, 0.72, 0.42)}, "talk": _saga})
	r.person({"person": "halla", "name": "Big Inga", "at": Vector3(-3.62, 0.06, 0.35), "yaw": PI * 0.5, "act": "arm", "size": 1.10, "near": 2.0, "look": {0: Color(0.92, 0.72, 0.60), 1: Color(0.72, 0.34, 0.16), 2: Color(0.46, 0.22, 0.20), 12: Color(0.72, 0.34, 0.16)}, "talk": _talk_inga, "thin": true})
	r.person({"person": "ollie", "name": "Somebody's uncle", "at": Vector3(3.62, 0.06, 0.4), "yaw": -PI * 0.5, "act": "drink", "look": {0: Color(0.88, 0.64, 0.52), 1: Color(0.80, 0.80, 0.80), 2: Color(0.44, 0.36, 0.30), 12: Color(0.80, 0.80, 0.80)}, "says": ["We've a saying up here. \"It's cold.\" It loses something, in your language.", "The Jarl was a good jarl, before he froze. After he froze he was very much the same, only you couldn't get past him.", "I'm nobody's uncle. I came in to get warm. That was the winter before last."], "thin": true})
	r.person({"person": "tess", "name": "Sigrun", "at": Vector3(5.55, 0.06, -0.9), "yaw": PI * 0.5, "act": "drink", "look": {0: Color(0.94, 0.76, 0.64), 1: Color(0.92, 0.82, 0.54), 2: Color(0.34, 0.46, 0.50), 12: Color(0.92, 0.82, 0.54)}, "says": ["He's going to do a saga. Don't sit at the front. He does the spray.", "I carved the high seat. It's meant to be uncomfortable. If the jarl's comfortable the meetings go ON.", "You're in one of the sagas now, you know. You're taller in it."], "thin": true})
	r.person({"person": "ollie", "name": "", "at": Vector3(-5.55, 0.06, -1.1), "yaw": -PI * 0.5, "act": "sleep", "look": {0: Color(0.90, 0.68, 0.56), 1: Color(0.40, 0.26, 0.16), 2: Color(0.30, 0.30, 0.34), 12: Color(0.40, 0.26, 0.16)}, "thin": true})
	r.look("sleeper", Vector3(-5.6, 0.8, -1.7), 0.9, "Look at the one asleep", ["He's asleep with his eyes open. It's a mark of respect, in here, for the sagas."])
	r.look("seat", Vector3(0, 0.8, -2.9), 1.0, "Look at the high seat", ["The high seat. You think about it.\nEverybody's gone quiet. You stop thinking about it."])
	r.look("shields", Vector3(-4.0, 1.0, -3.3), 1.1, "Look at the shields", ["One for everybody who's ever been in the shield wall. The one with the bite out of it's called Lars."])
	r.look("fire", Vector3(0, 0.6, 0.9), 1.0, "Look into the fire", ["It's never been out. There's a man whose job it is. You ask which one, and everybody looks at somebody else."])
	r.motes(Vector3(12.0, 4.0, 7.0), 50)
	r.beds["bed_snow"] = 0.45
	r.beds["bed_pub"] = 0.35


func _shield(wall: int, x: float, y: float, a: Color, b: Color) -> void:
	var n := Node3D.new()
	n.position = Vector3(-x, y, -0.10)
	n.rotation.z = x
	r.walls[wall].n.add_child(n)
	for q in [[0.46, 0.05, Color(0.42, 0.30, 0.20), 0.0], [0.42, 0.07, a, 0.0]]:
		Toon.add(n, Toon.cyl(q[0], q[0], q[1], 24), q[2], Vector3.ZERO, Vector3(90, 0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 2:
		Toon.add(n, Toon.box(Vector3(0.80, 0.15, 0.085)), b, Vector3.ZERO, Vector3(0, 0, 90.0 * k)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Toon.add(n, Toon.sphere(0.12, 12, 7), Color(0.30, 0.30, 0.34), Vector3(0, 0, -0.05))


func _saga() -> void:
	## What you did, as it's being told.
	var m := main
	var tales: Array = []
	if m.lease.abroad() > 0:
		tales.append("\"The red men sat down at their table and said, this isle is OURS. And it ate the table.\"\n(%s now. The story's the same, but there's more tables in it.)" % ("One isle" if m.lease.abroad() == 1 else "%d isles" % m.lease.abroad()))
	if m.boss_defeated:
		tales.append("\"It fought the Squall King on a rock in a storm for NINE DAYS. On the tenth day the storm said sorry.\"\n(It was about four minutes.)")
	if m.jarl_beaten:
		tales.append("\"It struck our own Jarl so hard that he THAWED. He's in Lanternmire now. He has a bad chest and a small garden.\"")
	if m.tide_slain:
		tales.append("\"It tied the great serpent in a knot. A BOW. It was somebody's birthday.\"")
	if m.shipback_beaten:
		tales.append("\"A crab came, with a ship on its back. It looked at the crab. The crab got OFF.\"")
	if m.loft_beaten:
		tales.append("\"It climbed the sky to where the flying ship was, and told it to come down. And it DID, because it was asked nicely.\"")
	if m.fauna.met.size() > 20:
		tales.append("\"All the beasts of all the isles come when it stands still. It knows their names. One of them's called Kevin.\"")
	if m.has_bombs:
		tales.append("\"It carries thunder in a BAG. Where did it get the bag? ...From a shop. But it was a LONG WAY to the shop.\"")
	if tales.is_empty():
		tales = ["\"It came from the south, in a boat no bigger than a BATH. It had no beard. It had never had a beard. And it said: ...\"\n(He leans over. \"What did you say?\")", "\"...And it said NOTHING. The WISDOM of it.\""]
	tales.shuffle()
	var pages: Array = ["\"SIT. Everybody sit. This is the saga of the one in the small boat. If you know it, don't join in.\""]
	pages.append_array(tales.slice(0, 3))
	pages.append(["\"There's more. There's always more. It gets better every time, and so do you.\"", "\"...And it's stood HERE. In this hall. Dripping.\"\n(Everybody bangs the table. You bow. It seems expected.)"][_next("saga", 2)])
	nosed("hall:saga")
	main.open_dialog("Ulf Longwind", pages, [], func(_c): main.play_sfx("cheer"))


func _talk_inga() -> void:
	var who := "Big Inga"
	var n := int(st.get("inga", 0))
	main.open_dialog(who, [["Sit. Elbow there. If you win you drink from the horn. If you lose you ALSO drink from the horn. It's just a longer walk home.", "Again? Good. I was being polite that time. I'm going to stop.", "Right. My OTHER arm. No. Same arm. But I'll mean it.", "Champion! Sit. Let's see if it was the arm or the luck."][mini(n, 3)]], [{"text": "Arm wrestle", "note": "Hammer E as fast as you can, or just hold it down and hope.", "can": true}, "I need this arm"], func(c: int):
		if c == 0:
			r.parlour.wrestle(mini(n, 2), _wrestled, int(st.get("inga_lost", 0))))


func _wrestled(won: bool) -> void:
	var who := "Big Inga"
	if not won:
		# She'd never say so, but she goes a bit easier on you next time.
		st["inga_lost"] = int(st.get("inga_lost", 0)) + 1
		main.player.heal(2)
		main.open_dialog.call_deferred(who, ["HA! Your arm's fine. It'll come back. Eat something. Eat ALL of it."])
		return
	st["inga"] = int(st.get("inga", 0)) + 1
	st["inga_lost"] = 0
	main.play_sfx("cheer")
	if int(st.inga) < 3 and not gifts.has("hall"):
		main.open_dialog.call_deferred(who, [["Hm. That was me being nice to a guest. Sit down again.", "HM. Nobody's done that twice. Once more, and I'll tell my mother about you."][int(st.inga) - 1]])
		main.save_game()
		return
	if not gifts.has("hall"):
		main.open_dialog.call_deferred(who, ["THREE. THREE TIMES. Ulf! ULF! Put this in!", "This was my grandmother's horn. She won it from a bear. The bear had won it from my grandfather.", "Fill it, and don't put it down. You CAN'T put it down. It's a horn."], [], func(_c): give("hall"))
		return
	main.open_dialog.call_deferred(who, ["Good. GOOD. I've not felt that finger since the spring."])


# ---------------------------------------------------------------- inside the mushroom

const TINTS := [Color(1.0, 0.42, 0.38, 1.7), Color(1.0, 0.80, 0.34, 1.7), Color(0.50, 1.0, 0.52, 1.7), Color(0.42, 0.78, 1.0, 1.7), Color(0.82, 0.52, 1.0, 1.7)]
const NOTES := [0.75, 0.89, 1.0, 1.12, 1.335]

func _morel() -> void:
	var at := func(a: float, d: float, y := 0.0) -> Vector3: return Vector3(sin(a) * d, y, cos(a) * d)
	# Gills overhead, and what light there is comes down through them.
	for k in 28:
		var a := k * TAU / 28.0
		var g := Toon.add(r.lid, Toon.box(Vector3(0.05, 0.30, 2.6)), Color(0.80, 0.60, 0.50).darkened(0.10 * float(k % 2)), at.call(a, 2.2, -0.12))
		g.rotation.y = a
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.block(Vector3(2.55, 0.3, 0.15), Vector3(1.05, 0.6, 1.9))
	r.put("rm_bed", Vector3(2.55, 0, 1.05), 0.0, 0.88, {2: Color(0.36, 0.52, 0.42), 3: Color(0.86, 0.72, 0.56), 9: Color(0.66, 0.30, 0.36), 0: Color(0.56, 0.42, 0.32)})
	r.stand("rm_range", at.call(4.75, 3.0), 4.75, Vector3(1.1, 0.9, 0.65), 0.92)
	r.stand("rm_round", at.call(5.55, 1.75), 0.0, Vector3(0.95, 0.9, 0.95), 0.9)
	r.put("rm_teaset", at.call(5.55, 1.75, 0.78), 1.0, 0.9, {8: Color(0.60, 0.30, 0.36)})
	r.put("rm_rug", Vector3(0.0, 0, 0.3), 0.0, 1.0, {2: Color(0.40, 0.50, 0.38), 3: Color(0.82, 0.66, 0.50), 9: Color(0.60, 0.26, 0.32)})
	r.put("rm_plant", at.call(0.72, 3.1), 0.0, 1.3, {8: Color(0.60, 0.42, 0.30), 14: Color(0.40, 0.66, 0.46)})
	for q in [[2.15, 3.15, 0.55], [5.15, 3.25, 0.7], [0.55, 3.2, 0.42]]:
		Beasts.mire(r.room, "shroom_cluster", at.call(q[0], q[1]), q[0], q[2])
	r.hang(6, "rm_herbs", 0.0, 2.55)
	r.hang(9, "rm_shelf", 0.0, 1.75, {8: Color(0.60, 0.30, 0.36), 11: Color(0.44, 0.70, 0.52)})
	# Five jars, on a shelf that goes round with the wall.
	bits["jars"] = []
	for k in 5:
		var a := PI + 0.42 * (2 - k)
		var p: Vector3 = at.call(a, 2.55)
		var post := Toon.add(r.room, Toon.cyl(0.21, 0.26, 0.80, 12), Color(0.86, 0.80, 0.68), p + Vector3(0, 0.40, 0))
		post.material_override = Toon.mat_surface(Color(0.86, 0.80, 0.68), 0)
		Toon.add(r.room, Toon.cyl(0.30, 0.34, 0.09, 16), Color(0.66, 0.24, 0.30), p + Vector3(0, 0.83, 0))
		r.drum(p, 0.33, 0.9)
		var dim: Color = TINTS[k]
		dim.a = 1.35
		var j: MeshInstance3D = r.put("rm_jar", p + Vector3(0, 0.87, 0), a, 1.45, {13: dim})
		var l: OmniLight3D = r.light(p + Vector3(0, 1.25, 0), TINTS[k], 0.30, 0.42, 3.4)
		bits.jars.append({"n": j, "l": l, "lit": 0.0, "at": p})
		r.ask(p * 0.80 + Vector3(0, 0.8, 0), 0.62, "E  Tap the jar", _tap.bind(k))
	r.person({"person": "wren", "name": "Auntie Blewit", "at": at.call(4.15, 1.75), "yaw": 4.15 + PI, "act": "stir", "near": 1.7, "look": {0: Color(0.80, 0.60, 0.50), 1: Color(0.62, 0.54, 0.72), 2: Color(0.42, 0.30, 0.46), 12: Color(0.50, 0.62, 0.44), 9: Color(0.90, 0.80, 0.56)}, "talk": _talk_blewit})
	r.look("ceiling", Vector3(0.0, 0.8, 0.2), 0.7, "Look up", ["Gills. You're standing underneath the bit you'd usually fry.", "Something falls off the ceiling and lands on your nose. \"That's lucky,\" says Auntie Blewit, not turning round."])
	r.look("pot", at.call(4.95, 2.3, 0.8), 0.9, "Look in the pot", ["It's soup. You ask what's in it, and Auntie Blewit pats the wall."])
	r.look("bed", Vector3(1.75, 0.6, 0.2), 0.8, "Look at the bed", ["The pillow's a puffball. If you turn over in the night there's a sort of cloud."])
	bits["song"] = []
	bits["heard"] = 0
	bits["queue"] = []
	bits["wait"] = 0.0
	r.motes(Vector3(6.0, 2.8, 6.0), 60)
	r.beds["bed_bog"] = 0.30


func _talk_blewit() -> void:
	var who := "Auntie Blewit"
	var done := gifts.has("morel")
	main.open_dialog(who, [["Come away in. Mind your head on the ceiling. Mind the ceiling on your head, too, it bruises." if not st.has("blewit") else ("They've been humming that tune since you went. They want to know when you're coming back." if done else "They're listening. They know you're there. Tap one, and see.")][0]] + ([] if st.has("blewit") else ["Morel's my wee brother. He does the big lamps. I do the small ones. These were wisps, once. They retired.", "They like a tune. They'll sing you a bit, and you sing it back to them. Get it wrong and they'll just start again. They've nowhere to be."]), ["Sing to me", "Just visiting"], func(c: int):
		st["blewit"] = true
		if c == 0:
			bits.song = []
			_more_song())


func _more_song() -> void:
	while bits.song.size() < 3 or bits.get("grow", false):
		bits.song.append(main.rng.randi() % 5)
		bits["grow"] = false
	bits.heard = 0
	bits.queue = bits.song.duplicate()
	bits.wait = 0.9
	main.hud.show_message("Listen...", 1.4)


func _live_morel(_lp: Vector3, delta: float) -> void:
	for j in bits.get("jars", []):
		j.lit = maxf(float(j.lit) - delta * 1.8, 0.0)
		j.l.light_energy += 2.6 * j.lit
		j.n.scale = Vector3.ONE * 1.45 * (1.0 + 0.16 * j.lit)
	if bits.get("queue", []).is_empty() or main.state != "play":
		return
	bits.wait -= delta
	if bits.wait <= 0.0:
		bits.wait = 0.62
		_ring(bits.queue.pop_front())


func _ring(k: int) -> void:
	bits.jars[k].lit = 1.0
	main.sounds.note("jar", r.ORIGIN + bits.jars[k].at + Vector3.UP, NOTES[k], 3.0)


func _tap(k: int) -> void:
	if not bits.queue.is_empty():
		return
	_ring(k)
	nosed("morel:jar")
	if bits.song.is_empty():
		return
	if k != int(bits.song[bits.heard]):
		bits.queue = []
		bits.heard = 0
		main.hud.show_message("They all go quiet, and then one of them does the first bit again.", 2.2)
		bits.queue = bits.song.duplicate()
		bits.wait = 1.6
		return
	bits.heard = int(bits.heard) + 1
	if int(bits.heard) < bits.song.size():
		return
	var n: int = bits.song.size()
	st["song"] = maxi(int(st.get("song", 0)), n)
	if n < 5:
		main.play_sfx("chime")
		main.hud.show_message(["That's it! And then it goes...", "THAT'S it! And there's a bit more..."][n - 3], 1.8)
		bits["grow"] = true
		_more_song()
		bits.wait = 1.9
		return
	bits.song = []
	main.play_sfx("win")
	if gifts.has("morel"):
		main.hud.show_message("They hum the whole thing back to you, in parts.", 2.8)
		main.save_game()
		return
	main.open_dialog("Auntie Blewit", ["Well! They've never let anybody finish. They usually put a wrong note in, for spite.", "That wee one wants to go with you. I can tell. It's gone all bright and it's pretending it hasn't.", "Keep it out of draughts, and don't tell it any secrets. It hums them."], [], func(_c): give("morel"))


# ---------------------------------------------------------------- Tamsin's

func _shack() -> void:
	r.against(2, "rm_workbench", -1.7, Vector3(2.0, 0.92, 0.75))
	r.against(2, "rm_shelves", 2.2, Vector3(1.3, 2.2, 0.35), {}, 0.95)
	r.stand("rm_table", Vector3(1.35, 0, -0.35), 0.15, Vector3(1.6, 0.9, 0.85))
	var plan := Toon.add(r.room, Toon.box(Vector3(1.15, 0.012, 0.62)), Color(0.34, 0.50, 0.66), Vector3(1.3, 0.875, -0.35), Vector3(0, 12, 0))
	plan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var draw: Label3D = r.writing(r.room, "BOAT\n(better)", Vector3(1.3, 0.884, -0.35), Color(0.92, 0.94, 0.96), 60)
	draw.rotation = Vector3(-PI * 0.5, 0.21, 0)
	# A tub, for seeing if they float.
	var tub := Vector3(-1.75, 0, 0.75)
	Toon.add(r.room, Toon.cyl(0.62, 0.54, 0.52, 22), Color(0.56, 0.42, 0.28), tub + Vector3(0, 0.26, 0)).material_override = Toon.mat_surface(Color(0.56, 0.42, 0.28), 4)
	for y in [0.12, 0.42]:
		Toon.add(r.room, Toon.torus(0.56 + 0.10 * y, 0.61 + 0.10 * y), Color(0.28, 0.27, 0.30), tub + Vector3(0, y, 0))
	Toon.add(r.room, Toon.cyl(0.56, 0.56, 0.02, 22), Color(0.20, 0.48, 0.56), tub + Vector3(0, 0.525, 0))
	r.drum(tub, 0.62, 0.6)
	bits["toys"] = []
	for k in 3:
		var b := Node3D.new()
		b.position = tub + Vector3(0, 0.53, 0)
		r.room.add_child(b)
		_toy(b, [Color(0.70, 0.20, 0.18), Color(0.92, 0.88, 0.76), Color(0.20, 0.42, 0.52)][k], 0.16)
		bits.toys.append(b)
	for q in [[3, -1.4, 1.75], [3, 1.9, 1.9]]:
		_half(q[0], q[1], q[2], [Color(0.70, 0.20, 0.18), Color(0.20, 0.42, 0.52)][0 if q[1] < 0.0 else 1])
	r.hang(1, "rm_pegs", 1.6, 1.8)
	r.hang(1, "rm_coat", 1.45, 1.79, {2: Color(0.84, 0.62, 0.20), 3: Color(0.60, 0.42, 0.14)}, 0.95)
	isle("rope_coil", Vector3(2.6, 0, 1.9), 0.3, 1.0)
	r.stand("rm_stool", Vector3(0.3, 0, -0.55), 0.0, Vector3(0.4, 0.5, 0.4))
	r.lantern(Vector3(0.3, 2.05, 0.0), 0.55)
	r.candle(Vector3(1.95, 0.87, -0.05))
	r.motes(Vector3(5.6, 2.4, 4.8), 34)
	r.beds["bed_shore"] = 0.55
	r.person({"person": "ollie", "name": "Bodge", "at": Vector3(-0.35, 0, -1.0), "yaw": PI, "act": "idle", "size": 0.78, "look": {0: Color(0.56, 0.36, 0.26), 1: Color(0.13, 0.10, 0.10), 2: Color(0.86, 0.60, 0.22), 12: Color(0.13, 0.10, 0.10)}, "talk": _talk_bodge})
	r.look("tub", tub + Vector3(0.6, 0.5, 0.3), 0.9, "Look at the tub", ["Three little boats, going round. The red one's winning. The white one thinks IT'S winning."])
	r.look("plan", Vector3(1.2, 0.8, 0.3), 0.9, "Look at the plans", ["\"BOAT (better)\". There are arrows. One of the arrows points at the bit that goes in the water, and says \"wet\"."])
	r.look("books", r.on(2, 2.2, 1.0, 0.7), 0.9, "Look at the books", ["Eleven books about boats, and one about swimming. The one about swimming's never been opened. It's the only one that's wet."])


func _toy(n: Node3D, c: Color, s: float) -> void:
	Toon.add(n, Toon.sphere(1.0, 12, 6), c, Vector3.ZERO, Vector3.ZERO, Vector3(0.36, 0.26, 0.85) * s)
	Toon.add(n, Toon.cyl(0.03 * s, 0.03 * s, 0.95 * s, 5), Color(0.40, 0.28, 0.18), Vector3(0, 0.5 * s, 0))
	Toon.add(n, Toon.box(Vector3(0.03, 0.62, 0.55) * s), Color(0.95, 0.92, 0.84), Vector3(0, 0.62 * s, 0.22 * s))


func _half(wall: int, x: float, y: float, c: Color) -> void:
	r._bar(r.walls[wall].n, Vector3(1.10, 0.42, 0.035), Color(0.44, 0.30, 0.20), Vector3(-x, y, -0.02))
	for q in [[Vector3(0.44, 0.13, 0.085), 0.0, c], [Vector3(0.46, 0.035, 0.095), 0.075, Color(0.94, 0.90, 0.80)]]:
		Toon.add(r.walls[wall].n, Toon.sphere(1.0, 20, 8), q[2], Vector3(-x, y - 0.03 + q[1], -0.035), Vector3.ZERO, q[0]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _live_shack(_lp: Vector3, _delta: float) -> void:
	for k in bits.get("toys", []).size():
		var a: float = r.t * [0.75, 0.62, 0.70][k] + k * 2.1
		var b: Node3D = bits.toys[k]
		b.position = Vector3(-1.75 + cos(a) * [0.40, 0.30, 0.20][k], 0.535 + 0.008 * sin(r.t * 3.0 + k), 0.75 + sin(a) * [0.40, 0.30, 0.20][k])
		b.rotation.y = -a


func _talk_bodge() -> void:
	var who := "Bodge"
	var rows: Array = NAMES.map(func(n): return {"text": n, "extra": "now" if n == boat_name else "", "note": "", "can": true})
	rows.append("Take the name off" if boat_name != "" else "I'll have a think")
	main.open_dialog(who, ["I do the names! It's bad luck, a boat with no name. It's worse luck with a bad one. I've a list." if boat_name == "" else "How's the %s? Has it stayed on? I used the good paint. Do you want it changing?" % boat_name], rows, func(c: int):
		if c >= NAMES.size():
			if boat_name != "":
				boat_name = ""
				paint_name()
			return
		boat_name = NAMES[c]
		paint_name()
		main.play_sfx("chime")
		if gifts.has("shack"):
			main.save_game()
			main.hud.show_message("\"%s\". Bodge goes off to paint it, with his tongue out." % boat_name, 2.6)
			return
		main.open_dialog.call_deferred(who, ["\"%s.\" That's good. That's REALLY good. I'll put it on the back, where people'll see it when you're leaving." % boat_name, "I made you half of her, and all. For your wall. I'd have done the whole boat, but then it'd fall off the wall."], [], func(_c): give("shack")))


func paint_name() -> void:
	## On the stern, where people see it when you're leaving.
	for l in plate:
		if is_instance_valid(l):
			l.queue_free()
	plate = []
	if boat_name == "" or main.boat == null:
		return
	# There's a rudder in the way, so it goes round it: as near half each side as the words'll let you.
	var words := boat_name.split(" ")
	var cut := 1
	for k in range(1, words.size()):
		var here := absi(" ".join(words.slice(0, k)).length() - " ".join(words.slice(k)).length())
		if here < absi(" ".join(words.slice(0, cut)).length() - " ".join(words.slice(cut)).length()):
			cut = k
	var halves := [" ".join(words.slice(0, cut)), " ".join(words.slice(cut))] if words.size() > 1 else ["", boat_name]
	var font := preload("res://fonts/PirataOne-Regular.ttf")
	var wide := 1.0
	for h in halves:
		wide = maxf(wide, font.get_string_size(h, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x)
	for k in 2:
		if halves[k] == "":
			continue
		var l := Label3D.new()
		l.text = halves[k]
		l.font = font
		l.font_size = 72
		l.pixel_size = minf(0.0034, NAME_ROOM / wide)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if k == 0 else HORIZONTAL_ALIGNMENT_LEFT
		l.modulate = Color(0.98, 0.84, 0.50)
		l.outline_size = 10
		l.outline_modulate = Color(0.16, 0.09, 0.06)
		l.double_sided = false
		l.position = NAME_AT + Vector3(-0.12 if k == 0 else 0.12, 0, 0)
		main.boat.visual.add_child(l)
		plate.append(l)


const NAME_ROOM := 0.60
const NAME_AT := Vector3(0, 0.66, 2.895)


# ---------------------------------------------------------------- yours

func _own() -> void:
	var c := style("cloth")
	var cloth := {2: c[1], 3: c[2], 9: (c[1] as Color).darkened(0.35)}
	r.hearth(3, -0.9)
	r.stand("rm_armchair", Vector3(-2.35, 0, 2.05), PI * 0.28, Vector3(0.8, 0.9, 0.7), 1.05, {2: c[1], 3: c[2]})
	r.put("rm_rug", Vector3(-2.2, 0, 0.75), PI * 0.5, 1.0, cloth)
	r.against(2, "rm_bed", -3.15, Vector3(1.2, 0.72, 2.15), cloth)
	r.against(2, "rm_wardrobe", -1.35, Vector3(1.38, 2.05, 0.68))
	r.against(2, "rm_range", 3.2, Vector3(1.16, 0.95, 0.66))
	r.against(2, "rm_dresser", 1.25, Vector3(1.46, 1.0, 0.55))
	r.stand("rm_table", Vector3(2.35, 0, 0.6), PI * 0.5, Vector3(1.6, 0.9, 0.85))
	for q in [[Vector3(1.5, 0, 0.75), -PI * 0.5], [Vector3(3.2, 0, 0.45), PI * 0.5]]:
		r.stand("rm_chair", q[0], q[1], Vector3(0.42, 0.9, 0.42))
	r.put("rm_rug2", Vector3(0.2, 0, 1.6), 0.0, 0.66, cloth)
	r.put("rm_boots", Vector3(-0.95, 0, 3.05), 0.2)
	r.hang(1, "rm_shelf", 1.9, 1.7)
	r.lantern(Vector3(2.2, 2.2, 0.5), 0.6)
	r.lantern(Vector3(-1.2, 2.2, -0.6), 0.6)
	r.motes(Vector3(8.0, 2.6, 6.2))
	r.ask(Vector3(-2.45, 0.6, -1.2), 1.35, "E  Bed", _bed)
	r.ask(r.on(2, -1.35, 0.9, 1.0), 0.95, "E  Open the wardrobe", func(): main.Wardrobe.open(main))
	r.ask(r.on(2, 3.2, 0.9, 1.0), 1.0, "E  Cook something", func(): main.galley.look())
	r.ask(Vector3(-2.2, 0.6, 1.75), 0.95, "E  Sit by the fire", func(): r.settle(Vector3(-2.38, 0.10, 2.02), PI * 0.28))
	r.ask(Vector3(0.2, 0.6, 1.5), 0.8, "E  Do the place up", _paint_up)
	_picture_box(Vector3(3.85, 0, -1.55), PI * 0.5)
	_shelve()
	if gifts.size() >= 5:
		r.cling(pet("cat", Vector3(-3.0, 0.68, -1.45), 0.9, true, {}, 1.1).n, 2)
		r.ask(Vector3(-2.75, 0.8, -1.7), 0.75, "E  Pat the cat", func():
			nosed("own:cat")
			main.sounds.at("purr", main.player.global_position, 0.0)
			main.hud.show_message(["There's a cat. It came with the presents. It isn't one of the presents.", "It's on your side of the bed. It's on all the sides of the bed.", "It says its name's Rent."][_next("cat", 3)], 2.8))
	if main.crumb.with:
		pet("goat", Vector3(-1.75, 0.02, -0.15), 1.9, true, {}, 0.72)
	if gifts.size() >= PLACES and not partied:
		_party()


func _picture_box(at: Vector3, yaw: float) -> void:
	## Put your eye to it and turn the handle. It's got everything in it that's happened to you.
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	r.room.add_child(n)
	var red := Color(0.52, 0.14, 0.13)
	var gold := Color(0.92, 0.70, 0.32)
	for q in [[Vector3(0.62, 0.14, 0.56), Vector3(0, 0.07, 0), red.darkened(0.3)], [Vector3(0.52, 0.92, 0.46), Vector3(0, 0.60, 0), red], [Vector3(0.62, 0.08, 0.56), Vector3(0, 1.09, 0), red.darkened(0.3)], [Vector3(0.44, 0.40, 0.40), Vector3(0, 1.32, 0.02), red]]:
		Toon.add(n, Toon.box(q[0]), q[2], q[1]).material_override = Toon.mat_surface(q[2], 4)
	for q in [[Vector3(0.53, 0.03, 0.47), Vector3(0, 0.98, 0)], [Vector3(0.53, 0.03, 0.47), Vector3(0, 0.22, 0)], [Vector3(0.46, 0.03, 0.42), Vector3(0, 1.51, 0.02)]]:
		Toon.add(n, Toon.box(q[0]), gold, q[1])
	for x in [-0.075, 0.075]:
		Toon.add(n, Toon.cyl(0.055, 0.045, 0.13, 14), gold, Vector3(x, 1.38, -0.24), Vector3(90, 0, 0))
		Toon.add(n, Toon.cyl(0.036, 0.036, 0.012, 12), Color.WHITE, Vector3(x, 1.38, -0.302), Vector3(90, 0, 0)).material_override = Toon.unshaded(Color(1.0, 0.86, 0.52))
	Toon.add(n, Toon.cyl(0.018, 0.018, 0.20, 7), Color(0.25, 0.24, 0.28), Vector3(0.34, 0.80, 0), Vector3(0, 0, 90))
	Toon.add(n, Toon.cyl(0.018, 0.018, 0.24, 7), Color(0.25, 0.24, 0.28), Vector3(0.43, 0.90, 0))
	Toon.add(n, Toon.sphere(0.042, 10, 6), gold, Vector3(0.43, 1.02, 0))
	r.writing(n, "WHAT THE\nGULL SAW", Vector3(0, 0.62, -0.236), gold, 76)
	r.block(at + Vector3(0, 0.75, 0), Vector3(0.62, 1.5, 0.56), yaw)
	r.ask(at + Basis(Vector3.UP, yaw) * Vector3(0, 0.3, -0.75), 0.85, "E  Look in the picture box", func(): _pictures(0))


const PER_PAGE := 8

func _pictures(page: int) -> void:
	nosed(r.inside + ":pictures")
	var reels: RefCounted = main.scenes.reels
	var ids: Array = reels.seen()
	var lands: Array = reels.landings()
	if ids.is_empty() and lands.is_empty():
		main.open_dialog("What the Gull Saw", ["You put your eye to it and turn the handle. It's a picture of a small boat, at the end of a dock, on a nice morning.", "There's a lot of room left on the roll."])
		return
	var rows: Array = []
	var does: Array = []
	for id in ids.slice(page * PER_PAGE, (page + 1) * PER_PAGE):
		rows.append(reels.TITLES[id])
		does.append(_replay.bind(id))
	if ids.size() > (page + 1) * PER_PAGE:
		rows.append("Turn the handle  (%d more)" % (ids.size() - (page + 1) * PER_PAGE))
		does.append(_pictures.bind(page + 1))
	elif page > 0:
		rows.append("Back to the beginning")
		does.append(_pictures.bind(0))
	if not lands.is_empty() and page == 0:
		rows.append("Coming ashore...")
		does.append(_landings.bind(0))
	rows.append("Stop looking")
	main.open_dialog("What the Gull Saw", ["You put your eye to it and turn the handle. It's all in here. You'd forgotten your hair did that."], rows, func(c: int):
		if c >= 0 and c < does.size():
			does[c].call_deferred())


func _landings(page: int) -> void:
	var lands: Array = main.scenes.reels.landings()
	var rows: Array = []
	var does: Array = []
	for isl in lands.slice(page * PER_PAGE, (page + 1) * PER_PAGE):
		rows.append(isl.name)
		does.append(_replay.bind(isl))
	if lands.size() > (page + 1) * PER_PAGE:
		rows.append("Turn the handle  (%d more)" % (lands.size() - (page + 1) * PER_PAGE))
		does.append(_landings.bind(page + 1))
	rows.append("Stop looking")
	main.open_dialog("What the Gull Saw", ["Every place you ever stepped off a boat at, from slightly above."], rows, func(c: int):
		if c >= 0 and c < does.size():
			does[c].call_deferred())


func _replay(what: Variant) -> void:
	## Out of the house, round the Isles, and back to where you were stood.
	var house: String = r.inside
	var at: Vector3 = main.player.global_position - r.ORIGIN
	var facing: Vector3 = main.player.facing
	var door: Dictionary = r.out
	main.renown.count("encores")
	r.leave()
	main.scenes.encore = func():
		if door.has("at"):
			r.out = door
		r.enter(house)
		main.player.global_position = r.ORIGIN + at
		main.player.facing = facing
		main.cam_rig.snap()
	if what is Dictionary:
		main.scenes.landing(what)
	else:
		main.scenes.show_(what)


func _shelve() -> void:
	## Everything anybody's given you, and where you put it.
	var spots := {"brine": [r.on(3, -0.9, 1.56, 0.33), -PI * 0.5, 1.15, 3], "goats": [Vector3(-3.55, 0.0, 2.55), 0.6, 1.1, -1], "hall": [r.on(3, -1.6, 1.56, 0.33), -PI * 0.5, 0.95, 3],
		"pub": [Vector3(2.45, 0.87, 0.20), 0.4, 1.05, -1], "granny": [Vector3(2.35, 0.87, 0.85), PI * 0.6, 1.0, -1], "zuzu": [r.on(3, -0.25, 1.56, 0.33), 0.0, 1.0, 3], "cellar": [r.on(2, -1.35, 2.06, 0.32), PI, 1.0, 2]}
	for id in gifts:
		var g: Dictionary = GIFTS[id]
		var at := Vector3.ZERO
		match str(id):
			"twins":
				r.hang(1, "rm_frame", -1.75, 1.75, {}, 1.15)
				_portrait(1, -1.75, 1.75, 1.15)
				at = r.on(1, -1.75, 1.0, 0.6)
			"shack":
				_half(0, 1.55, 2.0, Color(0.20, 0.42, 0.52))
				at = r.on(0, 1.55, 1.0, 0.6)
				if boat_name != "":
					r.writing(r.walls[0].n, boat_name, Vector3(-1.55, 1.72, -0.05), Color(0.94, 0.78, 0.44), 56)
			"light":
				r.cling(r.put("rm_lantern", r.on(1, 0.75, 2.45, 0.35), 0.4, 1.15), 1)
				r.light(r.on(1, 0.75, 2.0, 0.5), Color(1.0, 0.82, 0.50), 0.35, 1.0, 5.5)
				at = r.on(1, 0.75, 1.0, 0.7)
			"mill":
				r.cling(r.put(g.model, r.on(2, 1.75, 0.935, 0.22), PI, 1.0), 2)
				at = r.on(2, 1.45, 1.0, 0.85)
			"fitch":
				var p: Vector3 = r.on(0, -1.55, 0.0, 0.40)
				Toon.add(r.room, Toon.cyl(0.20, 0.24, 0.90, 12), Color(0.46, 0.32, 0.22), p + Vector3(0, 0.45, 0)).material_override = Toon.mat_surface(Color(0.46, 0.32, 0.22), 4)
				r.drum(p, 0.26, 1.0)
				var k := int(st.get("bust", 1))
				var b: MeshInstance3D = r.put(g.model, p + Vector3(0, 0.9, 0), 0.0, 1.2)
				b.scale = Vector3([0.78, 1.0, 1.32][k], [1.25, 1.0, 0.80][k], 1.0) * 1.2
				at = p + Vector3(0, 0.8, -0.6)
			"morel":
				var p: Vector3 = r.on(2, -2.28, 0.0, 0.35)
				r.stand("rm_stool", p, 0.0, Vector3(0.4, 0.5, 0.4))
				r.put(g.model, p + Vector3(0, 0.51, 0), 0.2, 1.2, {13: Color(0.55, 0.95, 1.0, 1.7)})
				r.light(p + Vector3(0, 0.95, 0.1), Color(0.55, 0.92, 1.0), 0.35, 0.8, 3.6)
				at = p + Vector3(0, 0.6, 0.6)
			"winnie":
				r.hang(2, g.model, 3.2, 2.05)
				at = r.on(2, 2.55, 1.0, 0.75)
			"ragna":
				r.hang(1, g.model, -2.85, 2.35, {}, 1.2)
				at = r.on(1, -2.75, 1.0, 0.7)
			"flo":
				r.hang(2, g.model, 0.02, 1.75, {}, 1.0)
				var pic := Node3D.new()
				pic.position = Vector3(-0.02, 1.75, -0.016)
				r.walls[2].n.add_child(pic)
				for q in [[Vector3(0.50, 0.20, 0.004), Vector3(0, 0.09, 0), Color(0.62, 0.82, 0.94)], [Vector3(0.50, 0.19, 0.004), Vector3(0, -0.10, 0), Color(0.18, 0.44, 0.58)], [Vector3(0.10, 0.03, 0.006), Vector3(0.12, 0.0, 0), Color(0.50, 0.34, 0.22)], [Vector3(0.05, 0.10, 0.006), Vector3(0.12, 0.07, 0), Color(0.95, 0.92, 0.84)], [Vector3(0.09, 0.06, 0.006), Vector3(-0.09, -0.08, 0), Color(0.36, 0.25, 0.17)]]:
					Toon.add(pic, Toon.box(q[0]), q[2], q[1]).material_override = Toon.unshaded(q[2])
				at = r.on(2, 0.02, 1.0, 0.7)
			"joan":
				isle(g.model, Vector3(3.65, 0, 2.85), 0.6, 1.0, {13: Color(0.76, 0.62, 0.42), 3: Color(0.76, 0.62, 0.42), 0: Color(0.76, 0.62, 0.42)})
				at = Vector3(3.35, 0.6, 2.5)
			_:
				var q: Array = spots[id]
				var it: MeshInstance3D = r.put(g.model, q[0], q[1], q[2])
				if q[3] >= 0:
					r.cling(it, q[3])
				at = q[0] * Vector3(1, 0, 1) + Vector3(0, 0.9, 0)
				at += (Vector3.ZERO - at * Vector3(1, 0, 1)).normalized() * 0.65
		r.look("gift_" + str(id), at, 0.62, "Look at: " + str(g.name), [str(g.say)])


func _portrait(wall: int, x: float, y: float, s: float) -> void:
	## By Hamish Muckle, aged five and three quarters.
	var n := Node3D.new()
	n.position = Vector3(-x, y, -0.014)
	n.scale = Vector3.ONE * s
	r.walls[wall].n.add_child(n)
	var dab := func(size: Vector2, at: Vector2, c: Color, tilt := 0.0, round_ := false) -> void:
		var m := Toon.add(n, Toon.cyl(0.5, 0.5, 0.004, 14) if round_ else Toon.box(Vector3(1, 1, 0.004)), c, Vector3(-at.x, at.y, -0.004 - 0.0012 * n.get_child_count()), Vector3(90 if round_ else 0, 0, tilt))
		m.scale = Vector3(size.x, 1.0 if round_ else size.y, size.y if round_ else 1.0)
		m.material_override = Toon.unshaded(c)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dab.call(Vector2(0.58, 0.44), Vector2.ZERO, Color(0.93, 0.89, 0.78))
	dab.call(Vector2(0.58, 0.13), Vector2(0, -0.155), Color(0.36, 0.62, 0.76))
	dab.call(Vector2(0.16, 0.22), Vector2(0.20, -0.05), Color(0.36, 0.62, 0.76), 24.0, true)
	dab.call(Vector2(0.13, 0.13), Vector2(-0.05, 0.10), Color(0.92, 0.70, 0.56), 0.0, true)
	dab.call(Vector2(0.17, 0.045), Vector2(-0.05, 0.165), Color(0.30, 0.20, 0.14), 5.0)
	dab.call(Vector2(0.12, 0.16), Vector2(-0.06, -0.03), Color(0.14, 0.38, 0.46))
	dab.call(Vector2(0.030, 0.12), Vector2(-0.09, -0.15), Color(0.26, 0.20, 0.18), 8.0)
	dab.call(Vector2(0.030, 0.12), Vector2(-0.03, -0.15), Color(0.26, 0.20, 0.18), -8.0)
	dab.call(Vector2(0.24, 0.022), Vector2(0.08, 0.03), Color(0.50, 0.52, 0.58), 32.0)
	dab.call(Vector2(0.20, 0.022), Vector2(-0.19, 0.02), Color(0.50, 0.52, 0.58), -40.0)
	dab.call(Vector2(0.018, 0.018), Vector2(-0.075, 0.11), Color(0.10, 0.10, 0.12), 0.0, true)
	dab.call(Vector2(0.026, 0.026), Vector2(-0.025, 0.105), Color(0.10, 0.10, 0.12), 0.0, true)
	dab.call(Vector2(0.060, 0.012), Vector2(-0.05, 0.065), Color(0.70, 0.20, 0.18), 6.0)
	dab.call(Vector2(0.10, 0.10), Vector2(-0.23, 0.16), Color(0.98, 0.80, 0.28), 0.0, true)


func _bed() -> void:
	main.homestead._sleep()


func _paint_up(row := 0) -> void:
	var rows: Array = []
	for w in [["walls", "Walls"], ["floor", "Floor"], ["cloth", "Curtains, quilt and rugs"]]:
		var now := int(st.get(w[0], 0))
		var next := (now + 1) % (COATS[w[0]] as Array).size()
		rows.append({"text": "%s: %s" % [w[1], COATS[w[0]][next][0]], "extra": "now %s" % COATS[w[0]][now][0], "price": PAINTS, "note": "", "can": main.glass >= PAINTS})
	rows.append("It's fine as it is")
	main.open_dialog("Doing the Place Up", ["You stand in the middle of the room with your head on one side. That's most of decorating."], rows, func(c: int):
		if c >= 3 or main.glass < PAINTS:
			main.save_game()
			return
		var what: String = ["walls", "floor", "cloth"][c]
		main.glass -= PAINTS
		st[what] = (int(st.get(what, 0)) + 1) % (COATS[what] as Array).size()
		main.play_sfx("splash")
		r.redo()
		_paint_up.call_deferred(c))
	main.hud.dialog_choice = row


# ---------------------------------------------------------------- the party

func _party() -> void:
	r.beds["bed_pub"] = 0.8
	bits["party"] = true
	bits["bang"] = 1.5
	var who := [
		["wren", "Old Mrs Brine", Vector3(-2.35, 0.10, 2.02), PI * 0.28, "knit", {1: Color(0.95, 0.94, 0.92), 2: Color(0.24, 0.32, 0.46), 12: Color(0.60, 0.24, 0.26), 9: Color(0.90, 0.82, 0.62)}, 0.96, "He's OUTSIDE, love. He's come on a boat. He's lying down on your jetty. I'm that proud."],
		["ollie", "Hobb the Baker", Vector3(1.35, 0, -0.75), PI * 0.8, "wave", {0: Color(0.88, 0.66, 0.54), 1: Color(0.78, 0.76, 0.74), 2: Color(0.92, 0.89, 0.82), 12: Color(0.78, 0.76, 0.74)}, 1.02, "I've brought buns. They've all got your name on. I ran out of raisins at the fourth one, so then I just did an X."],
		["tamsin", "Nan Tucket", Vector3(3.35, 0, -1.6), PI, "stir", {0: Color(0.86, 0.64, 0.52), 1: Color(0.62, 0.24, 0.14), 12: Color(0.24, 0.44, 0.40), 2: Color(0.42, 0.26, 0.40), 5: Color(0.42, 0.26, 0.40), 13: Color(0.90, 0.86, 0.76)}, 1.02, "I've put the brown one in your kettle. Don't make tea in it. Or do."],
		["pell", "Fingers", Vector3(1.5, 0.06, 0.75), -PI * 0.5, "play", {0: Color(0.62, 0.42, 0.30), 1: Color(0.16, 0.12, 0.12), 12: Color(0.16, 0.12, 0.12), 2: Color(0.68, 0.30, 0.18), 9: Color(0.92, 0.72, 0.30)}, 0.96, "This is the fourth one. The one from before the fire. I thought, well. It's a housewarming."],
		["loft", "Mr Loft, retired", Vector3(0.1, 0, 0.2), PI * 0.9, "idle", {}, 1.04, "\"I came in the front door. There was a STEP. I said good evening to it and I just... went up it.\""],
		["halla", "Big Inga", Vector3(-0.75, 0, 1.0), -PI * 0.6, "dance", {0: Color(0.92, 0.72, 0.60), 1: Color(0.72, 0.34, 0.16), 2: Color(0.46, 0.22, 0.20), 12: Color(0.72, 0.34, 0.16)}, 1.06, "Your table's too thin. I leaned on it. It's in two pieces under the cloth. Don't look."],
		["wren", "Auntie Blewit", Vector3(-0.4, 0, -1.4), PI, "dance", {0: Color(0.80, 0.60, 0.50), 1: Color(0.62, 0.54, 0.72), 2: Color(0.42, 0.30, 0.46), 12: Color(0.50, 0.62, 0.44), 9: Color(0.90, 0.80, 0.56)}, 0.94, "It's a very dry house. I'd let a bit of damp in, if I were you. For the company."],
		["ollie", "Wee Hamish", Vector3(0.75, 0, 1.9), PI, "dance", {0: Color(0.94, 0.74, 0.62), 1: Color(0.80, 0.42, 0.16), 12: Color(0.80, 0.42, 0.16), 2: Color(0.44, 0.60, 0.30)}, 0.56, "You put my picture UP. You put it up on the WALL."],
	]
	for q in who:
		r.person({"person": q[0], "name": q[1], "at": q[2], "yaw": q[3], "act": q[4], "look": q[5], "size": q[6], "says": [q[7]], "thin": true, "near": 1.2})
	r.put("rm_squeeze", Vector3(1.86, 0.86, 0.75), 0.0, 1.05).rotation.y = PI * 0.5
	for q in [Vector3(2.2, 0.87, 0.5), Vector3(2.45, 0.87, 1.15)]:
		r.put("rm_mugs", q, q.x)
	r.put("rm_buns", Vector3(2.3, 0.87, 0.85), PI * 0.5, 0.8, {0: Color(0.84, 0.56, 0.27)})
	# Bunting. There's always bunting.
	for k in 26:
		var u := k / 25.0
		var p := Vector3(lerpf(-4.1, 4.1, u), 2.72 - 0.42 * absf(sin(u * PI * 3.0)), 0.9)
		var f := Toon.add(r.room, Toon.cyl(0.0, 0.10, 0.22, 3), [Color(0.80, 0.22, 0.20), Color(0.94, 0.78, 0.30), Color(0.22, 0.48, 0.56), Color(0.94, 0.91, 0.82)][k % 4], p, Vector3(180, 0, 0), Vector3(1, 1, 0.2))
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _live_own(_lp: Vector3, delta: float) -> void:
	if not bits.has("party"):
		return
	bits.bang -= delta
	if bits.bang <= 0.0 and main.state == "play":
		bits.bang = randf_range(3.0, 6.0)
		main.play_sfx("pop")
		main.spawn_burst(r.ORIGIN + Vector3(randf_range(-3, 3), 2.2, randf_range(-2, 2.5)), Color.from_hsv(randf(), 0.55, 1.0), 24, 0.10)
		if not bits.has("said"):
			bits["said"] = true
			if main.scenes.wanted() and main.might.told("scene_party"):
				main.scenes.show_("party")
				return
			main.play_sfx("cheer")
			main.open_dialog("Everybody", ["SURPRISE!", "\"It's not a surprise, it's a housewarming.\"\n\"It's THEIR house, and we're in it, and they weren't. That's a surprise.\"", "(They've brought a hat. It's paper. You're made to put it on. You find you don't mind.)"], [], func(_c): hat_on())


func hat_on() -> void:
	if partied:
		return
	partied = true
	main.hats_owned.append("Party Hat")
	main.hat = "Party Hat"
	main.apply_hat()
	main.homestead.rested = maxf(main.homestead.rested, 1.0)
	main.player.health = main.player.max_health
	main.renown.review()
	main.play_sfx("win")
	main.hud.toast("Party Hat. And a night in your own bed does you twice as long, now it's a home.", "quest", 9.0)
	main.save_game()


# ---------------------------------------------------------------- remembering

func pack() -> Dictionary:
	return {"been": been, "gifts": gifts, "poked": poked, "st": st, "boat": boat_name, "partied": partied}


func unpack(d: Dictionary) -> void:
	been = Array(d.get("been", []))
	gifts = Array(d.get("gifts", [])).filter(func(id): return GIFTS.has(id))
	poked = Array(d.get("poked", []))
	st = d.get("st", {}) if typeof(d.get("st", {})) == TYPE_DICTIONARY else {}
	boat_name = str(d.get("boat", ""))
	partied = bool(d.get("partied", false))
	paint_name()
