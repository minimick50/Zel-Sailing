extends Node3D
## Anything on the reef that goes about by itself. Most of them couldn't care less about you.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const FX = preload("res://scripts/fx.gd")

var main: Node
var level: Node3D
var kind := "turtle"
var id := ""
var mid := Vector3.ZERO        # what it keeps to, by the site
var room := 10.0
var size := 0.8
var health := 5
var dead := false
var t := 0.0
var puff := 0.0
var mode := "about"
var timer := 0.0
var hurt := 0.0
var v := Vector3.ZERO
var face := Vector3(0, 0, -1)
var from := Vector3.ZERO
var bit := false
var rig: Node3D
var parts: Array = []


func _ready() -> void:
	t = randf() * 40.0
	position = mid
	match kind:
		"turtle", "ray", "octopus", "seahorse", "puffer":
			rig = Beasts.make(self, kind)
			rig.scale = Vector3.ONE * {"turtle": 1.35, "ray": 2.1, "octopus": 1.15, "seahorse": 0.62, "puffer": 0.62}[kind]
		"moonfish", "gildfin":
			rig = Beasts.make(self, kind)
			rig.scale = Vector3.ONE * (1.5 if kind == "moonfish" else 1.2)
		"snapfin":
			rig = Beasts.make(self, "snapfin")
			rig.scale = Vector3.ONE * 1.15
			size = 1.0
			add_to_group("hittable")
			set_meta("hit_offset", 0.0)
			set_meta("danger", level.site.danger if level.site.has("danger") else 1)
		"clam":
			level._piece(self, "clam", Vector3(0, 0.28, 0), 0.0, 1.25)
			var lid := Node3D.new()
			lid.position = Vector3(0, 0.30, 0.69)
			add_child(lid)
			level._piece(lid, "clam_lid", Vector3.ZERO, 0.0, 1.25)
			var pearl := Toon.add(self, Toon.sphere(0.22, 16, 8), Color(1.0, 0.96, 0.94), Vector3(0, 0.40, -0.05))
			pearl.material_override = Toon.unshaded(Color(1.0, 0.94, 0.92))
			parts = [lid, pearl]


func seen_at() -> Vector3:
	return position + Vector3(0, 0.4, 0)


func _fins(a: String, amount: float, speed: float, lag := 0.0) -> void:
	for s in ["r", "l"]:
		var out := 1.0 if s == "r" else -1.0
		rig.joint(a + s).rotation = Vector3(0.18 * cos(t * speed - lag), 0, sin(t * speed - lag) * amount * out)


func _process(delta: float) -> void:
	if dead or not level.inside or not is_visible_in_tree():
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	var you: Vector3 = level.here()
	var off := you + Vector3.UP * 0.9 - position
	var was := position
	match kind:
		"turtle":
			var a := t * 0.13
			var glide := 0.5 + 0.5 * sin(t * 1.5)
			position = mid + Vector3(cos(a) * room, sin(a * 2.3) * 1.5, sin(a) * room * 0.75)
			_swim(position - was, delta, 2.0)
			_fins("fore_", 0.62 * (0.5 + 0.5 * glide), 1.5)
			_fins("hind_", 0.22, 1.5, 1.2)
			rig.joint("head").rotation = Vector3(0.10 * sin(t * 0.7), 0.22 * sin(t * 0.33), 0)
		"ray":
			var a := t * 0.16
			position = mid + Vector3(cos(a) * room, sin(a * 1.6) * 2.2, sin(a) * room * 0.8)
			_swim(position - was, delta, 2.0, 0.35)
			_fins("wing_", 0.34, 1.7)
			_fins("tip_", 0.44, 1.7, 0.9)
			rig.joint("tail").rotation = Vector3(0.10 * sin(t * 1.7), 0.14 * sin(t * 0.8), 0)
		"moonfish", "gildfin":
			var a := t * (0.12 if kind == "moonfish" else 0.34)
			position = mid + Vector3(cos(a) * room, sin(a * 1.9) * 1.4, sin(a) * room)
			_swim(position - was, delta, 3.0)
			for n in rig.joints:
				if n.contains("tail"):
					rig.joint(n).rotation.y = 0.35 * sin(t * (3.0 if kind == "moonfish" else 7.0))
		"seahorse":
			position = mid + Vector3(sin(t * 0.3) * room, sin(t * 0.9) * 0.22, cos(t * 0.23) * room)
			if off.length() < 6.0:
				_look(off, delta * 1.6)
			rig.joint("fin").rotation.y = 0.5 * sin(t * 26.0)
			rig.joint("tail").rotation.x = 0.16 * sin(t * 0.9)
			rig.joint("head").rotation.x = 0.12 * sin(t * 0.6)
		"puffer":
			position = mid + Vector3(sin(t * 0.22) * room, sin(t * 0.7) * 0.4, cos(t * 0.17) * room)
			var near := off.length() < 2.6
			if near and puff < 0.1:
				main.play_sfx("pop")
				main.spawn_burst(global_position, Color(0.85, 1.0, 1.0), 10, 0.1)
			puff = move_toward(puff, 1.0 if near else 0.0, delta * (6.0 if near else 0.35))
			rig.joint("body").scale = Vector3.ONE * lerpf(1.0, 1.75, smoothstep(0.0, 1.0, puff))
			if off.length() < 7.0:
				_look(off, delta * 2.0)
			_fins("fin_", 0.7, 16.0 if near else 9.0)
			rig.joint("tail").rotation.y = 0.5 * sin(t * (15.0 if near else 6.0))
		"octopus":
			_octopus(off, delta)
		"snapfin":
			_snapfin(off, delta)
		"clam":
			var k := fmod(t, 5.6)
			var wide := k < 2.9
			parts[0].rotation.x = move_toward(parts[0].rotation.x, -0.95 if wide else 0.0, delta * (1.5 if wide else 6.0))
			var full: bool = int(level.clams.get(id + str(mid.x), -9)) != main.day_count
			parts[1].visible = full
			var d := (you - position).length()
			if full and parts[0].rotation.x < -0.55 and d < 1.7:
				level.clams[id + str(mid.x)] = main.day_count
				main.glass += 45
				main.play_sfx("pearl")
				main.spawn_burst(global_position + Vector3.UP * 0.4, Color(1.0, 0.95, 0.95), 16, 0.12)
				main.hud.toast("A pearl. +45 doubloons. It'll have made another by tomorrow.", "quest", 4.0)
			elif not wide and parts[0].rotation.x < -0.35 and d < 1.3 and timer <= 0.0:
				timer = 1.5
				main.play_sfx("clang")
				main.player.take_damage(1, (you - position) * Vector3(1, 0, 1), true)
			return
	if rig != null:
		if hurt > 0.0 or kind == "snapfin":
			rig.mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)))
		rig.pose()


func _swim(step: Vector3, delta: float, quick: float, bank := 0.12) -> void:
	if step.length() < 0.0005:
		return
	var want := step.normalized()
	var turned := face.cross(want).y
	face = face.slerp(want, clampf(delta * quick, 0.0, 1.0)).normalized() if face.dot(want) > -0.97 else face.rotated(Vector3.UP, 0.1)
	rotation = Vector3(asin(clampf(face.y, -1, 1)) * 0.8, atan2(-face.x, -face.z), clampf(turned * 6.0, -1.0, 1.0) * bank)


func _look(way: Vector3, w: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), clampf(w, 0.0, 1.0))


func _octopus(off: Vector3, delta: float) -> void:
	## Sat on something, being the colour of it. Come too close and he goes and is somewhere else.
	var skin := Color(0.86, 0.38, 0.26)
	match mode:
		"about":
			position = position.lerp(mid, clampf(delta * 3.0, 0.0, 1.0))
			_look(off, delta * 1.2)
			var bold := smoothstep(7.0, 3.2, off.length())
			skin = level.site.get("rock", Color(0.5, 0.5, 0.5)).lerp(skin, bold)
			for k in 8:
				rig.joint("a%d" % k).rotation = Vector3(0.10 * sin(t * 0.9 + k * 1.3), 0.12 * sin(t * 0.6 + k), 0.08 * cos(t * 0.8 + k * 2.0))
				rig.joint("b%d" % k).rotation = Vector3(0.24 * sin(t * 1.1 + k * 1.9), 0.22 * sin(t * 0.8 + k * 0.7), 0)
			rig.joint("head").scale = Vector3.ONE * (1.0 + 0.04 * sin(t * 1.6))
			if off.length() < 2.0:
				mode = "off"
				timer = 1.5
				from = position
				# Anywhere but here.
				var best: Vector3 = mid
				for q in level.site.get("perches", []):
					if q.distance_to(level.here()) > best.distance_to(level.here()):
						best = q
				mid = best
				main.play_sfx("pop")
				main.play_sfx("whirr")
				FX.smoke(main, global_position + Vector3.UP * 0.4, 1.4, 12, Color(0.10, 0.08, 0.14))
				level.inked()
		"off":
			var k := smoothstep(0.0, 1.0, 1.0 - clampf(timer / 1.5, 0.0, 1.0))
			var was := position
			position = from.lerp(mid, k) + Vector3.UP * sin(k * PI) * 3.0
			var way := position - was
			if way.length() > 0.001:
				rotation.y = atan2(way.x, way.z)
			for j in 8:
				# All eight behind him, pushing.
				var a := (j + 0.5) * TAU / 8.0
				rig.joint("a%d" % j).rotation = Vector3(-cos(a), 0, -sin(a)) * (0.9 - 0.5 * absf(sin(k * 9.0)))
			skin = Color(0.94, 0.86, 0.80)
			if timer <= 0.0:
				mode = "about"
	if not parts.is_empty():
		skin = parts[0].lerp(skin, clampf(delta * 3.0, 0.0, 1.0))
	parts = [skin]
	var pal: PackedColorArray = rig.mat.get_shader_parameter("pal")
	pal[0] = skin
	pal[2] = skin.darkened(0.25)
	rig.mat.set_shader_parameter("pal", pal)


func _snapfin(off: Vector3, delta: float) -> void:
	var was := position
	match mode:
		"about", "gone":
			var a := t * 0.28
			var want := mid + Vector3(cos(a) * room, sin(a * 1.4) * 1.2, sin(a) * room) * (1.0 if mode == "about" else 1.9)
			position = position.lerp(want, clampf(delta * 1.1, 0.0, 1.0))
			if timer <= 0.0:
				if mode == "gone":
					mode = "about"
				elif off.length() < 8.5 and main.player.health > 0 and main.state == "play":
					mode = "look"
					timer = 1.0
					main.play_sfx("snarl")
		"look":
			face = face.slerp(off.normalized(), clampf(delta * 4.0, 0.0, 1.0)).normalized() if face.dot(off.normalized()) > -0.97 else face.rotated(Vector3.UP, 0.15)
			position -= face * delta * 0.5
			if timer <= 0.0:
				mode = "rush"
				timer = 0.85
				bit = false
				v = off.normalized() * 13.0
				main.play_sfx("swing")
		"rush":
			position += v * delta
			if not bit and off.length() < 1.35:
				bit = true
				if main.player.take_damage(1, v.normalized() * Vector3(1, 0, 1)):
					# Shield. Ow.
					hit(-v.normalized(), 1)
			if timer <= 0.0:
				mode = "about"
				timer = randf_range(2.6, 4.2)
	if mode != "look":
		_swim(position - was, delta, 5.0 if mode == "rush" else 2.6)
	else:
		rotation = Vector3(asin(clampf(face.y, -1, 1)), atan2(-face.x, -face.z), 0.06 * sin(t * 30.0))
	for n in rig.joints:
		if n.contains("tail"):
			rig.joint(n).rotation.y = 0.42 * sin(t * (16.0 if mode == "rush" else 5.0))


func hit(_dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.15 or kind != "snapfin":
		return
	health -= dmg
	hurt = 0.3
	main.play_sfx("hit")
	mode = "gone"
	timer = 5.0
	if health <= 0:
		dead = true
		remove_from_group("hittable")
		main.play_sfx("pop")
		main.spawn_burst(global_position, Color(0.7, 0.9, 1.0), 20, 0.16)
		main.enemy_drop(global_position, 1.0)
		visible = false
		get_tree().create_timer(60.0).timeout.connect(func():
			dead = false
			health = 5
			visible = true
			mode = "about"
			position = mid + Vector3(room * 2.0, 2, 0)
			add_to_group("hittable"))
