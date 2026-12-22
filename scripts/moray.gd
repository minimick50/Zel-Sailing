extends Node3D
## Lives behind a window. Doesn't want visitors.

const Beasts = preload("res://scripts/beasts.gd")

const IN := 1.75      # how far back it hides
const OUT := -2.5     # how far it comes out

var main: Node
var level: Node3D
var size := 0.9
var health := 4
var dead := false
var mode := "hide"
var timer := 0.0
var t := 0.0
var hurt := 0.0
var slide := IN
var bit := false
var rig: Node3D
var head: Node3D
var lamp: OmniLight3D


func _ready() -> void:
	add_to_group("morays")
	set_meta("hit_offset", 0.0)
	t = randf() * 9.0
	rig = Beasts.make(self, "moray")
	rig.scale = Vector3.ONE * 1.35
	head = Node3D.new()
	add_child(head)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.85, 0.35)
	lamp.omni_range = 3.5
	lamp.light_energy = 0.0
	head.add_child(lamp)


func startle() -> void:
	if mode == "hide" and not dead:
		mode = "warn"
		timer = 0.45


func _process(delta: float) -> void:
	if not level.inside or dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	var p: Vector3 = to_local(main.player.global_position + Vector3(0, 0.9, 0))
	var want := IN
	var quick := 2.0
	match mode:
		"hide":
			if timer <= 0.0 and p.z < 0.4 and p.z > -4.6 and absf(p.x) < 1.5 and absf(p.y) < 2.2 and main.player.health > 0 and main.state == "play":
				mode = "warn"
				timer = 0.6
				main.play_sfx("tick")
		"warn":
			want = IN - 0.75 + sin(t * 40.0) * 0.03
			quick = 4.0
			if timer <= 0.0:
				mode = "lunge"
				timer = 0.24
				bit = false
				main.play_sfx("swing")
				add_to_group("hittable")
				add_to_group("enemies")
		"lunge":
			want = OUT
			quick = 24.0
			if timer <= 0.0:
				mode = "hang"
				timer = 1.0
		"hang":
			want = OUT + 0.3
			if timer <= 0.0:
				_retreat(2.4)
	var was := slide
	slide = move_toward(slide, want, quick * delta)
	if not bit and mode in ["lunge", "hang"] and slide < was:
		# Anything between where the head was and where it is now.
		var near := clampf(p.z, slide - 0.6, was - 0.6)
		var up: float = global_position.y - main.player.global_position.y
		if Vector2(p.x, p.z - near).length() < 0.95 and up > -0.4 and up < 2.3:
			bit = true
			main.player.take_damage(1, -global_transform.basis.z)
	head.position = Vector3(0, 0, slide - 0.6)
	rig.position.z = slide
	visible = slide < IN - 0.05 or mode != "hide"
	var sw := 0.16 if mode in ["hang", "hide"] else 0.05
	for k in 6:
		rig.joint("s%d" % k).rotation = Vector3(sin(t * 2.3 - k * 0.8) * sw * 0.5, sin(t * 3.1 - k * 0.9) * sw, 0)
	rig.joint("jaw").rotation.x = 0.55 if mode in ["warn", "lunge"] else 0.16 + 0.10 * sin(t * 2.0)
	rig.mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 3.0, 0, 1)) if hurt > 0.0 else (Color(1.0, 0.6, 0.2, 0.35 + 0.3 * sin(t * 34.0)) if mode == "warn" else Color(0, 0, 0, 0)))
	lamp.light_energy = 1.6 if mode == "warn" else (0.6 if mode != "hide" else 0.0)
	rig.pose()


func _retreat(rest: float) -> void:
	mode = "hide"
	timer = rest
	remove_from_group("hittable")
	remove_from_group("enemies")


func hit(_dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.15 or mode == "hide":
		return
	health -= dmg
	hurt = 0.3
	main.play_sfx("hit")
	main.spawn_burst(head.global_position, Color(0.9, 1.0, 0.6), 12, 0.12)
	if health <= 0:
		dead = true
		_retreat(0.0)
		main.play_sfx("pop")
		main.enemy_drop(head.global_position, 1.2)
		var tw := create_tween()
		tw.tween_property(rig, "position:z", IN + 1.4, 0.5).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): visible = false)
	else:
		mode = "hang"
		timer = minf(timer, 0.35)
