extends Node3D
## Divebird: circles high over its island, then swoops at the player.
## Too high for the sword while circling: hit it as it dives, or shoot it.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")

var main: Node
var home := Vector3.ZERO
var home_radius := 10.0
var ground_y := 1.85
var size := 0.8
var health := 2
var dead := false

var mode := "circle"
var ang := 0.0
var circle_r := 7.0
var cooldown := 2.0
var dive_from := Vector3.ZERO
var dive_to := Vector3.ZERO
var dive_t := 0.0
var hurt := 0.0
var flap_t := 0.0
var visual: Node3D
var rig: Node3D
var fold := 0.0
var mat: ShaderMaterial
var cry := "squawk"


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("enemies")
	ang = randf() * TAU
	cooldown = randf_range(1.5, 3.5)
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, "divebird")
	rig.scale = Vector3.ONE * 1.12
	mat = rig.mat
	global_position = _circle_pos()

func _pose(flap: float) -> void:
	pose_bird(rig, flap, fold, 1.0 if mode == "dive" else 0.0, 0.5 if mode == "dive" else 0.0, flap_t)


static func pose_bird(r: Node3D, beat: float, fold: float, legs: float, gape: float, t: float) -> void:
	## beat lifts the wings (radians), fold sweeps them back for a dive.
	for side in ["l", "r"]:
		var out := 1.0 if side == "r" else -1.0
		r.joint("wing_" + side).rotation = Vector3(0, -fold * 0.75 * out, beat * out)
		r.joint("tip_" + side).rotation = Vector3(0, -fold * 0.85 * out, (beat * 0.55 + 0.18 * cos(t)) * out * (1.0 - fold))
		r.joint("foot_" + side).rotation.x = -1.1 + legs * 1.5
	r.joint("tail").rotation = Vector3(-0.15 * beat + 0.20 * legs, 0, 0.12 * sin(t * 0.4))
	r.joint("jaw").rotation.x = -gape
	r.pose()


func _circle_pos() -> Vector3:
	return Vector3(home.x + cos(ang) * circle_r, ground_y + 6.5 + sin(ang * 3.0) * 0.4, home.z + sin(ang) * circle_r)


func _process(delta: float) -> void:
	if dead:
		return
	var p: CharacterBody3D = main.player
	hurt = maxf(hurt - delta, 0.0)
	flap_t += delta * (8.0 if mode == "climb" else 5.0)
	var flap := sin(flap_t) * (0.15 if mode == "dive" else 0.6)
	fold = move_toward(fold, 0.75 if mode == "dive" else 0.0, delta * 4.0)
	_pose(flap)
	mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)))

	var p_home := p.global_position - home
	p_home.y = 0.0
	var player_here: bool = p_home.length() < home_radius + 5.0 and absf(p.global_position.y - ground_y) < 12.0 and not p.in_boat and p.health > 0 and main.state == "play" and not main.let_be(self)
	var prev := global_position
	match mode:
		"circle":
			ang += delta * 0.7
			global_position = global_position.lerp(_circle_pos(), clampf(delta * 3.0, 0.0, 1.0))
			cooldown -= delta
			if player_here and cooldown <= 0.0 and hurt <= 0.0:
				mode = "dive"
				dive_t = 0.0
				dive_from = global_position
				dive_to = p.global_position + Vector3.UP * 0.9
				# Overshoot a little past the player so the swoop carries through.
				var flat := dive_to - dive_from
				flat.y = 0.0
				dive_to += flat.normalized() * 2.0 if flat.length() > 0.1 else Vector3.ZERO
				main.play_sfx(cry)
		"dive":
			dive_t += delta / 1.0
			var k := clampf(dive_t, 0.0, 1.0)
			var pos := dive_from.lerp(dive_to, k)
			pos.y = lerpf(dive_from.y, dive_to.y, sin(k * PI * 0.5))
			global_position = pos
			var dp := p.global_position + Vector3.UP * 0.9 - global_position
			if dp.length() < 1.1 and p.invuln <= 0.0:
				var dir := -dp
				dir.y = 0.0
				if p.take_damage(1, dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD):
					hit(-dir.normalized() if dir.length() > 0.01 else Vector3.BACK, 1)
				_start_climb()
			elif k >= 1.0:
				_start_climb()
		"climb":
			dive_t += delta / 1.4
			ang += delta * 0.7
			global_position = global_position.lerp(_circle_pos(), clampf(delta * 2.5, 0.0, 1.0))
			if dive_t >= 1.0:
				mode = "circle"
				cooldown = randf_range(2.0, 3.5)
	var vel := global_position - prev
	vel.y = 0.0
	if vel.length() > 0.001:
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-vel.x, -vel.z), clampf(delta * 8.0, 0.0, 1.0))
	visual.rotation.x = -0.6 if mode == "dive" else 0.0


func _start_climb() -> void:
	mode = "climb"
	dive_t = 0.0


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	health -= dmg
	hurt = 0.4
	global_position += dir * 1.2 + Vector3.UP * 0.6
	main.spawn_burst(global_position, Color(1, 0.95, 0.5), 10, 0.12)
	_start_climb()
	if health <= 0:
		dead = true
		remove_from_group("hittable")
		remove_from_group("enemies")
		main.spawn_burst(global_position, Color(0.9, 0.9, 1.0), 26, 0.16)
		main.enemy_drop(Vector3(global_position.x, ground_y + 0.6, global_position.z), 1.0)
		main.play_sfx("pop")
		var tw := create_tween()
		tw.tween_property(visual, "scale", Vector3(1.6, 0.1, 1.6), 0.12)
		tw.tween_callback(queue_free)
