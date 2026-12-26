extends Node3D
## Third-person orbit camera. It comes in for a wall or a cliff, and takes a moment over it, and goes back out in its own
## time. It doesn't come in for a tree or a post: whatever's between it and you dissolves (occlude.gdshaderinc), and a
## camera that jumps at every trunk in a wood is worse than a tree you can see through.

var target: Node3D
var yaw := 0.0
var pitch := -0.35
var distance := 9.0
var height := 1.6
var orbit_mode := false   # title-screen slow orbit
var auto_follow_heading := false
var follow_heading := 0.0
var idle_look := 10.0
var sensitivity := 1.0
var invert_y := false
var shake := 0.0
var watching: Node3D = null
var zoom := 0.0
var zooming := false
var aiming := false
var aim := 0.0
var indoors := false
var wide := 65.0               # how much of the world you get, top to bottom, in degrees
var roll := 0.0                # the horizon, when it isn't level
var squeezed := false          # your back's to the wall, and all there'd be to see is the back of your head

const THIN := 0.95             # anything you could see past both sides of, this far out from the middle, is thin

var spring: SpringArm3D        # finds out how much room there is
var arm: Node3D                # and this is what the camera's on
var cam: Camera3D
var lost := 0.0                # how much nearer than it would like
var lost_v := 0.0
var room := 99.0
var clear_t := 0.0
var settle := 3
var fresh := true              # just been put somewhere, so go straight there


func _ready() -> void:
	spring = SpringArm3D.new()
	spring.collision_mask = 1 | 32
	spring.margin = 0.3
	var sh := SphereShape3D.new()
	sh.radius = 0.3
	spring.shape = sh
	add_child(spring)
	cam = Camera3D.new()
	cam.fov = wide
	cam.far = 900.0
	arm = Node3D.new()
	add_child(arm)
	arm.add_child(cam)
	cam.make_current()


func _unhandled_input(event: InputEvent) -> void:
	if orbit_mode:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var zs := lerpf(1.0, 0.25, zoom)
		yaw -= event.relative.x * 0.004 * sensitivity * zs
		pitch -= event.relative.y * 0.003 * sensitivity * zs * (-1.0 if invert_y else 1.0)
		idle_look = 0.0
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(distance - 0.8, 4.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(distance + 0.8, 22.0)
		elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _process(delta: float) -> void:
	if not target:
		return
	idle_look += delta
	if orbit_mode:
		yaw += delta * 0.08
		pitch = -0.3
	else:
		var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		if look.length() > 0.0:
			var zs := lerpf(1.0, 0.25, zoom)
			yaw -= look.x * 2.5 * delta * zs
			pitch -= look.y * 1.8 * delta * zs * (-1.0 if invert_y else 1.0)
			idle_look = 0.0
		if watching != null and is_instance_valid(watching):
			var to_t := watching.global_position - target.global_position
			to_t.y = 0.0
			if to_t.length() > 0.5:
				yaw = lerp_angle(yaw, atan2(-to_t.x, -to_t.z), clampf(6.0 * delta, 0.0, 1.0))
				pitch = lerpf(pitch, -0.32, clampf(2.0 * delta, 0.0, 1.0))
			idle_look = 0.0
		elif auto_follow_heading and idle_look > 1.5:
			yaw = lerp_angle(yaw, follow_heading, clampf(1.5 * delta, 0.0, 1.0))
	zoom = move_toward(zoom, 1.0 if zooming else 0.0, delta * 4.0)
	aim = move_toward(aim, 1.0 if aiming else 0.0, delta * 6.0)
	pitch = clampf(pitch, -1.25, maxf(lerpf(-0.04, 0.45, zoom), 0.95 * aim))
	cam.fov = lerpf(lerpf(wide, wide * 0.83, aim), 16.0, zoom)
	# Indoors there is nothing worth drawing past the walls.
	cam.far = 240.0 if indoors else lerpf(900.0, 2600.0, zoom)
	var goal := target.global_position + Vector3.UP * (height + 0.15 * aim)
	global_position = global_position.lerp(goal, clampf(10.0 * delta, 0.0, 1.0))
	rotation = Vector3(0, yaw, 0)
	spring.rotation = Vector3(pitch, 0, 0)
	arm.rotation = spring.rotation
	cam.rotation.z = roll
	spring.spring_length = lerpf(spring.spring_length, lerpf(lerpf(distance, 2.9, aim), 0.6, zoom), clampf((12.0 if zooming or aiming else 4.0) * delta, 0.0, 1.0))
	var want := maxf(spring.spring_length - room, 0.0)
	if fresh:
		lost = want
		lost_v = 0.0
	else:
		if want < lost and clear_t < 0.25:
			want = lost
		_ease(want, 0.11 if want > lost else 0.42, delta)
	cam.position.z = maxf(spring.spring_length - lost, 0.05)
	squeezed = cam.current and not orbit_mode and cam.position.z < (1.15 if squeezed else 0.95)
	shake = maxf(shake - delta * 1.5, 0.0)
	cam.h_offset = randf_range(-1, 1) * shake * 0.4 + 0.85 * aim
	cam.v_offset = randf_range(-1, 1) * shake * 0.4


func _ease(to: float, time: float, delta: float) -> void:
	## There in about that long, and it neither starts nor stops with a jerk.
	var w := 2.0 / time
	var x := w * delta
	var k := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var off := lost - to
	var t := (lost_v + w * off) * delta
	lost_v = (lost_v - w * t) * k
	lost = to + (off + t) * k


func _physics_process(delta: float) -> void:
	var was := room
	room = spring.get_hit_length()
	if room < spring.spring_length - 0.15 and _thin():
		room = spring.spring_length
	clear_t = 0.0 if room < was - 0.05 else clear_t + delta
	if fresh:
		settle -= 1
		fresh = settle > 0


func _thin() -> bool:
	## Whether you can see down both sides of whatever it is.
	var space := get_world_3d().direct_space_state
	var side := spring.global_basis.x * THIN
	var back := spring.global_basis.z * spring.spring_length
	for s in [side, -side]:
		# If there isn't even room to stand there, it's a cliff and you're up against it.
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + s, spring.collision_mask)).is_empty():
			return false
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + s, global_position + s + back, spring.collision_mask)).is_empty():
			return false
	return true


func snap() -> void:
	fresh = true
	settle = 3
	if target:
		global_position = target.global_position + Vector3.UP * height
	spring.spring_length = distance
