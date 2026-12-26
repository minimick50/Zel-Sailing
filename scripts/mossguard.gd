extends CharacterBody3D
## Mossguard: a lumbering moss-grown stone sentry with a great wooden shield.
## Sword hits from the front thud off the shield. Get behind it while it turns,
## shove it off its overhead slam, blast the shield with a bomb, or rope the shield
## and lean the other way.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")

var main: Node
var player: Node3D
var home := Vector3.ZERO
var home_radius := 10.0
var size := 1.4
var health := 6
var dead := false
var has_shield := true

var mode := "idle"
var timer := 1.0
var face := Vector3(0, 0, -1)
var hurt := 0.0
var t := 0.0
var visual: Node3D
var rig: Node3D
var club := 0.2
var shield: Node3D
var mats: Array = []
var stars: Node3D
var hinted := false
var shield_mats: Array = []

const PLANK := Color(0.6, 0.4, 0.22)


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	add_to_group("snags")
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.65
	cap.height = 2.6
	cs.shape = cap
	cs.position.y = 1.3
	add_child(cs)
	visual = Node3D.new()
	visual.scale = Vector3.ONE * 1.25
	add_child(visual)
	rig = Beasts.make(visual, "mossguard")
	mats.append(rig.mat)
	shield = Beasts.piece(rig.joint("guard"), "moss_shield", {}, Vector3(0.25, -0.38, -0.58))
	shield_mats = [(shield as MeshInstance3D).material_override]
	mats.append_array(shield_mats)
	stars = Node3D.new()
	stars.position = Vector3(0, 2.5, 0)
	stars.visible = false
	visual.add_child(stars)
	for i in 3:
		var a := i * TAU / 3.0
		Toon.add(stars, Toon.sphere(0.11, 8, 4), Color(1.0, 0.95, 0.4), Vector3(cos(a) * 0.4, 0, sin(a) * 0.4))
	timer = randf_range(0.5, 1.5)


func _pose_guard(delta: float, walking: bool) -> void:
	## A heavy, rolling stride; the whole trunk goes into each swing of the maul.
	var s := sin(t * 7.0) if walking else 0.0
	var wind := clampf((-club - 0.2) / 2.7, 0.0, 1.0)
	var blow := clampf((club - 0.4) / 0.8, 0.0, 1.0)
	var ease := clampf(10.0 * delta, 0.0, 1.0)
	rig.joint("leg_l").rotation.x = lerpf(rig.joint("leg_l").rotation.x, s * 0.5, ease)
	rig.joint("leg_r").rotation.x = lerpf(rig.joint("leg_r").rotation.x, -s * 0.5, ease)
	rig.joint("club").rotation = Vector3(club, 0, 0.10)
	rig.joint("guard").rotation = Vector3(0.05 * sin(t * 1.4) + 0.12 * s, 0, -0.06)
	rig.joint("body").position.y = 0.80 + 0.04 * absf(cos(t * 7.0)) * (1.0 if walking else 0.0) + 0.010 * sin(t * 1.4)
	rig.joint("body").rotation = Vector3(0.14 * wind - 0.26 * blow, 0.18 * wind - 0.20 * blow + 0.06 * s, 0.05 * s)
	rig.joint("head").rotation = Vector3(0.16 * blow - 0.10 * wind, 0.12 * sin(t * 0.8), 0.05 * sin(t * 1.1))
	rig.pose()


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
	var p_home: Vector3 = player.global_position - home
	p_home.y = 0.0
	var aware: bool = p_home.length() < home_radius + 2.0 and dist < 14.0 and not player.in_boat \
		and player.health > 0 and main.state == "play" and not main.let_be(self)
	var move := Vector3.ZERO
	var club_goal := 0.2
	var turn_rate := 2.2 if has_shield else 3.5
	match mode:
		"idle":
			if aware:
				mode = "approach"
			else:
				var from_home := home - global_position
				from_home.y = 0.0
				if from_home.length() > 3.0:
					move = from_home.normalized() * 1.6
					face = _turn(face, move.normalized(), clampf(4.0 * delta, 0.0, 1.0))
		"approach":
			face = _turn(face, to_p.normalized(), clampf(turn_rate * delta, 0.0, 1.0))
			if not aware:
				mode = "idle"
			elif dist > 2.6:
				move = face * (2.4 if has_shield else 3.2)
			elif timer <= 0.0 and face.dot(to_p.normalized()) > 0.6:
				mode = "windup"
				timer = 0.85
		"windup":
			club_goal = -2.9
			face = _turn(face, to_p.normalized() if dist > 0.1 else face, clampf(1.5 * delta, 0.0, 1.0))
			if timer <= 0.0:
				_slam(to_p, dist)
		"slam":
			club_goal = 1.2
			if timer <= 0.0:
				mode = "approach"
				timer = randf_range(1.0, 1.6)
		"staggered":
			club_goal = 0.8
			stars.rotation.y += delta * 6.0
			visual.rotation.z = sin(t * 8.0) * 0.1
			if timer <= 0.0:
				mode = "approach"
				timer = 1.0
				stars.visible = false
				visual.rotation.z = 0.0
	if hurt <= 0.0:
		velocity.x = move_toward(velocity.x, move.x, 20.0 * delta)
		velocity.z = move_toward(velocity.z, move.z, 20.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	main.might.step(self)
	var off := global_position - home
	off.y = 0.0
	if off.length() > home_radius:
		global_position -= off.normalized() * (off.length() - home_radius)
	visual.rotation.y = atan2(-face.x, -face.z)
	club = lerpf(club, club_goal, clampf((28.0 if mode == "slam" else 8.0) * delta, 0.0, 1.0))
	var walking := Vector2(velocity.x, velocity.z).length() > 0.4
	_pose_guard(delta, walking)
	var glow := clampf(hurt * 3.0, 0.0, 1.0)
	var col := Color(1, 1, 1, glow)
	if mode == "windup" and hurt <= 0.0:
		col = Color(1, 0.35, 0.25, 0.3 + 0.3 * sin(t * 30.0))
	for m in mats:
		m.set_shader_parameter("flash", col)
	if global_position.y < -4.0:
		_die(false)


func _slam(to_p: Vector3, dist: float) -> void:
	mode = "slam"
	timer = 0.6
	main.play_sfx("boom")
	main.shake_camera(0.2)
	var hit_at: Vector3 = global_position + face * 1.9
	main.spawn_burst(hit_at + Vector3.UP * 0.2, Color(0.75, 0.7, 0.6), 18, 0.2)
	var rel: Vector3 = player.global_position - hit_at
	rel.y = 0.0
	if rel.length() < 2.2 and absf(player.global_position.y - global_position.y) < 1.5:
		var blocked: bool = player.take_damage(2, to_p.normalized() if dist > 0.1 else face)
		if blocked:
			mode = "staggered"
			timer = 1.2
			stars.visible = true


func _from_front(dir: Vector3) -> bool:
	return face.dot(-dir) > 0.2


func off_guard() -> bool:
	return not dead and mode == "windup"


func caught(dir: Vector3, dmg: int) -> void:
	hurt = 0.0
	_take(dir, dmg)
	if not dead:
		mode = "staggered"
		timer = 1.5
		stars.visible = true


func can_rope() -> bool:
	return not dead


func rope_point() -> Vector3:
	if has_shield:
		return shield.global_position
	return global_position + Vector3.UP * 1.2


func snag(way := Vector3.ZERO) -> void:
	if dead:
		return
	if has_shield:
		_lose_shield(way if way.length() > 0.1 else player.global_position - global_position)
		main.hud.show_message("That's its shield gone.", 2.0)
	mode = "staggered"
	timer = 1.6
	stars.visible = true
	hurt = 0.25


func _lose_shield(toward: Vector3) -> void:
	has_shield = false
	main.play_sfx("clang")
	var pos: Vector3 = shield.global_position
	var basis_now: Basis = shield.global_transform.basis
	shield.get_parent().remove_child(shield)
	main.add_child(shield)
	shield.global_transform = Transform3D(basis_now, pos)
	toward.y = 0.0
	var land: Vector3 = global_position + toward.normalized() * minf(toward.length() * 0.6, 3.0) + Vector3.UP * 0.1
	var tw := shield.create_tween()
	tw.tween_property(shield, "global_position", land + Vector3.UP * 1.4, 0.25)
	tw.tween_property(shield, "global_position", land, 0.25)
	tw.parallel().tween_property(shield, "rotation:x", -PI / 2.0, 0.25)
	tw.tween_interval(2.5)
	tw.tween_property(shield, "scale", Vector3(0.01, 0.01, 0.01), 0.4)
	tw.tween_callback(shield.queue_free)
	mats = mats.filter(func(m): return not shield_mats.has(m))
	for m in shield_mats:
		m.set_shader_parameter("flash", Color(1, 1, 1, 0))


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	if has_shield and _from_front(dir) and mode != "staggered":
		var axed: bool = main.might.weight > 2.0
		if dmg >= 3 or axed:
			_lose_shield(-dir)
			main.spawn_burst(shield.global_position if is_instance_valid(shield) else global_position + Vector3.UP, PLANK, 20, 0.2)
			main.hud.show_message("Your axe goes straight through its shield!" if axed else "The blast splintered its shield!", 2.0)
			mode = "staggered"
			timer = 1.4
			stars.visible = true
			hurt = 0.3
			return
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 1.1 + face * 0.8, Color(1.0, 0.95, 0.6), 8, 0.1)
		velocity = dir * 2.0
		hurt = 0.12
		if not hinted and not main.get_meta("mossguard_hint", false):
			hinted = true
			main.set_meta("mossguard_hint", true)
			main.hud.show_message("Its shield stops your sword! Get behind it, shove it when its arm's up (Q),\nor get a rope on the shield (X) and lean the other way.", 4.0)
		return
	_take(dir, dmg)


func _take(dir: Vector3, dmg: int) -> void:
	health -= dmg
	hurt = 0.35
	velocity = dir * 4.0 + Vector3.UP * 2.5
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 1.2, Color(0.7, 0.85, 0.5), 12, 0.14)
	if health <= 0:
		_die(true)


func _die(drop: bool) -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	remove_from_group("snags")
	main.spawn_burst(global_position + Vector3.UP * 1.0, Color(0.36, 0.6, 0.3), 30, 0.25)
	if drop:
		main.enemy_drop(global_position + Vector3.UP * 0.6, 1.6)
	main.play_sfx("pop")
	var tw := create_tween()
	tw.tween_property(visual, "rotation:x", 1.4, 0.4)
	tw.parallel().tween_property(visual, "scale", Vector3(1.1, 0.2, 1.1), 0.5)
	tw.tween_callback(queue_free)


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	if from.length_squared() < 0.0001 or to.length_squared() < 0.0001:
		return to.normalized() if to.length_squared() > 0.0001 else from
	if from.dot(to) > 0.9995:
		return to.normalized()
	if from.dot(to) < -0.999:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, w).normalized()


func tripped() -> void:
	if dead:
		return
	mode = "staggered"
	timer = 1.5
	stars.visible = true
