extends "res://scripts/work.gd"
## The Long Look. Point it at an isle and it tells you how things stand there. Point it past the last
## isle and there are eight things out there that aren't on any chart. Nobody's ever been to look.

const EYE := Vector3(0, 7.5, 0)
const NEAR_ISLE := 0.050       # radians
const NEAR_ODD := 0.030
const EACH := 30
# id, bearing (from Lenswick) and how far, what's said.
const ODD := [
	["cow", 2.30, 430.0, "A cow, on a raft. She's got a hat on. She's not lost. You can tell by the hat."],
	["tea", 0.35, 460.0, "Two people having tea, at a table, in the middle of the sea. One of them's looking at you. He raises his cup."],
	["door", 1.50, 480.0, "A front door, stood up in the water. There's a light on behind it."],
	["scope", 3.02, 440.0, "Another telescope. It's looking at you. You both wave."],
	["head", -0.45, 470.0, "A very large stone head, up to its chin. It looks as if it's just remembered something."],
	["bath", 0.95, 420.0, "A bathtub with a sail. It's going quite fast. It's overtaking a gull."],
	["whale", 1.95, 500.0, "A whale with a small lighthouse on. The light's going round. The whale's asleep."],
	["you", 2.68, 520.0, "Somebody on a very small island, looking through a telescope the other way. They've got your coat on."],
]

var looking := false
var yaw := 0.0
var pitch := 0.0
var odd := {}                  # id: node
var on_isle := ""
var gaze := 0.0
var at_odd := ""
var t := 0.0
var fov := 13.0


func build() -> void:
	piece("wk_scope", Vector3.ZERO, PI, 1.0, {3: Color(0.44, 0.30, 0.20)})
	round_(0.7, 2.4, Vector3(0, 1.2, 0))
	round_(0.3, 1.0, Vector3(0, 0.5, -3.05))
	who("ines", "lookout", Vector3(1.3, 0, -2.2), PI + 0.3)
	label("THE LONG LOOK", Vector3(1.55, 0.95, -1.0), 0.0045, PARCH)
	Toon.add(self, Toon.box(Vector3(1.1, 0.40, 0.05)), DARK, Vector3(1.55, 0.95, -0.96))
	Toon.add(self, Toon.cyl(0.04, 0.05, 0.9, 6), DARK, Vector3(1.55, 0.42, -0.94))
	spot(Vector3(0, 0.6, -3.5), 1.8, "E  Have a look", look)


func seen() -> Array:
	return works.note(id).get("seen", [])


func look() -> void:
	works.begin(self, "sat")
	looking = true
	t = 0.0
	gaze = 0.0
	var p: CharacterBody3D = main.player
	p.global_position = to_global(Vector3(0, 0.62, -3.05))
	p.facing = global_transform.basis * Vector3(0, 0, 1)
	yaw = rotation.y + PI
	pitch = -0.02
	fov = 13.0
	main.cam_rig.yaw = yaw
	main.cam_rig.pitch = pitch
	main.cam_rig.zoom = 1.0
	_set_out()
	main.play_sfx("tick")


func _set_out() -> void:
	## Only there while somebody's looking. It'd explain a lot.
	for q in ODD:
		var n := Node3D.new()
		main.add_child(n)
		n.global_position = Vector3(global_position.x, 0, global_position.z) + Vector3(-sin(q[1]), 0, -cos(q[1])) * float(q[2])
		n.rotation.y = q[1]
		odd[q[0]] = n
		call("_odd_" + q[0], n)


func _odd_cow(n: Node3D) -> void:
	piece("wk_raft", Vector3.ZERO, 0.4, 1.0, {}, n)
	var c := Beasts.make(n, "cow")
	c.position.y = 0.48
	c.rotation.y = 1.9
	c.scale = Vector3.ONE * 1.3
	var hat: MeshInstance3D = preload("res://scripts/gear.gd").make(n, "hat_straw")
	hat.scale = Vector3.ONE * 1.4
	hat.position = Vector3(-1.05, 1.45, 0.5)


func _odd_tea(n: Node3D) -> void:
	piece("wk_raft", Vector3.ZERO, 0.0, 1.2, {}, n)
	piece("pl_table", Vector3(0, 0.5, 0), PI * 0.5, 0.9, {}, n)
	Fighter.crew(n, "quill", "drink", Vector3(-1.3, 0.55, 0.0), -PI * 0.5, 1.0)
	Fighter.crew(n, "wren", "wave", Vector3(1.3, 0.55, 0.0), PI * 0.8, 1.0)


func _odd_door(n: Node3D) -> void:
	for q in [["arch_door", Color(0.62, 0.20, 0.18)], ["arch_straps", Color(0.2, 0.2, 0.22)], ["arch_frame", Color(0.92, 0.86, 0.72)]]:
		var d := Toon.add(n, Toon.model(q[0]), q[1], Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 1.6)
		d.rotation.y = 0.0
	var l := Toon.add(n, Toon.sphere(0.4, 10, 6), Color(1.0, 0.8, 0.4), Vector3(1.6, 2.4, 0.4))
	l.material_override = Toon.unshaded(Color(1.0, 0.84, 0.46))


func _odd_scope(n: Node3D) -> void:
	piece("wk_raft", Vector3.ZERO, 0.0, 1.0, {}, n)
	piece("wk_scope", Vector3(0, 0.45, 0), PI, 0.8, {}, n)
	Fighter.crew(n, "ines", "wave", Vector3(1.2, 0.5, 0.6), PI, 1.0)


func _odd_head(n: Node3D) -> void:
	piece("fallen_head", Vector3(0, -2.4, 0), PI * 0.9, 3.2, {}, n)


func _odd_bath(n: Node3D) -> void:
	var tub := Toon.add(n, Toon.sphere(1.0, 20, 12), Color(0.95, 0.94, 0.90), Vector3(0, 0.45, 0), Vector3.ZERO, Vector3(1.0, 0.75, 1.9))
	tub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Toon.add(n, Toon.cyl(0.05, 0.06, 3.4, 7), DARK, Vector3(0, 2.2, 0))
	Toon.flag(n, Vector2(2.0, 2.0), Color(0.93, 0.62, 0.70), Vector3(0, 2.6, 0), 70.0)
	Fighter.crew(n, "pell", "wave", Vector3(0, 0.35, 0.7), 1.2, 1.0)


func _odd_whale(n: Node3D) -> void:
	var w := Beasts.piece(n, "whale", {}, Vector3(0, -0.6, 0))
	w.rotation.y = 1.4
	w.scale = Vector3.ONE * 1.6
	Toon.add(n, Toon.cyl(0.55, 0.75, 3.2, 14), Color(0.94, 0.92, 0.88), Vector3(0, 3.0, 0))
	for k in 2:
		Toon.add(n, Toon.cyl(0.66 - 0.06 * k, 0.70 - 0.06 * k, 0.5, 14), Color(0.78, 0.22, 0.18), Vector3(0, 2.4 + 1.2 * k, 0))
	var l := Toon.add(n, Toon.sphere(0.42, 12, 8), Color(1.0, 0.86, 0.46), Vector3(0, 4.9, 0))
	l.material_override = Toon.unshaded(Color(1.0, 0.90, 0.56))


func _odd_you(n: Node3D) -> void:
	Toon.add(n, Toon.sphere(3.0, 20, 10), Color(0.90, 0.80, 0.56), Vector3(0, -1.6, 0), Vector3.ZERO, Vector3(1.2, 0.72, 1.2))
	piece("wk_scope", Vector3(0.3, 0.5, 0.3), 0.0, 0.7, {}, n)
	Fighter.crew(n, "hero", "lookout", Vector3(0.0, 0.52, -1.9 * -1.0), 0.0, 1.0)


func play(delta: float) -> void:
	t += delta
	var rig: Node3D = main.cam_rig
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down") + Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	rig.yaw -= stick.x * delta * 0.34
	rig.pitch = clampf(rig.pitch - stick.y * delta * 0.16, -0.22, 0.20)
	yaw = rig.yaw
	pitch = rig.pitch
	rig.zoom = 1.0
	fov = clampf(fov + (3.0 if Input.is_action_pressed("roll") else -1.0) * delta * 6.0, 7.5, 13.0)
	var eye := to_global(EYE)
	var ahead := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	works.view(eye, eye + ahead * 10.0, delta, fov, 0.0)
	main.cam_rig.global_position = main.player.global_position
	for k in odd:
		var o: Node3D = odd[k]
		o.position.y = main.wave_height(o.position.x, o.position.z) * 0.6
	_what(eye, ahead, delta)
	if t > 0.4 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")):
		stop()
		works.finish(to_global(Vector3(0, 0.3, -4.0)), rotation.y + PI)
		main.save_game()


func _what(eye: Vector3, ahead: Vector3, delta: float) -> void:
	on_isle = ""
	var low := NEAR_ISLE
	for n in main.lease.sites:
		if n == spec.isle:
			continue
		var isl: Dictionary = main.lease._isle(n)
		var a: float = ahead.angle_to((isl.pos + Vector3.UP * 3.0 - eye).normalized())
		if a < low:
			low = a
			on_isle = n
	var was := at_odd
	at_odd = ""
	for q in ODD:
		var to: Vector3 = (odd[q[0]] as Node3D).global_position + Vector3.UP * 1.5 - eye
		if ahead.angle_to(to.normalized()) < NEAR_ODD:
			at_odd = q[0]
	gaze = gaze + delta if at_odd != "" and at_odd == was else 0.0
	if at_odd != "" and gaze > 0.7 and not seen().has(at_odd):
		var all: Array = seen().duplicate()
		all.append(at_odd)
		works.note(id)["seen"] = all
		main.glass += EACH
		main.play_sfx("chime")
		main.hud.toast("Things that aren't on the chart: %d of %d.  +%d doubloons" % [all.size(), ODD.size(), EACH], "quest", 5.0)
		if all.size() == ODD.size():
			main.might.earn(6, "eight things that aren't there")
			works.best[id] = 3
			main.play_sfx("win")


func about(n: String) -> Array:
	## How things stand there: two lines of it.
	var l: Node = main.lease
	var first := ""
	if l.ours(n):
		first = "Its own again.  Your guns: %d." % int(l.guns.get(n, 0))
		for q in l.squads:
			if q.to == n:
				first = "There are red sails making for it."
	else:
		var r: Array = l.roster(n)
		first = "%d of them, danger %d.  %d in 10 are with you." % [r[0] + r[1] + (1 if r[2] else 0), l.danger(n), int(l.with_you(n) / 10.0)]
	var w: Dictionary = works.of_isle(n)
	var second := ""
	if not w.is_empty() and l.ours(n):
		second = w.name + ("." if works.has(w.id) else ": they'd like %s." % w.short)
	var ch := 0
	for c in get_tree().get_nodes_in_group("chests"):
		var isl: Dictionary = l._isle(n)
		if c.get("opened") != true and Vector2(c.global_position.x - isl.pos.x, c.global_position.z - isl.pos.z).length() < Land.reach(isl, c.global_position) + 12.0 and absf(c.global_position.y) < 80.0:
			ch += 1
	if ch > 0:
		second += ("  " if second != "" else "") + "%d chest%s nobody's opened." % [ch, "" if ch == 1 else "s"]
	return [first, second]


func stop() -> void:
	looking = false
	main.cam_rig.zoom = 0.0
	main.cam_rig.pitch = -0.30
	for k in odd:
		if is_instance_valid(odd[k]):
			odd[k].queue_free()
	odd = {}


func paint(ci: Control) -> void:
	says(ci, "WASD  Point it      Shift  Wider      E  Done", 60.0)
	var words: Array = []
	if at_odd != "" and seen().has(at_odd):
		for q in ODD:
			if q[0] == at_odd:
				words = [q[3]]
	elif on_isle != "":
		words = [on_isle] + about(on_isle)
	var y := ci.size.y - 206.0
	for i in words.size():
		if words[i] == "":
			continue
		var big := 26 if i == 0 and words.size() > 1 else 20
		var w := Kit.width(words[i], big)
		Kit.strip(ci, Rect2((ci.size.x - w) * 0.5 - 50, y - 24, w + 100, 34))
		Kit.text(ci, Vector2(0, y), words[i], big, PARCH if i > 0 else Kit.GOLD, HORIZONTAL_ALIGNMENT_CENTER, ci.size.x)
		y += 36.0


func line() -> String:
	return "Not on the chart: %d of %d" % [seen().size(), ODD.size()]
