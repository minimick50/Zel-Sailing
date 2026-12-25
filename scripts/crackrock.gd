extends StaticBody3D
## A cracked boulder. Swords bounce off. A bomb blast shatters it and
## reveals whatever is hidden underneath.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var rock_id := ""
var radius := 1.5
var broken := false
var on_blast := Callable()
var model: Node3D


func _ready() -> void:
	add_to_group("bombable")
	add_to_group("hittable")
	set_meta("hit_offset", 0.8)
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = radius
	cs.shape = sh
	cs.position.y = 0.6
	add_child(cs)
	model = Node3D.new()
	model.scale = Vector3.ONE * radius / 1.5
	add_child(model)
	var rock := Color(0.6, 0.57, 0.55)
	Toon.add(model, Toon.model("rock_split"), rock, Vector3(0, 0.75, 0), Vector3(0, 25, 0), Vector3(1.7, 1.55, 1.65))
	Toon.add(model, Toon.model("rock_d"), rock.darkened(0.1), Vector3(1.0, 0.35, 0.6), Vector3(0, 60, 0), Vector3(0.9, 0.9, 0.9))


var size: float:
	get:
		return radius


func hit(_dir: Vector3, dmg: int) -> void:
	if broken:
		return
	if dmg >= 3:
		blast()
		return
	main.play_sfx("tick")
	main.spawn_burst(global_position + Vector3.UP * 1.0, Color(0.8, 0.78, 0.75), 6, 0.1)
	main.hud.show_message("Cracked rock. Something explosive could break it..." if not main.has_bombs \
		else "Cracked rock! Throw a bomb at it (G).", 2.5)


func blast() -> void:
	if broken:
		return
	broken = true
	remove_from_group("bombable")
	remove_from_group("hittable")
	main.spawn_burst(global_position + Vector3.UP, Color(0.62, 0.6, 0.64), 40, 0.4)
	main.play_sfx("boom")
	for i in 9:
		_throw_chunk(i)
	if on_blast.is_valid():
		on_blast.call()
	else:
		main.on_rock_blasted(self)
	queue_free()


func _throw_chunk(i: int) -> void:
	## Broken lumps of the same rock fly out, land, and sink away.
	var a := i * 2.4 + randf() * 0.6
	var s := radius * randf_range(0.20, 0.42)
	var mi := Toon.add(main, Toon.model("rock_" + "abcd"[i % 4]), Color(0.60, 0.57, 0.55).darkened(0.08 * (i % 3)), Vector3.ZERO, Vector3(randf() * 360.0, randf() * 360.0, 0), Vector3.ONE * s)
	var from := global_position + Vector3(cos(a) * 0.5, 0.5 + randf(), sin(a) * 0.5) * radius
	var out := Vector3(cos(a), 0, sin(a)) * randf_range(1.6, 3.8)
	var up := randf_range(4.0, 7.5)
	var land := global_position.y + s * 0.4 - from.y
	var time := (up + sqrt(maxf(up * up - 36.0 * land, 0.0))) / 18.0
	var spin := Vector3(randf_range(-7, 7), randf_range(-5, 5), randf_range(-7, 7))
	var rot0 := mi.rotation
	mi.global_position = from
	var tw := mi.create_tween()
	tw.tween_method(func(k: float):
		mi.global_position = from + out * k + Vector3.UP * (up * k - 9.0 * k * k)
		mi.rotation = rot0 + spin * k
		, 0.0, time, time)
	tw.tween_interval(0.5 + randf() * 0.5)
	tw.tween_property(mi, "scale", Vector3.ONE * 0.01, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)
