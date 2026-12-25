extends RefCounted
## The eight odd things, and what's odd about each.

const Tow = preload("res://scripts/tow.gd")


class Piano extends "res://scripts/tow.gd":
	## Fast's wet, and wet's flat.
	const NOTES := [261.6, 293.7, 329.6, 392.0, 440.0, 523.3, 587.3]
	var tune := 1.0
	var plays := {}
	var next := 0.0
	var lid := 0

	func build() -> void:
		mass = 0.9
		wide = 2.3
		ring = Vector3(0, 0.75, -2.5)
		piece("wk_raft", Vector3.ZERO, 0.0, 1.0)
		piece("tw_piano", Vector3(0.1, 0.48, 0.1), 0.0, 1.05)
		who("mags", "sit", Vector3(0.1, 0.62, -1.30), PI, 0.92)
		for i in NOTES.size():
			plays[i] = main._wav(main._gen_notes([NOTES[i], NOTES[i] * 2.0], 0.0, 0.8, 0.22), 22050)

	func note(flat := 0.0) -> void:
		if not main.cam_rig or main.cam_rig.global_position.distance_to(global_position) > 70.0:
			return
		var p := AudioStreamPlayer3D.new()
		p.stream = plays[randi() % plays.size()]
		p.pitch_scale = 1.0 - 0.10 * (1.0 - tune) * randf() - flat
		p.unit_size = 14.0
		add_child(p)
		p.play()
		p.finished.connect(p.queue_free)

	func carry_on(delta: float) -> void:
		var fast := vel.length()
		if fast > 7.4:
			tune = maxf(tune - 0.013 * (fast - 7.0) * delta, 0.0)
			if fmod(t, 0.5) < delta:
				main.spawn_burst(rope_point(), Color(0.9, 0.97, 1.0), 10, 0.16)
		next -= delta * (0.6 + fast * 0.22)
		if next <= 0.0:
			next = 0.9
			note()

	func ambient(delta: float) -> void:
		next -= delta
		if next <= 0.0:
			next = randf_range(0.5, 2.2)
			note()

	func bumped(hard: float) -> void:
		tune = maxf(tune - 0.05 - 0.012 * hard, 0.0)
		for i in 4:
			note(0.06 * i)
		shout(["PLONK", "DOINNNG", "THAT WAS THE LOW ONE"][knocks % 3])

	func left() -> float:
		return tune

	func how() -> String:
		return "In tune: %d%%%s" % [int(tune * 100.0), "      It's getting WET. Ease off" if vel.length() > 7.4 else ""]


class Berg extends "res://scripts/tow.gd":
	## Smaller all the time, and so quicker all the time. The penguins haven't been told.
	var ice := 1.0
	var lump: MeshInstance3D
	var birds: Array = []

	func build() -> void:
		wide = 3.6
		ring = Vector3(0, 1.0, -3.4)
		bob = 0.35
		turns = false
		lump = Beasts.frost(visual, "berg_a", Vector3.ZERO, 0.4, 1.0)
		var box := lump.mesh.get_aabb()
		var s := 6.6 / maxf(box.size.x, box.size.z)
		lump.scale = Vector3.ONE * s
		lump.set_meta("s", s)
		for k in 3:
			var b := Beasts.piece(visual, "penguin", {}, _shelf(lump, [0.0, 2.1, 4.2][k]))
			b.rotation.y = 0.8 * k
			birds.append(b)
		Toon.add(visual, Toon.cyl(0.07, 0.09, 1.6, 6), DARK, Vector3(0, 0.8, -3.2))

	func _shelf(on: MeshInstance3D, a: float) -> Vector3:
		## Somewhere up on it to stand, that way from the middle.
		var best := Vector3(0, 1.0, 0)
		var pts: PackedVector3Array = on.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var size := on.mesh.get_aabb().size
		var at := Vector2(cos(a), sin(a)) * size.x * (0.0 if a == 0.0 else 0.30)
		var high := -9.0
		for q in pts:
			if Vector2(q.x - at.x, q.z - at.y).length() < size.x * 0.07 and q.y > high:
				high = q.y
				best = q
		return on.transform * best - Vector3.UP * 0.04

	func carry_on(delta: float) -> void:
		var warm := 0.0062
		var ember := Vector2(global_position.x + 205.0, global_position.z - 35.0).length()
		warm *= 1.0 + 1.6 * clampf(1.0 - ember / 130.0, 0.0, 1.0)
		warm *= 0.75 if main.night > 0.5 else 1.0
		if pulled > 0.0 or vel.length() > 0.6:
			ice = maxf(ice - warm * delta, 0.05)
		mass = lerpf(0.4, 2.2, ice)
		wide = lerpf(1.3, 3.6, ice)
		var k := pow(ice, 0.6)
		visual.scale = visual.scale.lerp(Vector3.ONE * lerpf(0.35, 1.0, k), clampf(delta * 3.0, 0.0, 1.0))
		for i in birds.size():
			birds[i].rotation.z = 0.12 * sin(t * 2.0 + i)
		if fmod(t, 1.4) < delta:
			main.spawn_burst(global_position + Vector3(randf_range(-2, 2), 0.3, randf_range(-2, 2)), Color(0.85, 0.96, 1.0), 6, 0.14)

	func bumped(hard: float) -> void:
		ice = maxf(ice - 0.05 - 0.012 * hard, 0.05)
		shout("CRACK")
		main.sounds.at("icegroan", global_position, 4.0)

	func left() -> float:
		return ice

	func how() -> String:
		return "Iceberg left: %d%%" % int(ice * 100.0)


class House extends "res://scripts/tow.gd":
	## She's still in it. She's got a view on your steering, and twelve plates.
	const SAYS := ["LEFT A BIT", "NOT THAT LEFT", "I'VE GOT SOUP ON", "MIND THE GATE", "WE DON'T HAVE A GATE", "WHO TAUGHT YOU?", "IT'S A BEND, NOT A CORNER", "THAT'S A NICE ISLE. NOT THAT ONE", "I CAN SEE MY OLD HOUSE FROM HERE", "OH. THIS IS MY OLD HOUSE"]
	var plates := 12
	var last := 0.0
	var said := 0
	var next := 6.0
	var granny: Node3D
	var tilt := 0.0

	func build() -> void:
		mass = 1.5
		wide = 3.0
		ring = Vector3(0, 0.75, -3.1)
		var r := piece("wk_raft", Vector3.ZERO, 0.0, 1.35)
		r.position.y = -0.1
		var h := piece("pl_croft", Vector3(0, 0.42, 0.3), 0.0, 0.82, {9: Color(0.72, 0.36, 0.44)})
		h.scale = Vector3(0.82, 0.82, 0.82)
		granny = who("wren", "arm", Vector3(-1.75, 0.45, -1.9), 0.5)
		piece("pl_washing", Vector3(1.1, 0.42, -2.35), 0.1, 0.55)
		last = rotation.y

	func carry_on(delta: float) -> void:
		var spin := absf(wrapf(rotation.y - last, -PI, PI)) / maxf(delta, 0.001)
		last = rotation.y
		tilt = lerpf(tilt, clampf(spin * vel.length() * 0.10, 0.0, 1.0), clampf(delta * 2.0, 0.0, 1.0))
		if tilt > 0.36 and fmod(t, 1.1) < delta:
			smash()
		next -= delta
		if next <= 0.0 and vel.length() > 1.0:
			next = randf_range(7.0, 11.0)
			shout(SAYS[said % SAYS.size()], 4.6)
			said += 1

	func smash() -> void:
		if plates <= 0:
			return
		plates -= 1
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 2.0, Color(0.95, 0.95, 0.98), 12, 0.10)
		shout("SMASH", 3.4)

	func bumped(hard: float) -> void:
		for i in clampi(int(hard * 0.6), 1, 4):
			smash()

	func left() -> float:
		return plates / 12.0

	func how() -> String:
		return "Plates: %d of 12%s" % [plates, "      Wider! They're sliding" if tilt > 0.25 else ""]


class Whale extends "res://scripts/tow.gd":
	## He's stuck. Pull when he breathes out. He'll want to do something for you afterwards.
	var breath := 0.0
	var free := 0.0
	var loose := false
	var spray: CPUParticles3D
	var body_: MeshInstance3D
	var going := 0.0
	var prize := Vector3.INF
	var early := 0.0

	func build() -> void:
		held = true
		wide = 4.2
		mass = 3.0
		bob = 0.2
		turns = false
		ring = Vector3(0, 1.2, 5.0)
		body_ = Beasts.piece(visual, "whale", {}, Vector3(0, -0.4, 0))
		var box := body_.mesh.get_aabb()
		body_.scale = Vector3.ONE * (10.5 / maxf(box.size.z, box.size.x))
		if box.size.x > box.size.z:
			body_.rotation.y = PI * 0.5
		Toon.add(visual, Toon.sphere(6.0, 24, 10), Color(0.88, 0.78, 0.55), Vector3(0, -3.0, -1.0), Vector3.ZERO, Vector3(1.2, 0.52, 1.0)).name = "bank"
		Toon.add(visual, Toon.torus(1.5, 1.75, 24, 6), Color(0.86, 0.76, 0.52), Vector3(0, 0.3, 4.0), Vector3(90, 0, 0))
		spray = CPUParticles3D.new()
		spray.position = Vector3(0, 2.2, -2.6)
		spray.direction = Vector3.UP
		spray.spread = 14.0
		spray.initial_velocity_min = 5.0
		spray.initial_velocity_max = 7.5
		spray.gravity = Vector3(0, -9, 0)
		spray.amount = 40
		spray.lifetime = 1.1
		spray.mesh = Toon.sphere(0.13, 7, 4)
		spray.material_override = Toon.unshaded(Color(0.90, 0.98, 1.0))
		spray.emitting = false
		visual.add_child(spray)

	func out_() -> bool:
		return breath > 3.0

	func carry_on(delta: float) -> void:
		if going > 0.0:
			_off(delta)
			return
		var was := breath
		breath = fmod(breath + delta, 5.4)
		early = maxf(early - delta, 0.0)
		spray.emitting = out_()
		visual.scale = Vector3.ONE * lerpf(visual.scale.x, 1.0 if out_() else 1.0 + 0.035 * clampf(breath / 3.0, 0.0, 1.0), clampf(delta * 6.0, 0.0, 1.0))
		if out_() and was <= 3.0:
			main.play_sfx("gust")

	func tugged(_way: Vector3, over: float, delta: float) -> void:
		if over < 0.15 or loose:
			return
		if out_():
			free += delta * clampf(over * 0.5, 0.25, 1.0) * 0.30
			main.shake_camera(0.05)
			position += (main.boat.global_position - global_position).normalized() * Vector3(1, 0, 1) * delta * 0.35
			if fmod(t, 0.4) < delta:
				main.spawn_burst(global_position + Vector3(randf_range(-3, 3), 0.2, randf_range(-3, 3)), Color(0.88, 0.80, 0.60), 10, 0.22)
			if free >= 1.0:
				_loose()
		elif early <= 0.0 and breath > 0.5 and breath < 2.6:
			early = 3.0
			shout("NOT YET: HE'S BREATHING IN", 4.0)

	func _loose() -> void:
		loose = true
		held = false
		main.play_sfx("splash")
		main.play_sfx("win")
		main.shake_camera(0.8)
		main.spawn_burst(global_position, Color(0.9, 0.97, 1.0), 90, 0.6)
		shout("HE'S OFF", 4.0)
		visual.get_node("bank").queue_free()
		main.hud.toast("He's off! And he's got your rope. Hold on.", "quest", 6.0)
		going = 0.01
		prize = main.towage.somewhere_deep(global_position, 230.0)

	func _keep_off(delta: float) -> void:
		if going <= 0.0:
			super._keep_off(delta)
			return
		# He knows where the bottom is. He's just been on it.
		var dry := Land.afloat(global_position, 3.0)
		global_position = Vector3(dry.x, global_position.y, dry.z)

	func _off(delta: float) -> void:
		## Your turn.
		going += delta
		spray.emitting = fmod(going, 6.0) < 1.2
		var to := (prize - global_position) * Vector3(1, 0, 1)
		var way := to.normalized()
		var clear := Land.afloat(global_position + way * 16.0, 10.0) - global_position
		way = (clear * Vector3(1, 0, 1)).normalized()
		# If you're hung up on something, he waits. He knows what it's like.
		var slack: float = 1.0 - clampf((Vector2(rope_point().x - main.boat.global_position.x, rope_point().z - main.boat.global_position.z).length() - 24.0) / 14.0, 0.0, 1.0)
		vel = vel.lerp(way * 15.5 * slack, clampf(delta * (0.8 if slack > 0.5 else 3.0), 0.0, 1.0))
		ring = Vector3(0, 1.2, 5.0)
		rotation.y = lerp_angle(rotation.y, atan2(-vel.x, -vel.z), clampf(delta * 1.6, 0.0, 1.0))
		position.y = -0.7 + 0.9 * sin(going * 1.3)
		var boat: Node3D = main.boat
		var back: Vector3 = (rope_point() - boat.global_position) * Vector3(1, 0, 1)
		if back.length() > 11.0 and main.towage.roped(self) and going < 45.0:
			boat.tow = back.normalized() * vel.length() * clampf((back.length() - 9.0) * 0.2, 0.0, 1.15)
			boat.heading = lerp_angle(boat.heading, atan2(-back.x, -back.z), clampf(delta * 1.5, 0.0, 1.0))
		else:
			boat.tow = Vector3.ZERO
		if to.length() < 14.0 or going > 45.0 or not main.towage.roped(self) and going > 3.0:
			boat.tow = Vector3.ZERO
			main.towage.whale_done(self, to.length() < 20.0)

	func how() -> String:
		if loose:
			return "Hold on"
		return "%s      Free: %d%%" % ["PULL! He's breathing out" if out_() else "Wait: he's breathing in", int(free * 100.0)]


class Head extends "res://scripts/tow.gd":
	## Nine tons of somebody important. It goes where it was going.
	const CHIPS := ["That was an eyebrow.", "That was most of an ear.", "It's lost some of its nose. It suits it.", "It looks as if it's been in a fight now. It looks better."]
	var chips := 0

	func build() -> void:
		mass = 5.0
		wide = 2.9
		ring = Vector3(0, 0.75, -3.1)
		piece("wk_raft", Vector3(0, -0.12, 0), 0.0, 1.35)
		var h := piece("tw_head", Vector3(0, 0.36, 0.3), 0.0, 1.0)
		var box := h.mesh.get_aabb()
		h.scale = Vector3.ONE * (4.4 / box.size.y)
		who("quill", "lookout", Vector3(1.5, 0.45, -1.9), 0.3)

	func bumped(hard: float) -> void:
		if hard > 2.4 and chips < 4:
			main.hud.show_message(CHIPS[chips], 2.6)
			chips += 1
			main.sounds.at("stone0", global_position, 6.0)
			shout("CHIP")

	func left() -> float:
		return 1.0 - chips / 4.0

	func how() -> String:
		return "Chips: %d%s" % [chips, "      It won't stop just because you do" if vel.length() > 4.0 else ""]


class Pub extends "res://scripts/tow.gd":
	## No licence. That's the whole trouble. They've sent somebody about it, twice.
	var kegs := 10
	var sent := 0
	var foes: Array = []
	var next := 9.0
	var been := 0.0
	const SINGS := ["AND THE WHALE WAS HIS BROTHER", "HEAVE-HO AND A PICKLED EGG", "THIS ONE'S GOT NINETY VERSES", "WHO'S ROUND IS IT?", "IS THE FLOOR MEANT TO DO THAT?"]

	func build() -> void:
		mass = 1.7
		wide = 3.4
		ring = Vector3(0, 0.75, -3.4)
		piece("wk_raft", Vector3(0, -0.14, 0), 0.0, 1.5)
		piece("pl_barn", Vector3(0, 0.46, 0.5), 0.0, 0.66, {9: Color(0.24, 0.42, 0.36), 7: Color(0.62, 0.24, 0.18)})
		piece("tavern_sign", Vector3(-1.9, 1.9, -1.9), 0.0, 0.9)
		Toon.add(visual, Toon.cyl(0.06, 0.08, 2.8, 7), DARK, Vector3(-1.9, 1.8, -1.9))
		who("fitch", "drink", Vector3(1.5, 0.48, -2.3), 0.6)
		who("grett", "dance", Vector3(0.5, 0.48, -2.6), -0.2)
		for k in 3:
			piece("dg_keg", Vector3(-1.0 + 0.5 * k, 0.48, -2.5), k, 0.55)
		for s in [-1.0, 1.0]:
			var l := OmniLight3D.new()
			l.position = Vector3(1.6 * s, 2.4, -1.6)
			l.light_color = Color(1.0, 0.72, 0.38)
			l.omni_range = 7.0
			l.light_energy = 1.2
			l.distance_fade_enabled = true
			visual.add_child(l)

	func carry_on(delta: float) -> void:
		if vel.length() > 1.5:
			been += delta
		if sent == 0 and been > 12.0 or sent == 1 and been > 42.0:
			sent += 1
			for f in main.towage.send_ships(self, sent):
				foes.append(f)
			main.hud.toast(["", "Red sails. They want to see a licence.", "More of them. They've brought the FORM."][sent], "c_foe", 6.0)
		foes = foes.filter(func(f): return is_instance_valid(f) and not f.dead)
		next -= delta
		if next <= 0.0:
			next = randf_range(7.0, 12.0)
			shout(SINGS[randi() % SINGS.size()], 5.0)
		for f in foes:
			if f.global_position.distance_to(global_position) < 13.0 and fmod(t + f.get_instance_id() % 7, 3.4) < delta:
				lose_one()

	func lose_one() -> void:
		if kegs <= 0:
			return
		kegs -= 1
		main.play_sfx("boom")
		main.spawn_burst(global_position + Vector3.UP * 1.5, Color(0.72, 0.42, 0.18), 24, 0.24)
		shout("THAT WAS A FULL ONE", 4.0)

	func bumped(hard: float) -> void:
		if hard > 3.0:
			lose_one()

	func left() -> float:
		return kegs / 10.0

	func how() -> String:
		return "Barrels: %d of 10%s" % [kegs, "      Keep the red sails off it" if not foes.is_empty() else ""]


class Rockets extends "res://scripts/tow.gd":
	## Two hundred rockets, and a man in a rowing boat with a pipe who'd love a closer look.
	const ASKS := ["ARE THOSE ROCKETS?", "IS THAT THE BIG KIND?", "HOLD ON, I'LL COME ALONGSIDE", "GOT A LIGHT? NO, I'VE GOT ONE", "I ONLY WANT A LOOK"]
	var left_ := 20
	var man: Node3D
	var man_v := Vector3.ZERO
	var next := 5.0
	var lit := 0.0

	func build() -> void:
		mass = 1.2
		wide = 2.6
		ring = Vector3(0, 0.75, -2.6)
		piece("wk_raft", Vector3.ZERO, 0.0, 1.15)
		for i in 7:
			var a := i * 2.4
			Toon.add(visual, Toon.cyl(0.13, 0.13, 1.0, 9), [Color(0.80, 0.22, 0.18), Color(0.95, 0.76, 0.30), Color(0.20, 0.46, 0.54)][i % 3], Vector3(cos(a) * 0.9, 1.05, sin(a) * 1.3), Vector3(8 * cos(a), 0, 8 * sin(a)))
			Toon.add(visual, Toon.cyl(0.0, 0.17, 0.3, 9), Color(0.93, 0.90, 0.82), Vector3(cos(a) * 0.9, 1.68, sin(a) * 1.3), Vector3(8 * cos(a), 0, 8 * sin(a)))
		piece("dg_crates", Vector3(0, 0.48, 0.2), 0.3, 0.42)
		who("ollie", "cower", Vector3(-1.2, 0.5, 1.6), 0.5)
		if shut:
			return
		man = Node3D.new()
		main.add_child(man)
		man.global_position = global_position + Vector3(0, 0, 60)
		var b := Beasts._scenery(man, "isle", DressScript.BASE, "pl_rowboat", Vector3(0, 0.1, 0), 0.0, 1.1, {9: Color(0.52, 0.40, 0.56)})
		b.visibility_range_end = 300.0
		Fighter.crew(man, "pike", "tiller", Vector3(0, 0.25, 0.4), 0.0, 0.95)
		var puff := CPUParticles3D.new()
		puff.position = Vector3(0.1, 1.75, -0.2)
		puff.amount = 14
		puff.lifetime = 2.2
		puff.gravity = Vector3(0, 0.5, 0)
		puff.initial_velocity_max = 0.4
		puff.mesh = Toon.sphere(0.12, 7, 4)
		puff.material_override = Toon.unshaded(Color(0.86, 0.86, 0.88, 0.5), true)
		man.add_child(puff)
		var spark := Toon.add(man, Toon.sphere(0.06, 6, 4), Color(1.0, 0.5, 0.2), Vector3(0.1, 1.62, -0.24))
		spark.material_override = Toon.unshaded(Color(1.0, 0.55, 0.2))

	func _exit_tree() -> void:
		if is_instance_valid(man):
			man.queue_free()

	func carry_on(delta: float) -> void:
		if not is_instance_valid(man):
			return
		var to: Vector3 = (global_position - man.global_position) * Vector3(1, 0, 1)
		var keen := 6.3 if to.length() > 24.0 else 5.4
		if vel.length() < 0.8 and pulled <= 0.0 and not main.towage.moving:
			keen = 0.0
		var way := to.normalized() * keen if to.length() > 3.5 else Vector3.ZERO
		man_v = man_v.lerp(way, clampf(delta * 0.9, 0.0, 1.0))
		var on := Land.afloat(man.global_position + man_v * delta, 2.0)
		man.global_position = Vector3(on.x, main.wave_height(on.x, on.z) * 0.7, on.z)
		if man_v.length() > 0.5:
			man.rotation.y = lerp_angle(man.rotation.y, atan2(-man_v.x, -man_v.z), clampf(delta * 2.0, 0.0, 1.0))
		next -= delta
		if next <= 0.0 and to.length() < 40.0 and keen > 0.0:
			next = randf_range(5.0, 9.0)
			main.hitmarks.shout(ASKS[randi() % ASKS.size()], man.global_position + Vector3.UP * 2.6)
		if to.length() < 9.0:
			lit += delta
			if lit > 0.9:
				lit = 0.0
				go()
		else:
			lit = maxf(lit - delta, 0.0)

	func go() -> void:
		if left_ <= 0:
			return
		left_ -= 1
		var from := global_position + Vector3(randf_range(-1, 1), 1.7, randf_range(-1, 1))
		main.play_sfx("whip")
		shout(["WHEEE", "THAT WAS ONE", "OOH", "PUT IT OUT"][randi() % 4])
		get_tree().create_timer(0.9).timeout.connect(func():
			var up := from + Vector3(randf_range(-8, 8), randf_range(14, 22), randf_range(-8, 8))
			main.spawn_burst(up, Color.from_hsv(randf(), 0.6, 1.0), 60, 0.4)
			main.play_sfx("boom"))

	func bumped(_hard: float) -> void:
		go()

	func left() -> float:
		return left_ / 20.0

	func how() -> String:
		var d := 99.0 if not is_instance_valid(man) else man.global_position.distance_to(global_position)
		return "Rockets: %d of 20%s" % [left_, "      Keep him away from it" if d < 22.0 else ""]


class Isle extends "res://scripts/tow.gd":
	## Two hermits on one very small island. You're taking half.
	var other: Node3D

	func build() -> void:
		mass = 2.6
		wide = 3.0
		bob = 0.25
		turns = false
		ring = Vector3(0, 1.4, -1.8)
		_half(visual, 1.0)
		who("pike", "sit", Vector3(0.3, 0.74, 0.4), 2.0)
		if shut:
			return
		other = Node3D.new()
		main.add_child(other)
		other.global_position = global_position + Vector3(0, 0, 3.4)
		_half(other, -1.0)
		Fighter.crew(other, "morel", "sit", Vector3(-0.3, 0.74, -0.2), 0.0, 0.95)

	func _half(n: Node3D, s: float) -> void:
		var sand := Toon.add(n, Toon.sphere(3.2, 22, 11), Color(0.90, 0.80, 0.56), Vector3(0, -1.2, 0), Vector3.ZERO, Vector3(1.0, 0.60, 0.74))
		sand.visibility_range_end = 320.0
		var g := Toon.add(n, Toon.sphere(2.1, 18, 9), Color(0.46, 0.64, 0.30), Vector3(0, -0.42, 0.1 * s), Vector3.ZERO, Vector3(1.0, 0.54, 0.76))
		g.visibility_range_end = 320.0
		Toon.add(n, Toon.cyl(0.12, 0.20, 3.4, 8), Color(0.56, 0.42, 0.28), Vector3(-1.0 * s, 2.1, -0.9 * s), Vector3(8, 0, 10 * s))
		for k in 7:
			var a := k * TAU / 7.0
			Toon.add(n, Toon.box(Vector3(0.34, 0.05, 1.7)), Color(0.36, 0.58, 0.28), Vector3(-1.28 * s, 3.75, -0.7 * s) + Vector3(sin(a), -0.18, cos(a)) * 0.8, Vector3(16, rad_to_deg(a), 0))

	func _exit_tree() -> void:
		if is_instance_valid(other):
			other.queue_free()

	func apart() -> float:
		return 0.0 if not is_instance_valid(other) else Vector2(global_position.x - other.global_position.x, global_position.z - other.global_position.z).length()

	func carry_on(_delta: float) -> void:
		if is_instance_valid(other):
			other.position.y = main.wave_height(other.position.x, other.position.z) * bob

	func how() -> String:
		return "Out of earshot: %d of %d m" % [mini(int(apart()), 160), 160]
