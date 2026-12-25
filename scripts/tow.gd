extends Node3D
## Something afloat that isn't a boat and would like to be somewhere else. Put a rope on it and it
## comes along behind, more or less, at its own pace and with its own ideas about corners.

const Toon = preload("res://scripts/toon.gd")
const Land = preload("res://scripts/land.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Fighter = preload("res://scripts/fighter.gd")
const WakeTrail = preload("res://scripts/wake_trail.gd")
const FX = preload("res://scripts/fx.gd")
const DARK := Color(0.36, 0.26, 0.18)

var main: Node
var job := {}
var vel := Vector3.ZERO
var wide := 2.6                # half as wide as it is
var mass := 1.0                # 1's another boat
var ring := Vector3(0, 1.0, -2.6)
var turns := true              # comes round to follow the rope
var held := false              # till somebody says so, it stays where it is
var knocks := 0
var knock_t := 0.0
var haul := Vector3.ZERO       # which way the rope's going
var side := 1.0
var slid := 0.0
var pulled := 0.0              # when it last had a rope pull it
var t := 0.0
var bob := 0.6
var visual: Node3D
var shut := false              # done with


func _ready() -> void:
	add_to_group("towables")
	add_to_group("always_awake")
	visual = Node3D.new()
	add_child(visual)
	build()


func build() -> void:
	pass


func carry_on(_delta: float) -> void:
	pass


func ambient(_delta: float) -> void:
	## What it does with itself once it's got where it was going.
	pass


func bumped(_hard: float) -> void:
	pass


func how() -> String:
	return ""


func left() -> float:
	## How much of it there is, or how much good it still is: 1 to 0.
	return 1.0


func rope_point() -> Vector3:
	return visual.to_global(ring)


func can_rope() -> bool:
	return not shut and main.towage.taken(self)


func towed(way: Vector3, over: float, delta: float) -> void:
	## There's a rope on it, and it's tight.
	pulled = 0.25
	haul = way * Vector3(1, 0, 1)
	if held:
		tugged(way, over, delta)
		return
	vel += way * Vector3(1, 0, 1) * minf(over * 5.0, 16.0) * delta / maxf(mass, 0.2)


func tugged(_way: Vector3, _over: float, _delta: float) -> void:
	pass


func _physics_process(delta: float) -> void:
	t += delta
	pulled = maxf(pulled - delta, 0.0)
	knock_t = maxf(knock_t - delta, 0.0)
	slid = maxf(slid - delta, 0.0)
	if shut:
		ambient(delta)
	elif main.state in ["play", "fish"]:
		if not held:
			vel *= 1.0 - clampf((0.55 if pulled > 0.0 else 0.38) * delta / maxf(sqrt(mass), 0.5), 0.0, 1.0)
			global_position += vel * delta
			_keep_off(delta)
			if turns and vel.length() > 0.5:
				rotation.y = lerp_angle(rotation.y, atan2(-vel.x, -vel.z), clampf(vel.length() * 0.22 * delta / maxf(sqrt(mass), 0.6), 0.0, 1.0))
		carry_on(delta)
	var h: float = main.wave_height(global_position.x, global_position.z)
	position.y = lerpf(position.y, h * bob, clampf(delta * 4.0, 0.0, 1.0))
	visual.rotation.x = 0.035 * sin(t * 1.1) * bob
	visual.rotation.z = 0.04 * sin(t * 0.8 + 1.0) * bob


func _keep_off(_delta: float) -> void:
	## Rocks, isles and other people's boats.
	var at := global_position
	var dry := Land.afloat(at, wide * 0.9)
	if dry.distance_to(at) > 0.05:
		_knock((dry - at) * Vector3(1, 0, 1), dry)
		return
	var q := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = wide * 0.85
	q.shape = ball
	q.transform.origin = Vector3(at.x, 0.4, at.z)
	q.collision_mask = 1 | 2
	q.exclude = [main.boat.get_rid(), main.player.get_rid()]
	# Only what it can bump: the bottom going by underneath doesn't count, and `afloat` has seen to the beach.
	var out := Vector3.ZERO
	var touched := get_world_3d().direct_space_state.collide_shape(q, 12)
	for i in range(1, touched.size(), 2):
		if touched[i].y > -0.45:
			out += ((at - touched[i]) * Vector3(1, 0, 1)).normalized()
	if out != Vector3.ZERO:
		_knock(out, at + out.normalized() * 0.12)
		return
	var to: Vector3 = (at - main.boat.global_position) * Vector3(1, 0, 1)
	if to.length() < wide + 1.9:
		var n := to.normalized() if to.length() > 0.1 else Vector3.RIGHT
		var into: float = (main.boat.velocity - vel).dot(n)
		global_position += n * (wide + 1.9 - to.length()) * 0.5
		if into > 0.0:
			vel += n * into * 0.6 / maxf(mass, 0.5)
			if into > 5.0 and knock_t <= 0.0:
				_thump(into)


func _knock(out: Vector3, to: Vector3) -> void:
	global_position = Vector3(to.x, global_position.y, to.z)
	var n := out.normalized()
	if pulled > 0.0 and n.length() > 0.5:
		# Up against it with somebody pulling: it goes round, whichever way's more towards them.
		var along := n.cross(Vector3.UP)
		var lean := along.dot(haul.normalized())
		if slid <= 0.0 or absf(lean) > 0.45:
			side = 1.0 if lean >= 0.0 else -1.0
		slid = 2.5
		along *= side
		vel += along * maxf(3.0 - vel.dot(along), 0.0) * clampf(get_physics_process_delta_time() * 5.0, 0.0, 1.0)
	var into := -vel.dot(n)
	if into > 0.0:
		vel += n * into * 1.35
		if into > 1.8 and knock_t <= 0.0:
			_thump(into)


func _thump(hard: float) -> void:
	knock_t = 1.2
	knocks += 1
	main.play_sfx("hit")
	main.shake_camera(0.25)
	main.spawn_burst(global_position + Vector3.UP * 0.4, Color(0.9, 0.97, 1.0), 24, 0.24)
	bumped(hard)


func piece(model: String, at := Vector3.ZERO, yaw := 0.0, s := 1.0, over := {}) -> MeshInstance3D:
	var mi := Beasts._scenery(visual, "isle", DressScript.BASE, model, at, yaw, s, over)
	mi.visibility_range_end = 320.0
	return mi


func who(person: String, act: String, at: Vector3, yaw := 0.0, s := 0.95) -> Node3D:
	return Fighter.crew(visual, person, act, at, yaw, s)


func shout(words: String, up := 3.0) -> void:
	main.hitmarks.shout(words, global_position + Vector3.UP * up)
