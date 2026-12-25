extends Node3D
## The Lodger: an isle that isn't where you left it. There's a lighthouse on it, and a
## keeper who can't think why the sea keeps moving about. Underneath there's a hermit crab,
## enormous and very shy. Light the lamp for the keeper and the Redsails come, with a pot.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Join = preload("res://scripts/join.gd")
const NpcScript = preload("res://scripts/npc.gd")
const DressScript = preload("res://scripts/dress.gd")
const BrazierScript = preload("res://scripts/brazier.gd")
const PirateScript = preload("res://scripts/pirate.gd")
const MusketeerScript = preload("res://scripts/musketeer.gd")
const TraitsScript = preload("res://scripts/traits.gd")
const GuardScript = preload("res://scripts/guard.gd")
const Bolt = preload("res://scripts/bolt.gd")
const FX = preload("res://scripts/fx.gd")
const RING_SHADER = preload("res://shaders/foam_ring.gdshader")

const R := 8.0
const TOP := 1.85
const WHO := "Keeper Ferrule"
# Where it likes to stop. The last one's a treat, if it's been fed.
const SPOTS := [Vector3(-200, 0, -20), Vector3(40, 0, 215), Vector3(225, 0, -60), Vector3(-136, 0, 196), Vector3(130, 0, -195)]
const TREAT := Vector3(-6, 0, -100)
const LH := Vector3(1.3, 1.80, 1.5)            # the lighthouse's foot
const WAVES := [[["pirate", 3]], [["pirate", 2], ["monkey", 2]], [["gun", 2], ["pirate", 2], ["cook", 1]]]
const PAINT := {0: Color(0.80, 0.62, 0.48), 1: Color(0.84, 0.36, 0.22), 2: Color(0.44, 0.60, 0.26), 3: Color(0.52, 0.38, 0.26), 4: Color(0.24, 0.34, 0.52), 5: Color(1.0, 0.84, 0.46, 1.8),
	8: Color(0.94, 0.73, 0.34), 10: Color(0.09, 0.07, 0.10), 11: Color(0.20, 0.23, 0.27), 12: Color(0.86, 0.83, 0.76), 15: Color(0.97, 0.94, 0.86)}

var main: Node
var spot := 0                  # which of SPOTS it's at; -1 is the treat
var fed := false               # it'll come close tomorrow
var day_seen := 1
var met := false
var lamp := false
var saved := false             # you saw the Redsails off
var fight := ""                # "", "on"
var wave := 0
var foes: Array = []
var wait := 0.0
var stomp_t := 4.0
var stomp := {}
var isle := {}                 # its line in main.islands
var spots: Array = []          # [interactable, where on the isle]
var body: StaticBody3D
var basket: StaticBody3D
var beam: Node3D
var glow: OmniLight3D
var eyes: Array = []
var limbs: Array = []
var claws: Array = []
var peek := 0.0
var t := 0.0
var foam: ShaderMaterial


func build() -> void:
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	main._terrain_shape(body, Toon.cyl(R, R * 1.45, 5.0, 28), Vector3(0, 0.7 - 2.5, 0))
	main._terrain_shape(body, Toon.cyl(R * 0.72, R * 0.86, 1.2, 28), Vector3(0, 1.25, 0))
	_bit("ld_shell", Vector3.ZERO)
	_surf()
	_legs()
	_tower()
	_keeper()
	Join.run(body, [], 100.0, 4000)
	Join.forget()
	main.islands.append({"pos": Vector3.ZERO, "r": R, "name": "The Lodger", "tint": PAINT[2]})
	main.isles_sent = main.islands.size()     # deep water all round it: nothing to paint
	isle = main.islands.back()
	_settle()


func _bit(model: String, pos: Vector3, yaw := 0.0, s := 1.0, over := {}, parent: Node3D = null) -> MeshInstance3D:
	var mi := Beasts._scenery(parent if parent != null else body, "lodger", PAINT, model, pos, yaw, s, over)
	if parent != null:
		mi.visibility_range_end = 260.0
	return mi


func at(p: Vector3) -> Vector3:
	return to_global(p)


func _ask(p: Vector3, r: float, says: String, does: Callable, valid := Callable()) -> void:
	main.add_interactable(p, r, says, does, valid)
	spots.append([main.interactables.back(), p])


func _surf() -> void:
	foam = ShaderMaterial.new()
	foam.shader = RING_SHADER
	foam.set_shader_parameter("noise_tex", preload("res://shaders/sea_noise.png"))
	foam.set_shader_parameter("inner", 0.66)
	foam.set_shader_parameter("shore_seed", 7.0)
	foam.set_shader_parameter("shore_jit", 0.04)
	var pm := PlaneMesh.new()
	pm.size = Vector2(27.0, 27.0)
	pm.subdivide_width = 14
	pm.subdivide_depth = 14
	var ring := MeshInstance3D.new()
	ring.mesh = pm
	ring.material_override = foam
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visibility_range_end = 260.0
	add_child(ring)


func _legs() -> void:
	for q in [[52.0, 1.0], [88.0, 1.08], [126.0, 0.96]]:
		for s in [-1.0, 1.0]:
			var a: float = deg_to_rad(q[0]) * s
			var hip := Node3D.new()
			hip.position = Vector3(sin(a) * 8.3, -1.0, -cos(a) * 8.3)
			hip.rotation.y = -a + PI * 0.5
			hip.scale = Vector3.ONE * float(q[1])
			add_child(hip)
			_bit("ld_leg", Vector3.ZERO, 0.0, 1.0, {}, hip)
			limbs.append([hip, randf() * 6.0])
	for q in [[4.6, -0.42, 1.25], [-4.6, 0.36, 0.86]]:
		var c := Node3D.new()
		c.position = Vector3(q[0], -0.2, -8.9)
		c.rotation.y = q[1]
		c.scale = Vector3.ONE * float(q[2])
		add_child(c)
		claws.append(_claw(c))
	for s in [-1.0, 1.0]:
		var e := Node3D.new()
		e.position = Vector3(1.05 * s, -3.6, -9.6)
		add_child(e)
		_bit("ld_eye", Vector3.ZERO, 0.0, 1.0, {}, e)
		eyes.append(e)


func _claw(c: Node3D) -> Array:
	_bit("ld_claw", Vector3.ZERO, 0.0, 1.0, {}, c)
	var thumb := Node3D.new()
	thumb.position = Vector3(0.45, 0.30, -2.55)
	c.add_child(thumb)
	_bit("ld_thumb", Vector3.ZERO, 0.0, 1.0, {}, thumb)
	return [c, thumb, randf() * 6.0]


func _tower() -> void:
	var tw := Node3D.new()
	tw.position = LH
	tw.rotation_degrees = Vector3(1.6, 0, -2.6)      # the keeper hasn't noticed this either
	body.add_child(tw)
	tw.set_meta("fixed", true)
	var iron := PAINT[11] as Color
	var blue := Color(0.22, 0.42, 0.60)
	for q in [["lh_core", Color(0.42, 0.40, 0.38)], ["lh_stone", Color(0.90, 0.87, 0.78)], ["lh_red", blue], ["lh_frame", iron], ["lh_cap", blue], ["lh_ball", PAINT[8]]]:
		Toon.part(tw, q[0], q[1])
	Toon.part(tw, "lh_plinth", Color(0.5, 0.49, 0.47), Vector3.ZERO, 3)
	var door := Node3D.new()
	door.position = Vector3(0, 0.42, -1.66)
	door.rotation_degrees = Vector3(-3.8, 180, 0)
	tw.add_child(door)
	door.set_meta("fixed", true)
	for q in [["arch_door", Color(0.62, 0.24, 0.18)], ["arch_straps", iron], ["arch_frame", Color(0.90, 0.87, 0.78)]]:
		Toon.add(door, Toon.model(q[0]), q[1], Vector3.ZERO, Vector3.ZERO, Vector3(0.72, 0.8, 1.0))
	var glass := Toon.part(tw, "lh_glass", Color(0.8, 0.9, 0.95), Vector3.ZERO, -1, false)
	glass.material_override = Toon.soft(Color(0.85, 0.95, 1.0, 0.28))
	glass.material_override.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	glass.material_override.albedo_texture = null
	glass.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	_solid(LH + Vector3(0, 3.7, 0), main._cyl_shape(1.55, 7.4))
	_solid(LH + Vector3(0, 8.6, 0), main._cyl_shape(1.0, 2.4))
	# The keeper's own stair: seven boards round the outside, and a gap in the gallery to come up through.
	var first := -2.2
	for i in 7:
		var y := 0.94 * (i + 1)
		var a := first + i * 0.80
		var r := 1.62 - 0.055 * y + 0.72
		var p := Vector3(sin(a) * r, y, cos(a) * r)
		_bit("ld_ledge", LH + p, a + PI, 1.0)
		var cs := CollisionShape3D.new()
		cs.shape = main._box_shape(Vector3(1.6, 0.16, 1.3))
		cs.position = LH + p + Vector3(0, -0.08, 0)
		cs.rotation.y = a
		body.add_child(cs)
	var gap := first + 5.6 * 0.80
	_bit("ld_gallery", LH + Vector3(0, 7.45, 0), gap + PI)
	for k in 10:
		var a := gap + deg_to_rad(60.0 + 13.0) + k * deg_to_rad(23.7)
		var cs := CollisionShape3D.new()
		cs.shape = main._box_shape(Vector3(1.15, 0.13, 1.55))
		cs.position = LH + Vector3(sin(a) * 1.98, 7.385, cos(a) * 1.98)
		cs.rotation.y = a
		body.add_child(cs)
	basket = BrazierScript.new()
	basket.main = main
	basket.scale = Vector3.ONE * 0.62
	var b := gap + PI
	basket.position = LH + Vector3(sin(b) * 2.1, 7.45, cos(b) * 2.1)
	basket.on_lit = _lit
	add_child(basket)
	var hearth := BrazierScript.new()
	hearth.main = main
	hearth.eternal = true
	hearth.scale = Vector3.ONE * 0.8
	hearth.position = Vector3(-3.6, TOP - 0.05, 2.2)
	add_child(hearth)
	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.85, 0.5)
	glow.omni_range = 18.0
	glow.light_energy = 0.0
	glow.position = LH + Vector3(0, 8.4, 0)
	add_child(glow)
	beam = Node3D.new()
	beam.position = LH + Vector3(0, 8.4, 0)
	add_child(beam)
	for s in [-1.0, 1.0]:
		var m := MeshInstance3D.new()
		var cone := Toon.cyl(3.6, 0.32, 70.0, 28)
		cone.cap_top = false
		cone.cap_bottom = false
		m.mesh = cone
		m.material_override = main.beam_mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(35.0 * s, 0, 0)
		m.rotation_degrees = Vector3(0, 0, -90 * s)
		beam.add_child(m)
	beam.visible = false
	# A chest on the gallery, for the climb.
	var c := b + 1.0
	var top := LH + Vector3(sin(c) * 2.05, 7.46, cos(c) * 2.05)
	var chest: Node3D = main._chest(top, "lodger", "glass", 140)
	spots.append([main.interactables.back(), top])
	chest.reparent(self, false)
	chest.position = top
	chest.scale = Vector3.ONE * 0.8


func _solid(p: Vector3, shape: Shape3D) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = p
	body.add_child(cs)


func _keeper() -> void:
	var n := NpcScript.new()
	n.main = main
	n.style = "carver"
	n.who = WHO
	n.over = {2: Color(0.18, 0.30, 0.44), 3: Color(0.92, 0.88, 0.76), 1: Color(0.86, 0.84, 0.80), 12: Color(0.90, 0.72, 0.26), 9: Color(0.90, 0.72, 0.26), 5: Color(0.40, 0.36, 0.32)}
	n.position = Vector3(-0.6, TOP, -2.4)
	add_child(n)
	_ask(Vector3(-0.6, TOP, -2.4), 2.8, "E  Talk to " + WHO, talk)
	for q in [["dg_crates", Vector3(-4.2, TOP - 0.04, -1.6), 0.6, 0.62], ["rope_coil", Vector3(-3.1, TOP - 0.02, -3.2), 0.0, 0.9], ["net_rack", Vector3(4.6, TOP - 0.05, -2.2), 2.0, 0.85]]:
		Beasts._scenery(body, "isle", DressScript.BASE, q[0], q[1], q[2], q[3], {})


# ---------------------------------------------------------------- where it is today

func here() -> Vector3:
	return TREAT if spot < 0 else SPOTS[spot]


func _settle() -> void:
	position = here()
	rotation.y = fposmod(spot * 2.3 + 0.7, TAU)
	force_update_transform()
	isle.pos = position
	for q in spots:
		q[0].pos = to_global(q[1])


func _wander() -> void:
	## A new day. It gets up and goes, if nobody's looking.
	day_seen = main.day_count
	if fed:
		fed = false
		spot = -1
	else:
		spot = (maxi(spot, 0) + 1 + randi() % (SPOTS.size() - 1)) % SPOTS.size() if spot >= 0 else randi() % SPOTS.size()
	_settle()


func near(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


func _eyes_on() -> Vector3:
	return main.boat.global_position if main.player.in_boat else main.player.global_position


# ---------------------------------------------------------------- the keeper

func _side() -> String:
	## What there is to see from the door this morning.
	var best := ""
	var d := 999.0
	for isl in main.islands:
		if isl == isle or isl.name == "":
			continue
		var k := near(isl.pos)
		if k < d:
			d = k
			best = isl.name
	return best


func talk() -> void:
	if fight != "":
		return
	if not met:
		met = true
		main.open_dialog(WHO, ["Ah. A boat. You'll have followed the light. ...There isn't one. No. It went out in the spring. Or the spring before.",
			"It's a good posting, this. Quiet. The only trouble's the SEA. It moves about. I go to bed, there's nothing out there. I get up, there's %s. Very careless, the sea." % _side(),
			"If you've anything that'll carry a flame, the lamp's up top. There's a fire going down here. Mind the stair. I made it. That's why."])
		main.save_game()
		return
	if not lamp:
		main.open_dialog(WHO, [["It wants a flame carrying up to it. A bolt through the fire'd do it, or a rope from here to there. Fire goes along a rope lovely. I've lost four ropes. I'd go myself, but I've seen the stair.",
			"%s today. Yesterday it was somebody else's isle altogether. I've written to the sea about it." % _side(),
			"You hear a sort of... scuttling? At night? No. No, nor me."][randi() % 3]])
		return
	if not saved:
		main.open_dialog(WHO, ["You LIT it! I could read by it! I did! I'd forgotten how it ends!", "Only, there's a ship been sitting out there ever since. Red sails. They've sent word they're coming over, and to put a very large amount of water on to boil.", "They've brought a POT. It's bigger than my house. Why would anybody want a pot that size? There's only me."],
			["Let them come", "Not just yet"], func(c: int):
				if c == 0:
					begin())
		return
	if not main.has_pane:
		_give_pane()
		return
	var fish: bool = int(main.galley.larder.get("fine", 0)) >= 2
	main.open_dialog(WHO, [["Quiet since you saw them off. They left the pot. I've put geraniums in it.", "%s! Now that's a nice one to wake up to. I do think the sea's trying harder." % _side(),
		"I had a dream it winked at me. The ISLE. I've stopped having cheese."][randi() % 3]],
		["Where's the sea off to next?", "Drop two fine fish over the side" if fish else "Drop some fish over the side  (two fine ones)", "Good night, then"], func(c: int):
			if c == 0:
				main.open_dialog(WHO, ["Oh, there's no telling. It doesn't confide in me. It likes a change, though. Never the same place two mornings running."])
			elif c == 1:
				_feed(fish))


func _feed(fish: bool) -> void:
	if not fish:
		main.hud.show_message("It would want two really good ones. The sort you don't get off a dock.", 2.6)
		return
	if fed:
		main.hud.show_message("Something down there's still chewing.", 2.2)
		return
	main.galley.larder["fine"] = int(main.galley.larder["fine"]) - 2
	fed = true
	peek = 1.0
	main.play_sfx("splash")
	main.spawn_burst(at(Vector3(0, 0.4, -10.5)), Color(0.9, 0.97, 1.0), 26, 0.3)
	main.hud.show_message("Two fish go in. Two very large eyes come up, look at you, and go away again.\nYou've a feeling it'll be somewhere nearer home tomorrow.", 4.5)
	main.save_game()


func _give_pane() -> void:
	main.has_pane = true
	main.player.set_shield("pane")
	main.play_sfx("win")
	main.save_game()
	main.open_dialog(WHO, ["They ran! Did you see? They RAN! And that big fellow, and then a... a LEG came down. Was that you? It looked like a leg.",
		"You'll want something for that. Here: it's the spare. Out of the lamp. My father used to hide behind it when my mother wanted him.",
		"(The KEEPER'S PANE is yours. It covers more of you than the buckler, and whatever it stops goes back where it came from.)"])


# ---------------------------------------------------------------- the lamp

func _lit() -> void:
	if lamp:
		return
	lamp = true
	basket.keep_lit()
	main.play_sfx("win")
	main.shake_camera(0.2)
	main.hud.flash(Color(1.0, 0.9, 0.6, 0.6), 0.8)
	main.hud.show_message("The lamp catches. Somewhere underneath you, something enormous says \"oh\".", 4.0)
	peek = 1.0
	main.save_game()


# ---------------------------------------------------------------- the pot

func begin() -> void:
	fight = "on"
	wave = 0
	wait = 1.5
	stomp_t = 5.0
	foes.clear()
	main.play_sfx("roar")
	main.hud.show_boss_card("Company for Dinner", "They've brought the pot.", "Danger %d" % danger())


func danger() -> int:
	return maxi(main.might.sea_danger(), 3)


func _send(list: Array) -> void:
	var k := 0
	var n := 0
	for q in list:
		n += int(q[1])
	for q in list:
		for i in q[1]:
			var a := k * TAU / n + 0.6
			k += 1
			var p := at(Vector3(sin(a) * 5.0, TOP + 1.2, cos(a) * 5.0))
			var e: Node3D
			match q[0]:
				"monkey": e = main.STRAY_SCRIPTS.monkey.new()
				"gun": e = MusketeerScript.new()
				_: e = PirateScript.new()
			e.main = main
			e.home = at(Vector3(0, TOP, 0))
			e.home_radius = 5.4
			e.position = p
			e.set_meta("danger", danger())
			e.add_to_group("always_awake")
			main.add_child(e)
			if q[0] == "cook":
				e.health = 16 + 3 * danger()
				e.scale = Vector3.ONE * 1.35
				e.set_meta("looked", true)
				e.set_meta("hunt", "cook")
				TraitsScript.put(main, e, ["giant"])
				GuardScript.put(main, e, "The Ship's Cook", 8.0, 4.0)
				main.hud.toast("The Ship's Cook has come to see about the main course.", "c_foe", 5.0)
			foes.append(e)
			main.spawn_burst(p, Color(0.9, 0.97, 1.0), 16, 0.22)
	main.play_sfx("splash")


func _fight_on(delta: float) -> void:
	var p: Node3D = main.player
	if p.health <= 0 or near(p.global_position) > 26.0 or p.in_boat:
		_call_off()
		main.hud.show_message("The Redsails go back to their ship to sharpen something. They'll be back when you are.", 3.5)
		return
	foes = foes.filter(func(e): return is_instance_valid(e) and not e.dead)
	if foes.is_empty():
		wait -= delta
		# A claw that's on its way down finishes what it was doing.
		if not stomp.is_empty():
			_help(delta)
		elif wait <= 0.0:
			if wave >= WAVES.size():
				_won()
				return
			main.hud.show_message(["Here they come!", "More of them, and they've brought the monkeys!", "Last lot! And the cook!"][wave], 2.4)
			_send(WAVES[wave])
			wave += 1
			wait = 1.8
		return
	_help(delta)


func _help(delta: float) -> void:
	## It's frightened, but it's not as frightened as all that.
	if stomp.is_empty():
		stomp_t -= delta
		if stomp_t > 0.0:
			return
		stomp_t = 6.0
		var who: Node3D = foes.pick_random()
		var l := to_local(who.global_position)
		var a := atan2(l.x, l.z)
		if Vector2(l.x, l.z).length() < 1.2 or Vector2(l.x - LH.x, l.z - LH.z).length() < 2.4:
			stomp_t = 1.0
			return
		var root := Node3D.new()
		root.position = Vector3(sin(a) * 9.6, -5.0, cos(a) * 9.6)
		root.rotation.y = a
		root.scale = Vector3.ONE * 1.55
		add_child(root)
		var mark := Bolt.mark(main, at(Vector3(l.x, TOP + 0.07, l.z)), 2.0, "weight")
		stomp = {"claw": _claw(root), "at": Vector3(l.x, TOP, l.z), "t": 0.0, "mark": mark, "hit": false}
		main.play_sfx("whirr")
		return
	stomp.t += delta
	var c: Node3D = stomp.claw[0]
	var far := Vector2(c.position.x - stomp.at.x, c.position.z - stomp.at.z).length()
	var up: float = smoothstep(0.0, 0.8, stomp.t)
	var down: float = clampf((stomp.t - 1.05) / 0.13, 0.0, 1.0)
	var away: float = smoothstep(1.7, 2.5, stomp.t)
	c.position.y = lerpf(-6.5, 0.6, up) - 7.5 * away
	c.rotation.x = lerpf(lerpf(0.5, 1.25, up), -0.02, down * down) + 0.5 * away
	stomp.claw[1].rotation.y = -0.5 * (1.0 - down)
	c.scale = Vector3.ONE * clampf(far / 4.6, 1.0, 2.0)
	if is_instance_valid(stomp.mark):
		stomp.mark.material_override.set_shader_parameter("fill", clampf(stomp.t / 1.15, 0.0, 1.0))
	if down >= 1.0 and not stomp.hit:
		stomp.hit = true
		stomp.mark.queue_free()
		var w := at(stomp.at)
		main.play_sfx("boom")
		main.shake_camera(0.5)
		FX.shock_ring(main, w + Vector3.UP * 0.1, 2.6)
		main.spawn_burst(w + Vector3.UP * 0.3, Color(0.50, 0.44, 0.32), 22, 0.26)
		for e in foes:
			if is_instance_valid(e) and Vector2(e.global_position.x - w.x, e.global_position.z - w.z).length() < 2.3:
				var d: Vector3 = (e.global_position - w) * Vector3(1, 0, 1)
				main.might.strike(e, d.normalized() if d.length() > 0.1 else Vector3.BACK, 6.0, "bomb")
		var pd: Vector3 = main.player.global_position - w
		if Vector2(pd.x, pd.z).length() < 2.0 and pd.y < 2.0:
			main.player.take_damage(1, (pd * Vector3(1, 0, 1)).normalized() if Vector2(pd.x, pd.z).length() > 0.1 else Vector3.BACK, true)
	if stomp.t > 2.6:
		c.queue_free()
		stomp = {}


func _drop_stomp() -> void:
	if not stomp.is_empty():
		stomp.claw[0].queue_free()
		if is_instance_valid(stomp.mark):
			stomp.mark.queue_free()
		stomp = {}


func _call_off() -> void:
	fight = ""
	_drop_stomp()
	for e in foes:
		if is_instance_valid(e) and not e.dead:
			e.queue_free()
	foes.clear()
	main.hud.set_boss("", 0.0)


func _won() -> void:
	fight = ""
	saved = true
	_drop_stomp()
	peek = 1.0
	main.glass += 160
	main.play_sfx("win")
	main.hud.set_boss("", 0.0)
	main.hud.show_card("The Lodger Stays", "They've gone. They've left the pot.", "+160 doubloons")
	main.might.earn(4, "the cook's knives")
	main.save_game()


# ---------------------------------------------------------------- all the time

func _process(delta: float) -> void:
	t += delta
	var them := _eyes_on()
	var far := near(them)
	if day_seen != main.day_count and fight == "" and far > 115.0 and main.state == "play":
		_wander()
	if far > 260.0:
		return
	var sea: float = main.wave_height(global_position.x, global_position.z)
	for q in limbs:
		q[0].rotation.z = 0.045 * sin(t * 0.7 + q[1]) + 0.02 * sin(t * 1.9 + q[1])
	for i in claws.size():
		var c: Array = claws[i]
		c[0].position.y = -0.15 + 0.14 * sin(t * 0.8 + c[2]) + (0.7 * peek if i == 1 else 0.3 * peek)
		c[0].rotation.x = 0.16 + 0.05 * sin(t * 0.6 + c[2])
		c[1].rotation.y = -0.14 - 0.22 * maxf(sin(t * 0.9 + c[2]) - 0.55, 0.0)
	# Out of the corner of your eye, then not at all.
	var l := to_local(them)
	var bold: bool = fight != "" or peek > 0.0
	var shy: bool = Vector2(l.x, l.z + 9.0).length() < 9.0 and not bold
	var want := 0.0 if shy or far > 90.0 else 1.0
	peek = maxf(peek - delta / 7.0, 0.0)
	for i in eyes.size():
		var e: Node3D = eyes[i]
		e.position.y = move_toward(e.position.y, lerpf(-3.9, -0.75, want) + 0.10 * sin(t * 1.1 + i * 1.7) + sea * 0.3, delta * (6.5 if shy else 1.5))
		var a := clampf(wrapf(atan2(-(l.x - e.position.x), -(l.z - e.position.z)), -PI, PI), -1.3, 1.3)
		e.rotation.y = lerp_angle(e.rotation.y, a, clampf(delta * 2.0, 0.0, 1.0))
		e.rotation.z = 0.06 * sin(t * 0.8 + i * 2.0)
	if lamp and not basket.lit:
		basket.keep_lit()
	glow.light_energy = main.night * 1.1 if lamp else 0.0
	beam.visible = lamp and main.night > 0.02
	beam.rotation.y += delta * 0.6


func _physics_process(delta: float) -> void:
	if fight != "" and main.state == "play":
		_fight_on(delta)


func pack() -> Dictionary:
	return {"spot": spot, "fed": fed, "day": day_seen, "met": met, "lamp": lamp, "saved": saved}


func unpack(d: Dictionary) -> void:
	spot = clampi(int(d.get("spot", 0)), -1, SPOTS.size() - 1)
	fed = bool(d.get("fed", false))
	day_seen = int(d.get("day", main.day_count))
	met = bool(d.get("met", false))
	lamp = bool(d.get("lamp", false))
	saved = bool(d.get("saved", false))
