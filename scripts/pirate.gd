extends CharacterBody3D
## Redsail pirate: walks up, raises a cutlass, then slashes. Parries plain
## sword hits from the front half the time. Block the slash with the shield and he staggers,
## wide open. Shove him with his arm up and he drops the cutlass, and goes to get it; get there first.

const Toon = preload("res://scripts/toon.gd")
const Fighter = preload("res://scripts/fighter.gd")
const Gear = preload("res://scripts/gear.gd")

var main: Node
var player: Node3D
var home := Vector3.ZERO
var home_radius := 10.0
var size := 1.0
var health := 4
var dead := false

var mode := "idle"
var timer := 1.0
var face := Vector3(0, 0, -1)
var hurt := 0.0
var t := 0.0
var visual: Node3D
var body: Node3D
var parry_t := 0.0
var stars: Node3D
var parry_hinted := false
var frozen_crew := false
var truce := false              # stood by a flag, being paid by the hour
var errand := Vector3.INF      # somewhere he's got to get to first
var errand_done := Callable()
var errand_wait := 0.0         # before he sets off
var errand_hold := 0.0         # and once he's there
var errand_puff := 0.0
var round_t := 0.0
var round_way := 0.0
var dropped: Node3D = null     # his sword, if it isn't in his hand
var fled := 0.0                # seconds of running away left in him


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	if not truce:
		add_to_group("enemies")
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	var look := Fighter.raider(randi())
	var steel := {9: Color(0.5, 0.12, 0.12), 11: Color(0.66, 0.68, 0.72)}
	if frozen_crew:
		# The Jarl's drowned oarsmen: blue skin, rimed beards, lit eyes.
		look = {0: Color(0.47, 0.60, 0.68), 1: Color(0.80, 0.88, 0.93), 2: Color(0.22, 0.28, 0.36), 4: Color(0.60, 0.66, 0.70), 5: Color(0.20, 0.22, 0.28),
			9: Color(0.24, 0.36, 0.46), 12: Color(0.30, 0.40, 0.50), 13: Color(0.10, 0.10, 0.14, look[13].a), 14: Color(0.84, 0.93, 0.98), 15: Color(0.75, 0.92, 1.0)}
		steel = {9: Color(0.20, 0.30, 0.40), 11: Color(0.55, 0.78, 0.90)}
	body = Fighter.make(visual, "redsail", "cutlass", look, steel)
	if frozen_crew:
		body.rig.mat.set_shader_parameter("iris_color", Color(0.4, 0.95, 1.0))
		body.rig.mat.set_shader_parameter("eye_glow", 1.0)
		body.rig.mat.set_shader_parameter("blush_color", Color(0.3, 0.45, 0.6, 0.4))
	stars = Node3D.new()
	stars.position = Vector3(0, 2.15, 0)
	stars.visible = false
	visual.add_child(stars)
	for i in 3:
		var a := i * TAU / 3.0
		Toon.add(stars, Toon.sphere(0.1, 8, 4), Color(1.0, 0.95, 0.4), Vector3(cos(a) * 0.35, 0, sin(a) * 0.35))
	timer = randf_range(0.5, 1.5)


func _physics_process(delta: float) -> void:
	if fled > 0.0:
		_run_off(delta)
		return
	if dead:
		return
	if dropped != null:
		_mind_the_sword()
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	velocity.y -= 24.0 * delta
	var to_p: Vector3 = player.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	var p_home: Vector3 = player.global_position - home
	p_home.y = 0.0
	var aware: bool = p_home.length() < home_radius + 2.0 and dist < 15.0 and not player.in_boat \
		and player.health > 0 and main.state == "play" and not truce
	var move := Vector3.ZERO
	if errand != Vector3.INF and mode in ["idle", "approach", "windup"]:
		mode = "errand"
	match mode:
		"idle":
			if aware:
				mode = "approach"
				main.play_sfx("squawk")
			else:
				var from_home := home - global_position
				from_home.y = 0.0
				if from_home.length() > 3.0:
					move = from_home.normalized() * 2.0
					face = move.normalized()
		"errand":
			var way := (errand - global_position) * Vector3(1, 0, 1)
			if errand == Vector3.INF:
				mode = "approach"
			elif errand_wait > 0.0:
				errand_wait -= delta
				face = _turn(face, way.normalized(), clampf(5.0 * delta, 0.0, 1.0))
			elif way.length() < 1.3 and errand_hold > 0.0:
				# A deep breath. Hit him and he has to start it again.
				if errand_hold >= errand_puff:
					main.hitmarks.shout("DEEP BREATH", global_position + Vector3.UP * 2.6)
				errand_hold = errand_hold - delta if hurt <= 0.0 else errand_puff
			elif way.length() < 1.3:
				errand = Vector3.INF
				mode = "approach"
				if errand_done.is_valid():
					errand_done.call()
			else:
				var on := way.normalized()
				# Something in the way? Over it, or round it, one side and then the other.
				if round_t > 0.0:
					round_t -= delta
					on = on.rotated(Vector3.UP, round_way)
				elif is_on_wall():
					round_t = 0.5
					if is_on_floor():
						velocity.y = 7.2
					round_way = 1.35 if round_way <= 0.0 else -1.35
				move = on * 4.3
				face = _turn(face, on, clampf(10.0 * delta, 0.0, 1.0))
		"approach":
			if not aware:
				mode = "idle"
			elif dist < 5.0 and not main.might.my_turn(self):
				# Going round you with his sword out, waiting for somebody else to finish.
				var way := to_p.normalized()
				var side := way.cross(Vector3.UP) * (1.0 if get_instance_id() % 2 else -1.0)
				move = side * 1.5 + way * clampf(dist - 3.9, -1.0, 1.0) * 2.4
				face = _turn(face, way, clampf(8.0 * delta, 0.0, 1.0))
			elif dist > 2.1:
				move = to_p.normalized() * 3.4
				face = _turn(face, to_p.normalized(), clampf(8.0 * delta, 0.0, 1.0))
			elif timer <= 0.0:
				mode = "windup"
				timer = 0.55
			else:
				face = _turn(face, to_p.normalized(), clampf(8.0 * delta, 0.0, 1.0))
		"windup":
			face = _turn(face, to_p.normalized() if dist > 0.1 else face, clampf(5.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				_slash(to_p, dist)
				main.might.next(self)
		"slash":
			if timer <= 0.0:
				mode = "approach"
				timer = randf_range(0.6, 1.2)
		"staggered":
			stars.rotation.y += delta * 6.0
			if timer <= 0.0:
				mode = "approach"
				timer = 0.8
				stars.visible = false
	if hurt <= 0.0:
		velocity.x = move_toward(velocity.x, move.x * main.works.trudge(), 30.0 * delta)
		velocity.z = move_toward(velocity.z, move.z * main.works.trudge(), 30.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	main.might.step(self)
	var off := global_position - home
	off.y = 0.0
	if off.length() > home_radius:
		global_position -= off.normalized() * (off.length() - home_radius)
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(12.0 * delta, 0.0, 1.0))
	parry_t = maxf(parry_t - delta, 0.0)
	var act := "parry" if parry_t > 0.0 else str({"windup": "windup", "slash": "slash", "staggered": "stagger"}.get(mode, "idle"))
	body.animate(delta, act, Vector2(velocity.x, velocity.z).length() if hurt <= 0.0 else 0.0)
	var glow := clampf(hurt * 3.0, 0.0, 1.0)
	var col := Color(1, 1, 1, glow)
	if mode == "windup" and hurt <= 0.0:
		col = Color(1, 0.35, 0.25, 0.3 + 0.3 * sin(t * 30.0))
	body.flash(col)
	if global_position.y < -4.0:
		_die(false)


func _slash(to_p: Vector3, dist: float) -> void:
	mode = "slash"
	timer = 0.4
	main.play_sfx("swing")
	if dist < 2.7 and face.dot(to_p.normalized()) > 0.4 and absf(player.global_position.y - global_position.y) < 1.5:
		var had: int = player.health
		var blocked: bool = player.take_damage(1, to_p.normalized())
		if blocked or player.health < had:
			main.might.had_a_go(self)
		if blocked:
			mode = "staggered"
			timer = 1.6
			stars.visible = true
			velocity = -to_p.normalized() * 6.0 + Vector3.UP * 3.0
			hurt = 0.2


func off_guard() -> bool:
	return not dead and mode == "windup"


func caught(dir: Vector3, dmg: int) -> void:
	## Shoved with his arm up. The rest of him goes one way and the cutlass goes the other.
	hurt = 0.0
	mode = "staggered"
	health -= dmg
	main.spawn_burst(global_position + Vector3.UP * 1.0, Color(1, 0.95, 0.5), 12, 0.12)
	if health <= 0:
		_die(true)
		return
	timer = 1.4
	stars.visible = true
	hurt = 0.35
	velocity = dir * 5.0 + Vector3.UP * 3.0
	if dropped == null and not frozen_crew and not has_node("Guard"):
		_drop_it(dir)


func _drop_it(dir: Vector3) -> void:
	body.blade.visible = false
	dropped = Node3D.new()
	main.add_child(dropped)
	Gear.make(dropped, "cutlass")
	var side := dir.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	var to := global_position + side * 2.4 - dir * 0.6
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(to + Vector3.UP * 2.0, to + Vector3.DOWN * 4.0, 1))
	to.y = (hit.position.y if not hit.is_empty() else global_position.y) + 0.08
	dropped.global_position = global_position + Vector3.UP * 1.4
	var tw := dropped.create_tween()
	tw.tween_property(dropped, "global_position", (global_position + to) * 0.5 + Vector3.UP * 2.0, 0.18)
	tw.tween_property(dropped, "global_position", to, 0.18)
	tw.parallel().tween_property(dropped, "rotation", Vector3(0, randf() * TAU, 1.4), 0.36)
	main.play_sfx("clang")
	errand = to
	errand_done = func(): _pick_it_up(true)


func _mind_the_sword() -> void:
	if not is_instance_valid(dropped):
		dropped = null
		return
	if mode in ["windup", "slash"]:
		mode = "approach"
	if main.player.global_position.distance_to(dropped.global_position) < 1.1 and dropped.global_position.y < main.player.global_position.y + 0.8:
		main.hitmarks.shout("I'LL HAVE THAT", dropped.global_position + Vector3.UP * 1.6)
		main.play_sfx("chime")
		main.renown.count("disarmed")
		_pick_it_up(false)
		_give_up()


func _pick_it_up(his: bool) -> void:
	if is_instance_valid(dropped):
		dropped.queue_free()
	dropped = null
	errand = Vector3.INF
	errand_done = Callable()
	body.blade.visible = his


func _give_up() -> void:
	## Nobody's paying him to do this with his hands.
	dead = true
	for g in ["hittable", "enemies", "boarders"]:
		remove_from_group(g)
	stars.visible = false
	fled = 2.6
	main.enemy_drop(global_position + Vector3.UP * 0.6, 1.0)
	main.hitmarks.shout(["I'M OFF", "NOT WORTH IT", "I WANT MY MUM", "FINE. FINE."][randi() % 4], global_position + Vector3.UP * 2.4)


func _run_off(delta: float) -> void:
	fled -= delta
	var away: Vector3 = (global_position - player.global_position) * Vector3(1, 0, 1)
	var way := away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	velocity = Vector3(way.x * 6.4, velocity.y - 24.0 * delta, way.z * 6.4)
	main.might.step(self)
	face = way
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-way.x, -way.z), clampf(12.0 * delta, 0.0, 1.0))
	body.animate(delta, "idle", 6.4)
	if fled <= 0.0 or global_position.y < -1.0:
		main.spawn_burst(global_position + Vector3.UP * 0.9, Color(0.9, 0.94, 1.0), 14, 0.16)
		queue_free()


func tripped() -> void:
	if dead:
		return
	mode = "staggered"
	timer = 1.4
	stars.visible = true
	hurt = 0.3


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	if truce:
		main.lease.provoke(self)
	var from_front: bool = face.dot(-dir) > 0.3
	if dmg == 1 and from_front and mode in ["approach", "idle", "slash"] and randf() < 0.5:
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 1.1 + face * 0.6, Color(1.0, 0.95, 0.6), 8, 0.1)
		parry_t = 0.28
		hurt = 0.15
		velocity = dir * 2.5
		if not parry_hinted and not main.get_meta("pirate_hint", false):
			parry_hinted = true
			main.set_meta("pirate_hint", true)
			main.hud.show_message("Parried! Shove him when his arm's up (Q), or block it (F).", 3.0)
		return
	health -= dmg
	hurt = 0.35
	velocity = dir * 7.0 + Vector3.UP * 3.5
	main.spawn_burst(global_position + Vector3.UP * 1.0, Color(1, 0.95, 0.5), 10, 0.12)
	if health <= 0:
		_die(true)


func _die(drop: bool) -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.spawn_burst(global_position + Vector3.UP * 0.9, Color(0.75, 0.93, 1.0) if frozen_crew else Color(0.95, 0.4, 0.35), 26, 0.22)
	if drop:
		main.enemy_drop(global_position + Vector3.UP * 0.6, 1.3)
	if is_instance_valid(dropped):
		dropped.queue_free()
	main.play_sfx("pop")
	var tw := create_tween()
	tw.tween_property(visual, "rotation:x", -1.4, 0.25)
	tw.parallel().tween_property(visual, "scale", Vector3(1.1, 0.2, 1.1), 0.3)
	tw.tween_callback(queue_free)


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	if from.length_squared() < 0.0001 or to.length_squared() < 0.0001:
		return to.normalized() if to.length_squared() > 0.0001 else from
	if from.dot(to) > 0.9995:
		return to.normalized()
	if from.dot(to) < -0.999:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, w).normalized()
