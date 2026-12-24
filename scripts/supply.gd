extends "res://scripts/sloop.gd"
## Somebody's supper: a fat Redsail store ship with biscuits up to the rail, going to an isle that's
## counting on it. She'd rather run than fight, and she isn't good at either.

var lease: Node
var bound := ""
var to := Vector3.ZERO
var told := false


func _ready() -> void:
	super._ready()
	health = 12
	size = 3.4
	tide_ship = true
	sight = 90.0
	hail_text = ""
	announced = true
	visual.scale = Vector3(1.75, 1.35, 1.35)
	var pal := Beasts._pal(DressScript.BASE, {3: Color(0.66, 0.50, 0.32), 7: Color(0.72, 0.16, 0.14)})
	for q in [["dg_crates", Vector3(0, 0.72, -1.9), 0.0, 0.42], ["dg_crates", Vector3(0.05, 0.72, 0.5), 1.6, 0.34], ["ls_safe", Vector3(-0.5, 0.74, -0.7), 0.4, 0.34]]:
		var mi := Toon.sculpt(visual, q[0], pal, q[1])
		mi.scale = Vector3(0.78, 1, 1) * float(q[3])
		mi.rotation.y = q[2]


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if dead or not is_inside_tree():
		return
	if not told and bound != "" and Vector2(global_position.x - to.x, global_position.z - to.z).length() < main.lease.landfall(bound):
		told = true
		lease.supper_in(bound)
		leaving = true


func _pace() -> float:
	return 6.4


func _handy() -> float:
	return 0.9


func _engage(to_b: Vector3, dist: float, delta: float, holding: bool) -> Vector3:
	## Straight for home, with a gun out of the back window for anybody who's rude about it.
	fire_timer -= delta
	if fire_timer <= 0.0 and dist < 32.0 and not holding:
		fire_timer = randf_range(4.0, 5.4)
		_fire(main.boat)
	var d := to - global_position
	d.y = 0.0
	return (d.normalized() - to_b.normalized() * 0.35).normalized()


func called() -> String:
	return "Store ship"


func _sink() -> void:
	super._sink()
	for i in 3:
		main.spawn_pickup("plank", 1, global_position + Vector3(randf_range(-4, 4), 0.5, randf_range(-4, 4)), false, true)
	main.galley.larder["hardtack"] = int(main.galley.larder.get("hardtack", 0)) + 2
	main.hud.toast("Two tins of hardtack, only slightly at sea.", "meal", 4.0)
	lease.supper_sunk(bound)
