extends CharacterBody3D
## A Regional Manager. There are four, they've each got something in the way of being hit, and hitting
## it isn't how you get it out of the way. When they're down they're down for a few seconds. Three goes
## generally does it. What each one's trouble is, is in manager_*.gd.

const Toon = preload("res://scripts/toon.gd")
const Rig = preload("res://scripts/rig.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Bolt = preload("res://scripts/bolt.gd")
const FX = preload("res://scripts/fx.gd")
const Fighter = preload("res://scripts/fighter.gd")
const ROUNDS := 3
const COAT := [Color(0.93, 0.70, 0.60), Color(0.62, 0.58, 0.54), Color(0.20, 0.19, 0.25), Color(0.56, 0.15, 0.15), Color(0.95, 0.93, 0.88), Color(0.60, 0.13, 0.12), Color(0.94, 0.76, 0.36), Color(0.40, 0.40, 0.46), Color(0.16, 0.42, 0.50), Color(0.88, 0.84, 0.74), Color(0.09, 0.08, 0.10), Color(0.96, 0.94, 0.86), Color(0.52, 0.36, 0.22), Color(1, 1, 1), Color(1, 1, 1), Color(1, 1, 1)]

var main: Node
var office: Node3D
var title := ""
var size := 1.6
var most := 90
var health := 90
var dead := false
var mode := "sat"
var timer := 0.0
var t := 0.0
var open := 0.0                # seconds you can hit them for
var hurt := 0.0
var round_ := 1                # how many times they've been down, and one
var visual: Node3D
var rig: Node3D
var face := Vector3(0, 0, 1)
var hinted := 0.0
var marks: Array = []          # patches of deck with something about to happen to them


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("enemies")
	collision_layer = 8
	collision_mask = 1
	visual = Node3D.new()
	add_child(visual)
	build()
	health = most


func build() -> void:
	pass


func capsule(r: float, h: float) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = maxf(h, r * 2.0)
	cs.shape = c
	cs.position.y = c.height * 0.5
	add_child(cs)
	return cs


func begin() -> void:
	## They've stood up. Some of them have.
	pass


func act(_delta: float, _to: Vector3, _dist: float) -> void:
	pass


func advice() -> String:
	return ""


func flat_to(p: Vector3) -> Vector3:
	return (p - global_position) * Vector3(1, 0, 1)


func stage() -> int:
	return clampi(3 - int(ceil(3.0 * health / most)), 0, 2)


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	hinted = maxf(hinted - delta, 0.0)
	_marks(delta)
	var to := flat_to(main.player.global_position)
	if open > 0.0 and mode != "sat":
		open -= delta
		if open <= 0.0:
			get_up()
	if mode != "sat" and main.state == "play":
		act(delta, to, to.length())
		main.hud.set_boss(title, float(health) / most)
	if not is_inside_tree() or dead:
		return
	var c: Vector3 = office.global_position
	var h: float = office.HALF - 0.6 - size * 0.25
	global_position.x = clampf(global_position.x, c.x - h, c.x + h)
	global_position.z = clampf(global_position.z, c.z - h, c.z + h)
	pose(delta)


func pose(_delta: float) -> void:
	pass


func flash(on: Color) -> void:
	if rig != null:
		rig.mat.set_shader_parameter("flash", on)


func down(secs: float) -> void:
	## This is the bit where you hit them.
	open = secs
	main.play_sfx("clang")
	main.shake_camera(0.5)
	main.hitmarks.shout("NOW", global_position + Vector3.UP * (1.2 + size))


func get_up() -> void:
	open = 0.0
	round_ += 1


func hit(dir: Vector3, dmg: int) -> void:
	if dead or mode == "sat":
		return
	if open <= 0.0:
		_shrug(dir)
		return
	if hurt > 0.12:
		return
	# There's only so much of them you can get through in one go.
	var floor_ := int(most * (1.0 - float(round_) / ROUNDS)) if round_ < ROUNDS else 0
	health = maxi(health - dmg, floor_)
	hurt = 0.22
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 1.0, Color(1, 0.95, 0.5), 12, 0.13)
	flash(Color(1, 1, 1, 0.8))
	if health <= 0:
		_beaten()
	elif health <= floor_ and round_ < ROUNDS:
		open = minf(open, 0.35)


func caught(dir: Vector3, dmg: int) -> void:
	hit(dir, dmg)


func _shrug(_dir: Vector3) -> void:
	main.play_sfx("clang")
	main.spawn_burst(global_position + Vector3.UP * 1.3, Color(0.8, 0.8, 0.84), 6, 0.08)
	if hinted <= 0.0:
		hinted = 9.0
		main.hud.show_message(advice(), 4.0)


func hurt_you(much: int, dir: Vector3, unblockable := false) -> bool:
	return main.player.take_damage(much, dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD, unblockable)


func mark(at: Vector3, r: float, secs: float, does: Callable, kind := "weight") -> void:
	## A patch of deck it'd be as well not to be standing on.
	var y: float = office.TOP + office.global_position.y + 0.05
	var mi := Bolt.mark(main, Vector3(at.x, y, at.z), r, kind)
	marks.append([mi, secs, secs, does, r])


func _marks(delta: float) -> void:
	for m in marks.duplicate():
		m[1] -= delta
		if is_instance_valid(m[0]):
			m[0].material_override.set_shader_parameter("fill", 1.0 - clampf(m[1] / m[2], 0.0, 1.0))
		if m[1] <= 0.0:
			marks.erase(m)
			var at: Vector3 = m[0].global_position
			m[0].queue_free()
			m[3].call(at, float(m[4]))


func on_you(at: Vector3, r: float) -> bool:
	var p: Vector3 = main.player.global_position
	return Vector2(p.x - at.x, p.z - at.z).length() < r + 0.25 and absf(p.y - office.global_position.y - office.TOP) < 1.6


func _beaten() -> void:
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.hud.set_boss("", 0.0)
	main.play_sfx("boom")
	main.shake_camera(0.8)
	for i in 5:
		get_tree().create_timer(0.18 * i).timeout.connect(func():
			if is_instance_valid(self):
				main.spawn_burst(global_position + Vector3(randf_range(-1, 1), randf_range(0.5, 2.5), randf_range(-1, 1)), Color(0.95, 0.93, 0.86), 30, 0.25))
	office.won()


func _exit_tree() -> void:
	for m in marks:
		if is_instance_valid(m[0]):
			m[0].queue_free()
	marks = []


func turn_to(way: Vector3, quick: float) -> void:
	if way.length() < 0.05:
		return
	way = way.normalized()
	if face.dot(way) < -0.98:
		face = face.rotated(Vector3.UP, 0.12)
	face = face.slerp(way, clampf(quick, 0.0, 1.0)).normalized()
