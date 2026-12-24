extends "res://scripts/trial.gd"
## Things come up; you put them down. Mind who you put down.

const LONG := 45.0

var up: Array = []
var next := 0.0
var got := 0
var sorry := 0
var gone := 0


class Mark:
	extends Node3D
	var game: Node3D
	var kind := "bird"
	var worth := 1
	var size := 1.0
	var life := 3.0
	var full := 3.0
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	var high := 0.0
	var down := false
	var fall := 0.0
	var look: Node3D
	var t := 0.0

	func hit(dir: Vector3, _dmg: int) -> void:
		if not down:
			down = true
			remove_from_group("hittable")
			game.felled(self, dir)

	func _process(delta: float) -> void:
		if game.main.state != "play":
			return
		t += delta
		if down:
			fall += delta
			look.rotation.x = -1.5 * minf(fall * 4.0, 1.0)
			position.y -= delta * (2.0 + fall * 9.0)
			if fall > 1.2:
				queue_free()
			return
		life -= delta
		var u := clampf(1.0 - life / full, 0.0, 1.0)
		if kind == "bird":
			position = a.lerp(b, u) + Vector3.UP * (high * 4.0 * u * (1.0 - u) + 0.18 * sin(t * 7.0))
			var way := b - a
			look.rotation = Vector3(0, atan2(-way.z, way.x), 0.16 * sin(t * 7.0))
		else:
			var rise := minf(minf(u * full * 5.0, life * 5.0), 1.0)
			position = a + Vector3.DOWN * 2.4 * (1.0 - rise)
			position.y += 0.07 * sin(t * 1.7 + a.x)
			look.rotation.z = 0.05 * sin(t * 2.1 + a.z)
		if life <= 0.0:
			game.missed(self)
			queue_free()


func from() -> Vector3:
	return global_position + Vector3(0, 0.05, 0)


func play(delta: float) -> void:
	next -= delta
	if next <= 0.0 and t < LONG - 1.0:
		next = lerpf(1.35, 0.72, t / LONG) * g.randf_range(0.85, 1.15)
		_send()
	score = maxi(got, 0)
	over = t >= LONG


func _send() -> void:
	var m := Mark.new()
	m.game = self
	m.look = Node3D.new()
	m.add_child(m.look)
	# In front of you, mostly. It isn't a trick. Well, sometimes it is.
	var f: Vector3 = Vector3(-sin(main.cam_rig.yaw), 0, -cos(main.cam_rig.yaw))
	var a := g.randf_range(-1.0, 1.0) * (1.1 if g.randf() < 0.8 else 2.6)
	var way := f.rotated(Vector3.UP, a)
	if q.look == "bird":
		var gold := g.randf() < 0.16
		m.kind = "bird"
		m.worth = 3 if gold else 1
		m.size = 1.0
		m.full = 2.6 if gold else lerpf(4.4, 3.2, t / LONG)
		var side := way.cross(Vector3.UP) * (1.0 if g.randf() < 0.5 else -1.0)
		var d := g.randf_range(9.5, 15.0)
		m.a = way * d - side * 8.0 + Vector3.UP * g.randf_range(0.2, 2.2)
		m.b = way * d + side * 8.0 + Vector3.UP * g.randf_range(0.6, 3.2)
		m.high = g.randf_range(0.8, 2.6)
		prop("sw_bird", Vector3(0, -0.2, 0), 0.0, 1.35, {12: Color(1.0, 0.80, 0.26, 0.5)} if gold else {}, m.look)
		m.set_meta("hit_offset", 0.15)
	else:
		var mum := g.randf() < 0.24
		m.kind = "mum" if mum else "raider"
		m.size = 1.1
		m.full = lerpf(2.9, 1.7, t / LONG) + (0.4 if mum else 0.0)
		m.a = way * g.randf_range(9.4, 14.0) + Vector3.DOWN * 0.6
		m.look.rotation.y = atan2(-way.x, -way.z) + PI
		prop("sw_mum" if mum else "sw_raider", Vector3.ZERO, 0.0, 1.45, {}, m.look)
		m.set_meta("hit_offset", 1.35)
	m.life = m.full
	m.add_to_group("hittable")
	add_child(m)
	m.position = m.a
	if m.kind != "bird":
		main.sounds.at("wood%d" % (g.randi() % 3), m.global_position, 3.0)
		m.look.rotation.y = atan2(m.a.x, m.a.z)
	elif g.randf() < 0.4:
		main.sounds.at("gull", m.global_position, 0.0)
	up.append(m)


func felled(m: Mark, _dir: Vector3) -> void:
	var at := m.global_position + Vector3.UP * float(m.get_meta("hit_offset"))
	main.spawn_burst(at, Color(0.92, 0.84, 0.66), 18, 0.13)
	if m.kind == "mum":
		sorry += 1
		got = maxi(got - 3, 0)
		say(["MUM!", "SHE WAS KNITTING", "THAT WAS HER GOOD APRON", "SHE ONLY CAME TO WATCH"][(sorry - 1) % 4], at)
		main.play_sfx("clang")
		return
	got += m.worth
	main.sounds.note("pop" if m.worth == 1 else "chime", at, 1.0 + 0.01 * got)
	say("+%d" % m.worth, at)


func missed(m: Mark) -> void:
	if m.kind != "mum":
		gone += 1


func wet() -> void:
	main._teleport(from(), main.cam_rig.yaw)


func line() -> String:
	return "%s  %d      %s%s" % [q.unit, got, clock(LONG - t), "" if sorry == 0 else "      Mums  %d" % sorry]
