extends "res://scripts/enemy.gd"
## The Bogtoad Mother: the first great foe, and the one who teaches you how they work.
## Between hops she lashes out with her tongue (block it and she's stuck with it), or
## leaps and comes down where the shadow is, and has to get her breath back. At half
## health she lays eggs. When she's beaten she bursts into three small bogtoads.

const FX = preload("res://scripts/fx.gd")
const Bolt = preload("res://scripts/bolt.gd")
const GuardScript = preload("res://scripts/guard.gd")
const EggScript = preload("res://scripts/toadegg.gd")
const TITLE := "The Bogtoad Mother"
const MAX_HP := 22
const LASH_REACH := 6.4
const FLOP_R := 3.3

var active := false
var mode := "hop"          # hop, lash, crouch, leap, rest
var mt := 0.0              # how long she's been at it
var act_t := 3.2           # until the next trick
var last := "leap"
var dazed := 0.0           # set by the guard when it breaks
var half := false
var again := false         # a second leap straight after the first
var lashed := false
var stuck := false
var land := Vector3.ZERO
var shadow: MeshInstance3D
var tongue: Node3D
var strip: MeshInstance3D


func _ready() -> void:
	super._ready()
	health = MAX_HP
	var crown := Beasts.piece(rig.joint("body"), "toad_crown", {}, Vector3(0, 0.50, 0.06))
	crown.rotation.x = 0.10
	tongue = Node3D.new()
	tongue.position = Vector3(0, 0.40, -0.46)
	tongue.visible = false
	visual.add_child(tongue)
	var pink := Color(0.94, 0.42, 0.50)
	var rope := Toon.add(tongue, Toon.cyl(0.055, 0.085, 1.0, 10), pink, Vector3(0, 0, -0.5), Vector3(90, 0, 0))
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tip := Toon.add(tongue, Toon.sphere(0.13, 12, 6), pink.lightened(0.15), Vector3(0, 0, -1.0))
	tip.name = "tip"
	strip = MeshInstance3D.new()
	strip.mesh = Toon.box(Vector3(1.1, 0.02, LASH_REACH))
	strip.material_override = Toon.unshaded(Color(1.0, 0.45, 0.50, 0.0), true).duplicate()
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strip.visible = false
	add_child(strip)
	GuardScript.put(main, self, TITLE, 7.0, 4.0)


func _physics_process(delta: float) -> void:
	if dead:
		return
	var p_home := player.global_position - home
	p_home.y = 0.0
	var was := active
	active = p_home.length() < home_radius + 2.0 and absf(player.global_position.y - home.y) < 6.0 and player.health > 0
	if active or was:
		main.hud.set_boss(TITLE if active else "", float(health) / MAX_HP)
	if not half and health <= MAX_HP / 2 and mode == "hop":
		half = true
		dazed = 0.0
		act_t = 1.6
		_lay()
	if dazed > 0.0:
		dazed -= delta
		_drop_marks()
		if mode != "rest":
			_begin("rest")
	if mode == "hop":
		super._physics_process(delta)
		act_t -= delta
		if active and act_t <= 0.0 and is_on_floor() and main.state == "play":
			_next()
		return
	mt += delta
	hurt_timer = maxf(hurt_timer - delta, 0.0)
	velocity.y -= 24.0 * delta
	var to_p := player.global_position - global_position
	var high := to_p.y
	to_p.y = 0.0
	var dist := to_p.length()
	var squash := 0.0
	var gulp := 0.0
	match mode:
		"lash":
			velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
			gulp = clampf(mt / 0.8, 0.0, 1.0)
			squash = -0.12 * gulp
			if mt < 0.62 and dist > 0.3:
				face_dir = face_dir.slerp(to_p / dist, clampf(delta * 5.0, 0.0, 1.0)).normalized() if face_dir.dot(to_p / dist) > -0.95 else to_p / dist
			strip.visible = mt < 0.95
			strip.material_override.albedo_color.a = 0.34 * gulp
			strip.position = face_dir * (LASH_REACH * 0.5 + 0.8) + Vector3(0, 0.06, 0)
			strip.rotation.y = atan2(-face_dir.x, -face_dir.z)
			var out := 0.0
			if mt > 0.85:
				out = clampf((mt - 0.85) / 0.10, 0.0, 1.0) if mt < 1.15 or stuck and mt < 2.6 else clampf(1.0 - (mt - (2.6 if stuck else 1.15)) / 0.22, 0.0, 1.0)
				if not lashed and mt > 0.93:
					lashed = true
					main.play_sfx("whirr")
					var along := to_p.dot(face_dir)
					if along > 0.4 and along < LASH_REACH + 0.9 and (to_p - face_dir * along).length() < 0.85 and high < 1.5:
						if player.take_damage(1, face_dir):
							# On the shield, and it's a sticky shield.
							stuck = true
							main.hud.show_message("Her tongue's stuck to your shield! Hit her!", 2.2)
							main.play_sfx("tick")
						elif player.invuln > 1.0:
							player.knock = -face_dir * 13.0
			tongue.visible = out > 0.02
			tongue.scale = Vector3(1, 1, maxf(out * (LASH_REACH + 0.6) / size, 0.02))
			(tongue.get_node("tip") as Node3D).scale.z = 1.0 / tongue.scale.z
			if mt > (2.85 if stuck else 1.40):
				tongue.visible = false
				_begin("hop")
				act_t = randf_range(1.8, 2.8) if not half else randf_range(1.0, 1.8)
		"crouch":
			squash = -0.42 * smoothstep(0.0, 0.5, mt)
			velocity.x = 0.0
			velocity.z = 0.0
			if mt > 0.62:
				_begin("leap")
				land = player.global_position
				var off := land - home
				off.y = 0.0
				if off.length() > home_radius:
					land = home + off.normalized() * home_radius
				land.y = global_position.y
				var flight := 1.10
				velocity = (land - global_position) / flight + Vector3.UP * 13.2
				if dist > 0.3:
					face_dir = to_p / dist
				shadow = Bolt.mark(main, land + Vector3(0, 0.07, 0), FLOP_R, "weight")
				main.play_sfx("squawk")
		"leap":
			squash = clampf(velocity.y * 0.03, -0.2, 0.3)
			if is_instance_valid(shadow):
				shadow.material_override.set_shader_parameter("fill", clampf(mt / 1.05, 0.0, 1.0))
			if mt > 0.3 and is_on_floor():
				_flop()
		"rest":
			squash = -0.30 + 0.05 * sin(mt * 9.0)
			gulp = 0.5 + 0.5 * absf(sin(mt * 6.0))
			velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
			if mt > 1.7 and dazed <= 0.0:
				_begin("hop")
				act_t = randf_range(2.0, 3.0) if not half else randf_range(1.2, 2.0)
	move_and_slide()
	if hurt_timer > 0.0:
		squash -= 0.25 * hurt_timer / 0.35
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face_dir.x, -face_dir.z), clampf(10.0 * delta, 0.0, 1.0))
	visual.scale = Vector3(1.0 - squash * 0.6, 1.0 + squash, 1.0 - squash * 0.6) * size
	_pose_toad(delta)
	rig.joint("throat").scale = Vector3.ONE * (1.0 + 0.85 * gulp)
	rig.pose()
	mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt_timer * 3.0, 0.0, 1.0)))


func _begin(m: String) -> void:
	mode = m
	mt = 0.0
	lashed = false
	stuck = false
	strip.visible = false
	tongue.visible = false


func _next() -> void:
	last = "lash" if last == "leap" else "leap"
	var far := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
	if last == "lash" and far > LASH_REACH + 1.5:
		last = "leap"
	again = half
	_begin("lash" if last == "lash" else "crouch")


func _flop() -> void:
	_drop_marks()
	main.play_sfx("boom")
	main.shake_camera(0.5)
	FX.shock_ring(main, global_position, FLOP_R)
	main.spawn_burst(global_position + Vector3.UP * 0.3, Color(0.74, 0.70, 0.60), 26, 0.22)
	var d := player.global_position - global_position
	if Vector2(d.x, d.z).length() < FLOP_R and d.y < 0.75:
		player.take_damage(2, Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else face_dir, true)
	if again:
		again = false
		_begin("crouch")
	else:
		_begin("rest")


func _lay() -> void:
	main.play_sfx("roar")
	main.hud.show_message("She's laying! Burst the eggs before they hatch!", 2.6)
	for i in 3:
		var a := i * TAU / 3.0 + randf_range(-0.4, 0.4)
		var egg := EggScript.new()
		egg.main = main
		egg.home = home
		egg.home_radius = home_radius
		egg.color = color.lightened(0.1)
		egg.danger = maxi(int(get_meta("danger", main.might.danger_of(self) - main.might.raised)) - 1, 1)
		egg.position = global_position + Vector3(0, 1.6, 0)
		egg.velocity = Vector3(cos(a) * 4.2, 6.5, sin(a) * 4.2)
		main.add_child(egg)


func _drop_marks() -> void:
	if is_instance_valid(shadow):
		shadow.queue_free()
	shadow = null


func _exit_tree() -> void:
	_drop_marks()


func die(drop: bool) -> void:
	if dead:
		return
	_drop_marks()
	main.hud.set_boss("", 0.0)
	if drop:
		for i in 3:
			var a := i * TAU / 3.0
			main.spawn_enemy(global_position + Vector3(cos(a) * 2.0, 1.5, sin(a) * 2.0), home, home_radius, color.lightened(0.15), 1.1)
		main.shake_camera(0.5)
		main.hud.show_message("She splits apart!", 2.0)
	super.die(drop)
