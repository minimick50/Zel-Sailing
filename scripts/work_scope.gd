extends "res://scripts/work.gd"
## The Long Look. Point it at an isle and it tells you how things stand there. Point it past the last
## isle and there are eight things out there that aren't on any chart. Nobody's ever been to look.

const EYE := Vector3(0, 7.5, 0)
const NEAR_ISLE := 0.050       # radians
const NEAR_ODD := 0.030
const EACH := 30
# id, roughly which way (from Lenswick) and how far, how tall, what's said. Which way exactly depends what's in the way.
const ODD := [
	["cow", 2.30, 400.0, 4.6, "A cow, on a raft. She's got a hat on. She's not lost. You can tell by the hat."],
	["tea", 0.35, 430.0, 5.0, "Two people having tea, at a table, in the middle of the sea. One of them's looking at you. He raises his cup."],
	["door", 1.50, 440.0, 6.4, "A front door, stood up in the water. There's a light on behind it."],
	["scope", 3.02, 410.0, 6.0, "Another telescope. It's looking at you. You both wave."],
	["head", -0.45, 440.0, 9.0, "A very large stone head, up to its chin. It looks as if it's just remembered something."],
	["bath", 0.95, 390.0, 6.0, "A bathtub with a sail. It's going quite fast. It's overtaking a gull."],
	["whale", 1.95, 460.0, 10.0, "A whale with a small lighthouse on. The light's going round. The whale's asleep."],
	["you", 2.68, 450.0, 7.0, "Somebody on a very small island, looking through a telescope the other way. They've got your coat on."],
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
var beam: Node3D               # the whale's
var sweep := 0.0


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
	at_odd = ""
	main.cam_rig.yaw = yaw
	main.cam_rig.pitch = pitch
	main.cam_rig.zoom = 1.0
	_set_out()
	main.play_sfx("tick")


func _set_out() -> void:
	## Only there while somebody's looking. It'd explain a lot.
	var ways: Array = []
	for q in ODD:
		var n := Node3D.new()
		main.add_child(n)
		n.global_position = _clear_water(q, ways)
		var off := n.global_position - global_position
		n.rotation.y = atan2(-off.x, -off.z)
		ways.append(n.rotation.y)
		odd[q[0]] = n
		call("_odd_" + q[0], n)
		for g in n.find_children("*", "GeometryInstance3D", true, false):
			g.visibility_range_end = 0.0
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for g in n.find_children("*", "Node3D", true, false):
			if g is Fighter:
				g.watched = true


func _clear_water(q: Array, taken: Array) -> Vector3:
	## As near the bearing it's meant to be on as there's nothing in front of it, and for choice nothing behind it either.
	var here := Vector3(global_position.x, 0, global_position.z)
	var best := here + Vector3(-sin(q[1]), 0, -cos(q[1])) * float(q[2])
	var low := INF
	for k in 143:
		var off := (k + 1) / 2 * 0.044 * (1.0 if k % 2 else -1.0)
		if absf(off) >= low:
			break
		var a: float = q[1] + off
		if taken.any(func(w): return absf(angle_difference(w, a)) < 0.12):
			continue
		for d in [1.0, 0.82, 0.66, 1.2]:
			var at: Vector3 = here + Vector3(-sin(a), 0, -cos(a)) * float(q[2]) * d
			var worse := absf(off) + absf(1.0 - d) * 0.5
			if worse >= low:
				continue
			var how := in_view(at, float(q[3]))
			if how == 0:
				continue
			worse += 0.0 if how == 2 else 0.9
			if worse < low:
				low = worse
				best = at
	return best


func own(way: Vector3) -> float:
	## Nothing on this isle's in the picture. It'd only be a leaf.
	var isl: Dictionary = main.lease._isle(spec.isle)
	var here := to_global(EYE)
	var out := (way * Vector3(1, 0, 1)).normalized()
	for k in 24:
		var d := 40.0 + 5.0 * k
		var at := here + out * d
		if Vector2(at.x - isl.pos.x, at.z - isl.pos.z).length() > Land.reach(isl, at) * 1.06 + 5.0:
			return d
	return 160.0


func in_view(at: Vector3, tall := 5.0) -> int:
	## 2: nothing but sea all round it. 1: there's land behind. 0: you can't see it, or it's ON something.
	var eye := to_global(EYE)
	var to := Vector2(at.x - eye.x, at.z - eye.z)
	var far := to.length()
	var clear := 2
	for isl in main.islands:
		var c := Vector2(isl.pos.x - eye.x, isl.pos.z - eye.z)
		var land: Dictionary = isl.get("land", {})
		var reach: float = maxf(float(isl.r) * 1.5, 0.0 if land.is_empty() else float(Array(land.far).max()) * 1.08) + 9.0
		if c.length() < reach:
			continue      # this one, and it's too near to be in the picture
		if absf(to.angle_to(c)) < atan(reach / c.length()) + tall / far:
			if c.length() - reach < far + 8.0:
				return 0
			clear = 1
	var space := get_world_3d().direct_space_state
	var side := Vector3(to.y, 0, -to.x).normalized() * tall
	for o in [Vector3(0, tall * 0.5, 0), Vector3(0, tall * 0.4, 0) + side, Vector3(0, tall * 0.4, 0) - side]:
		var end: Vector3 = Vector3(at.x, 0, at.z) + o
		var from := eye.lerp(end, clampf(own(end - eye) / far, 0.0, 0.9))
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(from, end, 1 | 2)).is_empty():
			return 0
		if clear == 2 and not space.intersect_ray(PhysicsRayQueryParameters3D.create(end, end + (end - from).normalized() * 260.0, 1 | 2)).is_empty():
			clear = 1
	return clear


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
	piece("tw_head", Vector3(0, -2.2, 0), PI + 0.35, 2.6, {}, n)


func _odd_bath(n: Node3D) -> void:
	var tub := Toon.add(n, _tub(), Color(0.95, 0.94, 0.90), Vector3(0, -0.12, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.75))
	tub.material_override = Toon.mat_double(Color(0.95, 0.94, 0.90))
	for x in [-0.16, 0.16]:
		Toon.add(n, Toon.cyl(0.035, 0.035, 0.34, 8), Color(0.86, 0.66, 0.30), Vector3(x, 1.06, -1.78))
		Toon.add(n, Toon.torus(0.03, 0.09, 12, 6), Color(0.86, 0.66, 0.30), Vector3(x, 1.24, -1.78))
	Toon.add(n, Toon.cyl(0.05, 0.06, 3.4, 7), DARK, Vector3(0, 2.2, 0))
	Toon.flag(n, Vector2(2.0, 2.0), Color(0.93, 0.62, 0.70), Vector3(0, 2.6, 0), 70.0)
	Fighter.crew(n, "pell", "wave", Vector3(0, 0.10, 0.6), 1.2, 1.0)
	var g := gull()
	g.reparent(n) if g.get_parent() != null else n.add_child(g)
	g.position = Vector3(3.4, 1.5, 0.4)
	g.rotation.y = -PI * 0.5
	g.name = "gull"


static func _tub() -> ArrayMesh:
	## A bath, round; it gets pulled out long.
	var side := [[0.0, 0.10], [0.42, 0.10], [0.70, 0.20], [0.86, 0.46], [0.94, 0.80], [1.00, 0.93], [1.07, 0.96], [1.07, 1.03], [1.00, 1.06], [0.92, 1.02], [0.85, 0.80], [0.77, 0.48], [0.62, 0.27], [0.38, 0.19], [0.0, 0.17]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var round_ := 36
	for i in side.size():
		var a: Array = side[maxi(i - 1, 0)]
		var b: Array = side[mini(i + 1, side.size() - 1)]
		var out := Vector2(b[1] - a[1], a[0] - b[0]).normalized()
		for k in round_ + 1:
			var u := TAU * k / round_
			st.set_normal(Vector3(cos(u) * out.x, out.y, sin(u) * out.x))
			st.add_vertex(Vector3(cos(u) * side[i][0], side[i][1], sin(u) * side[i][0]))
	for i in side.size() - 1:
		for k in round_:
			var a := i * (round_ + 1) + k
			for q in [a, a + 1, a + round_ + 1, a + 1, a + round_ + 2, a + round_ + 1]:
				st.add_index(q)
	return st.commit()


func _odd_whale(n: Node3D) -> void:
	var w := Beasts.piece(n, "whale", {}, Vector3(0, 0.35, 0))
	w.rotation.y = 1.4
	w.scale = Vector3.ONE * 3.0
	var tower := Node3D.new()
	tower.position.y = -1.45
	n.add_child(tower)
	Toon.add(tower, Toon.cyl(0.62, 0.90, 3.6, 22), Color(0.94, 0.92, 0.88), Vector3(0, 4.6, 0))
	for k in 2:
		Toon.add(tower, Toon.cyl(0.765 - 0.10 * k, 0.835 - 0.10 * k, 0.62, 22), Color(0.78, 0.22, 0.18), Vector3(0, 4.0 + 1.3 * k, 0))
	Toon.add(tower, Toon.cyl(0.86, 0.80, 0.14, 22), DARK, Vector3(0, 6.45, 0))
	for k in 8:
		Toon.add(tower, Toon.cyl(0.03, 0.03, 0.42, 6), DARK, Vector3(cos(k * TAU / 8.0) * 0.76, 6.7, sin(k * TAU / 8.0) * 0.76))
	Toon.add(tower, Toon.cyl(0.05, 0.72, 0.62, 18), Color(0.78, 0.22, 0.18), Vector3(0, 7.75, 0))
	Toon.add(tower, Toon.box(Vector3(0.42, 0.80, 0.10)), DARK, Vector3(0, 3.3, 0.82))
	var l := Toon.add(tower, Toon.cyl(0.44, 0.44, 0.86, 18), Color(1.0, 0.86, 0.46), Vector3(0, 7.0, 0))
	l.material_override = Toon.unshaded(Color(1.0, 0.90, 0.56))
	beam = Node3D.new()
	beam.position = Vector3(0, 7.0, 0)
	tower.add_child(beam)
	for s in [-1.0, 1.0]:
		var ray := Toon.add(beam, Toon.cyl(0.95, 0.16, 7.0, 14), Color.WHITE, Vector3(3.6 * s, 0, 0), Vector3(0, 0, -90.0 * s))
		ray.material_override = Toon.unshaded(Color(1.0, 0.92, 0.62, 0.22), true)


func _odd_you(n: Node3D) -> void:
	Toon.add(n, Toon.sphere(3.0, 20, 10), Color(0.90, 0.80, 0.56), Vector3(0, -1.6, 0), Vector3.ZERO, Vector3(1.2, 0.72, 1.2))
	piece("wk_scope", Vector3(0.3, 0.5, 0.3), 0.0, 0.7, {}, n)
	Fighter.crew(n, "hero", "lookout", Vector3(0.0, 0.52, -1.9 * -1.0), 0.0, 1.0)


func play(delta: float) -> void:
	t += delta
	var rig: Node3D = main.cam_rig
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down") + Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	# The closer in, the steadier the hand.
	var slow := clampf(fov / 11.0, 0.12, 1.0)
	rig.yaw -= stick.x * delta * 0.34 * slow
	rig.pitch = clampf(rig.pitch - stick.y * delta * 0.16 * slow, -0.22, 0.20)
	var eye := to_global(EYE)
	var want := clampf(fov + (3.0 if Input.is_action_pressed("roll") else -1.0) * delta * 6.0, 7.5, 13.0)
	if at_odd != "":
		# Hold still on something and it comes up to meet you.
		var to: Vector3 = _middle(at_odd) - eye
		var bearing := atan2(-to.x, -to.z)
		var lift := atan2(to.y, Vector2(to.x, to.z).length())
		if stick.length() < 0.1 and absf(angle_difference(rig.yaw, bearing)) < NEAR_ODD * 1.4:
			var k := 1.0 - exp(-delta * 3.0)
			rig.yaw = lerp_angle(rig.yaw, bearing, k)
			rig.pitch = lerpf(rig.pitch, lift, k)
		var off := Vector2(angle_difference(rig.yaw, bearing), rig.pitch - lift).length()
		var fills := rad_to_deg(atan(_tall(at_odd) * 0.85 / to.length())) * 2.0
		want = clampf(fills + rad_to_deg(off) * 2.6, fills, 9.0)
		want = lerpf(fov, want, 1.0 - exp(-delta * (2.6 if want < fov else 6.0)))
	elif fov < 7.4:
		want = lerpf(fov, 9.0, 1.0 - exp(-delta * 5.0))
	fov = want
	yaw = rig.yaw
	pitch = rig.pitch
	rig.zoom = 1.0
	main.clear_air = lerpf(main.clear_air, 0.16 if at_odd != "" else 0.38, 1.0 - exp(-delta * 4.0))
	var ahead := Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	works.view(eye, eye + ahead * 10.0, delta, fov, 0.0)
	works.cam.near = own(ahead)
	main.cam_rig.global_position = main.player.global_position
	for k in odd:
		var o: Node3D = odd[k]
		o.position.y = main.wave_height(o.position.x, o.position.z) * 0.6
	if beam != null and is_instance_valid(beam):
		beam.rotation.y += delta * 0.9
	# He's making good time. So's the gull.
	sweep += delta
	var tub: Node3D = odd["bath"].get_child(0)
	for c in odd["bath"].get_children():
		if c is Node3D and c.name != "gull":
			c.position.x += cos(sweep * 0.5) * delta * 1.1
	tub.rotation.z = 0.06 * sin(sweep * 2.0)
	odd["bath"].get_node("gull").position.y = 1.7 + 0.2 * sin(sweep * 3.0)
	_what(eye, ahead, delta)
	if t > 0.4 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump")):
		stop()
		works.finish(to_global(Vector3(0, 0.3, -4.0)), rotation.y + PI)
		main.save_game()


func _tall(which: String) -> float:
	for q in ODD:
		if q[0] == which:
			return q[3]
	return 5.0


func _middle(which: String) -> Vector3:
	return (odd[which] as Node3D).global_position + Vector3.UP * _tall(which) * 0.34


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
		var to: Vector3 = _middle(q[0]) - eye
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
	main.clear_air = 1.0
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
				# Across the glass and no wider, and the lines much of a length.
				var all := Kit.width(q[4], 20)
				var rows := ceilf(all / (ci.size.y * 0.74))
				words = Array(main.hud.broken_up(q[4], all / rows * (1.14 if rows > 1.0 else 1.01), 20, Kit.BODY))
	elif on_isle != "":
		words = [on_isle] + about(on_isle)
	var y := ci.size.y - 142.0 - (36.0 * (words.size() - 1) if on_isle == "" else 0.0)
	for i in words.size():
		if words[i] == "":
			continue
		var big := 26 if i == 0 and at_odd == "" else 20
		var w := Kit.width(words[i], big)
		Kit.strip(ci, Rect2((ci.size.x - w) * 0.5 - 50, y - 24, w + 100, 34))
		Kit.text(ci, Vector2(0, y), words[i], big, PARCH if i > 0 or at_odd != "" else Kit.GOLD, HORIZONTAL_ALIGNMENT_CENTER, ci.size.x)
		y += 36.0


func line() -> String:
	return "Not on the chart: %d of %d" % [seen().size(), ODD.size()]
