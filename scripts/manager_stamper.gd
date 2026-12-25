extends "res://scripts/manager.gd"
## Mr Approval, Regional Manager (North). He's in the box on top. Everything he doesn't like he puts a
## stamp on, and the stamp's two metres across. When it's down it's down for a bit, and it's got rings
## on, and it doesn't check whether anybody's tied it to anything before it goes back up.

const UP := 1.35               # how far the stamp's off the deck when it isn't
const WIDE := 1.75


class Ring extends Node3D:
	var boss: Node3D
	var gone := false
	var pulled := 0.0
	var held := true
	var mass := 1.0

	func _ready() -> void:
		add_to_group("towables")

	func rope_point() -> Vector3:
		return global_position

	func can_rope() -> bool:
		return not gone and boss.mode in ["stuck", "slam"] and not boss.dead

	func towed(_way: Vector3, over: float, _delta: float) -> void:
		if over > 0.25 and boss.mode == "rise":
			boss.torn(self)


var ram := 0.0                 # 0 up, 1 down
var rings: Array = []
var quick := 0                 # stamps before the one it means
var lean := 0.0
var lean_to := 1.0
var rolled := 0.0
var denied: Array = []         # [mark, seconds]
var jolt := 0.0


func build() -> void:
	size = 2.0
	most = 75
	collision_layer = 0
	capsule(1.2, 3.0)
	rig = Rig.make(visual, "mg_stamper", COAT)
	rig.set_process(false)
	for s in [1.0, -1.0]:
		var r := Ring.new()
		r.boss = self
		add_child(r)
		r.set_meta("s", s)
		rings.append(r)


func advice() -> String:
	return "\"That's been DENIED.\"\nHe's too high up. When the stamp's down, tie one of its rings to a bollard (X, and X again) before it goes back up."


func begin() -> void:
	mode = "roll"
	timer = 1.5


func act(delta: float, to: Vector3, dist: float) -> void:
	match mode:
		"roll":
			var pace := 3.4 + 0.6 * stage()
			velocity = to.normalized() * pace if dist > 0.5 else Vector3.ZERO
			turn_to(to, 1.8 * delta)
			move_and_slide()
			rolled += velocity.length() * delta
			if dist < 0.9 and timer <= 0.0:
				quick = stage()
				_aim(0.95)
		"aim":
			velocity = Vector3.ZERO
			if timer <= 0.0:
				mode = "slam"
				timer = 0.14
		"slam":
			ram = minf(ram + delta / 0.12, 1.0)
			if timer <= 0.0:
				ram = 1.0
				if quick > 0:
					mode = "hop"
					timer = 0.45
				else:
					mode = "stuck"
					timer = 4.4 - 0.4 * stage()
		"hop":
			ram = maxf(ram - delta / 0.35, 0.0)
			var go := to.normalized() * 6.5 if dist > 0.4 else Vector3.ZERO
			velocity = go
			move_and_slide()
			if timer <= 0.0:
				quick -= 1
				_aim(0.62)
		"stuck":
			velocity = Vector3.ZERO
			if timer <= 0.0:
				mode = "rise"
				timer = 0.9
				main.play_sfx("whirr")
				for l in main.rope.lines:
					for e in [[l.a, l.b], [l.b, l.a]]:
						if e[0].get("node") in rings and main.rope.is_fixed(e[1]):
							torn.call_deferred(e[0].node)
							return
		"rise":
			ram = maxf(ram - delta / 0.8, 0.0)
			if timer <= 0.0:
				mode = "roll"
				timer = 0.7
		"wrecked":
			pass
	for q in denied.duplicate():
		q[1] -= delta
		if q[1] <= 0.0 or not is_instance_valid(q[0]):
			if is_instance_valid(q[0]):
				q[0].queue_free()
			denied.erase(q)
		elif on_you(q[0].global_position, 1.35) and fmod(t, 0.9) < delta:
			hurt_you(1, flat_to(main.player.global_position), true)


func _aim(secs: float) -> void:
	mode = "aim"
	timer = secs
	mark(global_position, WIDE, secs + 0.10, _down_)
	main.play_sfx("tick")


func _down_(at: Vector3, r: float) -> void:
	main.play_sfx("boom")
	main.shake_camera(0.6)
	FX.shock_ring(main, at, r * 1.3)
	main.spawn_burst(at + Vector3.UP * 0.2, Color(0.72, 0.18, 0.16), 26, 0.2)
	if on_you(at, r):
		hurt_you(3, flat_to(main.player.global_position), true)
	var l := Label3D.new()
	l.text = "DENIED"
	l.font_size = 120
	l.pixel_size = 0.0068
	l.outline_size = 22
	l.outline_modulate = Color(0.95, 0.90, 0.78)
	l.modulate = Color(0.78, 0.12, 0.10)
	l.rotation = Vector3(-PI * 0.5, randf() * TAU, 0)
	l.double_sided = true
	main.add_child(l)
	l.global_position = Vector3(at.x, office.global_position.y + office.TOP + 0.09, at.z)
	denied.append([l, 6.0])


func torn(r: Node3D) -> void:
	if dead or mode == "wrecked" or r.gone:
		return
	for l in main.rope.lines.duplicate():
		if l.a.get("node") == r or l.b.get("node") == r:
			main.rope._drop(l)
	mode = "wrecked"
	lean_to = float(r.get_meta("s"))
	velocity = Vector3.ZERO
	main.renown.count("hauled")
	main.play_sfx("clang")
	main.hitmarks.shout("THAT WAS LOAD-BEARING", global_position + Vector3.UP * 4.0)
	main.spawn_burst(global_position + Vector3.UP * 1.8, Color(0.60, 0.42, 0.26), 60, 0.35)
	down(6.6)


func get_up() -> void:
	super.get_up()
	mode = "roll"
	timer = 1.0
	main.hud.show_message(["", "", "\"I'll have that seen to. I'll have YOU seen to.\"", "\"It's only got to last till five.\""][clampi(round_, 0, 3)], 2.4)


func _beaten() -> void:
	for q in denied:
		if is_instance_valid(q[0]):
			q[0].queue_free()
	denied = []
	for r in rings:
		r.gone = true
	super._beaten()


func _exit_tree() -> void:
	super._exit_tree()
	for q in denied:
		if is_instance_valid(q[0]):
			q[0].queue_free()
	denied = []


func pose(delta: float) -> void:
	visual.rotation.y = atan2(-face.x, -face.z)
	lean = lerpf(lean, 1.0 if mode == "wrecked" else 0.0, clampf(delta * (7.0 if mode == "wrecked" else 3.0), 0.0, 1.0))
	visual.rotation.z = -0.62 * lean * lean_to + 0.012 * sin(t * 26.0) * (1.0 if mode in ["roll", "hop"] else 0.0)
	visual.position.y = 0.55 * lean + (0.10 * absf(sin(t * 14.0)) if mode == "hop" else 0.0)
	var j: Dictionary = rig.joints
	var low := UP * (1.0 - ram) - 0.0
	j.ram.position.y = 2.6 - 0.98 + low
	for s in ["wheel_f", "wheel_b"]:
		j[s].rotation.x = -rolled / 0.42
	j.man.position.y = 4.45 + 0.05 * sin(t * 6.0) + (0.12 * sin(t * 21.0) if mode == "wrecked" else 0.0)
	j.man.rotation = Vector3(0.12 * sin(t * 1.4), 0.3 * sin(t * 0.9), 0.25 * sin(t * 13.0) * lean)
	j.lever.rotation.x = lerpf(j.lever.rotation.x, 0.9 if mode in ["slam", "stuck"] else 0.0, clampf(delta * 14.0, 0.0, 1.0))
	for r in rings:
		r.position = Basis(Vector3.UP, visual.rotation.y) * Vector3(1.35 * float(r.get_meta("s")), 1.60 - 0.98 + low, 0)
	flash(Color(1, 0.35, 0.25, 0.2 + 0.2 * sin(t * 30.0)) if mode == "aim" else Color(1, 1, 1, clampf(hurt * 4.0, 0.0, 0.8)))
	rig.pose()
