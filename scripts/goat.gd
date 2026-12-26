extends CharacterBody3D
## One of the shepherd's goats. It stands about where it's no business being until you have a
## word with it, and then it comes along: over walls, up banks, and if all else fails by being
## somewhere else when you look round. Nobody's ever seen how they do that.

const Beasts = preload("res://scripts/beasts.gd")
const HOP := 8.8

var main: Node
var den: Node3D                # the Mainland, which keeps count
var id := ""
var title := ""
var over := {}
var home := Vector3.ZERO
var state := "out"             # out, follow, pen; and on Rent Day: carried, loose, gone
var slot := 0
var face := Vector3(0, 0, -1)
var t := 0.0
var stride := 0.0
var stuck := 0.0
var lost := 0.0
var amble := Vector3.ZERO
var amble_t := 0.0
var chew := 0.0
var visual: Node3D
var rig: Node3D
var ask := {}                  # its line in main.interactables


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	floor_max_angle = deg_to_rad(62.0)
	floor_snap_length = 0.35
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.34
	cs.shape = sh
	cs.position.y = 0.36
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, "goat", over)
	t = randf() * 9.0
	face = Vector3(sin(t), 0, cos(t))
	amble = global_position


func _physics_process(delta: float) -> void:
	var far: float = global_position.distance_to(main.player.global_position)
	if far > 130.0 and state != "follow":
		return
	t += delta
	if state == "gone":
		return
	if state == "carried":
		# Under somebody's arm, and not taking it well.
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(9.0 * delta, 0.0, 1.0))
		pose(rig, delta, self, 9.0, false, 0.58)
		return
	velocity.y -= 24.0 * delta
	var want := Vector3.ZERO
	match state:
		"loose": want = _trot_home(delta)
		"follow": want = _keep_up(delta, far)
		_: want = _loaf(delta, 0.0 if state == "out" else 2.6)
	velocity.x = move_toward(velocity.x, want.x, 40.0 * delta)
	velocity.z = move_toward(velocity.z, want.z, 40.0 * delta)
	main.might.step(self)
	if global_position.y < -3.0:
		_pop_up() if state == "follow" else _go(home if state == "out" else den.pen_spot(slot))
	if not ask.is_empty():
		ask.pos = global_position
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(9.0 * delta, 0.0, 1.0))
	if far < 90.0:
		pose(rig, delta, self, Vector2(velocity.x, velocity.z).length(), is_on_floor(), 0.58)


func _loaf(delta: float, room: float) -> Vector3:
	## Chewing. Now and then it goes and chews over there.
	amble_t -= delta
	if amble_t <= 0.0:
		amble_t = randf_range(2.5, 7.0)
		var a := randf() * TAU
		amble = (home if state == "out" else den.pen_middle()) + Vector3(cos(a), 0, sin(a)) * randf() * room
		if room < 0.1:
			face = Vector3(cos(a), 0, sin(a))
	var to := (amble - global_position) * Vector3(1, 0, 1)
	if to.length() < 0.35 or room < 0.1:
		return Vector3.ZERO
	face = to.normalized()
	return face * (1.3 if to.length() < 3.0 else 4.0)


func _keep_up(delta: float, far: float) -> Vector3:
	var p: Node3D = main.player
	if p.in_boat or main.in_cave or far > 95.0:
		# It isn't getting in that. It'll be back where it was.
		lost += delta
		if lost > 12.0:
			lost = 0.0
			state = "out"
			_go(home)
			main.hud.toast("%s has wandered off home. Well, not HOME. Back where it was." % title, "quest", 5.0)
		return Vector3.ZERO
	lost = 0.0
	var side: Vector3 = p.facing.cross(Vector3.UP)
	var to: Vector3 = p.global_position - p.facing * (1.7 + 0.8 * (slot / 2)) + side * (0.8 if slot % 2 == 0 else -0.8) - global_position
	var high := to.y
	to.y = 0.0
	var d := to.length()
	if d < 0.9:
		stuck = 0.0
		return Vector3.ZERO
	var dir := to / d
	face = dir
	var pace := clampf(d * 2.0, 2.0, 11.0)
	var slow: bool = Vector2(velocity.x, velocity.z).length() < 0.8
	stuck = stuck + delta if slow or (high > 2.2 and d < 5.0) else maxf(stuck - delta, 0.0)
	if is_on_floor() and (stuck > 0.25 or (high > 0.9 and d < 3.5)):
		velocity.y = HOP
	if stuck > 1.8 or far > 18.0:
		_pop_up()
	return dir * pace


func pick_up() -> void:
	state = "carried"
	velocity = Vector3.ZERO


func put_down(at: Vector3) -> void:
	state = "loose"
	global_position = at + Vector3.UP * 0.3
	velocity = Vector3.UP * 3.0
	stuck = 0.0
	amble_t = 2.0
	bleat()


func _trot_home(delta: float) -> Vector3:
	## It knows where it lives. If there's a cliff in the way, it knows about that as well.
	amble_t -= delta
	if amble_t > 0.0:
		return Vector3.ZERO
	var to: Vector3 = (den.pen_spot(slot) - global_position) * Vector3(1, 0, 1)
	if to.length() < 1.6:
		state = "pen"
		amble = global_position
		return Vector3.ZERO
	face = to.normalized()
	stuck = stuck + delta if Vector2(velocity.x, velocity.z).length() < 1.5 else maxf(stuck - delta * 0.5, 0.0)
	if is_on_floor() and stuck > 0.25:
		velocity.y = HOP
	if stuck > 2.0 or to.length() > 60.0:
		stuck = 0.0
		state = "pen"
		_go(den.pen_spot(slot))
	return face * 5.5


func _pop_up() -> void:
	## Behind you. Goats.
	stuck = 0.0
	var p: Node3D = main.player
	var back := Vector3(sin(main.cam_rig.yaw), 0, cos(main.cam_rig.yaw))
	var space := get_world_3d().direct_space_state
	for d in [7.0, 4.5, 2.5, 0.6]:
		var at: Vector3 = p.global_position + back.rotated(Vector3.UP, 0.3 * (slot - 2)) * d
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 4.0, at + Vector3.DOWN * 6.0, 1))
		if hit.is_empty() or hit.normal.y < 0.6 or absf(hit.position.y - p.global_position.y) > 3.5:
			continue
		# Somewhere there's a clear run to you from.
		if d > 1.0 and not space.intersect_ray(PhysicsRayQueryParameters3D.create(hit.position + Vector3.UP * 0.7, p.global_position + Vector3.UP * 0.9, 1)).is_empty():
			continue
		_go(hit.position + Vector3.UP * 0.1)
		return


func _go(at: Vector3) -> void:
	global_position = at
	velocity = Vector3.ZERO
	amble = at


func bleat() -> void:
	main.play_sfx("bleat")
	chew = -0.5


static func pose(r: Node3D, delta: float, who: Node3D, pace: float, down: bool, stand: float) -> void:
	## Any of them, the big one too. `who` keeps the stride and the time.
	var go := clampf(pace / 4.0, 0.0, 1.0)
	who.stride += delta * (4.0 + pace * 1.7) if go > 0.05 else 0.0
	var ease := clampf(14.0 * delta, 0.0, 1.0)
	for side in ["l", "r"]:
		var ph: float = who.stride + (0.0 if side == "l" else PI)
		var f := sin(ph) * 0.60 * go
		var fk := -maxf(cos(ph), 0.0) * 0.9 * go
		var h := sin(ph + PI * 0.9) * 0.60 * go
		var hk := maxf(cos(ph + PI * 0.9), 0.0) * 0.7 * go
		if not down:
			f = 0.95
			fk = -1.1
			h = -0.85
			hk = 0.2
		for q in [["fore_", f], ["paw_", fk], ["hind_", h], ["hock_", hk]]:
			r.joint(q[0] + side).rotation.x = lerpf(r.joint(q[0] + side).rotation.x, q[1], ease)
	r.joint("body").position.y = stand + 0.04 * absf(sin(who.stride)) * go
	r.joint("body").rotation.x = lerpf(r.joint("body").rotation.x, 0.0 if down else 0.18, ease)
	var graze := 0.0 if go > 0.1 else smoothstep(0.35, 0.8, sin(who.t * 0.33))
	r.joint("head").rotation = Vector3(lerpf(r.joint("head").rotation.x, -0.95 * graze + 0.05 * sin(who.t * 1.7), clampf(5.0 * delta, 0.0, 1.0)), 0.25 * sin(who.t * 0.7) * (1.0 - go), 0.0)
	r.joint("jaw").rotation.x = -0.10 - 0.12 * absf(sin(who.t * 5.0)) * (1.0 - go)
	r.joint("tail").rotation.z = 0.5 * sin(who.t * 11.0) * maxf(sin(who.t * 0.9), 0.0)
	r.pose()
