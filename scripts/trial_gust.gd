extends "res://scripts/trial.gd"
## The wind would like you to be somewhere else. It says where first, which is only polite.

const CAP := 60.0

var on := "lull"               # lull, warn, blow
var left := 1.5
var way := Vector3.RIGHT
var hard := 0.0
var arrows: Node3D
var amat: StandardMaterial3D
var streaks: CPUParticles3D
var sheets: Array = []
var sheet_t := 14.0
var gusts := 0


func set_up() -> void:
	arrows = Node3D.new()
	add_child(arrows)
	arrows.position.y = 0.10
	amat = Toon.unshaded(Color(0.75, 0.95, 1.0, 0.0), true)
	for i in 5:
		for s in [-1.0, 1.0]:
			var bar := Toon.add(arrows, Toon.box(Vector3(1.9, 0.02, 0.34)), Color.WHITE, Vector3(0.66 * s, 0, 4.4 - i * 2.1), Vector3(0, 40 * s, 0))
			bar.material_override = amat
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	streaks = CPUParticles3D.new()
	streaks.amount = 70
	streaks.lifetime = 0.9
	streaks.local_coords = false
	streaks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	streaks.emission_box_extents = Vector3(8.0, 1.5, 8.0)
	streaks.gravity = Vector3.ZERO
	streaks.spread = 3.0
	var b := BoxMesh.new()
	b.size = Vector3(0.03, 0.03, 1.5)
	b.material = Toon.unshaded(Color(0.92, 0.98, 1.0, 0.55), true)
	streaks.mesh = b
	streaks.particle_flag_align_y = false
	streaks.emitting = false
	streaks.position.y = 1.6
	add_child(streaks)
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		var pole := Toon.add(self, Toon.cyl(0.03, 0.04, 2.4, 6), Color(0.42, 0.31, 0.21), Vector3(sin(a) * 8.05, 1.3, cos(a) * 8.05))
		Toon.flag(pole, Vector2(1.0, 0.5), [Color(0.80, 0.27, 0.22), Color(0.20, 0.44, 0.50)][i % 2], Vector3(0, 0.9, 0), rad_to_deg(a))


func from() -> Vector3:
	return global_position + Vector3(0, 0.05, 0)


func play(delta: float) -> void:
	left -= delta
	var p: CharacterBody3D = main.player
	match on:
		"lull":
			if left <= 0.0:
				on = "warn"
				left = maxf(1.25 - t * 0.012, 0.65)
				way = Vector3.FORWARD.rotated(Vector3.UP, g.randf() * TAU)
				# It's not fair to blow you off when you're already at the edge. So it does.
				var off := flat(global_position)
				if off.length() > 3.0 and g.randf() < 0.55:
					way = (-off).normalized().rotated(Vector3.UP, g.randf_range(-0.5, 0.5))
				arrows.rotation.y = atan2(-way.x, -way.z)
				main.play_sfx("whirr")
		"warn":
			amat.albedo_color.a = 0.35 + 0.30 * sin(t * 18.0)
			if left <= 0.0:
				on = "blow"
				gusts += 1
				left = g.randf_range(1.1, 1.7)
				hard = minf(7.0 + t * 0.13, 14.5) * g.randf_range(0.9, 1.1)
				main.play_sfx("wind")
				main.shake_camera(0.25)
				streaks.direction = way
				streaks.initial_velocity_min = 22.0
				streaks.initial_velocity_max = 30.0
				streaks.basis = Basis.IDENTITY
				(streaks.mesh as BoxMesh).size = Vector3(0.03 + 1.6 * absf(way.x), 0.03, 0.03 + 1.6 * absf(way.z))
				streaks.emitting = true
		"blow":
			amat.albedo_color.a = maxf(amat.albedo_color.a - delta * 2.0, 0.0)
			# Dig in, with the shield up, and it's half of what it was.
			var push := hard * (0.5 if p.blocking else 1.0) * (1.25 if not p.is_on_floor() else 1.0)
			p.knock = way * push
			if left <= 0.0:
				on = "lull"
				left = maxf(1.3 - t * 0.016, 0.25)
				streaks.emitting = false
	sheet_t -= delta
	if sheet_t <= 0.0:
		sheet_t = g.randf_range(3.2, 5.5)
		_washing()
	for s in sheets.duplicate():
		s.t += delta
		var n: Node3D = s.node
		n.position += s.way * 13.0 * delta
		n.position.y = 1.15 + 0.35 * sin(s.t * 6.0)
		n.rotation.z = 0.4 * sin(s.t * 9.0)
		if not s.hit and flat(n.global_position).length() < 0.95 and p.global_position.y - global_position.y < 1.6:
			s.hit = true
			shove(s.way, 9.0, 3.0)
			say(["LAUNDRY", "SOMEBODY'S VEST", "GOOD SHEETS, THOSE", "A SOCK"][g.randi() % 4])
			s.t = 9.0
		if s.t > 2.0:
			sheets.erase(s)
			n.queue_free()
	score = t
	over = t >= CAP


func _washing() -> void:
	## It's come off somebody's line. They'll be wanting it back.
	var n := Node3D.new()
	add_child(n)
	var w := way if on == "blow" else Vector3.FORWARD.rotated(Vector3.UP, g.randf() * TAU)
	var at: Vector3 = (you() - global_position) * Vector3(1, 0, 1)
	n.position = at - w * 13.0 + Vector3.UP * 1.2
	n.rotation.y = atan2(-w.x, -w.z)
	var c: Color = [Color(0.95, 0.93, 0.86), Color(0.80, 0.34, 0.28), Color(0.36, 0.56, 0.66)][g.randi() % 3]
	Toon.flag(n, Vector2(1.5, 1.3), c, Vector3(-0.75, 0, 0), 0.0)
	main.sounds.at("flap%d" % (g.randi() % 2), n.global_position, 4.0)
	sheets.append({"node": n, "way": w, "t": 0.0, "hit": false})


func line() -> String:
	return "Still here  %s      %s" % [clock(t), {"lull": "...", "warn": "Get upwind", "blow": "HOLD ON"}[on]]
