extends Node3D
## Somebody else's racing boat. It sails by the same wind as yours, so it can't point
## straight into it either: it has to tack, and it slows down where you would.

const Land = preload("res://scripts/land.gd")
const Toon = preload("res://scripts/toon.gd")
const Fighter = preload("res://scripts/fighter.gd")
const WakeTrail = preload("res://scripts/wake_trail.gd")

const HULL_SPEED := 19.0
const CLOSE := -0.62           # any nearer the wind than this and it tacks

var main: Node
var fleet: Node3D
var card := {}
var lane := 0.0                # which side of the gate it likes
var pace := 1.0
var heading := 0.0
var speed := 0.0
var passed := 0
var finished := 0.0
var rank := 0
var tack := 1.0
var t := 0.0
var visual: Node3D
var sail: Node3D
var cloth: Node3D


func _ready() -> void:
	visual = Node3D.new()
	add_child(visual)
	t = randf() * 9.0
	Toon.ship_parts(visual, 1.9, 0.95, 6.6, Vector3(0, 0.3, -0.5), card.hull, card.stripe, Color(0.74, 0.60, 0.42))
	WakeTrail.attach(main, self, 2.3, 0.8, WakeTrail.ship_outline(2.6, 1.0, -0.6))
	var spar := Color(0.44, 0.31, 0.20)
	Toon.add(visual, Toon.cyl(0.07, 0.12, 6.2, 8), spar, Vector3(0, 3.7, -0.5))
	sail = Node3D.new()
	sail.position = Vector3(0, 3.7, -0.45)
	visual.add_child(sail)
	cloth = Node3D.new()
	sail.add_child(cloth)
	var sm := MeshInstance3D.new()
	sm.mesh = Toon.sail_mesh()
	sm.scale = Vector3(2.9, 3.3, 2.4)
	sm.material_override = Toon.mat_cloth(card.sail, card.stripe, Color(0, 0, 0, 0), 6.0, 3, card.stripe, false)
	cloth.add_child(sm)
	Toon.add(sail, Toon.cyl(0.05, 0.05, 3.1, 6), spar, Vector3(0, 1.62, -0.02), Vector3(0, 0, 90))
	Toon.flag(visual, Vector2(1.0, 0.5), card.stripe, Vector3(0, 6.7, -0.5), -90.0)
	Fighter.crew(visual, card.who, "tiller", Vector3(0, 1.10, 1.7), 0.0, 0.86, card.over)
	var says := Label3D.new()
	says.text = card.name
	says.font = preload("res://fonts/PirataOne-Regular.ttf")
	says.font_size = 64
	says.pixel_size = 0.012
	says.outline_size = 14
	says.modulate = Color(1.0, 0.95, 0.82)
	says.outline_modulate = Color(0.10, 0.08, 0.10, 0.9)
	says.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	says.position = Vector3(0, 8.0, 0)
	says.visibility_range_end = 90.0
	add_child(says)
	_ride(0.0)


static func drive(c: float) -> float:
	## How well a sail draws with the wind there. The same sums as your own boat.
	if c < -0.2:
		return lerpf(0.1, 0.85, smoothstep(-0.82, -0.4, c))
	if c < 0.3:
		return lerpf(0.85, 1.0, smoothstep(-0.2, 0.1, c))
	return lerpf(1.0, 0.82, smoothstep(0.3, 1.0, c))


func forward() -> Vector3:
	return Vector3(-sin(heading), 0, -cos(heading))


func _physics_process(delta: float) -> void:
	if main.state != "play":
		return
	t += delta
	if fleet.state != "line":
		_sail(delta)
	_ride(delta)


func _sail(delta: float) -> void:
	var n: int = fleet.gates.size()
	if n == 0:
		return
	var way: Vector3 = fleet.ways[passed % n]
	var mark: Vector3 = fleet.gates[passed % n] + way.cross(Vector3.UP) * lane
	var to := mark - global_position
	to.y = 0.0
	# Near enough, or over the line between the buoys.
	if finished <= 0.0 and (to.length() < 7.0 or (to.dot(way) < 0.0 and absf(to.dot(way.cross(Vector3.UP))) < 8.5 and to.length() < 16.0)):
		passed += 1
		if passed > fleet.last_gate():
			finished = fleet.clock
			rank = fleet.home_in + 1 + (1 if fleet.state == "after" else 0)
			fleet.on_home(self)
	var want := to.normalized() if to.length() > 0.1 else forward()
	if finished > 0.0:
		want = forward()
	want = _keep_clear(want)
	# Nobody sails straight into it.
	var w: Vector3 = main.wind_dir
	if want.dot(w) < CLOSE and finished <= 0.0:
		var across := w.cross(Vector3.UP).normalized()
		if to.dot(across) * tack < -minf(12.0, to.length() * 0.5):
			tack = -tack
		want = (-w * 0.56 + across * tack * 0.83).normalized()
	heading = rotate_toward(heading, atan2(-want.x, -want.z), (0.35 + 0.65 * clampf(speed / 12.0, 0.0, 1.0)) * delta)
	var target: float = HULL_SPEED * drive(forward().dot(w)) * main.wind_strength * pace
	if finished > 0.0:
		# Home. Sail down, and drift.
		target = 0.0
	elif fleet.state == "race":
		# A sporting lot: they ease off a touch when they're well clear, and dig in when they're not.
		var gap: float = fleet.yours() - fleet.along(passed, global_position)
		target *= 1.0 + clampf(gap / 700.0, -0.07, 0.06)
	speed = move_toward(speed, target, (2.4 if target > speed else 1.6) * delta)
	global_position += forward() * speed * delta


func _keep_clear(want: Vector3) -> Vector3:
	var here := global_position
	for isl in main.managers.shoals():
		var off: Vector3 = here - isl.pos
		off.y = 0.0
		var r: float = Land.reach(isl, here) + isl.r * 0.25 + 5.0
		if off.length() < r:
			want += off.normalized() * 1.6 * (1.0 + (r - off.length()) / 5.0)
	for w in get_tree().get_nodes_in_group("whirlpools"):
		var off3: Vector3 = here - w.global_position
		off3.y = 0.0
		var r3: float = w.radius + 5.0
		if off3.length() < r3:
			want += off3.normalized() * 1.6 * (1.0 + (r3 - off3.length()) / 5.0)
	var others: Array = fleet.racers.duplicate()
	others.append(main.boat)
	for o in others:
		if o == self:
			continue
		var off2: Vector3 = here - o.global_position
		off2.y = 0.0
		if off2.length() < 6.5 and off2.length() > 0.05:
			want += off2.normalized() * (6.5 - off2.length()) * 0.16
	return want.normalized()


func _ride(delta: float) -> void:
	rotation.y = heading
	global_position.y = main.wave_height(global_position.x, global_position.z) - 0.3
	var local_wind: Vector3 = global_transform.basis.inverse() * main.wind_dir
	visual.rotation.z = lerpf(visual.rotation.z, -local_wind.x * 0.14 + sin(t * 1.1) * 0.03, clampf(delta * 2.0, 0.0, 1.0))
	visual.rotation.x = sin(t * 0.8) * 0.03 + speed * 0.002
	sail.rotation.y = lerp_angle(sail.rotation.y, clampf(atan2(-local_wind.x, -local_wind.z), -1.05, 1.05) * 0.9, clampf(1.5 * delta, 0.0, 1.0))
	var fill := drive(forward().dot(main.wind_dir))
	cloth.scale = cloth.scale.lerp(Vector3(1, 1.0 if fleet.state != "line" else 0.25, 0.15 + 0.85 * fill), clampf(delta * 2.0, 0.0, 1.0))
