extends CharacterBody3D
## The Barnacle King: a giant crab crusted in barnacle plates. Swords bounce off
## the plates. Hook a plate with the Grapple to tear it off and daze the crab,
## then strike its soft shell while it reels. Shield its claw snap to knock it back.
## It also pounds the floor (jump the ring, then hook it while its claws are stuck), and
## once the last plate's gone it remembers it's a crab and comes at you sideways.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const CrabScript = preload("res://scripts/crab.gd")
const FoamScript = preload("res://scripts/foamball.gd")
const ShockScript = preload("res://scripts/shockwave.gd")
const Bolt = preload("res://scripts/bolt.gd")

var main: Node
var home := Vector3.ZERO
var home_radius := 10.0
var size := 2.4
var max_health := 12
var health := 12
var dead := false
var plates := 3
var daze_dmg := 0
const DAZE_CAP := 4
var mode := "walk"        # walk, windup, snap, recoil (plates exposed), shake, dazed, pound_wind, side_wind, scuttle
var timer := 0.0
var spit_timer := 3.5
var pound_timer := 5.0
var side_timer := 3.0
var passes := 0
var run_dir := Vector3.ZERO
var run_hit := false
var lift := 0.0
var path: Array = []
var called := false
var snap_dir := Vector3.FORWARD
var snap_hit := false
var hurt := 0.0
var t := 0.0
var facing := Vector3(0, 0, 1)

var visual: Node3D
var rig: Node3D
var raise := 0.0
var plate_nodes: Array = []
var stars: Node3D


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("enemies")
	add_to_group("grapple_targets")
	set_meta("hit_offset", 1.2)
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 2.0
	sh.height = 2.6
	cs.shape = sh
	cs.position.y = 1.3
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, "crab_king")
	rig.scale = Vector3.ONE * 2.8
	rig.rotation.y = PI
	var spots := [Vector3(-0.9, 2.25, -0.2), Vector3(0.9, 2.25, -0.2), Vector3(0, 2.45, -0.8)]
	for sp in spots:
		var plate := Node3D.new()
		plate.position = sp
		visual.add_child(plate)
		Beasts.piece(plate, "barnacle_plate").rotation.y = plate.position.x * 2.0
		plate_nodes.append(plate)
	stars = Node3D.new()
	stars.position = Vector3(0, 3.6, 0.6)
	for k in 4:
		var a := k * TAU / 4.0
		var s := Toon.add(stars, Toon.sphere(0.16, 6, 4), Color(1, 0.9, 0.3), Vector3(cos(a) * 0.8, 0, sin(a) * 0.8))
		s.material_override = Toon.unshaded(Color(1, 0.9, 0.3))
	stars.visible = false
	visual.add_child(stars)


func counter_window() -> bool:
	return not dead and mode in ["windup", "pound_wind"]


func counter_hit(_dir: Vector3, dmg: int) -> void:
	if plates == 0:
		hit(_dir, dmg)
	else:
		main.play_sfx("clang")
		_reel(facing)


func can_grapple() -> bool:
	return not dead and (mode == "recoil" or plates == 0)


func grapple_point() -> Vector3:
	if plates > 0:
		return plate_nodes[plates - 1].global_position + Vector3.UP * 0.75
	return global_position + Vector3.UP * 2.0


func on_grappled() -> void:
	if dead:
		return
	if plates > 0:
		plates -= 1
		var plate: Node3D = plate_nodes[plates]
		var from := plate.global_position
		plate.reparent(main)
		plate.global_position = from
		var to_p: Vector3 = main.player.global_position - from
		to_p.y = 0.0
		var land: Vector3 = from + to_p * 0.6
		land.y = global_position.y + 0.2
		var tw := plate.create_tween()
		tw.tween_property(plate, "global_position", land + Vector3.UP * 2.0, 0.25)
		tw.tween_property(plate, "global_position", land, 0.25)
		tw.tween_interval(1.5)
		tw.tween_property(plate, "scale", Vector3.ONE * 0.01, 0.4)
		tw.tween_callback(plate.queue_free)
		main.play_sfx("clang")
		main.spawn_burst(from, Color(0.9, 0.9, 0.8), 20, 0.15)
		if plates == 1 and not called:
			called = true
			_call()
		main.hud.show_message("Plate torn off! Strike while it reels!" if plates > 0 else "Its last plate is gone! Now it's furious!", 2.0)
		_daze(3.2)
	else:
		_daze(1.6)


func _reel(push_dir: Vector3) -> void:
	mode = "recoil"
	timer = 1.7
	passes = 0
	_clear_path()
	velocity = -push_dir.normalized() * 7.0 * Vector3(1, 0, 1)
	for pl in plate_nodes.slice(0, plates):
		var tw: Tween = pl.create_tween()
		tw.tween_property(pl, "scale", Vector3.ONE * 1.25, 0.12)
		tw.tween_property(pl, "scale", Vector3.ONE, 0.2)


func _call() -> void:
	## Two of its subjects come to see what the noise is.
	for s in [-1.0, 1.0]:
		main.spawn_crab(home + Vector3(s * home_radius * 0.75, 1.0, 2.0), home, home_radius)


func begin(what: String) -> void:
	mode = what
	match what:
		"pound_wind":
			timer = 0.85
			main.play_sfx("snarl")
		"side_wind":
			timer = 0.75
			run_hit = false
			var to: Vector3 = (main.player.global_position - global_position) * Vector3(1, 0, 1)
			run_dir = to.normalized() if to.length() > 0.5 else facing
			for k in 6:
				var at := global_position + run_dir * (2.0 + 2.2 * k)
				var off := (at - home) * Vector3(1, 0, 1)
				if off.length() < home_radius + 1.5:
					path.append(Bolt.mark(main, Vector3(at.x, home.y + 0.08, at.z), 1.7, "weight"))
			main.play_sfx("whirr")


func _pound() -> void:
	main.play_sfx("boom")
	main.shake_camera(0.5)
	main.spawn_burst(global_position + facing * 1.8 + Vector3.UP * 0.4, Color(0.62, 0.66, 0.64), 26, 0.28)
	ShockScript.send(main, Vector3(global_position.x, home.y, global_position.z), home_radius + 5.0, 10.5)
	# Its claws are in the floor. Now's the time for a hook.
	mode = "recoil"
	timer = 1.9
	velocity = Vector3.ZERO


func _clear_path() -> void:
	for m in path:
		if is_instance_valid(m):
			m.queue_free()
	path.clear()


func _exit_tree() -> void:
	_clear_path()


func _daze(time: float) -> void:
	daze_dmg = 0
	mode = "dazed"
	timer = time
	passes = 0
	_clear_path()
	stars.visible = true
	velocity = Vector3.ZERO
	main.shake_camera(0.25)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.15:
		return
	var soft := mode == "dazed" or plates == 0
	if not soft:
		if dmg >= 3 and mode != "recoil":
			_reel(-dir)
			main.play_sfx("hit")
			hurt = 0.3
			return
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 2.2, Color(1, 0.95, 0.6), 8, 0.1)
		hurt = 0.2
		if not main.get_meta("barnacle_hint", false):
			main.set_meta("barnacle_hint", true)
			main.hud.show_message("The barnacles turn your blade! Shield its claw snap, then hook a plate (X) while it reels.", 3.5)
		return
	health -= dmg
	hurt = 0.3
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 1.5, Color(1, 0.95, 0.5), 14, 0.15)
	if health <= 0:
		_die()
		return
	if mode == "dazed" and plates > 0:
		daze_dmg += dmg
		if daze_dmg >= DAZE_CAP:
			mode = "shake"
			timer = 0.6
			stars.visible = false
			visual.rotation.z = 0.0
			velocity = -facing * 9.0
			main.play_sfx("roar")
			main.spawn_burst(global_position + Vector3.UP * 2.0, Color(0.9, 0.9, 0.8), 16, 0.15)


func _die() -> void:
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	remove_from_group("grapple_targets")
	main.play_sfx("boom")
	main.shake_camera(0.6)
	main.spawn_burst(global_position + Vector3.UP * 1.5, Color(0.95, 0.5, 0.35), 50, 0.3)
	var tw := create_tween()
	tw.tween_property(visual, "scale", Vector3(1.3, 0.05, 1.3), 0.7)
	tw.tween_callback(queue_free)


func _spit_fan(to_p: Vector3) -> void:
	for k in 3:
		var dir := to_p.rotated(Vector3.UP, (k - 1) * 0.35)
		var f := FoamScript.new()
		f.main = main
		f.shooter = self
		var dist := dir.length()
		var flight := clampf(dist / 12.0, 0.5, 1.2)
		f.velocity = dir / flight + Vector3.UP * (14.0 * flight * 0.5)
		main.add_child(f)
		f.global_position = global_position + Vector3.UP * 2.2 + facing * 1.4
	main.play_sfx("pop")


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	hurt = maxf(hurt - delta, 0.0)
	timer -= delta
	var p: Node3D = main.player
	var to_p: Vector3 = p.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	var fury := 1.35 if plates == 0 else 1.0
	velocity.y -= 24.0 * delta
	var want := Vector3.ZERO
	match mode:
		"walk":
			if dist > 0.5:
				facing = facing.slerp(to_p.normalized(), clampf(3.0 * fury * delta, 0.0, 1.0)).normalized()
			if dist > 3.6:
				want = facing * 3.2 * fury
			spit_timer -= delta
			pound_timer -= delta
			side_timer -= delta if plates == 0 else 0.0
			if side_timer <= 0.0 and dist > 3.5:
				side_timer = randf_range(5.0, 7.0)
				passes = 2
				begin("side_wind")
			elif pound_timer <= 0.0 and dist < 9.0:
				pound_timer = randf_range(6.0, 8.0) / fury
				begin("pound_wind")
			elif dist < 4.6 and timer <= 0.0:
				mode = "windup"
				timer = 0.7 / fury
			elif spit_timer <= 0.0 and dist > 6.0:
				spit_timer = randf_range(4.0, 5.5) / fury
				_spit_fan(to_p)
		"windup":
			if dist > 0.5:
				facing = facing.slerp(to_p.normalized(), clampf(6.0 * delta, 0.0, 1.0)).normalized()
			raise = lerpf(raise, 0.95, clampf(10.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				mode = "snap"
				timer = 0.3
				snap_dir = facing
				snap_hit = false
				main.play_sfx("swing")
		"snap":
			want = snap_dir * 13.0
			raise = lerpf(raise, -0.35, clampf(20.0 * delta, 0.0, 1.0))
			if not snap_hit and dist < 3.6 and facing.dot(to_p.normalized()) > 0.3 and not p.in_boat:
				snap_hit = true
				var blocked: bool = p.take_damage(2, snap_dir)
				if blocked:
					_reel(snap_dir)
					main.play_sfx("clang")
					main.shake_camera(0.2)
			if timer <= 0.0:
				mode = "walk"
				timer = randf_range(0.8, 1.4) / fury
		"pound_wind":
			lift = move_toward(lift, 0.7, delta * 1.6)
			raise = lerpf(raise, 1.35, clampf(8.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				_pound()
		"side_wind":
			# Side on. You can see the whole length of it thinking.
			facing = facing.slerp(run_dir.rotated(Vector3.UP, PI * 0.5), clampf(9.0 * delta, 0.0, 1.0)).normalized()
			for m in path:
				m.material_override.set_shader_parameter("fill", clampf(1.0 - timer / 0.75, 0.0, 1.0))
			if timer <= 0.0:
				mode = "scuttle"
				timer = 1.15
				_clear_path()
				main.play_sfx("swing")
		"scuttle":
			want = run_dir * 13.5
			if not run_hit and dist < 2.9 and absf(p.global_position.y - global_position.y) < 1.6 and not p.in_boat:
				run_hit = true
				if p.take_damage(2, run_dir):
					main.play_sfx("clang")
					main.shake_camera(0.25)
					_daze(2.4)
			var gone := (global_position - home) * Vector3(1, 0, 1)
			if mode == "scuttle" and (timer <= 0.0 or (gone.length() > home_radius and gone.dot(run_dir) > 0.0) or (timer < 0.95 and is_on_wall())):
				passes -= 1
				if passes > 0:
					begin("side_wind")
				else:
					mode = "walk"
					timer = 0.9
		"recoil", "shake":
			want = Vector3.ZERO
			if mode == "recoil":
				visual.rotation.x = -0.25
			if timer <= 0.0:
				mode = "walk"
				timer = 0.6
				visual.rotation.x = 0.0
		"dazed":
			visual.rotation.z = sin(t * 9.0) * 0.08
			stars.rotation.y += delta * 6.0
			if timer <= 0.0:
				mode = "walk"
				timer = 0.8
				stars.visible = false
				visual.rotation.z = 0.0
	var from_home := global_position - home
	from_home.y = 0.0
	if mode != "pound_wind":
		lift = move_toward(lift, 0.0, delta * 7.0)
	visual.position.y = lift
	if from_home.length() > home_radius and mode != "snap" and mode != "scuttle":
		want += -from_home.normalized() * 3.0
	if mode == "scuttle":
		velocity.x = want.x
		velocity.z = want.z
	elif mode == "recoil" or mode == "shake":
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, want.x, 30.0 * delta)
		velocity.z = move_toward(velocity.z, want.z, 30.0 * delta)
	move_and_slide()
	visual.rotation.y = atan2(facing.x, facing.z)
	if mode != "windup" and mode != "snap" and mode != "pound_wind":
		raise = lerpf(raise, 0.0, clampf(6.0 * delta, 0.0, 1.0))
	CrabScript.pose_crab(rig, t * 0.75, clampf(Vector2(velocity.x, velocity.z).length() / 4.0, 0.0, 1.0), raise)
	rig.mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)))
