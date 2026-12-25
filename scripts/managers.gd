extends Node3D
## The Regional Offices. As the isles go, Head Office sends somebody to see about it: they moor half an
## acre of decking in the middle of the sea, put a desk on it, and wait. While one's open every squadron
## comes stronger. You can go aboard and take it up with them.

const Toon = preload("res://scripts/toon.gd")
const Land = preload("res://scripts/land.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const BollardScript = preload("res://scripts/bollard.gd")
const CabinetScript = preload("res://scripts/cabinet.gd")
const OfficeScript = preload("res://scripts/office.gd")
# after: isles abroad you need; near: roughly where; does: whatever you get.
const LIST := [
	{"id": "stoutly", "name": "Mr Stoutly", "post": "Regional Manager (South)", "after": 3, "near": [70.0, 60.0], "danger": 3, "pays": 200, "iron": 4,
		"letter": "\"Three isles. I leave the room for a MOMENT.\"",
		"says": ["\"Don't get up. I shan't.\"", "\"I've been Regional Manager (South) for nineteen years, and in that time I've not once had to leave this chair. It's got a brake.\""],
		"after_": "\"I'd like it noted that I never stood up.\"", "gift": "His Brake Shoes", "gives": "You've got something to push off. Everybody you shove goes a quarter further."},
	{"id": "twins", "name": "Debit & Credit", "post": "Regional Managers (Accounts)", "after": 5, "near": [-150.0, -5.0], "danger": 4, "pays": 280, "iron": 5,
		"letter": "\"We have been over the figures. We went over them together, from opposite ends.\"",
		"says": ["\"Anything you take from me...\"\n\"...comes to me.\"", "\"It's very simple.\"\n\"It always comes to the same.\"\n\"You can't make it NOT come to the same.\""],
		"after_": "\"We seem to be out.\"\n\"By one.\"\n\"By you.\"", "gift": "The Good Abacus", "gives": "The isles' share of a morning comes to half as much again. Nobody can say why. It's a very good abacus."},
	{"id": "highmark", "name": "Mr Highmark", "post": "Regional Manager (Coastal)", "after": 8, "near": [165.0, 30.0], "danger": 5, "pays": 360, "iron": 6,
		"letter": "\"I can see your house from here. I can see everybody's house from here. That's rather the point of me.\"",
		"says": ["\"Do speak UP. You're a very long way down.\"", "\"I've not been on the ground since I was promoted. One loses the habit of looking at it.\""],
		"after_": "\"Oh. It's quite nice down here.\"", "gift": "His Bootlaces", "gives": "They're six metres long, and they're good ones. All your ropes are six metres longer."},
	{"id": "approval", "name": "Mr Approval", "post": "Regional Manager (North)", "after": 11, "near": [-10.0, -190.0], "danger": 6, "pays": 480, "iron": 8,
		"letter": "\"Your application to have the isles back has been considered. Kindly stand still.\"",
		"says": ["\"NEXT.\"", "\"You'll find it's all in order. I'd stand on the cross, if I were you. No, the other cross. There. That one.\""],
		"after_": "\"...Approved.\"", "gift": "The Little Stamp", "gives": "It says APPROVED. Anything you build on an isle costs a quarter less."},
]

var main: Node
var done: Array = []
var met: Array = []
var offices := {}              # id: the thing itself
var spots := {}
var tick := 0.0


static func info(id: String) -> Dictionary:
	for q in LIST:
		if q.id == id:
			return q
	return {}


func has(id: String) -> bool:
	return done.has(id)


func open_now() -> int:
	## How many are in business.
	return LIST.filter(func(q): return due(q)).size()


func due(q: Dictionary) -> bool:
	return not done.has(q.id) and main.lease.abroad() >= int(q.after) and not main.lease.beaten or met.has(q.id) and not done.has(q.id)


func fighting() -> bool:
	for id in offices:
		if is_instance_valid(offices[id]) and offices[id].on:
			return true
	return false


func spot(q: Dictionary) -> Vector3:
	## Somewhere with nothing within shouting distance, as near as can be to where it's wanted.
	if spots.has(q.id):
		return spots[q.id]
	var want := Vector3(q.near[0], 0, q.near[1])
	var space := get_world_3d().direct_space_state
	var ask := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 24.0
	ask.shape = ball
	ask.collision_mask = 3
	ask.exclude = [main.boat.get_rid(), main.player.get_rid()]
	var best := want
	for k in 500:
		var at := want + Vector3(cos(k * 2.39996), 0, sin(k * 2.39996)) * 3.2 * sqrt(float(k))
		if Land.afloat(at, 24.0).distance_to(at) > 0.6 or at.distance_to(main.lease.DEPOT) < 60.0:
			continue
		ask.transform.origin = at + Vector3.UP * 2.0
		if space.intersect_shape(ask, 1).is_empty():
			best = at
			break
	spots[q.id] = best
	return best


func _process(delta: float) -> void:
	if main.state == "title" or main.boat == null or not main.lease.built:
		return
	tick -= delta
	if tick > 0.0:
		return
	tick = 1.0
	for q in LIST:
		var want: bool = due(q) or done.has(q.id)
		if not want:
			continue
		if not met.has(q.id) and not done.has(q.id):
			if main.state != "play" or main.hud.boss_name != "" or main.sea_fight() or main.works.on() or main.lease.letter_due >= 0:
				continue
			met.append(q.id)
			main.play_sfx("horn")
			spot(q)
			if main.scenes.enabled and (main.player.in_boat or main.player.is_on_floor()):
				main.open_dialog("", ["A gull drops a card on your foot. It's a business card. It's got gold round it, and a tea ring.", "%s\n\n%s, %s.  AT HOME, in the middle of the sea." % [q.letter, q.name, q.post]])
			main.hud.toast("%s, %s, has opened an office. It's on your chart. Every squadron's stronger while it's there." % [q.name, q.post], "c_foe", 10.0)
			main.save_game()
		var at := spot(q)
		var near: float = Vector2(at.x - main.boat.global_position.x, at.z - main.boat.global_position.z).length()
		var there: bool = offices.has(q.id) and is_instance_valid(offices[q.id])
		if near < 260.0 and not there:
			var o := OfficeScript.new()
			o.main = main
			o.managers = self
			o.spec = q
			o.position = at
			main.add_child(o)
			offices[q.id] = o
		elif near > 300.0 and there and not offices[q.id].on:
			offices[q.id].queue_free()
			offices.erase(q.id)


func near_by() -> Node3D:
	## The one you could go aboard, from your boat.
	for id in offices:
		var o: Variant = offices[id]
		if is_instance_valid(o) and Vector2(o.global_position.x - main.boat.global_position.x, o.global_position.z - main.boat.global_position.z).length() < o.HALF + 11.0:
			return o
	return null


func won(id: String) -> void:
	var q := info(id)
	if done.has(id):
		return
	done.append(id)
	main.glass += int(q.pays)
	main.might.earn(int(q.iron), q.name)
	main.renown.count("managers")
	main.play_sfx("win")
	main.hud.show_card(q.gift, q.gives, "+%d doubloons      Regional Managers  %d of %d" % [q.pays, done.size(), LIST.size()])
	main.save_game()


func draw_on_chart(l: Control, to_map: Callable, font: Font) -> void:
	for q in LIST:
		if met.has(q.id) and spots.has(q.id):
			var c: Vector2 = to_map.call(spots[q.id])
			var col := Color(0.16, 0.44, 0.52) if done.has(q.id) else Color(0.72, 0.10, 0.12)
			l.draw_rect(Rect2(c - Vector2(7, 7), Vector2(14, 14)), Color(0.93, 0.87, 0.72))
			l.draw_rect(Rect2(c - Vector2(7, 7), Vector2(14, 14)), col, false, 2.0)
			l.draw_string(font, c + Vector2(-60, 22), q.name if not done.has(q.id) else "An empty office", HORIZONTAL_ALIGNMENT_CENTER, 120, 12, col)


func pack() -> Dictionary:
	return {"done": done, "met": met}


func unpack(d: Dictionary) -> void:
	for k in ["done", "met"]:
		set(k, Array(d.get(k, [])).map(func(v): return str(v)).filter(func(id): return not info(id).is_empty()))
	for id in offices.keys():
		if is_instance_valid(offices[id]):
			offices[id].queue_free()
	offices = {}
