extends Node3D
## The Second Chance: a prize sloop, repainted, that keeps you company and shoots
## at whoever is shooting at you.

const Land = preload("res://scripts/land.gd")
const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Fighter = preload("res://scripts/fighter.gd")
const WakeTrail = preload("res://scripts/wake_trail.gd")

var main: Node
var heading := 0.0
var pace := 0.0
var fire_t := 3.0
var t := 0.0
var visual: Node3D
var sail: Node3D


func _ready() -> void:
	add_to_group("consorts")
	visual = Node3D.new()
	add_child(visual)
	Toon.ship_parts(visual, 2.5, 1.2, 6.8, Vector3(0, 0.3, -0.5), Color(0.44, 0.30, 0.20), Color(0.16, 0.44, 0.48), Color(0.66, 0.50, 0.32))
	WakeTrail.attach(main, self, 2.6, 0.8, WakeTrail.ship_outline(3.2, 1.05, -0.6))
	Toon.add(visual, Toon.cyl(0.1, 0.13, 5.4, 8), Color(0.35, 0.25, 0.15), Vector3(0, 3.4, -0.3))
	sail = Node3D.new()
	sail.position = Vector3(0, 3.5, -0.25)
	visual.add_child(sail)
	var cloth := Toon.add(sail, Toon.sail_mesh(), Color(0.93, 0.90, 0.80), Vector3.ZERO, Vector3.ZERO, Vector3(3.1, 2.8, 2.2))
	cloth.material_override = Toon.mat_cloth(Color(0.93, 0.90, 0.80), Color(0.16, 0.44, 0.48), Color(0, 0, 0, 0), 6.0, 0)
	Toon.add(sail, Toon.cyl(0.06, 0.06, 3.3, 6), Color(0.35, 0.25, 0.15), Vector3(0, 1.4, -0.02), Vector3(0, 0, 90))
	Toon.flag(visual, Vector2(1.3, 0.6), Color(0.16, 0.44, 0.48), Vector3(0, 6.2, -0.25), -90.0, Color(0, 0, 0, 0), -1, Color(0, 0, 0), 0.4, 0.3)
	for side in [-1.0, 1.0]:
		Toon.add(visual, Toon.cyl(0.14, 0.18, 0.9, 8), Color(0.2, 0.2, 0.24), Vector3(1.2 * side, 1.0, -0.6), Vector3(0, 0, 90))
	Fighter.crew(visual, "ollie", "tiller", Vector3(0, 0.98, 2.2), 0.0, 0.88, {2: Color(0.18, 0.42, 0.46)})
	Fighter.crew(visual, "ollie", "lookout", Vector3(0.1, 0.98, -2.0), 0.4, 0.88, {1: Color(0.62, 0.42, 0.20), 2: Color(0.60, 0.44, 0.24), 0: Color(0.60, 0.41, 0.29)})


func _process(delta: float) -> void:
	t += delta
	var boat: Node3D = main.boat
	var f: Vector3 = boat.forward()
	var goal: Vector3 = boat.global_position - f * 9.0 + Vector3(f.z, 0, -f.x) * 11.0
	var to := goal - global_position
	to.y = 0.0
	var d := to.length()
	if d > 160.0 or not visible:
		global_position = goal - f * 30.0
		visible = true
		return
	var foe := _foe()
	var want := clampf(d * 0.6, 0.0, 22.0) if d > 3.0 else absf(boat.speed)
	pace = move_toward(pace, want, delta * 6.0)
	var dir := to / maxf(d, 0.01) if d > 5.0 else f
	for isl in main.managers.shoals():
		var o: Vector3 = global_position - isl.pos
		o.y = 0.0
		var r: float = Land.reach(isl, global_position) + isl.r * 0.25 + 5.0
		if o.length() < r:
			dir = (dir + o.normalized() * 2.0).normalized()
			break
	var off: Vector3 = global_position - boat.global_position
	off.y = 0.0
	if off.length() < 7.0:
		dir = (dir + off.normalized()).normalized()
	heading = lerp_angle(heading, atan2(-dir.x, -dir.z), clampf(delta * 1.6, 0.0, 1.0))
	rotation.y = heading
	global_position += Vector3(-sin(heading), 0, -cos(heading)) * pace * delta
	global_position.y = main.wave_height(global_position.x, global_position.z) - 0.3
	visual.rotation = Vector3(sin(t * 0.8) * 0.05, 0, sin(t * 1.1) * 0.07)
	sail.scale.y = lerpf(sail.scale.y, 1.0 if pace > 2.0 else 0.25, delta * 2.0)
	fire_t -= delta
	if foe != null and fire_t <= 0.0 and main.state == "play":
		fire_t = randf_range(3.4, 4.8)
		_fire(foe)


func _foe() -> Node3D:
	var best: Node3D = null
	var bd := 46.0
	for s in get_tree().get_nodes_in_group("sloops"):
		if s.engaged and not s.dead:
			var d: float = s.global_position.distance_to(global_position)
			if d < bd:
				bd = d
				best = s
	return best


func _fire(foe: Node3D) -> void:
	var c = main.CannonballScript.new()
	c.main = main
	main.add_child(c)
	var side := signf((foe.global_position - global_position).dot(global_transform.basis.x))
	c.global_position = global_position + global_transform.basis.x * 1.8 * side + Vector3.UP * 1.3
	var d: Vector3 = foe.global_position + Vector3.UP * 1.0 - c.global_position
	var flight := clampf(Vector2(d.x, d.z).length() / 30.0, 0.5, 1.6)
	d += Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
	c.velocity = Vector3(d.x, 0, d.z) / flight + Vector3.UP * ((d.y + 0.5 * 11.0 * flight * flight) / flight)
	main.play_sfx("boom")
	FX.muzzle(main, c.global_position, (global_transform.basis.x * side + Vector3.UP * 0.2).normalized(), Color(1.0, 0.70, 0.30), 1.2, 7)
