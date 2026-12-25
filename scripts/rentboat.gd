extends "res://scripts/sloop.gd"
## The tug that takes the rent away. All chimney. She won't stop for anything, and she can't stop
## very quickly anyway.

var to := Vector3.ZERO
var behind: Node3D = null
var wheels: Array = []
var smoke: CPUParticles3D
var home := false              # got there


func _ready() -> void:
	super._ready()
	health = 26
	size = 3.6
	tide_ship = true
	stays = true
	hail_text = ""
	announced = true
	for c in visual.get_children():
		if c is Node3D:
			c.visible = false
	var tug := Beasts._scenery(visual, "isle", DressScript.BASE, "tw_tug", Vector3(0, -0.15, 0), 0.0, 1.0, {11: Color(0.30, 0.28, 0.32), 7: Color(0.70, 0.16, 0.14)})
	tug.visibility_range_end = 340.0
	for s in [-1.0, 1.0]:
		var w := Beasts._scenery(visual, "isle", DressScript.BASE, "tw_wheel", Vector3(1.78 * s, 0.55, 0.45), 0.0, 1.0, {})
		w.visibility_range_end = 160.0
		wheels.append(w)
	Fighter.crew(visual, "redsail", "tiller", Vector3(0, 0.62, -0.55), 0.0, 0.9, Fighter.raider(11))
	smoke = CPUParticles3D.new()
	smoke.position = Vector3(0, 3.8, 1.4)
	smoke.amount = 26
	smoke.lifetime = 3.2
	smoke.direction = Vector3.UP
	smoke.spread = 12.0
	smoke.gravity = Vector3(0.3, 0.6, 0)
	smoke.initial_velocity_min = 0.8
	smoke.initial_velocity_max = 1.6
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.5
	smoke.mesh = Toon.sphere(0.36, 8, 5)
	smoke.material_override = Toon.unshaded(Color(0.20, 0.19, 0.21, 0.55), true)
	smoke.local_coords = false
	visual.add_child(smoke)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if dead or not is_inside_tree():
		return
	for w in wheels:
		w.rotation.x -= delta * 4.4
	if not home and Vector2(global_position.x - to.x, global_position.z - to.z).length() < 30.0:
		home = true
		main.towage.rent_home()


func _pace() -> float:
	return 5.2 if behind != null else 6.6


func _handy() -> float:
	return 0.7


func _engage(_to_b: Vector3, dist: float, delta: float, holding: bool) -> Vector3:
	fire_timer -= delta
	if fire_timer <= 0.0 and dist < 26.0 and not holding:
		fire_timer = randf_range(5.0, 7.0)
		_fire(main.boat)
	return _ahead()


func _ahead() -> Vector3:
	return ((to - global_position) * Vector3(1, 0, 1)).normalized()


func _avoid_islands(_dir: Vector3) -> Vector3:
	# She's going there whether you're anywhere near or not.
	return super._avoid_islands(_ahead())


func called() -> String:
	return "The rent tug"
