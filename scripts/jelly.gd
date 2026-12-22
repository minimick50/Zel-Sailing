extends Node3D
## Drifts, glows, stings. While its lamp is bright, a sword is a bad idea.

const Beasts = preload("res://scripts/beasts.gd")
const FX = preload("res://scripts/fx.gd")

var main: Node
var level: Node3D
var size := 0.8
var health := 2
var dead := false
var t := 0.0
var home := Vector3.ZERO
var hurt := 0.0
var sting := 0.0
var rig: Node3D
var lamp: OmniLight3D
var push := Vector3.ZERO


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("jellies")
	set_meta("hit_offset", 0.0)
	home = position
	t = position.x * 3.1 + position.z
	rig = Beasts.make(self, "jelly")
	rig.scale = Vector3.ONE * 1.25
	lamp = OmniLight3D.new()
	lamp.light_color = Color(0.75, 0.55, 1.0)
	lamp.omni_range = 5.0
	add_child(lamp)


func live() -> float:
	## 0 dim, 1 live.
	return smoothstep(-0.15, 0.35, sin(t * 0.9))


func _process(delta: float) -> void:
	if not level.inside or dead:
		return
	t += delta
	hurt = maxf(hurt - delta, 0.0)
	sting = maxf(sting - delta, 0.0)
	push = push.lerp(Vector3.ZERO, clampf(delta * 1.4, 0.0, 1.0))
	home += push * delta
	var beat := fposmod(t * 0.55, 1.0)
	var squeeze := exp(-beat * 5.0)
	position = home + Vector3(sin(t * 0.31) * 1.7, sin(t * 0.55 * TAU - 0.8) * 0.22 + sin(t * 0.23) * 0.9, cos(t * 0.27) * 1.7)
	position.y = clampf(position.y, 1.7, 9.5)
	var d: Node3D = rig.joint("dome")
	d.scale = Vector3(1.0 - 0.22 * squeeze, 1.0 + 0.24 * squeeze, 1.0 - 0.22 * squeeze)
	rig.joint("arms").rotation = Vector3(sin(t * 1.3) * 0.12, 0, cos(t * 1.1) * 0.12)
	rig.joint("ends").rotation = Vector3(sin(t * 1.3 - 0.9) * 0.28, 0, cos(t * 1.1 - 0.9) * 0.28)
	rig.pose()
	var k := live()
	lamp.light_energy = 0.25 + k * 1.7
	rig.mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 3.0, 0, 1)) if hurt > 0.0 else Color(0.8, 0.55, 1.0, k * 0.34))
	var p: Node3D = main.player
	var to: Vector3 = p.global_position + Vector3(0, 0.9, 0) - global_position
	if to.length() < 1.15 and sting <= 0.0 and k > 0.3:
		shock(to)


func shock(to: Vector3) -> void:
	sting = 1.2
	main.play_sfx("zap" if main.sfx.has("zap") else "chime")
	FX.sparks(main, global_position, Color(0.85, 0.7, 1.0), 14, 0.12)
	main.player.take_damage(1, to * Vector3(1, 0, 1) if Vector2(to.x, to.z).length() > 0.1 else Vector3.BACK, true)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.15:
		return
	push = dir * 3.0
	if live() > 0.5 and main.hitting_shot == null and global_position.distance_to(main.player.global_position) < 4.0:
		hurt = 0.2
		shock(main.player.global_position - global_position)
		if not main.has_meta("jelly_hint"):
			main.set_meta("jelly_hint", true)
			main.hud.show_message("Zap! Wait until its light goes out, or shoot it.", 2.6)
		return
	health -= dmg
	hurt = 0.3
	main.play_sfx("hit")
	if health <= 0:
		dead = true
		remove_from_group("hittable")
		main.play_sfx("pop")
		main.spawn_burst(global_position, Color(0.75, 0.6, 1.0), 22, 0.16)
		main.enemy_drop(global_position, 1.0)
		visible = false
		# Another drifts in, in a while.
		get_tree().create_timer(50.0).timeout.connect(_back)


func _back() -> void:
	dead = false
	health = 2
	visible = true
	add_to_group("hittable")
