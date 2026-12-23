extends Node3D
## The Thunderhawk: boss of the Sky Temple.
## Circles high and throws storm-feather darts (swing your sword or raise your
## shield to bat them back at it). Then it does one of these: dives on you, rakes the whole
## platform from edge to edge, or calls lightning down where you stand. Block a dive or a rake
## with your shield and it crashes, dazed. Past half way it dives twice, and hangs off
## the edge beating up a gale to blow you off the other side.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const BirdScript = preload("res://scripts/divebird.gd")
const FoamScript = preload("res://scripts/foamball.gd")
const Bolt = preload("res://scripts/bolt.gd")
const FX = preload("res://scripts/fx.gd")

const MAX_HP := 30

var main: Node
var arena_center := Vector3.ZERO
var arena_r := 12.0
var nest: Node                 # who wants to know when it's beaten, if not the Sky Temple
var health := MAX_HP
var size := 2.2
var dead := false
var active := false

var mode := "circle"
var ang := 0.0
var timer := 3.0
var shot_timer := 1.5
var dive_from := Vector3.ZERO
var dive_to := Vector3.ZERO
var dive_t := 0.0
var hurt := 0.0
var flap_t := 0.0
var visual: Node3D
var rig: Node3D
var fold := 0.0
var beat := 0.0
var mat: ShaderMaterial
var stars: Node3D
var hinted := false
var last := ""                 # what it did last, so it does something else
var bag: Array = []
var wild := false
var again := 0                 # dives or passes still to come
var strikes: Array = []
var to_call := 0
var call_t := 0.0
var furious := false
var puff := 0.0
const STRIKE_R := 1.8


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("enemies")
	set_meta("hit_offset", 0.0)
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, "thunderhawk")
	rig.scale = Vector3.ONE * 2.6
	mat = rig.mat
	stars = Node3D.new()
	stars.position = Vector3(0, 1.6, -0.9)
	stars.visible = false
	visual.add_child(stars)
	for i in 4:
		var a := i * TAU / 4.0
		Toon.add(stars, Toon.sphere(0.16, 8, 4), Color(1.0, 0.95, 0.4), Vector3(cos(a) * 0.7, 0, sin(a) * 0.7))
	global_position = _circle_pos()


func _circle_pos() -> Vector3:
	return arena_center + Vector3(cos(ang) * 9.5, 7.5 + sin(ang * 2.0) * 0.8, sin(ang) * 9.5)


func _process(delta: float) -> void:
	if dead:
		return
	var p: Node3D = main.player
	var dp := p.global_position - arena_center
	var on_arena: bool = Vector2(dp.x, dp.z).length() < arena_r + 1.5 and dp.y > -3.0 and dp.y < 14.0 and p.health > 0
	if on_arena and not active:
		active = true
		mode = "circle"
		timer = 2.5
		main.play_sfx("squawk")
		main.hud.show_message("The Thunderhawk!\nBat its feathers back, and block its dive with your shield!", 4.0)
	elif not on_arena and active and mode != "stunned":
		active = false
		again = 0
		to_call = 0
		_clear_path()
		if mode != "climb":
			mode = "climb"
			timer = 1.2
		main.hud.set_boss("", 0.0)
	hurt = maxf(hurt - delta, 0.0)
	timer -= delta
	flap_t += delta * (15.0 if mode == "gale" else (9.0 if mode in ["circle", "climb", "call", "line"] else 3.0))
	var down := mode == "stunned" or mode == "landed"
	beat = lerpf(beat, -0.42 if down else (0.25 if mode == "dive" else (0.12 if mode == "rake" else sin(flap_t) * 0.55)), clampf(14.0 * delta, 0.0, 1.0))
	fold = move_toward(fold, 0.80 if mode == "dive" else (0.45 if down else 0.0), delta * 4.0)
	BirdScript.pose_bird(rig, beat, fold, 1.0 if mode in ["dive", "landed", "warn", "line", "rake"] else 0.0, 0.55 if mode in ["warn", "dive"] else 0.0, flap_t)
	if active:
		main.hud.set_boss("The Thunderhawk", float(health) / MAX_HP)
	var phase2 := health <= MAX_HP / 2
	_update_strikes(delta)
	if phase2 and not furious and mode in ["circle", "climb"]:
		furious = true
		main.sky_flash = 1.0
		main.play_sfx("thunder")
		main.play_sfx("squawk")
		main.shake_camera(0.4)
		main.hud.show_message("The sky's gone the colour of a bruise. It's angry now.", 2.6)
		begin("call")
	match mode:
		"circle":
			ang += delta * (0.75 if phase2 else 0.55)
			global_position = global_position.lerp(_circle_pos(), clampf(delta * 3.0, 0.0, 1.0))
			_face_toward(global_position + Vector3(-sin(ang), 0, cos(ang)), delta)
			if active:
				shot_timer -= delta
				if shot_timer <= 0.0:
					shot_timer = 1.1 if phase2 else 1.5
					_shoot(phase2)
				if timer <= 0.0:
					_choose(phase2)
		"warn":
			_face_toward(p.global_position, delta)
			global_position += Vector3.UP * delta * 1.5
			if timer <= 0.0:
				mode = "dive"
				dive_t = 0.0
				dive_from = global_position
				dive_to = p.global_position + Vector3.UP * 0.9
		"dive":
			dive_t += delta / (0.75 if phase2 else 0.95)
			var k := clampf(dive_t, 0.0, 1.0)
			global_position = dive_from.lerp(dive_to, k * k)
			var dd := p.global_position + Vector3.UP * 0.9 - global_position
			if dd.length() < 1.9:
				var dir := -dd
				dir.y = 0.0
				var blocked: bool = p.take_damage(2, dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD)
				if blocked:
					_crash(3.2)
					main.hud.show_message("Blocked! It's dazed, strike now!", 2.0)
				else:
					_land(1.2)
			elif k >= 1.0:
				_land(1.6 if again <= 0 else 0.45)
		"call":
			# Hangs overhead, wings wide, and the lightning walks after you.
			_face_toward(p.global_position, delta)
			global_position = global_position.lerp(_circle_pos() + Vector3.UP * 0.8, clampf(delta * 2.0, 0.0, 1.0))
			call_t -= delta
			if to_call > 0 and call_t <= 0.0:
				to_call -= 1
				call_t = 0.34 if phase2 else 0.55
				_call_down()
			if to_call <= 0 and strikes.is_empty():
				mode = "climb"
				timer = 0.8
		"line":
			# Off to one side and low, lining you up.
			global_position = global_position.lerp(dive_from, clampf(delta * 4.5, 0.0, 1.0))
			_face_toward(dive_to, delta * 2.0)
			for st in strikes:
				if st.kind == "path":
					st.mark.material_override.set_shader_parameter("fill", clampf(1.0 - timer / 1.15, 0.0, 1.0))
			if timer <= 0.0:
				mode = "rake"
				dive_t = 0.0
				dive_from = global_position
				_clear_path()
				main.play_sfx("squawk")
				main.play_sfx("whirr")
		"rake":
			dive_t += delta / (0.72 if phase2 else 0.9)
			var rk := clampf(dive_t, 0.0, 1.0)
			global_position = dive_from.lerp(dive_to, rk)
			_face_toward(dive_to, delta * 3.0)
			var rd := p.global_position + Vector3.UP * 0.9 - global_position
			if rd.length() < 2.0 and dive_t < 1.0:
				var rdir := (dive_to - dive_from) * Vector3(1, 0, 1)
				if p.take_damage(2, rdir.normalized()):
					again = 0
					_crash(3.2)
					main.hud.show_message("Stopped it dead! Strike now!", 2.0)
			if mode == "rake" and rk >= 1.0:
				if again > 0:
					again -= 1
					begin("line")
				else:
					mode = "climb"
					timer = 1.2
		"gale":
			global_position = global_position.lerp(dive_from, clampf(delta * 3.0, 0.0, 1.0))
			_face_toward(arena_center, delta * 2.0)
			if timer < 3.0:
				_blow(delta)
			if timer <= 0.0:
				mode = "climb"
				timer = 1.0
		"landed", "stunned":
			if mode == "stunned":
				stars.rotation.y += delta * 6.0
				visual.rotation.z = sin(flap_t * 3.0) * 0.15
			if timer <= 0.0:
				stars.visible = false
				visual.rotation.z = 0.0
				if mode == "landed" and again > 0:
					again -= 1
					begin("warn")
				else:
					again = 0
					mode = "climb"
					timer = 1.2
		"climb":
			ang += delta * 0.5
			global_position = global_position.lerp(_circle_pos(), clampf(delta * 2.2, 0.0, 1.0))
			if timer <= 0.0:
				mode = "circle"
				timer = randf_range(3.5, 5.0) if not phase2 else randf_range(2.5, 3.5)
	var glow := clampf(hurt * 3.0, 0.0, 1.0)
	var tell := Color(1, 1, 1)
	if mode in ["warn", "line"]:
		glow = maxf(glow, 0.5 + 0.4 * sin(main.time * 19.0))
		tell = Color(1, 0.9, 0.3)
	elif mode in ["call", "gale"]:
		glow = maxf(glow, 0.3 + 0.25 * sin(main.time * 24.0))
		tell = Color(0.55, 0.85, 1.0)
	mat.set_shader_parameter("flash", Color(tell.r, tell.g, tell.b, glow))


func _choose(phase2: bool) -> void:
	## A dive to begin with, and after that everything once before anything twice.
	if bag.is_empty() or (phase2 and not wild):
		wild = phase2
		bag = ["warn", "line", "call", "gale"] if phase2 else ["warn", "line", "call"]
		bag.shuffle()
		if not hinted:
			bag.erase("warn")
			bag.append("warn")
		elif bag.back() == last:
			bag.push_front(bag.pop_back())
	hinted = true
	last = bag.pop_back()
	if last in ["warn", "line"]:
		again = 1 if phase2 else 0
	begin(last)


func begin(what: String) -> void:
	mode = what
	var p: Node3D = main.player
	match what:
		"warn":
			last = "warn"
			timer = 0.8 if again > 0 or not furious else 0.6
			main.play_sfx("squawk")
		"call":
			to_call = 6 if furious else 3
			call_t = 0.4
			main.play_sfx("wind")
		"line":
			timer = 1.15
			# From whichever side it's nearer, straight through where you are, and out the other side.
			var to: Vector3 = (p.global_position - global_position) * Vector3(1, 0, 1)
			to = to.normalized() if to.length() > 0.5 else Vector3.FORWARD
			var mid: Vector3 = p.global_position * Vector3(1, 0, 1)
			var c := arena_center * Vector3(1, 0, 1)
			var b := (mid - c).dot(to)
			var reach := arena_r + 4.0
			var half := sqrt(maxf(b * b - (mid - c).length_squared() + reach * reach, 1.0))
			dive_from = mid + to * (-b - half) + Vector3.UP * (arena_center.y + 1.25)
			dive_to = mid + to * (-b + half) + Vector3.UP * (arena_center.y + 1.25)
			for k in 9:
				var at := dive_from.lerp(dive_to, (k + 0.5) / 9.0)
				if Vector2(at.x - c.x, at.z - c.z).length() < arena_r - 0.8:
					at.y = arena_center.y + 0.08
					strikes.append({"pos": at, "t": 99.0, "full": 1.0, "kind": "path", "mark": Bolt.mark(main, at, 1.5, "weight")})
			main.play_sfx("whirr")
		"gale":
			timer = 3.7
			var out: Vector3 = (global_position - arena_center) * Vector3(1, 0, 1)
			out = out.normalized() if out.length() > 0.5 else Vector3.FORWARD
			dive_from = arena_center + out * (arena_r + 1.5) + Vector3.UP * 3.0
			main.play_sfx("squawk")
			main.hud.show_message("Hold on! Lean into it, or get your shield up.", 2.2)


func _call_down() -> void:
	var p: Vector3 = main.player.global_position
	var at := Vector3(p.x, arena_center.y + 0.08, p.z)
	var v: Vector3 = main.player.velocity
	if to_call % 3 == 1:
		at += Vector3(v.x, 0, v.z).limit_length(7.0) * 0.45
	var off := (at - arena_center) * Vector3(1, 0, 1)
	at = Vector3(arena_center.x, at.y, arena_center.z) + off.limit_length(arena_r - 1.2)
	strikes.append({"pos": at, "t": 0.95, "full": 0.95, "kind": "bolt", "mark": Bolt.mark(main, at, STRIKE_R)})


func _update_strikes(delta: float) -> void:
	for st in strikes.duplicate():
		if st.kind == "path":
			continue
		st.t -= delta
		if st.t > 0.0:
			st.mark.material_override.set_shader_parameter("fill", 1.0 - st.t / st.full)
			continue
		Bolt.strike(main, st.pos, {"width": 2.4})
		st.mark.queue_free()
		strikes.erase(st)
		main.play_sfx("thunder")
		main.shake_camera(0.25)
		var d: Vector3 = main.player.global_position - st.pos
		if not dead and Vector2(d.x, d.z).length() < STRIKE_R and d.y < 3.0:
			main.player.take_damage(2, Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else Vector3.FORWARD, true)


func _clear_path() -> void:
	for st in strikes.duplicate():
		if st.kind == "path":
			st.mark.queue_free()
			strikes.erase(st)


func _blow(delta: float) -> void:
	## Wind off its wings. A raised shield takes most of it.
	var p: Node3D = main.player
	var away: Vector3 = (p.global_position - global_position) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	if p.global_position.y > arena_center.y - 1.0 and p.roll_timer <= 0.0:
		var shove: float = 1.6 if p.blocks(away) else 4.2
		if p.knock.length() < shove + 0.6:
			p.knock = away * shove
	puff -= delta
	if puff <= 0.0:
		puff = 0.16
		var side := away.cross(Vector3.UP) * randf_range(-4.0, 4.0)
		main.spawn_burst(global_position + side + away * 2.0 + Vector3.DOWN * 1.4, Color(0.88, 0.95, 1.0), 6, 0.16)
	shot_timer -= delta
	if shot_timer <= 0.0:
		shot_timer = 1.0
		_shoot(false)
		main.play_sfx("wind")


func _exit_tree() -> void:
	for st in strikes:
		if is_instance_valid(st.mark):
			st.mark.queue_free()


func _face_toward(pt: Vector3, delta: float) -> void:
	var d := pt - global_position
	d.y = 0.0
	if d.length() > 0.1:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-d.x, -d.z), clampf(6.0 * delta, 0.0, 1.0))


func _shoot(spread: bool) -> void:
	var p: Node3D = main.player
	var target := p.global_position + Vector3.UP * 0.9
	var dirs := [0.0] if not spread else [-0.25, 0.0, 0.25]
	for off in dirs:
		var f := FoamScript.new()
		f.main = main
		f.gravity = 0.0
		f.shooter = self
		f.tint = Color(0.75, 0.8, 1.0)
		var v: Vector3 = (target - global_position).normalized() * 11.0
		f.velocity = v.rotated(Vector3.UP, off)
		f.life = 3.5
		main.add_child(f)
		f.global_position = global_position + Vector3.DOWN * 0.4
	main.play_sfx("whirr")


func _land(time: float) -> void:
	mode = "landed"
	timer = time
	global_position.y = arena_center.y + 1.2
	main.spawn_burst(global_position, Color(0.9, 0.9, 1.0), 20, 0.25)
	main.shake_camera(0.3)


func _crash(time: float) -> void:
	_land(time)
	mode = "stunned"
	stars.visible = true
	main.play_sfx("hit")


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	if mode != "stunned" and mode != "landed":
		dmg = mini(dmg, 2)
	health -= dmg
	hurt = 0.35
	main.spawn_burst(global_position, Color(1, 0.95, 0.5), 14, 0.15)
	main.play_sfx("hit")
	if mode == "circle" or mode == "climb":
		global_position += dir * 0.8
	if health <= 0:
		_die()


func _die() -> void:
	dead = true
	_clear_path()
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.hud.set_boss("", 0.0)
	main.spawn_burst(global_position, Color(0.85, 0.9, 1.0), 60, 0.35)
	main.spawn_burst(global_position, Color(1.0, 0.85, 0.3), 40, 0.25)
	main.play_sfx("thunder")
	main.shake_camera(0.6)
	(nest if nest != null else main).on_hawk_defeated()
	var tw := create_tween()
	tw.tween_property(visual, "scale", Vector3(1.8, 0.05, 1.8), 0.25)
	tw.tween_callback(queue_free)
