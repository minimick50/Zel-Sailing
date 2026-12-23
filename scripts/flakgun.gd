extends Node3D
## One of the Overhang's guns, sat in a saddle on top of a bag. It's not aiming at you, it's
## aiming at how high you are.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const MAX_HP := 9
const PAINT := {3: Color(0.50, 0.34, 0.20), 4: Color(0.34, 0.22, 0.15), 7: Color(0.24, 0.21, 0.32), 8: Color(0.95, 0.70, 0.28), 11: Color(0.21, 0.21, 0.26)}

var main: Node
var ship: Node3D
var size := 1.7
var health := MAX_HP
var dead := false
var hurt := 0.0
var swivel: Node3D
var barrel: Node3D
var mats: Array = []
var puff: CPUParticles3D


func _ready() -> void:
	add_to_group("hittable")
	set_meta("danger", 5)
	set_meta("hit_offset", 0.9)
	Toon.add(self, Toon.cyl(1.05, 1.25, 0.34, 18), Color(0.40, 0.27, 0.20), Vector3(0, 0.05, 0))
	Toon.add(self, Toon.torus(1.0, 1.22, 24, 6), Color(0.92, 0.68, 0.28), Vector3(0, 0.24, 0))
	swivel = Node3D.new()
	swivel.position.y = 0.2
	add_child(swivel)
	for s in [-1.0, 1.0]:
		Toon.add(swivel, Toon.box(Vector3(0.18, 0.95, 0.75)), Color(0.40, 0.27, 0.20), Vector3(0.46 * s, 0.5, 0.05))
	barrel = Node3D.new()
	barrel.position.y = 0.95
	swivel.add_child(barrel)
	var gun := Toon.sculpt(barrel, "naval_gun", Beasts._pal(DressScript.BASE, PAINT), Vector3.ZERO)
	gun.scale = Vector3.ONE * 1.15
	mats.append(gun.material_override)
	# A ring to look through, so that you can see it looking.
	Toon.add(barrel, Toon.torus(0.20, 0.27, 16, 6), Color(0.92, 0.68, 0.28), Vector3(0, 0.62, -0.1), Vector3(90, 0, 0))
	Toon.add(barrel, Toon.cyl(0.03, 0.03, 0.3, 6), Color(0.92, 0.68, 0.28), Vector3(0, 0.40, -0.1))
	puff = CPUParticles3D.new()
	puff.emitting = false
	puff.amount = 12
	puff.lifetime = 2.2
	puff.position.y = 0.9
	puff.direction = Vector3.UP
	puff.gravity = Vector3(0, 0.9, 0)
	puff.initial_velocity_min = 0.8
	puff.initial_velocity_max = 1.6
	puff.scale_amount_min = 0.6
	puff.scale_amount_max = 1.5
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	q.material = Toon.soft(Color(0.20, 0.18, 0.22, 0.5))
	puff.mesh = q
	add_child(puff)


func muzzle() -> Vector3:
	return barrel.global_transform * Vector3(0, 0.1, -1.9)


func _process(delta: float) -> void:
	hurt = maxf(hurt - delta, 0.0)
	for m in mats:
		m.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)))
	if dead or ship.beaten:
		return
	var at: Vector3 = main.player.global_position
	if at.distance_to(global_position) > 150.0:
		return
	var l: Vector3 = ship.global_transform.basis.inverse() * (at - global_position)
	swivel.rotation.y = lerp_angle(swivel.rotation.y, atan2(-l.x, -l.z), clampf(3.0 * delta, 0.0, 1.0))
	barrel.rotation.x = lerp_angle(barrel.rotation.x, clampf(atan2(l.y - 1.0, Vector2(l.x, l.z).length()), -0.5, 1.3), clampf(3.0 * delta, 0.0, 1.0))
	barrel.position.z = move_toward(barrel.position.z, 0.0, delta * 1.2)


func fire(at: Vector3) -> void:
	FX.muzzle(main, muzzle(), (at - global_position).normalized(), Color(1.0, 0.72, 0.36), 1.5)
	barrel.position.z = 0.55
	if at.distance_to(global_position) < 90.0:
		main.play_sfx("boom")


func hit(_dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.12:
		return
	health -= dmg
	hurt = 0.3
	main.play_sfx("clang")
	main.spawn_burst(global_position + Vector3.UP, Color(0.95, 0.72, 0.4), 14, 0.2)
	if health <= 0:
		dead = true
		remove_from_group("hittable")
		main.play_sfx("boom")
		main.shake_camera(0.3)
		FX.fireball(main, global_position + Vector3.UP * 0.9, 1.8)
		barrel.rotation.x = -0.5
		barrel.position.y = 0.72
		puff.emitting = true
		ship.on_gun_lost(self)


func mend() -> void:
	health = MAX_HP
	if not dead:
		return
	dead = false
	barrel.position.y = 0.95
	puff.emitting = false
	add_to_group("hittable")
