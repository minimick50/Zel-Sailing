extends Node3D
## The Phantom Ship: rises from the sea at night and hunts the boat.
## Fires ghostly cannonballs; sink it with the boat's cannon.

const Land = preload("res://scripts/land.gd")
const GhostshipLook = preload("res://scripts/ghostship_look.gd")
const ShipStatusScript = preload("res://scripts/ship_status.gd")
const GhostballScript = preload("res://scripts/ghostball.gd")

const MAX_HP := 15
const UNDER := -13.0

signal sunk

var main: Node
var status: Node3D
var size := 3.6
var full := MAX_HP
var health := MAX_HP
var bell: Node                 # who called it up, if it's a rematch
var anger := 0                 # how many of those it's lost
var told_half := false
var dead := false
var heading := 0.0
var rise := 0.0
var leaving := false
var fire_timer := 3.0
var hurt := 0.0
var shrug_t := 0.0
var engaged := false
var visual: Node3D
var mats: Array = []
var light: OmniLight3D
var sail_nodes: Array = []


func _ready() -> void:
	add_to_group("hittable")
	visual = Node3D.new()
	add_child(visual)
	var look := GhostshipLook.new()
	look.main = main
	look.ship = self
	visual.add_child(look)
	mats = look.mats
	light = look.light
	sail_nodes = look.sails
	sunk.connect(look.go_down)
	visual.position.y = UNDER
	visual.scale = Vector3.ONE * 1.35

	status = ShipStatusScript.new()
	status.ship = self
	status.sail = sail_nodes[0] if sail_nodes.size() > 0 else null
	add_child(status)


func _physics_process(delta: float) -> void:
	if dead:
		return
	hurt = maxf(hurt - delta, 0.0)
	shrug_t = maxf(shrug_t - delta, 0.0)
	var t := Time.get_ticks_msec() * 0.001
	# Rise out of the sea at nightfall, sink away at dawn.
	if bell == null:
		if main.night < 0.3:
			leaving = true
	elif main.player.health <= 0 or global_position.distance_to(main.boat.global_position) > 230.0:
		leaving = true
	rise = move_toward(rise, 0.0 if leaving else 1.0, delta * 0.25)
	visual.position.y = lerpf(UNDER, 0.0, rise)
	if leaving and rise <= 0.0:
		_set_engaged(false)
		queue_free()
		return
	var tgt: Node3D = main.boat
	var to_t: Vector3 = tgt.global_position - global_position
	to_t.y = 0.0
	var dist := to_t.length()
	_set_engaged(rise > 0.8 and dist < (70.0 if bell == null else 100.0) and main.player.in_boat and main.state == "play" and main.player.health > 0)
	var dir: Vector3
	if engaged:
		# Circle the boat at cannon range, broadside on.
		var radial := to_t / maxf(dist, 0.01)
		var tangent := Vector3(-radial.z, 0, radial.x)
		dir = (tangent + radial * clampf((dist - 22.0) / 10.0, -1.0, 1.0)).normalized()
		fire_timer -= delta
		if fire_timer <= 0.0:
			fire_timer = (randf_range(2.2, 3.2) if health > full / 2 else randf_range(1.4, 2.2)) / (1.0 + 0.08 * anger)
			if bell == null:
				_fire(tgt)
			else:
				# A whole side of her at once: one at you, and the rest where you might go instead.
				for i in 2 + mini(anger, 2):
					_fire(tgt, [0.0, 7.0, -7.0, 13.0][i])
	elif bell != null and not leaving:
		# You asked. She's on her way.
		dir = to_t / maxf(dist, 0.01)
	else:
		dir = Vector3(sin(t * 0.05), 0, cos(t * 0.05))
	dir = _avoid_islands(dir)
	heading = lerp_angle(heading, atan2(-dir.x, -dir.z), clampf(delta * 1.2, 0.0, 1.0))
	rotation.y = heading
	var fwd := Vector3(-sin(heading), 0, -cos(heading))
	global_position += fwd * (9.0 if engaged or bell != null else 5.0) * status.speed_mult() * delta
	global_position.y = main.wave_height(global_position.x, global_position.z) - 0.4
	visual.rotation.z = sin(t * 0.9) * 0.06
	visual.rotation.x = sin(t * 0.7) * 0.04
	for i in sail_nodes.size():
		sail_nodes[i].rotation.y = sin(t * 1.3 + i) * 0.05
	var flash := clampf(hurt * 3.0, 0.0, 1.0)
	for m in mats:
		m.set_shader_parameter("flash", Color(1, 1, 1, flash))
	light.light_energy = 1.1 * rise + sin(t * 3.0) * 0.25
	if engaged:
		if bell != null:
			bell.bar()
		else:
			main.hud.set_boss("The Phantom Ship", float(health) / full)


func _avoid_islands(dir: Vector3) -> Vector3:
	for isl in main.managers.shoals():
		var off: Vector3 = global_position - isl.pos
		off.y = 0.0
		if off.length() < Land.reach(isl, global_position) + isl.r * 0.3 + 8.0:
			return (dir + off.normalized() * 2.0).normalized()
	return dir


func _set_engaged(on: bool) -> void:
	if engaged == on:
		return
	engaged = on
	if on and bell == null:
		main.hud.show_message("The Phantom Ship!\nFire your cannon (click) to sink it!", 3.5)
	elif not on:
		main.hud.set_boss("", 0.0)


func _fire(tgt: Node3D, wide := 0.0) -> void:
	var b := GhostballScript.new()
	b.main = main
	main.add_child(b)
	var from := global_position + Vector3.UP * 1.5
	b.global_position = from
	var lead: Vector3 = tgt.global_position
	if tgt == main.boat:
		lead += main.boat.velocity * 1.2
	var d := lead - from
	d.y = 0.0
	d += d.cross(Vector3.UP).normalized() * wide
	var flight := clampf(d.length() / 18.0, 0.8, 2.2)
	b.velocity = d / flight + Vector3.UP * (11.0 * flight * 0.5 - 1.5 / flight)
	main.play_sfx("boom")
	main.spawn_burst(from, Color(0.5, 1.0, 0.7), 12, 0.2)


func hit(_dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2 or rise < 0.8:
		return
	if not main.player.in_boat:
		if shrug_t <= 0.0:
			shrug_t = 6.0
			main.hud.show_message("Your shots drift straight through her. The Phantom Ship only fights at sea.", 2.5)
		return
	health -= dmg
	hurt = 0.4
	main.spawn_burst(global_position + Vector3.UP * 2.0, Color(0.6, 1.0, 0.8), 20, 0.25)
	main.shake_camera(0.2)
	if health <= 0:
		_sink()
	elif bell != null and not told_half and health <= full / 2:
		told_half = true
		bell.half(self)


func _sink() -> void:
	dead = true
	remove_from_group("hittable")
	main.hud.set_boss("", 0.0)
	sunk.emit()
	(bell if bell != null else main).on_phantom_sunk(global_position)
	var tw := create_tween()
	tw.tween_property(visual, "rotation:x", 0.5, 2.5)
	tw.parallel().tween_property(visual, "position:y", UNDER - 2.0, 3.4).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(light, "light_energy", 0.0, 3.0)
	tw.tween_callback(queue_free)
