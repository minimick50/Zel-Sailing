extends "res://scripts/shellback.gd"
## The Ironshell: what a Shellback grows into if nobody stops it. After a couple of
## charges it tucks in and spins off the walls like a dropped plate: put a shield in
## its way, or let it wear itself out. From half health the roof comes down when it
## hits a pillar.

const FX = preload("res://scripts/fx.gd")
const Bolt = preload("res://scripts/bolt.gd")
const GuardScript = preload("res://scripts/guard.gd")
const TITLE := "The Ironshell"
const MAX_HP := 26
const SPIN_TIME := 4.0

var dazed := 0.0
var charges := 0
var spin := 0.0
var spin_dir := Vector3.FORWARD
var was_charging := false
var half := false
var roof := true               # is there one to bring down
var rocks: Array = []


func _ready() -> void:
	size = 2.6
	health = MAX_HP
	super._ready()
	GuardScript.put(main, self, TITLE, 11.0, 4.5)


func _physics_process(delta: float) -> void:
	_update_rocks(delta)
	if dead:
		return
	main.hud.set_boss(TITLE, float(health) / MAX_HP)
	if not half and health <= MAX_HP / 2:
		half = true
		main.play_sfx("roar")
	if dazed > 0.0:
		dazed -= delta
		if mode != "stunned":
			_stun(maxf(dazed, 0.5))
	if mode != "spin" and mode != "tuck":
		super._physics_process(delta)
		if was_charging and mode != "charge":
			charges += 1
			if mode == "stunned" and is_on_wall() and half and roof:
				_bring_down()
		was_charging = mode == "charge"
		if charges >= 2 and mode == "watch":
			charges = 0
			mode = "tuck"
			timer = 0.9
			main.play_sfx("whirr")
		return
	t += delta
	hurt = maxf(hurt - delta, 0.0)
	timer -= delta
	velocity.y -= 24.0 * delta
	var to: Vector3 = player.global_position - global_position
	var high := to.y
	to.y = 0.0
	if mode == "tuck":
		velocity.x = 0.0
		velocity.z = 0.0
		spin = minf(spin + delta * 26.0, 20.0)
		if to.length() > 0.3:
			spin_dir = to.normalized()
		if timer <= 0.0:
			mode = "spin"
			timer = SPIN_TIME
			main.play_sfx("howl")
	else:
		var speed := 9.5 if not half else 11.5
		velocity.x = spin_dir.x * speed
		velocity.z = spin_dir.z * speed
		if to.length() < 2.0 and high < 1.6:
			var away := to.normalized() if to.length() > 0.1 else spin_dir
			if player.take_damage(2, away):
				_stop_spin(2.8)
				velocity = -away * 6.0 + Vector3.UP * 4.0
				main.hud.show_message("That stopped it! Hit it while it's giddy!", 2.0)
				_look(delta)
				return
		if timer <= 0.0:
			_stop_spin(2.2)
	var before := Vector3(velocity.x, 0, velocity.z)
	move_and_slide()
	if mode == "spin" and is_on_wall():
		var n := get_wall_normal() * Vector3(1, 0, 1)
		if n.length() > 0.1 and before.dot(n) < 0.0:
			spin_dir = before.bounce(n.normalized()).normalized()
			# It leans your way off every bounce.
			if to.length() > 0.5:
				spin_dir = (spin_dir + to.normalized() * 0.55).normalized()
			main.play_sfx("clang")
			main.shake_camera(0.2)
			FX.sparks(main, global_position + Vector3.UP - n * 1.6, Color(1.0, 0.85, 0.5), 12, 0.06)
			if half and roof:
				_bring_down()
	var off := global_position - home
	off.y = 0.0
	if off.length() > home_radius + 1.5 and spin_dir.dot(off) > 0.0:
		spin_dir = -off.normalized()
	_look(delta)


func _look(delta: float) -> void:
	visual.rotation.y += spin * delta
	visual.position.y = 0.0
	flare = lerpf(flare, 0.0, clampf(18.0 * delta, 0.0, 1.0))
	# Everything it can pull in, it pulls in.
	for side in ["l", "r"]:
		var out := 1.0 if side == "r" else -1.0
		for k in 3:
			rig.joint("leg%d_%s" % [k, side]).rotation = Vector3(0, 0, -1.1 * out)
		rig.joint("case_" + side).rotation = Vector3.ZERO
	rig.joint("head").rotation = Vector3(0.9, 0, 0)
	rig.pose()
	mat.set_shader_parameter("flash", Color(1.0, 0.85, 0.5, 0.25 + 0.2 * sin(t * 30.0)) if mode == "tuck" else Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)))


func _stop_spin(giddy: float) -> void:
	spin = 0.0
	charges = 0
	face = spin_dir
	_stun(giddy)


func _bring_down() -> void:
	main.hud.show_message("The roof's coming down!", 1.8)
	for i in 4:
		var p := player.global_position
		if i > 0:
			var a := randf() * TAU
			p += Vector3(cos(a), 0, sin(a)) * randf_range(1.8, 4.5)
		var off := p - home
		off.y = 0.0
		if off.length() > home_radius + 1.0:
			continue
		p.y = home.y
		rocks.append({"pos": p, "t": 0.95 + 0.14 * i, "full": 0.95 + 0.14 * i, "mark": Bolt.mark(main, p + Vector3(0, 0.07, 0), 1.4, "weight"), "rock": null})


func _update_rocks(delta: float) -> void:
	for r in rocks:
		r.t -= delta
		if r.t > 0.0:
			r.mark.material_override.set_shader_parameter("fill", 1.0 - r.t / r.full)
			if r.t < 0.34:
				if r.rock == null:
					r.rock = MeshInstance3D.new()
					r.rock.mesh = Toon.model("dg_block_b")
					r.rock.material_override = Toon.mat_surface(Color(0.44, 0.52, 0.52), 3)
					r.rock.scale = Vector3.ONE * 1.2
					r.rock.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
					main.add_child(r.rock)
				r.rock.global_position = r.pos + Vector3.UP * (0.4 + r.t * 23.0)
			continue
		r.mark.queue_free()
		if r.rock != null:
			r.rock.queue_free()
		main.play_sfx("boom")
		main.shake_camera(0.25)
		main.spawn_burst(r.pos + Vector3.UP * 0.4, Color(0.62, 0.66, 0.64), 16, 0.22)
		var d: Vector3 = player.global_position - r.pos
		if not dead and Vector2(d.x, d.z).length() < 1.4 and d.y < 2.0:
			player.take_damage(1, Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else Vector3.BACK, true)
		r.pos = null
	rocks = rocks.filter(func(r): return r.pos != null)


func hit(dir: Vector3, dmg: int) -> void:
	if mode == "spin" or mode == "tuck":
		if hurt > 0.2:
			return
		hurt = 0.25
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 1.4 - dir * 1.2, Color(1.0, 0.95, 0.6), 8, 0.1)
		return
	super.hit(dir, dmg)
	if dead:
		main.hud.set_boss("", 0.0)


func _exit_tree() -> void:
	for r in rocks:
		if is_instance_valid(r.mark):
			r.mark.queue_free()
		if r.rock != null and is_instance_valid(r.rock):
			r.rock.queue_free()
