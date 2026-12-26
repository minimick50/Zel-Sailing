extends CharacterBody3D
## "Bogtoad": a hopping, barnacle-crusted toad that guards an island.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")

var main: Node
var player: Node3D
var home := Vector3.ZERO
var home_radius := 10.0
var size := 1.0
var health := 3
var damage := 1
var color := Color(0.62, 0.35, 0.9)

var hop_timer := 0.0
var hurt_timer := 0.0
var dead := false
var mat: ShaderMaterial
var visual: Node3D
var rig: Node3D
var hop := 0.0
var face_dir := Vector3(0, 0, -1)
var winded := false
var wait_t := 0.0              # had a go; letting somebody else


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	collision_layer = 8
	collision_mask = 1
	hop_timer = randf_range(0.5, 2.0)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.55 * size
	cs.shape = sh
	cs.position.y = 0.55 * size
	add_child(cs)

	visual = Node3D.new()
	add_child(visual)
	visual.scale = Vector3.ONE * size
	var belly := color.lightened(0.5)
	belly.s *= 0.6
	rig = Beasts.make(visual, "toad", {0: color, 1: belly, 2: color.darkened(0.3), 4: Color(0.95, 0.50, 0.38).lerp(color.lightened(0.4), 0.2)})
	mat = rig.mat


func _pose_toad(delta: float) -> void:
	## Legs kick out behind on the way up, reach forward on the way down.
	var air := 0.0 if is_on_floor() else clampf(velocity.y / 7.0, -1.0, 1.0)
	hop = lerpf(hop, air, clampf(14.0 * delta, 0.0, 1.0))
	var up := maxf(hop, 0.0)
	var down := maxf(-hop, 0.0)
	var t := Time.get_ticks_msec() * 0.001 + float(get_instance_id() % 100)
	for side in ["l", "r"]:
		var out := 1.0 if side == "r" else -1.0
		rig.joint("hind_" + side).rotation = Vector3(-1.05 * up + 0.35 * down, 0, 0.25 * up * out)
		rig.joint("fore_" + side).rotation = Vector3(-0.55 * up + 0.75 * down, 0, 0.30 * (up + down) * out)
	var pant := 0.10 * maxf(sin(t * 3.1), 0.0) if not winded else 0.20 * absf(sin(t * 7.5))
	rig.joint("throat").scale = Vector3.ONE * (1.0 + pant)
	rig.pose()


func _physics_process(delta: float) -> void:
	if dead:
		return
	hurt_timer = maxf(hurt_timer - delta, 0.0)
	velocity.y -= 24.0 * delta

	var to_p := player.global_position - global_position
	to_p.y = 0.0
	var p_home := player.global_position - home
	p_home.y = 0.0
	var player_here: bool = p_home.length() < home_radius + 1.0 and not player.in_boat and player.health > 0 and main.state == "play" and not main.let_be(self)

	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
		hop_timer -= delta
		if hop_timer <= 0.0 and hurt_timer <= 0.0:
			var dir: Vector3
			var from_home := global_position - home
			from_home.y = 0.0
			if player_here and to_p.length() < 16.0:
				dir = to_p.normalized()
				hop_timer = randf_range(0.3, 0.6)
				wait_t = maxf(wait_t - 0.75, 0.0)
				if wait_t > 0.0 or not main.might.my_turn(self):
					# Hopping about at the edge of it, looking keen.
					var side := dir.cross(Vector3.UP) * (1.0 if get_instance_id() % 2 else -1.0)
					dir = (dir * clampf((to_p.length() - 4.6) * 0.6, -1.0, 1.0) + side * 0.8).normalized()
					hop_timer = randf_range(0.5, 1.0)
			elif from_home.length() > home_radius * 0.7:
				dir = -from_home.normalized()
				hop_timer = randf_range(0.8, 1.6)
			else:
				dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
				hop_timer = randf_range(0.8, 2.0)
			face_dir = dir
			var spd := 4.5 / sqrt(size)
			velocity = dir * spd + Vector3.UP * 6.5
	main.might.step(self)

	# Never leave the island: bounce back from the edge.
	var off := global_position - home
	off.y = 0.0
	if off.length() > home_radius:
		var n := off.normalized()
		var outward := velocity.dot(n)
		if outward > 0.0:
			velocity -= n * outward * 1.5

	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face_dir.x, -face_dir.z), clampf(10.0 * delta, 0.0, 1.0))
	var s := clampf(velocity.y * 0.035, -0.25, 0.3)
	if is_on_floor():
		s = -0.12 + sin(Time.get_ticks_msec() * 0.008) * 0.04
	if hurt_timer > 0.0:
		# Struck: flattened, then springs back.
		s = -0.42 * sin(clampf((0.35 - hurt_timer) / 0.35, 0.0, 1.0) * PI * 1.5 + 0.35) * hurt_timer / 0.35
	visual.scale = Vector3(1.0 - s * 0.6, 1.0 + s, 1.0 - s * 0.6) * size
	_pose_toad(delta)
	mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt_timer * 3.0, 0.0, 1.0)))

	var dist := (player.global_position - global_position)
	if player_here and Vector2(dist.x, dist.z).length() < 0.7 * size + 0.4 and dist.y > -0.5 and dist.y < 1.4 * size:
		var had: int = player.health
		var blocked: bool = player.take_damage(damage, to_p)
		if blocked:
			velocity = -Vector3(to_p.x, 0, to_p.z).normalized() * 9.0 / sqrt(size) + Vector3.UP * 4.0
			hurt_timer = 0.3
		if blocked or player.health < had:
			wait_t = 2.2
			main.might.had_a_go(self)

	if global_position.y < -4.0:
		die(false)


func tripped() -> void:
	hop_timer = maxf(hop_timer, 1.3)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt_timer > 0.2:
		return
	health -= dmg
	hurt_timer = 0.35
	velocity = dir * 9.0 / sqrt(size) + Vector3.UP * 5.0
	main.spawn_burst(global_position + Vector3.UP * 0.6 * size, Color(1, 0.95, 0.5), 10, 0.12)
	if health <= 0:
		die(true)
	elif health == 1 and not winded:
		_tire()


func _tire() -> void:
	## One blow from beaten: heavy lids and a heaving throat.
	if rig == null:
		return
	winded = true
	for side in [-1.0, 1.0]:
		var lid := SphereMesh.new()
		lid.radius = 0.176
		lid.height = 0.176
		lid.is_hemisphere = true
		lid.radial_segments = 14
		lid.rings = 5
		var at: Vector3 = Vector3(0.300 * side, 0.800, -0.325) - rig.joint("body").position
		Toon.add(rig.joint("body"), lid, color.darkened(0.12), at, Vector3(-28, 0, 14.0 * side))


func die(drop: bool) -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.spawn_burst(global_position + Vector3.UP * 0.5 * size, color.lightened(0.3), 24, 0.22 * size)
	if drop:
		main.enemy_drop(global_position + Vector3.UP * 0.6, size)
	main.play_sfx("pop")
	var tw := create_tween()
	tw.tween_property(visual, "scale", Vector3(1.6, 0.1, 1.6) * size, 0.12)
	tw.tween_callback(queue_free)
