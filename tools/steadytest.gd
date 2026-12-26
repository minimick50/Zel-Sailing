extends Node
## Dev-only: does anything shudder? Run it at a fast screen's speed, which isn't the speed things move at:
##   godot --headless --fixed-fps 144 res://tools/steadytest.tscn
## For each thing it goes by, how far it is off an even path from one picture to the next, in millimetres (the middle one,
## and one in twenty), as seen from the camera. Under a few is steady. Then the camera, let go through trees and past walls:
## how often it jumps.
var main: Node
var bad := 0


class Eye extends Node:
	## Has its look when everybody else has finished with the frame, which is when it's drawn.
	signal looked

	func _ready() -> void:
		process_priority = 100000

	func _process(_delta: float) -> void:
		looked.emit()

var eye := Eye.new()
var RATE := float(OS.get_environment("RATE")) if OS.get_environment("RATE") != "" else 144.0      # what --fixed-fps is


func ok(n: String, c: bool, more := "") -> void:
	if not c: bad += 1
	print("[%s] %s  %s" % ["ok" if c else "FAIL", n, more])


func watch(n: String, thing: Node3D, seconds: float, most: float) -> void:
	var cam: Camera3D = main.cam_rig.cam
	var p := PackedVector3Array()
	for i in int(seconds * RATE):
		await eye.looked
		if not is_instance_valid(thing): return
		p.append(cam.global_transform.affine_inverse() * thing.global_position)
	var off := []
	for i in range(1, p.size() - 1):
		off.append((p[i + 1] - p[i] * 2.0 + p[i - 1]).length() * 500.0)
	off.sort()
	ok(n, off[off.size() * 19 / 20] < most * maxf(1.0, 144.0 / RATE), "%.1f mm, one in twenty %.1f" % [off[off.size() / 2], off[off.size() * 19 / 20]])


func _ready() -> void:
	add_child(eye)
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	main.brine_heard = 3
	if "evenly" in main: main.evenly.off = OS.get_environment("OFF") != ""
	for i in 60: await get_tree().process_frame
	var p: Node3D = main.player
	p.health = 99
	# Along the shore, straight.
	p.global_position = Vector3(0, 2.4, 14)
	main.cam_rig.yaw = PI
	main.cam_rig.snap()
	Input.action_press("move_forward")
	for i in 50: await get_tree().process_frame
	await watch("walking", p, 1.4, 12.0)
	Input.action_release("move_forward")
	# Under way.
	main._board_boat()
	for i in 40: await get_tree().process_frame
	main.boat.global_position = Vector3(40, 0, 190)
	main.boat.heading = PI
	main.boat.anchored = false
	main.boat.set_sail_level(3)
	main.boat.speed = 14.0
	main.cam_rig.snap()
	for i in 400: await get_tree().process_frame
	await watch("the boat, under way", main.boat, 2.0, 12.0)
	await watch("you, at the wheel", p, 2.0, 12.0)
	await watch("the mast", main.boat.sail, 2.0, 12.0)
	main.boat.rudder = 1.0
	Input.action_press("move_left")
	await watch("the boat, turning", main.boat, 2.0, 16.0)
	Input.action_release("move_left")
	await wood()
	print("[done] fail=%d" % bad)
	get_tree().quit(1 if bad else 0)


func wood() -> void:
	## Five isles, straight across the middle and back with the camera going slowly round. How often does it lurch, and how
	## much of the time is it right up against you?
	seed(4)
	main._leave_boat()
	var jumps := 0
	var worst := 0.0
	var close := 0
	var trips := 0
	var in_ := false
	var n := 0
	for isle in ["Home Isle", "Stone Isle", "Ruin Isle", "Lanternmire", "The Mainland"]:
		var at: Vector3 = main.lease.sites[isle].stop
		var isl: Dictionary = main.lease._isle(isle)
		main.player.global_position = at + Vector3.UP
		main.player.velocity = Vector3.ZERO
		main.cam_rig.snap()
		for i in 30: await eye.looked
		var last: float = main.cam_rig.cam.global_position.distance_to(main.cam_rig.global_position)
		var spin := 0.35
		Input.action_press("move_forward")
		for i in int(11.0 * RATE):
			main.player.health = 99
			main.player.invuln = 1.0
			main.player.knock = Vector3.ZERO
			var to: Vector3 = isl.pos - main.player.global_position
			if i % int(5.0 * RATE) == 0: main.cam_rig.yaw = atan2(-to.x, -to.z) + randf_range(-0.6, 0.6)
			main.cam_rig.yaw += spin / RATE
			if i % int(3.5 * RATE) == 0: spin = -spin
			await eye.looked
			var d: float = main.cam_rig.cam.global_position.distance_to(main.cam_rig.global_position)
			var by := absf(d - last)
			last = d
			n += 1
			worst = maxf(worst, by)
			if by * RATE > 80.0: jumps += 1
			var in_by := 9.0 - d
			if in_by > 2.5 and not in_: trips += 1
			if in_by > 2.5: in_ = true
			elif in_by < 1.0: in_ = false
			if d < 1.2: close += 1
		Input.action_release("move_forward")
	var mins := n / RATE / 60.0
	ok("the camera, on a walk", jumps / mins < 1.0, "%.1f lurches a minute, the worst %.2f m; comes in %.1f times a minute, and right behind your ear %.1f%% of the time" % [jumps / mins, worst, trips / mins, 100.0 * close / n])
