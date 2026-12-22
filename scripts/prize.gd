extends "res://scripts/sloop.gd"
## A Redsail cutter: twice a sloop's size, with a crew worth fighting. Batter her
## to a standstill, grapple alongside, take her deck, and decide what becomes of her.

const AllyScript = preload("res://scripts/ally.gd")
const ShotScript = preload("res://scripts/shot.gd")

const DECK := 2.05
const HULL_HP := 24
const HALF := Vector2(2.35, 7.4)
const NAMES := ["Prudence", "the Second Notice", "the Paper Tiger", "Obedience", "the Lesser Evil", "the Polite Request", "Diligence", "the Late Fee", "Good Order", "the Fine Print"]

var ship_name := ""
var phase := "sail"        # sail, crippled, fight, struck, done
var foes: Array = []
var allies: Array = []
var kegs: Array = []
var body_node: StaticBody3D
var walls: StaticBody3D
var wave := 0
var board_side := 1.0
var halyard: Node3D
var tag: Label3D
var smoke: CPUParticles3D
var mate_down := false
var fast := 0.0


func _ready() -> void:
	health = HULL_HP
	size = 4.4
	add_to_group("hittable")
	add_to_group("sloops")
	add_to_group("prizes")
	set_meta("hit_offset", 1.6)
	if ship_name == "":
		ship_name = NAMES[randi() % NAMES.size()]
	hail_text = "A Redsail cutter: %s! She's worth more afloat." % ship_name
	visual = Node3D.new()
	add_child(visual)
	var hull := Color(0.40, 0.24, 0.15)
	var red := Color(0.76, 0.15, 0.13)
	for mi in Toon.ship_parts(visual, 5.8, 3.4, 18.0, Vector3(0, DECK - 1.62, 0), hull, red, Color(0.62, 0.47, 0.31)):
		mats.append(mi.material_override)
	WakeTrail.attach(main, self, 8.0, 1.8, WakeTrail.ship_outline(8.6, 2.5, -1.0))
	for q in [[-3.2, 9.6, 5.6], [3.6, 8.2, 4.6]]:
		var z: float = q[0]
		var h: float = q[1]
		_part(Toon.cyl(0.13, 0.2, h, 9), Color(0.34, 0.23, 0.14), Vector3(0, DECK + h * 0.5, z), Vector3.ZERO)
		var yard := Node3D.new()
		yard.position = Vector3(0, DECK + h * 0.60, z + 0.2)
		visual.add_child(yard)
		var sm := MeshInstance3D.new()
		sm.mesh = Toon.sail_mesh()
		sm.scale = Vector3(q[2], h * 0.46, 2.8)
		var smat: ShaderMaterial = Toon.mat_cloth(Color(0.84, 0.17, 0.15), Color(0.95, 0.92, 0.85), Color(0, 0, 0, 0), 7.0, 1, Color(0.12, 0.1, 0.12), true)
		sm.material_override = smat
		yard.add_child(sm)
		mats.append(smat)
		Toon.add(yard, Toon.cyl(0.07, 0.07, q[2] + 0.5, 7), Color(0.34, 0.23, 0.14), Vector3(0, h * 0.235, -0.05), Vector3(0, 0, 90), Vector3.ONE, false)
		if sail == null:
			sail = yard
	Toon.flag(visual, Vector2(1.8, 0.95), Color(0.12, 0.1, 0.13), Vector3(0, DECK + 9.3, -3.1), -90.0, Color(0.95, 0.9, 0.8), 1, Color(0.12, 0.1, 0.13), 0.0, 0.3)
	for side in [-1.0, 1.0]:
		for z in [-4.6, -0.6, 2.2]:
			_part(Toon.cyl(0.15, 0.20, 1.1, 9), Color(0.2, 0.2, 0.24), Vector3(2.5 * side, DECK + 0.42, z), Vector3(0, 0, 90))
	Fighter.crew(visual, "redsail", "tiller", Vector3(0, DECK + 0.02, 6.6), 0.0, 0.92, Fighter.raider(randi()))
	for q in [Vector3(-1.5, DECK, -1.6), Vector3(1.6, DECK, 1.8)]:
		Fighter.crew(visual, "redsail", "lookout", q, randf() * TAU, 0.92, Fighter.raider(randi()))
	status = ShipStatusScript.new()
	status.ship = self
	status.sail = sail
	add_child(status)
	tag = Label3D.new()
	tag.text = ship_name
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 44
	tag.pixel_size = 0.012
	tag.outline_size = 12
	tag.modulate = Color(1.0, 0.85, 0.6)
	tag.no_depth_test = true
	tag.position = Vector3(0, DECK + 11.2, 0)
	visual.add_child(tag)


func _physics_process(delta: float) -> void:
	if dead:
		return
	if phase == "sail":
		super._physics_process(delta)
		tag.visible = engaged
		if engaged and not main.has_meta("prize_hint"):
			main.set_meta("prize_hint", true)
			main.hud.show_message("A Redsail cutter, %s! Too good to sink.\nBatter her below half, then come alongside and board (E)." % ship_name, 5.0)
		return
	t += delta
	hurt = maxf(hurt - delta, 0.0)
	var flash := clampf(hurt * 3.0, 0.0, 1.0)
	for m in mats:
		m.set_shader_parameter("flash", Color(1, 1, 1, flash))
	match phase:
		"crippled":
			fast = move_toward(fast, 0.0, delta * 2.5)
			var fwd := Vector3(-sin(heading), 0, -cos(heading))
			global_position += fwd * fast * delta
			global_position.y = lerpf(global_position.y, 0.0, clampf(delta * 2.0, 0.0, 1.0))
			visual.rotation.z = lerpf(visual.rotation.z, 0.045, delta)
			visual.rotation.x = lerpf(visual.rotation.x, 0.0, delta)
			var d: float = global_position.distance_to(main.boat.global_position)
			if d > 190.0:
				queue_free()
		"fight":
			_watch_fight()
		"struck", "done":
			pass


func can_board() -> bool:
	if not phase in ["crippled"] or dead:
		return false
	var d: Vector3 = main.boat.global_position - global_position
	return Vector2(d.x, d.z).length() < 15.0 and absf(main.boat.speed) < 9.0


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2 or phase in ["fight", "struck", "done"]:
		return
	if dmg < 3:
		main.play_sfx("clang")
		return
	health -= dmg
	hurt = 0.4
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 2.2, Color(0.95, 0.75, 0.5), 26, 0.3)
	main.shake_camera(0.18)
	if health <= 0:
		_sink()
	elif phase == "sail" and health <= HULL_HP / 2:
		_cripple()


func _cripple() -> void:
	phase = "crippled"
	engaged = false
	fast = 5.0
	remove_from_group("sloops")
	smoke = CPUParticles3D.new()
	smoke.amount = 16
	smoke.lifetime = 2.6
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 1.4
	smoke.direction = Vector3.UP
	smoke.spread = 18.0
	smoke.gravity = Vector3(0.4, 1.2, 0)
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 2.0
	var q := QuadMesh.new()
	q.size = Vector2(1.8, 1.8)
	q.material = Toon.soft(Color(0.20, 0.19, 0.19, 0.55))
	smoke.mesh = q
	smoke.position = Vector3(0, DECK + 1.0, 3.0)
	visual.add_child(smoke)
	var tw := create_tween()
	tw.tween_property(sail, "scale:y", 0.30, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	main.play_sfx("boom")
	main.hud.show_message("%s is dead in the water! Come alongside and press E to board." % ship_name.capitalize(), 4.0)
	_solidify()


# ------------------------------------------------------------------ the deck

func _box(b: StaticBody3D, size_: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size_
	cs.shape = bx
	cs.position = pos
	b.add_child(cs)


func _solidify() -> void:
	## Deck, rails and invisible walls for the fight.
	body_node = StaticBody3D.new()
	body_node.collision_layer = 1
	add_child(body_node)
	_box(body_node, Vector3(HALF.x * 2.0 + 0.7, 2.6, HALF.y * 2.0 + 1.6), Vector3(0, DECK - 1.3, 0))
	for z in [-3.2, 3.6]:
		_box(body_node, Vector3(0.4, 4.0, 0.4), Vector3(0, DECK + 2.0, z))
	walls = StaticBody3D.new()
	walls.collision_layer = 64
	walls.collision_mask = 0
	add_child(walls)
	for w in [[Vector3(0.3, 6, HALF.y * 2.0 + 1.0), Vector3(HALF.x + 0.15, DECK + 3.0, 0)], [Vector3(0.3, 6, HALF.y * 2.0 + 1.0), Vector3(-HALF.x - 0.15, DECK + 3.0, 0)],
			[Vector3(HALF.x * 2.0 + 0.6, 6, 0.3), Vector3(0, DECK + 3.0, -HALF.y)], [Vector3(HALF.x * 2.0 + 0.6, 6, 0.3), Vector3(0, DECK + 3.0, HALF.y)]]:
		_box(walls, w[0], w[1])


func _spot(x: float, z: float) -> Vector3:
	return global_transform * Vector3(x, DECK + 0.3, z)


func board() -> void:
	var boat: Node3D = main.boat
	var rel: Vector3 = global_transform.affine_inverse() * boat.global_position
	board_side = 1.0 if rel.x >= 0.0 else -1.0
	main._leave_boat()
	_moor()
	main.player.global_position = _spot(board_side * 1.6, 1.0)
	main.player.velocity = Vector3.ZERO
	main.player.facing = -global_transform.basis.x * board_side
	main.cam_rig.yaw = rotation.y + board_side * PI * 0.5
	for c in visual.get_children():
		if c.get_script() == Fighter:
			c.visible = false
	phase = "fight"
	wave = 0
	mate_down = false
	main.play_sfx("roar")
	main.hud.show_message("BOARDERS AWAY!", 1.8)
	_toys()
	var i := 0
	for id in main.crew.aboard:
		var a := AllyScript.new()
		a.main = main
		a.who = id
		main.add_child(a)
		a.global_position = _spot(board_side * 1.2, -0.6 + i * 2.6)
		a.leash = _spot(0, 0)
		allies.append(a)
		i += 1
	for id in main.crew.deck:
		main.crew.deck[id].visible = false
	_send_wave()


func _moor() -> void:
	var boat: Node3D = main.boat
	boat.global_position = global_transform * Vector3(board_side * 6.4, 0, 0.5)
	boat.global_position.y = 0.0
	boat.heading = rotation.y
	boat.speed = 0.0
	boat.tow = Vector3.ZERO


func _toys() -> void:
	for q in [Vector3(-1.5, 0, -5.4), Vector3(1.5, 0, 5.2)]:
		var k := Keg.new()
		k.main = main
		main.add_child(k)
		k.global_position = global_transform * (Vector3(q.x, DECK, q.z))
		kegs.append(k)
	halyard = Halyard.new()
	halyard.main = main
	halyard.ship = self
	main.add_child(halyard)
	halyard.global_position = global_transform * Vector3(0.62, DECK + 0.9, 3.6)


func _send_wave() -> void:
	wave += 1
	var spots: Array = [[-1.4, -4.6], [1.2, -5.8], [0.0, -2.4]] if wave == 1 else [[-1.4, 5.6], [1.4, 6.2], [0.0, 4.4]]
	var n: int = 3 if wave == 1 or main.crew.aboard.size() > 0 else 2
	for i in n:
		var p: Node3D = main.spawn_pirate(_spot(spots[i][0], spots[i][1]), _spot(0, 0), 7.6)
		p.add_to_group("boarders")
		p.face = (main.player.global_position - p.global_position).normalized()
		if wave == 2 and i == 0:
			# The mate: bigger, tougher, last to give up.
			p.health = 9
			p.size = 1.2
			p.ready.connect(func(): p.visual.scale = Vector3.ONE * 1.18)
			p.set_meta("mate", true)
		foes.append(p)
	if wave == 2:
		main.play_sfx("squawk")
		main.hud.show_message("The rest of them come up from below!", 2.0)


func _watch_fight() -> void:
	var p: Node3D = main.player
	var rel: Vector3 = global_transform.affine_inverse() * p.global_position
	if p.health <= 0 or p.in_boat or rel.y < DECK - 1.4 or absf(rel.x) > HALF.x + 1.5 or absf(rel.z) > HALF.y + 1.5:
		_repelled()
		return
	foes = foes.filter(func(f): return is_instance_valid(f) and not f.dead)
	if foes.is_empty():
		if wave < 2:
			_send_wave()
		else:
			_struck()


func _repelled() -> void:
	if main.player.health > 0:
		main.hud.show_message("You're driven off %s! She's still helpless: board again." % ship_name, 3.0)
	_clear()
	phase = "crippled"


func _clear() -> void:
	for f in foes:
		if is_instance_valid(f) and not f.dead:
			f.queue_free()
	foes.clear()
	for a in allies:
		if is_instance_valid(a):
			a.queue_free()
	allies.clear()
	for k in kegs:
		if is_instance_valid(k):
			k.queue_free()
	kegs.clear()
	if is_instance_valid(halyard):
		halyard.queue_free()
	for id in main.crew.deck:
		if is_instance_valid(main.crew.deck[id]):
			main.crew.deck[id].visible = true


func _struck() -> void:
	phase = "struck"
	main.play_sfx("pearl")
	main.boardings += 1
	var first: bool = not main.crew.hired.has("bex")
	var opts := ["Strip her: coin, planks and shot", "Send her home as a prize", "Scuttle her", "Let them go"]
	var pages: Array = ["The last of them throws down a cutlass. The red flag comes down in a heap.\n%s is yours." % ship_name.capitalize()]
	main.open_dialog("", pages, opts, func(c):
		_decide(c)
		if first:
			_meet_bex())


func _decide(c: int) -> void:
	phase = "done"
	_clear()
	var line := ""
	match c:
		0:
			var pay := 60 + randi() % 5 * 20
			main.glass += pay
			main.planks = mini(main.planks + 4, main.PLANK_CAP)
			main.chain_shot = mini(main.chain_shot + 3, main.AMMO_CAP)
			line = "You strip her to the ribs: %d doubloons, 4 planks and some chain shot." % pay
		1:
			main.prizes += 1
			main.glass += 25
			line = "A prize crew takes %s home. That's %d Redsail hull%s flying your colours." % [ship_name, main.prizes, "" if main.prizes == 1 else "s"]
			if main.prizes == 3:
				line += "\nWith three, the harbour can spare you a consort: the SECOND CHANCE will sail beside you."
		2:
			main.sloops_sunk += 1
			main.glass += 30
			line = "You open the sea cocks. The bounty clerk will hear about this one twice."
		_:
			main.spared += 1
			line = "You let them keep their ship. Nobody says anything for a while.\nThe mate salutes, badly. \"We'll remember it.\""
	main.on_prize_taken(self, c)
	var side := board_side
	_go_home(side)
	if c == 2:
		_sink()
	else:
		remove_from_group("hittable")
		remove_from_group("prizes")
		if c == 3 or c == 1:
			_sail_off()
		else:
			var tw := create_tween()
			tw.tween_interval(6.0)
			tw.tween_property(visual, "position:y", -9.0, 5.0).set_ease(Tween.EASE_IN)
			tw.tween_callback(queue_free)
	main.hud.show_message(line, 5.5)
	main.save_game()


func _go_home(_side: float) -> void:
	_moor()
	main._board_boat()
	if body_node:
		body_node.queue_free()
	if walls:
		walls.queue_free()


func _sail_off() -> void:
	if smoke:
		smoke.emitting = false
	var tw := create_tween()
	tw.tween_property(sail, "scale:y", 1.0, 2.0)
	var away: Vector3 = global_position + global_transform.basis.x * -signf(board_side) * 40.0 - global_transform.basis.z * 150.0
	tw.parallel().tween_property(self, "global_position", Vector3(away.x, 0, away.z), 22.0).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func _meet_bex() -> void:
	if main.crew.hired.has("bex"):
		return
	main.get_tree().create_timer(1.0).timeout.connect(func():
		if main.state != "play":
			return
		main.open_dialog("Bex Thorn", ["Someone has been left behind in your boat. She's sitting on your anchor, cleaning a gun that isn't hers.",
			"\"I was the gunner. On that. I aimed over your head for ten minutes and you never even noticed, so that's a bit insulting.\"",
			"\"I'm not going back. You can drop me at the next rock, or you can let me near that cannon of yours, because whoever's been loading it wants telling off.\""],
			["Welcome aboard, Bex", "Next rock it is"], func(c):
				if c == 0:
					main.crew.join("bex", "\"Good. Budge up. And hide your matches, you've got them next to the powder.\"")
				else:
					main.hud.show_message("She shrugs. \"Your cannon,\" she says, and swims for it. You may meet again.", 4.0)))


func _sink() -> void:
	_clear()
	if body_node and is_instance_valid(body_node):
		body_node.queue_free()
	if walls and is_instance_valid(walls):
		walls.queue_free()
	super._sink()
	if phase != "done":
		main.on_prize_taken(self, 4)


class Keg extends StaticBody3D:
	## Powder. Hit it, then don't be there.
	var main: Node
	var size := 0.7
	var fuse := -1.0
	var gone := false
	var glow: ShaderMaterial

	func _ready() -> void:
		add_to_group("hittable")
		collision_layer = 1
		var cs := CollisionShape3D.new()
		var c := CylinderShape3D.new()
		c.radius = 0.4
		c.height = 0.95
		cs.shape = c
		cs.position.y = 0.48
		add_child(cs)
		var b: MeshInstance3D = preload("res://scripts/toon.gd").add(self, preload("res://scripts/toon.gd").model("barrel_body"), Color(0.50, 0.16, 0.13), Vector3(0, 0.48, 0), Vector3.ZERO, Vector3(0.82, 0.96, 0.82))
		glow = preload("res://scripts/toon.gd").mat_unique(Color(0.50, 0.16, 0.13))
		b.material_override = glow
		preload("res://scripts/toon.gd").add(self, preload("res://scripts/toon.gd").model("barrel_hoops"), Color(0.25, 0.24, 0.26), Vector3(0, 0.48, 0), Vector3.ZERO, Vector3(0.82, 0.96, 0.82), false)

	func hit(_dir: Vector3, _dmg: int) -> void:
		if fuse < 0.0 and not gone:
			fuse = 1.0
			main.play_sfx("tick")

	func _process(delta: float) -> void:
		if fuse < 0.0 or gone:
			return
		var before := int(fuse * 7.0)
		fuse -= delta
		if int(fuse * 7.0) != before:
			main.play_sfx("tick")
		glow.set_shader_parameter("flash", Color(1.0, 0.7, 0.3, 0.4 + 0.4 * sin(fuse * 44.0)))
		if fuse <= 0.0:
			gone = true
			remove_from_group("hittable")
			var at := global_position + Vector3.UP * 0.6
			main.FX.fireball(main, at, 2.6)
			main.play_sfx("boom")
			main.shake_camera(0.6)
			for f in get_tree().get_nodes_in_group("boarders"):
				if is_instance_valid(f) and not f.dead and f.global_position.distance_to(at) < 3.6:
					f.hurt = 0.0
					f.hit((f.global_position - at).normalized() * Vector3(1, 0, 1), 4)
			var d: Vector3 = main.player.global_position - at
			if d.length() < 2.9:
				main.player.take_damage(2, Vector3(d.x, 0, d.z).normalized())
			queue_free()


class Halyard extends Node3D:
	## The rope that holds the after sail up. For now.
	var main: Node
	var ship: Node3D
	var size := 0.6
	var used := false
	var rope: MeshInstance3D

	func _ready() -> void:
		add_to_group("hittable")
		set_meta("hit_offset", 0.2)
		var T = preload("res://scripts/toon.gd")
		rope = T.add(self, T.cyl(0.035, 0.035, 5.0, 6), Color(0.90, 0.78, 0.52), Vector3(0, 1.7, 0), Vector3.ZERO, Vector3.ONE, false)
		T.add(self, T.torus(0.10, 0.20, 12, 5), Color(0.90, 0.78, 0.52), Vector3(0, -0.2, 0), Vector3(90, 0, 0), Vector3.ONE, false)

	func hit(_dir: Vector3, _dmg: int) -> void:
		if used:
			return
		used = true
		remove_from_group("hittable")
		rope.visible = false
		main.play_sfx("swing")
		main.play_sfx("wind")
		var cloth := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(4.4, 4.2)
		pm.subdivide_width = 6
		pm.subdivide_depth = 6
		cloth.mesh = pm
		cloth.material_override = preload("res://scripts/toon.gd").mat_double(Color(0.80, 0.16, 0.14))
		main.add_child(cloth)
		cloth.global_position = global_position + Vector3(0, 5.0, 0)
		cloth.rotation.y = ship.rotation.y
		var tw := cloth.create_tween()
		tw.tween_property(cloth, "global_position:y", global_position.y + 0.55, 0.35).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			main.play_sfx("boom")
			main.shake_camera(0.25)
			for f in get_tree().get_nodes_in_group("boarders"):
				if is_instance_valid(f) and not f.dead and Vector2(f.global_position.x - cloth.global_position.x, f.global_position.z - cloth.global_position.z).length() < 3.2:
					f.mode = "staggered"
					f.timer = 4.0
					f.stars.visible = true
			main.hud.show_message("Mind your heads!", 1.4))
		tw.tween_interval(3.6)
		tw.tween_property(cloth, "scale", Vector3(0.1, 1, 0.1), 0.3)
		tw.tween_callback(cloth.queue_free)
