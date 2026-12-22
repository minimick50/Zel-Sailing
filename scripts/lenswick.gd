extends Node3D
## Lenswick, far to the south: a lens-grinder's isle. A brass flower catches the sky and
## throws it out as one straight beam. Four mirrors stand about; turn them to walk the
## beam to three crystals and the observatory opens. A mirror edge-on lets it past.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const FX = preload("res://scripts/fx.gd")

const POS := Vector3(98, 0, 236)
const R := 18.0
const Y := 1.82                    # the ground they all stand on
const BEAM_Y := 1.35               # and how far above it the light runs
const SOURCE := Vector2(0, 10.5)
const MIRRORS := [Vector2(0, 2), Vector2(-8, 2), Vector2(-8, -8), Vector2(3.5, -8)]
const START := [2, 0, 3, 3]        # eighths of a turn they were left at
const POSTS := [Vector2(9.5, 2), Vector2(9.5, -8), Vector2(3.5, -14)]
const TOWER := Vector2(11.5, -3)
const HOLD := 1.0                  # how long the light has to rest on a crystal

var main: Node
var body: StaticBody3D
var turns: Array = START.duplicate()
var frames: Array = []
var lit := [false, false, false]
var warm := [0.0, 0.0, 0.0]
var gems: Array = []               # [mesh, light] for each crystal
var lamps: Array = []              # and the socket for it on the door
var door: Node3D
var beams: Array = []
var glints: Array = []
var path: Array = []
var ends := -1                     # the crystal it falls on now
var burn_t := 0.0
var t := 0.0
var dirty := true
var night_lights: Array = []


func build() -> void:
	body = main._island(POS, R, false, "Lenswick")
	var stone := {0: Color(0.80, 0.77, 0.72), 1: Color(0.40, 0.38, 0.44), 2: Color(0.34, 0.62, 0.56), 3: Color(0.55, 0.40, 0.28), 4: Color(0.34, 0.22, 0.20), 5: Color(1.0, 0.84, 0.46, 1.7), 8: Color(0.90, 0.66, 0.30), 9: Color(0.72, 0.90, 1.0, 1.15), 11: Color(0.26, 0.26, 0.31), 15: Color(0.95, 0.92, 0.84)}
	_put("sun_catcher", SOURCE, 0.0, 1.0, stone)
	main._collider(body, Vector3(SOURCE.x, Y + 0.9, SOURCE.y), main._cyl_shape(0.6, 1.8))
	for i in MIRRORS.size():
		var m: Vector2 = MIRRORS[i]
		_put("mirror_stand", m, i * 0.7, 1.0, stone)
		main._collider(body, Vector3(m.x, Y + 0.5, m.y), main._cyl_shape(0.55, 1.0))
		var f := Node3D.new()
		f.position = Vector3(m.x, Y, m.y)
		body.add_child(f)
		Beasts._scenery(f, "lens", DressScript.BASE, "mirror_frame", Vector3.ZERO, 0.0, 1.0, stone)
		frames.append(f)
		main.add_interactable(POS + Vector3(m.x, Y + 0.6, m.y), 2.1, "E  Turn the mirror", turn.bind(i))
	for i in POSTS.size():
		var p: Vector2 = POSTS[i]
		var dull := stone.duplicate()
		dull[5] = Color(0.34, 0.42, 0.50)
		# On its own, not part of the scenery: it changes when it's lit.
		var holder := Node3D.new()
		holder.position = Vector3(p.x, Y, p.y)
		holder.set_meta("loose", true)
		body.add_child(holder)
		var g := Beasts._scenery(holder, "lens", DressScript.BASE, "light_post", Vector3.ZERO, 0.4 * i, 1.0, dull)
		main._collider(body, Vector3(p.x, Y + 0.8, p.y), main._cyl_shape(0.42, 1.6))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.86, 0.5)
		l.omni_range = 5.0
		l.light_energy = 0.0
		l.position = Vector3(p.x, Y + BEAM_Y + 0.1, p.y)
		body.add_child(l)
		gems.append([g, l, stone])
	_tower(stone)
	_garden(stone)
	for i in 8:
		var b := MeshInstance3D.new()
		b.mesh = Toon.cyl(0.06, 0.06, 1.0, 8)
		b.material_override = Toon.unshaded(Color(1.0, 0.95, 0.74))
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.visible = false
		add_child(b)
		var h := MeshInstance3D.new()
		h.mesh = Toon.cyl(0.20, 0.20, 1.0, 10)
		h.material_override = Toon.unshaded(Color(1.0, 0.70, 0.20, 0.40), true)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(h)
		beams.append(b)
	main._sign(body, Vector3(3.2, 1.85, 12.6), "\"LENSWICK. Lenses ground. Eyes tested. Stars found.\"\nBack in five minutes.\n(The date on it is forty years ago.)")
	main._sign(body, Vector3(-3.0, 1.85, 5.6), "The door wants THREE lights and I have ONE sun.\nTurn a mirror till the light goes where you want it.\nTurn it edge-on and the light goes straight by.")
	main._sign(body, Vector3(-11.0, 1.85, -4.6), "Note to self: it does NOT have to be all at once.\nA crystal that's had its fill stays lit.\nI was up two nights before I noticed.")
	if main.lens_lit.size() >= 3 or main.opened_chests.has("lenswick"):
		main.lens_lit = [0, 1, 2]
	for i in main.lens_lit:
		_fill(int(i), true)
	for i in frames.size():
		frames[i].rotation.y = turns[i] * PI / 4.0
	if main.lens_lit.size() >= 3:
		door.position.y = -3.1


func _garden(stone: Dictionary) -> void:
	## What Ada left out on the grass: the heavens in brass on a round of paving, telescopes
	## still pointed at things, and the one that broke.
	var mid := Vector2(-3.4, -3.2)
	_put("lw_paving", mid, 0.4, 1.0, stone)
	_put("lw_armillary", mid, 0.4, 1.0, stone)
	main._collider(body, Vector3(mid.x, Y + 0.6, mid.y), main._cyl_shape(1.1, 1.2))
	for q in [[Vector2(-13.2, 5.4), 1.2, 1.0], [Vector2(5.8, 8.6), -2.3, 1.1], [Vector2(-2.4, -13.4), 0.2, 1.0], [Vector2(13.6, 4.2), -1.4, 0.9]]:
		_put("lw_telescope", q[0], q[1], q[2], stone)
		main._collider(body, Vector3(q[0].x, Y + 0.7, q[0].y), main._cyl_shape(0.45, 1.4))
	# The little sun in the middle of it, and a lamp left on in the tower.
	for q in [[Vector3(mid.x, Y + 2.42, mid.y), Color(1.0, 0.84, 0.50), 8.0], [Vector3(TOWER.x - 4.0, Y + 2.6, TOWER.y), Color(1.0, 0.78, 0.44), 7.5]]:
		var l := OmniLight3D.new()
		l.light_color = q[1]
		l.omni_range = q[2]
		l.light_energy = 0.0
		l.position = q[0]
		body.add_child(l)
		night_lights.append(l)
	_put("lw_shard", Vector2(-9.6, 9.8), -0.78, 1.15, stone)
	main._collider(body, Vector3(-9.6, Y + 1.0, 9.8), main._box_shape(Vector3(3.2, 2.0, 0.7)), Vector3(0, rad_to_deg(-0.78), 0))
	for p in [Vector3(-5.2, 1.6, 13.4), Vector3(-13.6, 1.5, -5.4), Vector3(7.6, 1.6, -13.0), Vector3(14.2, 1.5, 8.6), Vector3(-7.4, 1.6, -13.2)]:
		main._palm(body, p, main.rng.randf_range(4.0, 5.6))


func _put(model: String, p: Vector2, yaw: float, s: float, over: Dictionary) -> MeshInstance3D:
	return Beasts._scenery(body, "lens", DressScript.BASE, model, Vector3(p.x, Y, p.y), yaw, s, over)


func _tower(stone: Dictionary) -> void:
	var yaw := PI * 0.5
	_put("ob_tower", TOWER, yaw, 1.0, stone)
	var at := Vector3(TOWER.x, Y, TOWER.y)
	var frame := Transform3D(Basis(Vector3.UP, yaw), at)
	# A drum of short walls with a gap for the door.
	for k in 14:
		var a := k * TAU / 14.0
		var p := Vector3(sin(a) * 2.95, 1.8, cos(a) * 2.95)
		if p.z < -2.3:
			continue
		main._collider(body, frame * p, main._box_shape(Vector3(1.4, 3.6, 0.5)), Vector3(0, rad_to_deg(yaw + a), 0))
	for s in [-1.0, 1.0]:
		main._collider(body, frame * Vector3(1.55 * s, 1.8, -2.75), main._box_shape(Vector3(0.95, 3.6, 0.6)), Vector3(0, rad_to_deg(yaw), 0))
	main._collider(body, frame * Vector3(0, 4.2, 0), main._cyl_shape(3.0, 0.5))
	door = Node3D.new()
	door.transform = Transform3D(Basis(Vector3.UP, yaw), frame * Vector3(0, 0, -2.98))
	body.add_child(door)
	Beasts._scenery(door, "lens", DressScript.BASE, "ob_door", Vector3.ZERO, 0.0, 1.0, stone)
	var leaf := StaticBody3D.new()
	leaf.collision_layer = 1
	door.add_child(leaf)
	var cs := CollisionShape3D.new()
	cs.shape = main._box_shape(Vector3(2.0, 3.4, 0.3))
	cs.position.y = 1.7
	leaf.add_child(cs)
	for x in [-0.52, 0.0, 0.52]:
		var b := MeshInstance3D.new()
		b.mesh = Toon.sphere(0.135, 14, 8)
		b.material_override = Toon.unshaded(Color(0.16, 0.18, 0.22)).duplicate()
		b.position = Vector3(x, 1.42, -0.10)
		b.scale.z = 0.5
		door.add_child(b)
		lamps.append(b)
	main._chest(POS + frame * Vector3(0, 0.03, 0.9), "lenswick", "burning_glass", 0, func(): return main.lens_lit.size() < 3)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.82, 0.5)
	glow.omni_range = 5.0
	glow.light_energy = 1.2
	glow.position = frame * Vector3(0, 2.4, 0.4)
	body.add_child(glow)


# ---------------------------------------------------------------- the light

func turn(i: int) -> void:
	turns[i] = (int(turns[i]) + 1) % 4
	main.play_sfx("tick")
	var f: Node3D = frames[i]
	var tw := f.create_tween()
	tw.tween_property(f, "rotation:y", lerp_angle(f.rotation.y, turns[i] * PI / 4.0, 1.0), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	dirty = true


static func trace(at: Array) -> Dictionary:
	## Follows the beam for a given set of turns: the points it goes through and which crystal it ends on.
	var p := SOURCE
	var d := Vector2(0, -1)
	var pts: Array = [p]
	var from := -1
	for bounce in 8:
		var best := 34.0
		var what := -1
		var crystal := -1
		for i in MIRRORS.size():
			var to: Vector2 = MIRRORS[i] - p
			var along := to.dot(d)
			if i != from and along > 0.3 and along < best and absf(to.cross(d)) < 0.42:
				var a: float = int(at[i]) * PI / 4.0
				if absf(d.dot(Vector2(sin(a), cos(a)))) > 0.12:
					best = along
					what = i
		for i in POSTS.size():
			var to: Vector2 = POSTS[i] - p
			var along := to.dot(d)
			if along > 0.3 and along < best and absf(to.cross(d)) < 0.40:
				best = along
				what = -1
				crystal = i
		# The tower's in the way of anything that isn't aimed.
		var tw: Vector2 = TOWER - p
		var side := absf(tw.cross(d))
		if side < 3.1:
			var near := tw.dot(d) - sqrt(9.6 - side * side)
			if near > 0.3 and near < best:
				best = near
				what = -1
				crystal = -1
		p += d * best
		pts.append(p)
		if what < 0:
			return {"pts": pts, "ends": crystal}
		var a: float = int(at[what]) * PI / 4.0
		var n := Vector2(sin(a), cos(a))
		d = (d - n * 2.0 * d.dot(n)).normalized()
		from = what
	return {"pts": pts, "ends": -1}


func _process(delta: float) -> void:
	if main.player.global_position.distance_to(POS) > 90.0:
		return
	t += delta
	if dirty:
		dirty = false
		var r := trace(turns)
		path = r.pts
		ends = r.ends
		_draw_beam()
	for l in night_lights:
		l.light_energy = 1.7 * main.night
	# The sun does it better, but the moon will do.
	var k: float = 1.0 - 0.45 * main.night
	for i in beams.size():
		if beams[i].visible:
			beams[i].scale.x = 1.0 + 0.10 * sin(t * 9.0 + i)
			beams[i].scale.z = beams[i].scale.x
			beams[i].get_child(0).material_override.albedo_color.a = (0.38 + 0.07 * sin(t * 5.0)) * k
	if main.state != "play":
		return
	for i in POSTS.size():
		if lit[i]:
			continue
		if ends == i:
			warm[i] += delta
			gems[i][1].light_energy = 2.2 * warm[i] / HOLD
			if warm[i] >= HOLD:
				_catch(i)
		else:
			warm[i] = 0.0
			gems[i][1].light_energy = 0.0
	burn_t -= delta
	if burn_t <= 0.0:
		burn_t = 0.5
		_singe()


func _draw_beam() -> void:
	for i in beams.size():
		var b: MeshInstance3D = beams[i]
		b.visible = i < path.size() - 1
		if not b.visible:
			continue
		var a := POS + Vector3(path[i].x, Y + BEAM_Y, path[i].y)
		var c := POS + Vector3(path[i + 1].x, Y + BEAM_Y, path[i + 1].y)
		b.global_position = (a + c) * 0.5
		var l := a.distance_to(c)
		b.mesh = Toon.cyl(0.06, 0.06, l, 8)
		(b.get_child(0) as MeshInstance3D).mesh = Toon.cyl(0.20, 0.20, l, 10)
		b.basis = Basis(Quaternion(Vector3.UP, (c - a).normalized()))


func _catch(i: int) -> void:
	if not main.lens_lit.has(i):
		main.lens_lit.append(i)
	_fill(i, false)
	main.play_sfx("chime")
	var n: int = main.lens_lit.size()
	main.spawn_burst(POS + Vector3(POSTS[i].x, Y + BEAM_Y, POSTS[i].y), Color(1.0, 0.9, 0.5), 30, 0.18)
	if n < 3:
		main.hud.show_message("It drinks it up and keeps it. %d of 3." % n, 3.0)
	else:
		main.hud.show_message("Three lights. Something heavy starts to move.", 3.5)
		main.play_sfx("boom")
		main.shake_camera(0.5)
		var tw := door.create_tween()
		tw.tween_interval(0.6)
		tw.tween_property(door, "position:y", -3.1, 2.4).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func(): main.play_sfx("pearl"))
	main.save_game()


func _fill(i: int, quiet: bool) -> void:
	lit[i] = true
	warm[i] = HOLD
	var g: Array = gems[i]
	var bright: Dictionary = g[2].duplicate()
	bright[5] = Color(1.0, 0.88, 0.50, 2.4)
	var hold: Node3D = g[0].get_parent()
	g[0].queue_free()
	g[0] = Beasts._scenery(hold, "lens_lit", DressScript.BASE, "light_post", Vector3.ZERO, 0.4 * i, 1.0, bright)
	g[1].light_energy = 2.0
	lamps[i].material_override.albedo_color = Color(1.0, 0.90, 0.55)
	if not quiet:
		FX.flash(main, POS + Vector3(POSTS[i].x, Y + BEAM_Y, POSTS[i].y), Color(1.0, 0.92, 0.6), 2.0)


func _singe() -> void:
	## It's only light, but there's a lot of it. Foes don't like standing in it.
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not e.is_in_group("hittable") or e.global_position.distance_to(POS) > R + 2.0:
			continue
		var q := Vector2(e.global_position.x - POS.x, e.global_position.z - POS.z)
		for i in path.size() - 1:
			if Geometry2D.get_closest_point_to_segment(q, path[i], path[i + 1]).distance_to(q) < 0.55:
				main.might.strike(e, Vector3(q.x - path[i].x, 0, q.y - path[i].y).normalized() * 0.4, 1.5, "gun")
				break
