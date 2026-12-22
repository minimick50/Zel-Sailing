extends Node3D
## One of the Crimson Maw's deck guns. Two cannonball hits knock it out.
## The node sits 1.2 below the deck so low cannonballs still count as hits.

const Toon = preload("res://scripts/toon.gd")
const TidebombScript = preload("res://scripts/tidebomb.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const PAINT := {3: Color(0.50, 0.34, 0.20), 4: Color(0.34, 0.22, 0.15), 7: Color(0.58, 0.12, 0.11), 8: Color(0.92, 0.68, 0.26), 11: Color(0.21, 0.21, 0.26)}

const MAX_HP := 6

var main: Node
var ship: Node3D
var side := 1.0
var size := 1.4
var health := MAX_HP
var dead := false
var fire_timer := 2.0
var hurt := 0.0
var barrel: Node3D
var mats: Array = []


func _ready() -> void:
	add_to_group("hittable")
	set_meta("hit_offset", 0.6)
	fire_timer = randf_range(1.5, 3.5)
	_piece(self, "gun_carriage", Vector3(0, 1.2, 0))
	barrel = Node3D.new()
	barrel.position = Vector3(0, 1.95, 0)
	add_child(barrel)
	_piece(barrel, "naval_gun", Vector3.ZERO)


func _piece(parent: Node3D, model_name: String, pos: Vector3) -> void:
	var mi := Toon.sculpt(parent, model_name, Beasts._pal(DressScript.BASE, PAINT), pos)
	mi.rotation.y = -PI * 0.5 * side
	mats.append(mi.material_override)


func _process(delta: float) -> void:
	hurt = maxf(hurt - delta, 0.0)
	var flash := clampf(hurt * 3.0, 0.0, 1.0)
	for m in mats:
		m.set_shader_parameter("flash", Color(1, 1, 1, flash))
	if dead or not main.player.in_boat or main.state != "play":
		return
	var boat: Node3D = main.boat
	var to_b: Vector3 = boat.global_position - global_position
	to_b.y = 0.0
	if to_b.length() > 62.0 or to_b.normalized().dot(Vector3(side, 0, 0)) < 0.35:
		return
	fire_timer -= delta
	if fire_timer <= 0.0:
		fire_timer = randf_range(3.0, 4.5)
		_fire(boat)


func _fire(tgt: Node3D) -> void:
	var b := TidebombScript.new()
	b.main = main
	b.color = Color(0.2, 0.2, 0.24)
	main.add_child(b)
	var from: Vector3 = global_position + Vector3(1.4 * side, 2.0, 0)
	b.global_position = from
	var lead: Vector3 = tgt.global_position + main.boat.velocity * randf_range(0.5, 1.1)
	var d := lead - from
	var flat := Vector3(d.x, 0, d.z)
	var flight := clampf(flat.length() / 22.0, 0.8, 2.4)
	b.velocity = flat / flight + Vector3.UP * ((d.y + 0.5 * 11.0 * flight * flight) / flight)
	main.play_sfx("boom")
	main.spawn_burst(from, Color(0.85, 0.85, 0.85), 12, 0.25)
	barrel.position.x = -0.25 * side
	create_tween().tween_property(barrel, "position:x", 0.0, 0.4)


func hit(_dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	if dmg < 3:
		main.play_sfx("clang")
		return
	health -= dmg
	hurt = 0.4
	main.play_sfx("hit")
	main.shake_camera(0.12)
	main.spawn_burst(global_position + Vector3.UP * 2.0, Color(0.95, 0.7, 0.4), 20, 0.22)
	if health <= 0:
		dead = true
		remove_from_group("hittable")
		main.spawn_burst(global_position + Vector3.UP * 2.0, Color(0.3, 0.3, 0.3), 30, 0.3)
		barrel.rotation_degrees = Vector3(0, 0, -25 * side)
		barrel.position.y = 1.65
		ship.on_gun_lost()
