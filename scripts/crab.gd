extends CharacterBody3D
## Spitter Crab: scuttles sideways, keeps its distance and spits foam balls.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const FoamScript = preload("res://scripts/foamball.gd")

var main: Node
var player: Node3D
var home := Vector3.ZERO
var home_radius := 10.0
var size := 1.0
var health := 2
var dead := false
var stun := 0.0
var hurt_timer := 0.0
var spit_timer := 2.0
var strafe := 1.0
var strafe_timer := 1.5
var visual: Node3D
var mat: ShaderMaterial
var rig: Node3D
var raise := 0.0
var t := 0.0


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	collision_layer = 8
	collision_mask = 1
	spit_timer = randf_range(1.5, 3.0)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.5
	cs.shape = sh
	cs.position.y = 0.5
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, "crab")
	mat = rig.mat


static func pose_crab(r: Node3D, t: float, pace: float, lift_claws: float) -> void:
	## Six legs step in waves, claws snip, eyes wander.
	for side in ["l", "r"]:
		var out := 1.0 if side == "r" else -1.0
		for k in 3:
			var a := t * 17.0 + k * 2.1 + (0.0 if side == "r" else PI)
			r.joint("leg%d_%s" % [k, side]).rotation = Vector3(0, sin(a) * 0.32 * pace, maxf(cos(a), 0.0) * 0.34 * pace * out)
		r.joint("claw_" + side).rotation = Vector3(lift_claws + sin(t * 2.6 + out) * 0.08, 0.10 * out * sin(t * 1.7), 0)
		r.joint("pinch_" + side).rotation.x = -0.10 - 0.28 * maxf(sin(t * 4.3 + out * 1.4), 0.0) - 0.35 * maxf(lift_claws, 0.0)
		r.joint("eye_" + side).rotation = Vector3(0.10 * sin(t * 1.3 + out), 0, 0.12 * sin(t * 0.9 + out * 2.0))
	r.joint("body").position.y = 0.45 + 0.025 * absf(sin(t * 17.0)) * pace + 0.012 * sin(t * 2.2)
	r.pose()


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	hurt_timer = maxf(hurt_timer - delta, 0.0)
	stun = maxf(stun - delta, 0.0)
	velocity.y -= 24.0 * delta
	var to_p := player.global_position - global_position
	to_p.y = 0.0
	var p_home := player.global_position - home
	p_home.y = 0.0
	var aware: bool = p_home.length() < home_radius + 4.0 and not player.in_boat and player.health > 0 and main.state == "play" and to_p.length() < 20.0 and not main.let_be(self)
	var move := Vector3.ZERO
	if aware:
		var fwd := to_p.normalized()
		var side := fwd.cross(Vector3.UP)
		strafe_timer -= delta
		if strafe_timer <= 0.0:
			strafe = -strafe
			strafe_timer = randf_range(1.0, 2.2)
		move = side * strafe * 3.0
		if to_p.length() < 6.0:
			move -= fwd * 3.5
		elif to_p.length() > 10.0:
			move += fwd * 2.5
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-fwd.x, -fwd.z), clampf(8.0 * delta, 0.0, 1.0))
		spit_timer -= delta
		if spit_timer <= 0.0 and hurt_timer <= 0.0 and stun <= 0.0 and main.might.my_turn(self):
			main.might.next(self)
			spit_timer = randf_range(2.2, 3.2)
			_spit(to_p)
	var from_home := global_position - home
	from_home.y = 0.0
	if from_home.length() > home_radius:
		move += -from_home.normalized() * 4.0
	if stun > 0.0:
		move = Vector3.ZERO
	if hurt_timer <= 0.0:
		velocity.x = move_toward(velocity.x, move.x, 20.0 * delta)
		velocity.z = move_toward(velocity.z, move.z, 20.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	main.might.step(self)
	raise = move_toward(raise, 0.0, delta * 3.0)
	pose_crab(rig, t, clampf(Vector2(velocity.x, velocity.z).length() / 3.0, 0.0, 1.0), raise)
	mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt_timer * 3.0, 0.0, 1.0)))
	if global_position.y < -4.0:
		queue_free()


func _spit(to_p: Vector3) -> void:
	var f := FoamScript.new()
	f.main = main
	var dist := to_p.length()
	var flight := clampf(dist / 12.0, 0.4, 1.2)
	f.velocity = to_p / flight + Vector3.UP * (14.0 * flight * 0.5)
	main.add_child(f)
	f.global_position = global_position + Vector3.UP * 0.9
	raise = 0.8
	main.play_sfx("pop")


func tripped() -> void:
	stun = 1.4


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt_timer > 0.2:
		return
	health -= dmg
	hurt_timer = 0.4
	velocity = dir * 8.0 + Vector3.UP * 4.0
	main.spawn_burst(global_position + Vector3.UP * 0.6, Color(1, 0.95, 0.5), 10, 0.12)
	if health <= 0:
		dead = true
		remove_from_group("hittable")
		remove_from_group("enemies")
		main.spawn_burst(global_position + Vector3.UP * 0.5, Color(1.0, 0.6, 0.45), 24, 0.2)
		main.enemy_drop(global_position + Vector3.UP * 0.6, 1.3)
		main.play_sfx("pop")
		var tw := create_tween()
		tw.tween_property(visual, "scale", Vector3(1.5, 0.1, 1.5), 0.12)
		tw.tween_callback(queue_free)
