extends "res://scripts/manager.gd"
## Mr Highmark, Regional Manager (Coastal). He's on stilts so as not to get his shoes wet, and he's
## been up there so long he's forgotten about ropes. String one across, and be on the other side of it.

const TALL := 3.7
const REACH := 4.6             # how far off his face lands from his feet

var step := 0.0
var fall := 0.0
var shape: CollisionShape3D
var next := 2.0
var wobble := 0.0
var climb := 0.0
var stomp := 0


func build() -> void:
	size = 1.5
	most = 84
	shape = capsule(0.42, 2.0)
	rig = Rig.make(visual, "mg_highmark", COAT)
	rig.set_process(false)


func advice() -> String:
	return "\"I'm up HERE.\"\nYou can't reach him. Tie a rope between two of the bollards (X, and X again), and get him to walk through it."


func begin() -> void:
	mode = "stride"
	timer = 2.0


func act(delta: float, to: Vector3, dist: float) -> void:
	match mode:
		"stride":
			var pace := 4.3 + 0.7 * stage()
			turn_to(to, 2.6 * delta)
			velocity = face * pace if dist > 1.2 and wobble <= 0.0 else velocity.move_toward(Vector3.ZERO, 20.0 * delta)
			velocity.y = 0.0
			step += delta * velocity.length() * 0.62
			move_and_slide()
			wobble = maxf(wobble - delta, 0.0)
			next -= delta
			if next <= 0.0:
				next = randf_range(3.0, 4.6) - 0.6 * stage()
				if dist < 4.0:
					_stamp(2 + stage())
				else:
					_serve(3 + 2 * stage())
			_over_a_rope()
		"stamp":
			velocity = Vector3.ZERO
			if timer <= 0.0:
				stomp -= 1
				if stomp > 0:
					_foot()
				else:
					mode = "stride"
		"serve":
			velocity = Vector3.ZERO
			turn_to(to, 4.0 * delta)
			if timer <= 0.0:
				mode = "stride"
		"falling":
			fall = minf(fall + delta / 0.62, 1.0)
			if fall >= 1.0:
				_landed()
		"down":
			pass
		"climbing":
			climb = minf(climb + delta / 1.5, 1.0)
			fall = 1.0 - smoothstep(0.0, 1.0, climb)
			if climb >= 1.0:
				mode = "stride"
				fall = 0.0
				next = 1.2


func _over_a_rope() -> void:
	## He doesn't look down. It's a matter of principle.
	for l in main.rope.lines:
		if l == main.rope.held or l.age < 0.25:
			continue
		var a: Vector3 = main.rope.at(l.a)
		var b: Vector3 = main.rope.at(l.b)
		if l.a.get("node") == self or l.b.get("node") == self:
			continue
		var q := Geometry2D.get_closest_point_to_segment(Vector2(global_position.x, global_position.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
		var y := lerpf(a.y, b.y, 0.5) - global_position.y
		if q.distance_to(Vector2(global_position.x, global_position.z)) < 0.55 and y > 0.1 and y < 2.2 and a.distance_to(b) > 2.5 and velocity.length() > 1.6:
			main.rope._drop(l)
			tripped()
			return


func tripped() -> void:
	if dead or not mode in ["stride", "serve", "stamp"]:
		return
	mode = "falling"
	fall = 0.0
	velocity = Vector3.ZERO
	main.renown.count("trips")
	main.play_sfx("whip")
	main.hitmarks.shout("OH, DEAR", global_position + Vector3.UP * 5.6)


func snag(_way := Vector3.ZERO) -> void:
	tripped()


func shoved(_dir: Vector3, _hard: float) -> void:
	if mode == "stride" and wobble <= 0.0:
		wobble = 0.9
		main.play_sfx("wood1" if main.sfx.has("wood1") else "hit")
		main.hitmarks.shout("STOP THAT", global_position + Vector3.UP * 5.6)
	elif open > 0.0:
		main.play_sfx("hit")


func _landed() -> void:
	mode = "down"
	# He's where his face is, now.
	global_position += face * REACH * 0.72
	main.play_sfx("boom")
	main.spawn_burst(global_position + Vector3.UP * 0.4, Color(0.92, 0.90, 0.82), 60, 0.35)
	FX.shock_ring(main, global_position + Vector3.UP * 0.2, 2.4)
	if on_you(global_position, 1.2):
		hurt_you(2, face)
	down(6.4)


func get_up() -> void:
	super.get_up()
	mode = "climbing"
	climb = 0.0
	global_position -= face * REACH * 0.72
	main.hud.show_message(["", "", "\"Nobody saw that.\"", "\"There appears to be a ROPE.\""][clampi(round_, 0, 3)], 2.4)


func _stamp(n: int) -> void:
	mode = "stamp"
	stomp = n
	_foot()


func _foot() -> void:
	timer = 0.62
	var p: Vector3 = main.player.global_position
	mark(p, 1.7, 0.62, func(at: Vector3, r: float):
		main.play_sfx("boom")
		main.shake_camera(0.25)
		FX.shock_ring(main, at, r)
		if on_you(at, r):
			hurt_you(1, flat_to(main.player.global_position)))


func _serve(n: int) -> void:
	## Notices. They're served from a height.
	mode = "serve"
	timer = 0.9
	main.play_sfx("whirr")
	for i in n:
		var p: Vector3 = main.player.global_position
		var at := p if i == 0 else p + Vector3(randf_range(-4.5, 4.5), 0, randf_range(-4.5, 4.5))
		var secs := 0.85 + 0.16 * i
		mark(at, 1.35, secs, _served)
		var sheet := Toon.add(main, Toon.box(Vector3(0.5, 0.02, 0.66)), Color(0.97, 0.95, 0.88))
		sheet.global_position = global_position + Vector3.UP * 4.6 + face * 0.6
		var y: float = office.global_position.y + office.TOP + 0.08
		var tw := sheet.create_tween()
		tw.tween_property(sheet, "global_position", Vector3(at.x, y, at.z), secs).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(sheet, "rotation", Vector3(0, randf() * 6.0, 0), secs)
		tw.tween_interval(1.4)
		tw.tween_callback(sheet.queue_free)


func _served(at: Vector3, r: float) -> void:
	main.play_sfx("hit")
	main.spawn_burst(at + Vector3.UP * 0.2, Color(0.97, 0.95, 0.88), 14, 0.16)
	if on_you(at, r):
		hurt_you(1, flat_to(main.player.global_position))
		main.hitmarks.shout("SERVED", at + Vector3.UP * 2.0)


func pose(delta: float) -> void:
	visual.rotation.y = atan2(-face.x, -face.z)
	var tip := fall * fall * 1.52
	# He goes over from the feet, and his feet stay about where they were.
	var back := face * -REACH * 0.72 if mode == "down" else Vector3.ZERO
	visual.position = back + Vector3.UP * 0.25 * fall
	visual.rotation.x = -tip
	visual.rotation.z = 0.10 * sin(t * 11.0) * clampf(wobble, 0.0, 1.0)
	var j: Dictionary = rig.joints
	var s := sin(step)
	var walk := clampf(velocity.length() / 3.0, 0.0, 1.0) if mode == "stride" else 0.0
	j.leg_l.rotation.x = 0.34 * s * walk
	j.leg_r.rotation.x = -0.34 * s * walk
	if mode == "stamp":
		j.leg_r.rotation.x = 0.55 * sin(clampf(timer / 0.62, 0.0, 1.0) * PI)
	j.hips.position.y = TALL + 0.03 * absf(cos(step)) * walk
	j.chest.rotation = Vector3(0.10 + 0.05 * sin(t * 1.3), -0.10 * s * walk, 0.04 * s * walk)
	j.head.rotation = Vector3(-0.45 if mode in ["stride", "stamp", "serve"] else 0.3, 0.12 * sin(t * 0.8), 0)
	var flail := mode in ["falling", "down"]
	j.arm_l.rotation = j.arm_l.rotation.lerp(Vector3(2.4 + 0.5 * sin(t * 19.0) if flail else 1.7 if mode == "serve" else 0.25 - 0.3 * s * walk, 0, -0.5 if flail else -0.10), clampf(delta * 12.0, 0.0, 1.0))
	j.arm_r.rotation = j.arm_r.rotation.lerp(Vector3(2.4 - 0.5 * sin(t * 19.0) if flail else 2.5 if mode == "serve" else 0.25 + 0.3 * s * walk, 0, 0.5 if flail else 0.10), clampf(delta * 12.0, 0.0, 1.0))
	j.fore_l.rotation.x = 0.6
	j.fore_r.rotation.x = 0.5
	flash(Color(1, 1, 1, clampf(hurt * 4.0, 0.0, 0.8)))
	rig.pose()
