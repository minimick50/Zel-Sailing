extends Node
## The picture behind the title: golden hour, low over the water, your boat
## under full sail with home and its lighthouse beyond. The boat stays where
## the camera wants her while her wake streams away astern. leave() puts
## everything back exactly as the game expects to find it.

const HOUR := 0.735
const VIEW := -0.17         # which way the camera looks, clockwise from north
const FOV := 40.0
const EYE := 1.35           # height above the water
const TILT := 4.4           # degrees up
const ISLE_AWAY := 60.0
const ISLE_ASIDE := 28.0
const BOAT_AWAY := 18.0
const BOAT_ASIDE := 3.3
const BOAT_TURN := 2.65     # her heading, measured from the way the camera looks
const SPEED := 9.0

var main: Node
var on := false
var cam: Camera3D
var t := 0.0
var trail: Node
var kept := {}
var base := Vector3.ZERO
var view := VIEW
var boat_turn := BOAT_TURN
var hour := HOUR


func _process(delta: float) -> void:
	if main.state != "title":
		return
	if not on:
		enter()
	t += delta
	main.tod = hour
	main.wind_timer = 60.0
	_pose_boat(delta)
	cam.global_position = base + Vector3(0, EYE + 0.10 * sin(t * 0.7), 0)
	cam.rotation = Vector3(deg_to_rad(TILT + 0.25 * sin(t * 0.53)), -view + deg_to_rad(0.5) * sin(t * 0.21), deg_to_rad(0.35) * sin(t * 0.6))


func _dir(a: float) -> Vector3:
	return Vector3(sin(a), 0, -cos(a))


func enter() -> void:
	on = true
	var boat: Node3D = main.boat
	var player: Node3D = main.player
	kept = {"tod": main.tod, "wind_angle": main.wind_angle, "wind_target": main.wind_target, "wind_timer": main.wind_timer,
		"boat": boat.global_position, "heading": boat.heading, "player": player.global_position, "facing": player.facing}
	var ahead := _dir(view)
	var right := _dir(view + PI * 0.5)
	base = -ahead * ISLE_AWAY - right * ISLE_ASIDE
	boat.set_physics_process(false)
	boat.global_position = base + ahead * BOAT_AWAY + right * BOAT_ASIDE
	boat.heading = -(view + boat_turn)
	boat.rotation.y = boat.heading
	boat.reset_physics_interpolation()
	boat.anchored = false
	boat.sail_amount = 1.0
	boat.fill = 1.0
	boat.anchor_node.visible = true
	boat.anchor_rode.visible = false
	# A fair wind over her quarter, so the sail and the pennant both show.
	var w := _dir(view + boat_turn - 0.75)
	main.wind_angle = atan2(w.x, w.z)
	main.wind_target = main.wind_angle
	player.in_boat = true
	player.reparent(boat.visual, false)
	player.position = Vector3(0, 0.90, 2.02)
	player.rotation = Vector3.ZERO
	player.take_helm()
	for c in boat.get_children():
		if "pts" in c and "last_pos" in c:
			trail = c
	if trail:
		var f: Vector3 = boat.forward()
		trail.pts.clear()
		for i in range(60, 0, -1):
			trail.pts.append([boat.global_position * Vector3(1, 0, 1) - f * (trail.back + i * 0.95), f.cross(Vector3.UP), i * 0.95 / SPEED, 1.0])
		trail.last_pos = boat.global_position
		trail.speed = SPEED
	boat.wake.emitting = true
	main.title_target.global_position = base
	main.cam_rig.target = main.title_target
	main.cam_rig.snap()
	cam = Camera3D.new()
	cam.fov = FOV
	cam.far = 1400.0
	add_child(cam)
	cam.make_current()


func _physics_process(delta: float) -> void:
	if not on or trail == null or not is_instance_valid(trail):
		return
	var step: Vector3 = main.boat.forward() * SPEED * delta
	trail.last_pos = main.boat.global_position - step
	for p in trail.pts:
		p[0] -= step


func _pose_boat(_delta: float) -> void:
	var b: Node3D = main.boat
	var p := b.global_position
	var f: Vector3 = b.forward()
	var r := f.cross(Vector3.UP)
	p.y = main.wave_height(p.x, p.z) - 0.22
	b.global_position = p
	var pitch: float = (main.wave_height(p.x + f.x * 3.0, p.z + f.z * 3.0) - main.wave_height(p.x - f.x * 3.0, p.z - f.z * 3.0)) * 0.16
	var roll: float = (main.wave_height(p.x + r.x * 1.2, p.z + r.z * 1.2) - main.wave_height(p.x - r.x * 1.2, p.z - r.z * 1.2)) * 0.3
	var lw: Vector3 = b.global_transform.basis.inverse() * main.wind_dir
	b.visual.rotation = Vector3(pitch + 0.035 + 0.02 * sin(t * 1.1), 0, -roll - lw.x * 0.10 + 0.02 * sin(t * 0.8))
	var ang := atan2(-lw.x, -lw.z)
	b.flag.rotation.y = ang + PI + 0.10 * sin(t * 2.3)
	b.sail.rotation.y = clampf(ang, -1.05, 1.05) * 0.9
	b.sail.get_node("Cloth").scale = Vector3(1.0, 1.0, 0.98 + 0.05 * sin(t * 1.7))


func leave() -> void:
	if not on:
		return
	on = false
	set_process(false)
	var boat: Node3D = main.boat
	var player: Node3D = main.player
	main.tod = kept.tod
	main.wind_angle = kept.wind_angle
	main.wind_target = kept.wind_target
	main.wind_timer = kept.wind_timer
	player.reparent(main, false)
	player.global_position = kept.player
	player.rotation = Vector3.ZERO
	player.facing = kept.facing
	player.velocity = Vector3.ZERO
	player.in_boat = false
	boat.global_position = kept.boat
	boat.heading = kept.heading
	boat.rotation.y = boat.heading
	boat.anchored = true
	boat.sail_level = 0
	boat.sail_amount = 0.0
	boat.fill = 0.0
	boat.speed = 0.0
	boat.wake.emitting = false
	boat.set_physics_process(true)
	if trail and is_instance_valid(trail):
		trail.pts.clear()
		trail.last_pos = boat.global_position
		trail.speed = 0.0
	main.cam_rig.target = player
	main.cam_rig.snap()
	main.cam_rig.cam.make_current()
	cam.queue_free()
