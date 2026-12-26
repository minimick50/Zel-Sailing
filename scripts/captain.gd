extends CharacterBody3D
## Captain Redmane of the Crimson Maw. A deck duel: parries most plain sword
## hits from the front, slashes in combos and lunges across the deck. Block a
## slash or lunge with your shield, shove him when his arm's up, or get a rope on
## him to break his guard. Hang back and he draws a pistol. Past half way he
## holds some of his swings to catch you out, whirls if you crowd him, and lights bombs.

const People = preload("res://scripts/people.gd")
const Toon = preload("res://scripts/toon.gd")
const Fighter = preload("res://scripts/fighter.gd")
const Gear = preload("res://scripts/gear.gd")
const FX = preload("res://scripts/fx.gd")
const Bolt = preload("res://scripts/bolt.gd")
const LobbedScript = preload("res://scripts/lobbed.gd")
const MusketeerScript = preload("res://scripts/musketeer.gd")

const MAX_HP := 28
const TELLS := ["windup", "lunge_wind", "draw", "lob", "whirl_wind"]

var main: Node
var ship: Node3D
var player: Node3D
var area_center := Vector3.ZERO
var area_half := Vector2(2.0, 8.0)
var size := 1.1
var health := MAX_HP
var dead := false

var mode := "idle"
var timer := 1.0
var face := Vector3(0, 0, 1)
var hurt := 0.0
var t := 0.0
var combo := 0
var lunge_dir := Vector3.ZERO
var lunge_hit := false
var summoned := false
var visual: Node3D
var body: Node3D
var parry_t := 0.0
var stars: Node3D
var hinted := false
var stuck := 0.0
var sidestep := 0.0
var sidestep_dir := Vector3.ZERO
var gun: Node3D
var sight: MeshInstance3D
var aim_at := Vector3.ZERO
var last := ""                 # what he did last at a distance, so he does something else
var crowded := 0.0             # how long you've been in his face
var ring: MeshInstance3D       # how far the whirl reaches
const WHIRL_R := 2.7

const COAT := Color(0.7, 0.1, 0.12)


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	set_meta("danger", 4)
	add_to_group("snags")
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 2.0
	cs.shape = cap
	cs.position.y = 1.0
	add_child(cs)
	visual = Node3D.new()
	visual.scale = Vector3.ONE * 1.18
	add_child(visual)
	body = Fighter.make(visual, "redmane", "cutlass", {}, {7: Color(0.2, 0.14, 0.14), 9: Color(0.58, 0.10, 0.13)})
	body.blade.scale = Vector3.ONE * 1.18
	Gear.make(body.j["head"], "hat_tricorn", {3: Color(0.13, 0.11, 0.14), 9: Color(0.58, 0.10, 0.13)}).scale = People.HAT * 1.08
	gun = Node3D.new()
	gun.rotation.x = -PI * 0.5
	gun.scale = Vector3.ONE * 1.25
	gun.visible = false
	body.j["hand_l"].add_child(gun)
	Gear.make(gun, "flintlock", {8: Color(0.95, 0.76, 0.36), 0: Color(0.30, 0.16, 0.12)})
	sight = MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.03, 0.03, 1.0)
	sight.mesh = sm
	sight.material_override = Toon.unshaded(Color(1.0, 0.2, 0.15, 0.55), true)
	sight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sight.visible = false
	main.add_child.call_deferred(sight)
	stars = Node3D.new()
	stars.position = Vector3(0, 2.4, 0)
	stars.visible = false
	visual.add_child(stars)
	for i in 3:
		var a := i * TAU / 3.0
		Toon.add(stars, Toon.sphere(0.1, 8, 4), Color(1.0, 0.95, 0.4), Vector3(cos(a) * 0.35, 0, sin(a) * 0.35))
	timer = 1.2


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	velocity.y -= 24.0 * delta
	var to_p: Vector3 = player.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	var dirp := to_p / maxf(dist, 0.01)
	var move := Vector3.ZERO
	var fury := health <= MAX_HP / 2
	match mode:
		"idle":
			face = _turn(face, dirp, clampf(4.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				mode = "approach"
				timer = 0.6
		"approach":
			face = _turn(face, dirp, clampf(7.0 * delta, 0.0, 1.0))
			crowded = crowded + delta if dist < 2.4 else maxf(crowded - delta * 2.0, 0.0)
			if dist > 2.1:
				move = dirp * (4.2 if fury else 3.6)
				if timer <= 0.0 and dist > 4.0:
					_from_afar(dist, fury)
			elif timer <= 0.0:
				if fury and crowded > 1.1:
					crowded = 0.0
					begin("whirl_wind", 0.62)
				else:
					combo = randi_range(1, 3 if fury else 2)
					# Past half way some of them hang in the air a moment longer than you'd like.
					_windup(0.86 if fury and randf() < 0.35 else 0.5)
		"windup":
			face = _turn(face, dirp, clampf(5.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				_slash(to_p, dist)
		"slash":
			if timer <= 0.0:
				combo -= 1
				if combo > 0:
					_windup(0.28)
				else:
					mode = "approach"
					timer = randf_range(0.7, 1.2)
		"lunge_wind":
			face = _turn(face, dirp, clampf(6.0 * delta, 0.0, 1.0))
			visual.position.y = sin(t * 30.0) * 0.03
			if timer <= 0.0:
				mode = "lunge"
				timer = 0.38
				lunge_dir = face
				lunge_hit = false
				main.play_sfx("swing")
		"lunge":
			move = lunge_dir * 14.0
			if not lunge_hit and dist < 1.6:
				lunge_hit = true
				var blocked: bool = player.take_damage(2, lunge_dir)
				if blocked:
					_stagger(1.8)
			if timer <= 0.0 and mode == "lunge":
				mode = "approach"
				timer = 0.9
		"draw":
			face = _turn(face, dirp, clampf(9.0 * delta, 0.0, 1.0))
			if timer > 0.22:
				aim_at = player.global_position + Vector3.UP * 1.0
			_sight(timer)
			if timer <= 0.0:
				_bang()
				begin("approach", 0.8)
		"lob":
			face = _turn(face, dirp, clampf(6.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				_lob()
				begin("approach", 1.3)
		"whirl_wind":
			face = _turn(face, dirp, clampf(3.0 * delta, 0.0, 1.0))
			if is_instance_valid(ring):
				ring.global_position = global_position + Vector3.UP * 0.07
				ring.material_override.set_shader_parameter("fill", 1.0 - clampf(timer / 0.62, 0.0, 1.0))
			if timer <= 0.0:
				begin("whirl", 0.42)
				main.play_sfx("swing")
				main.play_sfx("whirr")
				FX.shock_ring(main, global_position + Vector3.UP * 0.5, WHIRL_R)
				if dist < WHIRL_R and absf(player.global_position.y - global_position.y) < 1.5:
					if player.take_damage(2, dirp):
						_stagger(1.0)
		"whirl":
			visual.rotation.y += delta * 26.0
			face = Vector3(-sin(visual.rotation.y), 0, -cos(visual.rotation.y))
			if timer <= 0.0:
				begin("approach", 0.9)
		"staggered":
			stars.rotation.y += delta * 6.0
			if timer <= 0.0:
				mode = "approach"
				timer = 0.6
				stars.visible = false
	if sidestep > 0.0:
		sidestep -= delta
		if mode == "approach":
			move = sidestep_dir * 3.6
	if mode == "lunge":
		velocity.x = move.x
		velocity.z = move.z
	elif hurt <= 0.0:
		velocity.x = move_toward(velocity.x, move.x, 30.0 * delta)
		velocity.z = move_toward(velocity.z, move.z, 30.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	var before := global_position
	main.might.step(self)
	var moved := Vector2(global_position.x - before.x, global_position.z - before.z).length()
	if move.length() > 1.0 and moved < move.length() * delta * 0.25 and hurt <= 0.0:
		stuck += delta
		if stuck > 0.3:
			stuck = 0.0
			sidestep = 0.7
			var side := move.normalized().cross(Vector3.UP)
			sidestep_dir = side if randf() < 0.5 else -side
			if mode == "lunge":
				mode = "approach"
				timer = 0.6
	else:
		stuck = maxf(stuck - delta, 0.0)
	var local := global_position - area_center
	var cx := clampf(local.x, -area_half.x, area_half.x)
	var cz := clampf(local.z, -area_half.y, area_half.y)
	if cx != local.x or cz != local.z:
		global_position = area_center + Vector3(cx, local.y, cz)
	if mode != "lunge_wind":
		visual.position.y = 0.0
	gun.visible = mode == "draw"
	if mode != "draw":
		sight.visible = false
	if mode != "whirl_wind" and is_instance_valid(ring):
		ring.queue_free()
		ring = null
	if mode != "whirl":
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(14.0 * delta, 0.0, 1.0))
	parry_t = maxf(parry_t - delta, 0.0)
	var act := "parry" if parry_t > 0.0 else str({"windup": "windup", "slash": "slash", "staggered": "stagger", "lunge_wind": "lunge_wind", "lunge": "lunge", "draw": "pistol", "lob": "slam_wind", "whirl_wind": "lunge_wind", "whirl": "slash"}.get(mode, "idle"))
	body.animate(delta, act, Vector2(velocity.x, velocity.z).length() if hurt <= 0.0 and mode != "lunge" else 0.0)
	var col := Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0))
	if mode in TELLS and hurt <= 0.0:
		col = Color(1, 0.35, 0.25, 0.3 + 0.3 * sin(t * 30.0))
	body.flash(col)
	main.hud.set_boss("Captain Redmane", float(health) / MAX_HP)
	if not summoned and health <= MAX_HP / 2:
		summoned = true
		ship.summon_crew()


func begin(what: String, secs: float) -> void:
	mode = what
	timer = secs
	match what:
		"draw":
			main.play_sfx("tick")
		"lob":
			main.play_sfx("whirr")
		"whirl_wind":
			ring = Bolt.mark(main, global_position + Vector3.UP * 0.07, WHIRL_R, "weight")


func _from_afar(dist: float, fury: bool) -> void:
	## Something to be going on with while you keep your distance. Never the same thing twice running.
	var could: Array = ["draw"]
	if dist < 8.0:
		could.append("lunge_wind")
	if fury:
		could.append("lob")
	could.erase(last)
	if could.is_empty() or randf() > 0.6:
		timer = 0.4
		return
	last = could.pick_random()
	begin(last, {"draw": 0.95, "lunge_wind": 0.6, "lob": 0.6}[last])


func _muzzle() -> Vector3:
	return gun.global_transform * Vector3(0, 0.088, -0.47)


func _sight(left: float) -> void:
	var from := _muzzle()
	var d := aim_at - from
	sight.visible = d.length() > 0.6 and (left > 0.4 or fmod(left, 0.14) > 0.05)
	if sight.visible:
		sight.global_position = from + d * 0.5
		sight.look_at(aim_at, Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT)
		sight.scale = Vector3(1, 1, d.length())


func _bang() -> void:
	var from := _muzzle()
	var dir := (aim_at - from).normalized()
	main.play_sfx("boom")
	FX.muzzle(main, from, dir, Color(1.0, 0.72, 0.30), 0.85)
	var ball := MusketeerScript.MusketBall.new()
	ball.main = main
	ball.velocity = dir * 30.0
	main.add_child(ball)
	ball.global_position = from


func _lob() -> void:
	## One where you are and one where you'd like to be.
	main.play_sfx("swing")
	var from := global_position + Vector3.UP * 1.9
	var p := player.global_position
	var along := Vector3(0, 0, 1.0 if p.z < area_center.z else -1.0) if area_half.x < area_half.y else (area_center - p) * Vector3(1, 0, 1)
	along = along.normalized() if along.length() > 0.1 else Vector3.RIGHT
	for at in [p, p + along * 4.6]:
		var b := LobbedScript.new()
		b.main = main
		b.shooter = self
		b.fuse = 0.95
		main.add_child(b)
		b.global_position = from
		var to: Vector3 = at - from
		var flight := clampf(Vector2(to.x, to.z).length() / 9.0, 0.45, 1.0)
		b.velocity = Vector3(to.x, to.y + 8.0 * flight * flight, to.z) / flight


func _exit_tree() -> void:
	for n in [sight, ring]:
		if is_instance_valid(n):
			n.queue_free()


func _windup(time: float) -> void:
	mode = "windup"
	timer = time


func _slash(to_p: Vector3, dist: float) -> void:
	mode = "slash"
	timer = 0.3
	main.play_sfx("swing")
	if dist < 2.8 and face.dot(to_p.normalized()) > 0.4 and absf(player.global_position.y - global_position.y) < 1.5:
		var blocked: bool = player.take_damage(1, to_p.normalized())
		if blocked:
			_stagger(1.3)
			velocity = -to_p.normalized() * 5.0 + Vector3.UP * 2.5


func _stagger(time: float) -> void:
	mode = "staggered"
	combo = 0
	timer = time
	stars.visible = true
	hurt = 0.2


func off_guard() -> bool:
	return not dead and mode in ["windup", "lunge_wind", "whirl_wind"]


func caught(dir: Vector3, dmg: int) -> void:
	hurt = 0.0
	_take(dir, dmg)
	if not dead:
		_stagger(1.5)


func can_rope() -> bool:
	return not dead and mode != "staggered"


func rope_point() -> Vector3:
	return global_position + Vector3.UP * 1.3


func snag(_way := Vector3.ZERO) -> void:
	if dead:
		return
	main.play_sfx("clang")
	main.hud.show_message("Off his feet!", 1.5)
	_stagger(1.6)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	var from_front: bool = face.dot(-dir) > 0.25
	if dmg <= 2 and from_front and mode in ["approach", "idle", "slash"] and randf() < 0.7:
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 1.2 + face * 0.6, Color(1.0, 0.95, 0.6), 8, 0.1)
		parry_t = 0.28
		hurt = 0.15
		velocity = dir * 2.0
		if mode != "slash" and randf() < 0.5:
			combo = 1
			_windup(0.25)
		if not hinted:
			hinted = true
			main.hud.show_message("He parries! Block his slashes (F), shove him when his arm's up (Q),\nor get a rope on him (X) and pull.", 3.5)
		return
	_take(dir, dmg)


func _take(dir: Vector3, dmg: int) -> void:
	health -= dmg
	hurt = 0.35
	velocity = dir * 6.0 + Vector3.UP * 3.0
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 1.1, Color(1, 0.95, 0.5), 12, 0.12)
	if health <= 0:
		_die()


func _die() -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	remove_from_group("snags")
	main.hud.set_boss("", 0.0)
	main.spawn_burst(global_position + Vector3.UP * 1.0, COAT, 30, 0.22)
	main.play_sfx("pop")
	var tw := create_tween()
	tw.tween_property(visual, "rotation:x", -1.4, 0.35)
	tw.parallel().tween_property(visual, "scale", Vector3(1.2, 0.3, 1.2), 0.4)
	tw.tween_callback(queue_free)
	ship.on_captain_defeated()


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	if from.length_squared() < 0.0001 or to.length_squared() < 0.0001:
		return to.normalized() if to.length_squared() > 0.0001 else from
	if from.dot(to) > 0.9995:
		return to.normalized()
	if from.dot(to) < -0.999:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, w).normalized()


func tripped() -> void:
	if not dead:
		_stagger(1.5)
