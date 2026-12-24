extends Node3D
## The Up. Zuzu made it out of old sails and a stove. It goes up; the wind does the rest, and there's
## a different wind every few yards, so you steer by choosing how high to be. Nobody's told it where
## it lives, but it always goes home.

const Toon = preload("res://scripts/toon.gd")
const Kit = preload("res://scripts/hud_kit.gd")
const Land = preload("res://scripts/land.gd")
const BombScript = preload("res://scripts/bomb.gd")
const PRICE := 320
const TOP := 104.0             # it won't go higher, and you wouldn't want it to
const TURN := 96.0             # climb this far and the wind's been all the way round
const CLOTH := [Color(0.93, 0.88, 0.76), Color(0.78, 0.24, 0.20), Color(0.93, 0.88, 0.76), Color(0.17, 0.44, 0.50), Color(0.93, 0.88, 0.76), Color(0.92, 0.66, 0.24)]
const CATCH := 6.0
const PULL := 22.0             # this near, and it comes to have a look at you
# A child who had a lot of string, a long time ago. [which isle, off its middle, how high, what's on the tag]
const KITES := [
	["Home Isle", Vector2(6, -30), 34.0, "\"Dear Sky. This is Kite 1. Please send it back. Love, Ott.\""],
	["Breezy Isle", Vector2(-10, 22), 46.0, "\"Dear Sky. You didn't send it back. This is Kite 2.\""],
	["The Plot", Vector2(8, 14), 30.0, "\"Kite 3 has a biscuit on it, in case you're hungry and that's why.\""],
	["Hookspire", Vector2(12, 10), 58.0, "\"Grandad says you've not got hands. So Kite 4 has a hook.\""],
	["Ruin Isle", Vector2(-14, -10), 40.0, "\"Kite 5. Is it you that does the wind, or us? Grandad says it's us. He says it quietly.\""],
	["Lenswick", Vector2(10, -14), 66.0, "\"Kite 6. The big machine isn't turning any more. Could you do it, just for a bit?\""],
	["Gull Rock", Vector2(-8, 12), 36.0, "\"Kite 7. Everybody's packing. I've told them you don't like it when people go.\""],
	["Stone Isle", Vector2(14, 6), 52.0, "\"Kite 8. I've put where we'll be, so you can find us. It's NORTH OF THE\" (and then the rain's got at it.)"],
	["Emberwick Isle", Vector2(-10, 16), 74.0, "\"Kite 9. Grandad's stopping behind. He says somebody has to turn the lamps out.\""],
	["Wreckers' Reach", Vector2(6, 12), 48.0, "\"Kite 10. He says if I fly one every day, he'll see it. So this one's for you AND for him.\""],
	["Lanternmire", Vector2(-6, -16), 60.0, "\"Kite 11. I saw a kite today, a long way off over the water. It wasn't one of mine.\""],
	["The Mainland", Vector2(-30, 30), 82.0, "\"Kite 12. It had a biscuit on it.\""],
]

var main: Node
var owned := false
var got: Array = []
var berth := Vector3.ZERO      # home
var going := false
var duck := 0.0                # the player asks carts about these
var lost := 0.0
var v := Vector3.ZERO
var landed := true
var burn := 0.0
var floor_ := 0.0
var overboard := false         # you went over the side, and your boat's elsewhere
var spoke := false
var told := false              # and Wren knows
var settle := 0.0              # one press of E, one thing
var adrift := 0.0              # nobody in it, and it's not on the ground
var warned := 0.0
var t := 0.0
var hull: Node3D               # everything that swings
var flame: MeshInstance3D
var fire: OmniLight3D
var skin: ShaderMaterial
var kites := {}
var layer: CanvasLayer
var ladder: Control
var hop := {}                  # its line in main.interactables
var whoosh := 0.0
var spin := 0.0
var tied: Node3D
var screw: Node3D              # off the Overhang, once you've earned it


func build(market: Node3D) -> void:
	berth = market.POS + Vector3(-25.2, market.DECK + 0.02, 1.5)
	# A raft of its own, on the far side of the ochre ship.
	var base: Node3D = market.base
	market._solid(Vector3(-25.0, market.DECK - 0.3, 1.5), Vector3(7.2, 0.6, 7.2))
	market._bridge(Vector3(-19.7, market.DECK, 1.5), PI * 0.5)
	for k in 6:
		var wood := Color(0.52, 0.38, 0.27).darkened(0.05 * (k % 3))
		Toon.add(base, Toon.box(Vector3(7.2, 0.24, 1.17)), wood, Vector3(-25.0, market.DECK - 0.12, -1.5 + k * 1.2), Vector3(0, 0.5 * sin(k * 3.0), 0)).material_override = Toon.mat_surface(wood, 4)
	for q in [Vector3(-28.2, 0, -1.7), Vector3(-21.8, 0, -1.7), Vector3(-28.2, 0, 4.7), Vector3(-21.8, 0, 4.7)]:
		Toon.add(base, Toon.model("barrel_body"), Color(0.44, 0.31, 0.21), q + Vector3(0, 0.35, 0), Vector3(90, 0, 90), Vector3(1.0, 1.5, 1.0))
		Toon.add(base, Toon.cyl(0.07, 0.10, 1.2, 7), Color(0.36, 0.25, 0.17), q + Vector3(0, market.DECK + 0.5, 0))
	var wall := StaticBody3D.new()
	wall.collision_layer = 2
	wall.collision_mask = 0
	base.add_child(wall)
	main._collider(wall, Vector3(-25.0, 0, 1.5), main._box_shape(Vector3(8.4, 6, 8.4)))
	main.add_interactable(market.POS + Vector3(-30.0, 0, 1.5), 5.4, "E  Climb up", func():
		main.player.global_position = market.POS + Vector3(-26.8, market.DECK + 0.4, 3.6)
		main.player.velocity = Vector3.ZERO
		main.play_sfx("splash"), func(): return main.player.swimming)
	global_position = berth
	_make()
	if main.loft_beaten:
		fit_screw()
	main.add_interactable(berth, 2.9, "E  Get in", _get_in, func(): return not going and adrift <= 0.0 and settle <= 0.0)
	hop = main.interactables.back()
	layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	ladder = Control.new()
	ladder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ladder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ladder.draw.connect(_draw_ladder)
	layer.add_child(ladder)
	layer.visible = false


# ---------------------------------------------------------------- what it's made of

static func _paint() -> ShaderMaterial:
	var m := Toon.mat_unique(Color.WHITE)
	m.shader = Toon.DOUBLE_SHADER
	m.set_shader_parameter("tinted", true)
	return m


func _make() -> void:
	hull = Node3D.new()
	add_child(hull)
	skin = _paint()
	var bag := MeshInstance3D.new()
	bag.mesh = _bag()
	bag.material_override = skin
	hull.add_child(bag)
	var wicker := Color(0.66, 0.48, 0.29)
	Toon.add(hull, Toon.box(Vector3(1.75, 0.12, 1.75)), wicker.darkened(0.35), Vector3(0, 0.06, 0))
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		for k in 4:
			var slat := Toon.add(hull, Toon.box(Vector3(1.80, 0.235, 0.10)), wicker.darkened(0.10 * (k % 2)), Vector3.ZERO)
			slat.transform = Transform3D(turn, turn * Vector3(0, 0.22 + k * 0.235, 0.86))
			slat.material_override = Toon.mat_surface(wicker.darkened(0.10 * (k % 2)), 4)
		for k in 6:
			Toon.add(hull, Toon.box(Vector3(0.09, 0.98, 0.13)), wicker.darkened(0.24), Vector3.ZERO).transform = Transform3D(turn, turn * Vector3(-0.75 + k * 0.30, 0.58, 0.87))
		Toon.add(hull, Toon.cyl(0.075, 0.075, 1.92, 8), Color(0.62, 0.22, 0.18), Vector3.ZERO).transform = Transform3D(turn * Basis(Vector3.BACK, PI * 0.5), turn * Vector3(0, 1.10, 0.87))
		# Ropes up, and a sack of sand at each corner.
		var foot := turn * Vector3(0.84, 1.08, 0.84)
		var head := turn * Vector3(0.52, 3.55, 0.52)
		var line := Toon.add(hull, Toon.cyl(0.022, 0.022, foot.distance_to(head), 5), Color(0.78, 0.66, 0.46), (foot + head) * 0.5)
		line.basis = Basis(Quaternion(Vector3.UP, (head - foot).normalized()))
		Toon.add(hull, Toon.sphere(0.20, 10, 7), Color(0.74, 0.64, 0.46), turn * Vector3(0.98, 0.72, 0.45), Vector3.ZERO, Vector3(0.8, 1.25, 0.8))
	# The stove.
	Toon.add(hull, Toon.cyl(0.20, 0.26, 0.42, 12), Color(0.30, 0.30, 0.34), Vector3(0, 2.38, 0))
	Toon.add(hull, Toon.torus(0.20, 0.27, 16, 6), Color(0.86, 0.62, 0.30), Vector3(0, 2.60, 0))
	for s in [-1.0, 1.0]:
		Toon.add(hull, Toon.box(Vector3(1.1, 0.05, 0.05)), Color(0.30, 0.30, 0.34), Vector3(0, 2.30, 0), Vector3(0, 45.0 * s, 0))
	flame = Toon.add(hull, Toon.cyl(0.0, 0.17, 1.0, 10), Color.WHITE, Vector3(0, 3.1, 0))
	flame.material_override = Toon.unshaded(Color(1.0, 0.78, 0.36))
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire = OmniLight3D.new()
	fire.light_color = Color(1.0, 0.70, 0.36)
	fire.omni_range = 9.0
	fire.position.y = 3.4
	hull.add_child(fire)
	Toon.flag(hull, Vector2(1.9, 0.7), Color(0.78, 0.24, 0.20), Vector3(0, 13.2, 0), 0.0, Color(0, 0, 0, 0), -1, Color(0, 0, 0), 0.5, 0.25)
	Toon.add(hull, Toon.cyl(0.03, 0.04, 1.2, 6), Color(0.36, 0.25, 0.17), Vector3(0, 13.0, 0))


func fit_screw() -> void:
	## Bolted on the back. It was made for something a good deal bigger.
	if screw != null or hull == null:
		return
	Toon.add(hull, Toon.cyl(0.07, 0.07, 0.9, 8), Color(0.30, 0.29, 0.34), Vector3(0, 0.78, 1.25), Vector3(90, 0, 0))
	Toon.add(hull, Toon.box(Vector3(0.5, 0.42, 0.42)), Color(0.72, 0.42, 0.28), Vector3(0, 0.78, 1.05))
	screw = Node3D.new()
	screw.position = Vector3(0, 0.78, 1.72)
	hull.add_child(screw)
	for k in 3:
		var turn := Basis(Vector3.BACK, k * TAU / 3.0)
		var blade := Toon.add(screw, Toon.box(Vector3(0.26, 0.92, 0.05)), Color(0.80, 0.56, 0.32), Vector3.ZERO)
		blade.transform = Transform3D(turn * Basis(Vector3.UP, 0.45), turn * Vector3(0, 0.52, 0))
	Toon.add(screw, Toon.sphere(0.13, 10, 6), Color(0.92, 0.68, 0.28), Vector3(0, 0, 0.05))


static func _bag() -> ArrayMesh:
	## Sixteen gores of whatever sail was lying about, each fatter in the middle than at the seams.
	var side := [[3.45, 0.80], [4.1, 1.35], [5.0, 2.15], [6.0, 2.98], [7.1, 3.66], [8.2, 4.05], [9.3, 4.12], [10.3, 3.82], [11.2, 3.12], [11.9, 2.12], [12.35, 1.05], [12.5, 0.0]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := RandomNumberGenerator.new()
	g.seed = 71
	var gores := 16
	var cols := 4
	var at := func(row: int, col: int) -> Vector3:
		var k := float(col % cols) / cols
		var a := TAU * float(col) / (gores * cols)
		var r: float = side[row][1] * (1.0 + 0.055 * sin(k * PI))
		return Vector3(cos(a) * r, side[row][0], sin(a) * r)
	for i in gores:
		for row in side.size() - 1:
			# Patched, here and there, with a bit of something else.
			var tint: Color = CLOTH[i % CLOTH.size()]
			if g.randf() < 0.13:
				tint = CLOTH[g.randi() % CLOTH.size()].darkened(0.08)
			tint = tint.darkened(g.randf() * 0.05)
			for c in cols:
				var col := i * cols + c
				var q := [at.call(row, col), at.call(row + 1, col), at.call(row + 1, col + 1), at.call(row, col + 1)]
				var seam := tint.darkened(0.22) if c == 0 else tint
				for tri in [[0, 1, 2], [0, 2, 3]]:
					st.set_color(Color(seam.r, seam.g, seam.b, 1.0))
					for n in tri:
						var p: Vector3 = q[n]
						st.set_normal((p - Vector3(0, 8.6, 0)).normalized())
						st.add_vertex(p)
	# A frill round its mouth.
	for i in 32:
		var a := TAU * i / 32.0
		var b := TAU * (i + 1) / 32.0
		var m := (a + b) * 0.5
		var tint2: Color = CLOTH[1 if i % 2 else 5]
		st.set_color(tint2)
		for p in [Vector3(cos(a) * 0.80, 3.47, sin(a) * 0.80), Vector3(cos(b) * 0.80, 3.47, sin(b) * 0.80), Vector3(cos(m) * 0.92, 3.02, sin(m) * 0.92)]:
			st.set_normal(Vector3(cos(m), 0, sin(m)))
			st.add_vertex(p)
	return st.commit()


func _tie_one_on() -> void:
	## Off the stern of the boat, once you've the set.
	if tied != null:
		return
	tied = Node3D.new()
	main.boat.add_child(tied)
	tied.position = Vector3(0, 1.3, 2.2)
	var up := Vector3(3.4, 6.6, 2.4)     # out of the way of the view
	var line := Toon.add(tied, Toon.cyl(0.008, 0.008, up.length(), 4), Color(0.85, 0.80, 0.68), up * 0.5)
	line.basis = Basis(Quaternion(Vector3.UP, up.normalized()))
	var k := _kite(1)
	k.position = up
	k.rotation = Vector3(-0.45, PI, 0)
	k.scale = Vector3.ONE * 0.52
	tied.add_child(k)


static func _kite(i: int) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hue: Color = CLOTH[[1, 3, 5][i % 3]]
	var pts := [Vector3(0, 1.5, 0), Vector3(-0.95, 0.35, 0.16), Vector3(0, -1.6, 0), Vector3(0.95, 0.35, 0.16)]
	var mid := Vector3(0, 0.35, -0.10)
	for k in 4:
		st.set_color(hue if k % 2 == 0 else Color(0.95, 0.90, 0.78))
		for p in [mid, pts[k], pts[(k + 1) % 4]]:
			st.set_normal(Vector3(0, 0.3, -1).normalized())
			st.add_vertex(p)
	# Bows down the tail.
	for k in 5:
		var y := -2.0 - k * 0.62
		var x := 0.22 * sin(k * 1.9)
		st.set_color(CLOTH[[5, 1, 3][k % 3]])
		for p in [Vector3(x, y, 0), Vector3(x - 0.26, y + 0.16, 0), Vector3(x - 0.26, y - 0.16, 0), Vector3(x, y, 0), Vector3(x + 0.26, y + 0.16, 0), Vector3(x + 0.26, y - 0.16, 0)]:
			st.set_normal(Vector3(0, 0, -1))
			st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _paint()
	return mi


func _fly_kites() -> void:
	for i in KITES.size():
		var isle: Dictionary = {}
		for isl in main.islands:
			if isl.name == KITES[i][0]:
				isle = isl
		if isle.is_empty():
			continue
		var n := Node3D.new()
		n.position = isle.pos + Vector3(KITES[i][1].x, KITES[i][2], KITES[i][1].y)
		main.add_child(n)
		n.add_to_group("kites")
		n.set_meta("rest", n.position)
		var mi := _kite(i)
		mi.scale = Vector3.ONE * 1.25
		n.add_child(mi)
		Toon.add(n, Toon.cyl(0.015, 0.015, 3.2, 4), Color(0.85, 0.80, 0.68), Vector3(0, -3.2, 0))
		kites[i] = n
		n.visible = false


# ---------------------------------------------------------------- buying it

func for_sale() -> bool:
	return not owned and (main.sky_cleared or main.lease.abroad() >= 1)


func pitch() -> void:
	main.open_dialog("Zuzu Sparks", ["You've been UP there! Right up! What was it LIKE? No, don't tell me. I've made a thing." if main.sky_cleared else "You look at the TOPS of things. I've seen you. You stand at the bottom and you look at the top. Well! I've made a thing.",
		"It's every old sail in the market, and a stove. It goes UP. That's its name, that's what it does. I'm still working on the other one.",
		"Now, listen, because the last one didn't: there's no wheel. There's a different WIND, every few yards. You want to go that way? Find the height that's going that way!\n(%d doubloons for THE UP.)" % PRICE],
		["Buy the Up  (%d doubloons)" % PRICE, "I like the ground"], func(c: int):
			if c == 0:
				main._buy(PRICE, _bought, "Zuzu Sparks"))


func _bought() -> void:
	owned = true
	main.play_sfx("win")
	main.save_game()
	main.open_dialog.call_deferred("Zuzu Sparks", ["It's tied up on the raft, past the yellow ship! Hold JUMP and it goes up. ROLL lets some out. If you get out somewhere, your boat'll find you. It's a very loyal boat.",
		"OH. And there's kites up there. Old ones. I can't reach them. YOU could reach them."])


# ---------------------------------------------------------------- flying it

func _get_in() -> void:
	if not owned:
		main.open_dialog("", ["It's a very large bag, a very small basket, and a stove. A label says: \"ZUZU'S. HOT. ASK FIRST.\""])
		return
	if kites.is_empty():
		_fly_kites()
	going = true
	settle = 0.4
	landed = true
	overboard = false
	adrift = 0.0
	v = Vector3.ZERO
	var p: Node3D = main.player
	p.get_down()
	p.cart = self
	p.velocity = Vector3.ZERO
	main.cam_rig.distance = 13.0
	main.cam_rig.height = 1.2
	layer.visible = true
	if not spoke:
		spoke = true
		main.hud.show_message("Hold Space to go up, Shift to come down. The arrows show which way the wind blows at each height.", 6.0)
	_place()


func _get_out(over := false) -> void:
	var p: CharacterBody3D = main.player
	going = false
	settle = 0.4
	burn = 0.0
	p.cart = null
	layer.visible = false
	main.cam_rig.distance = 9.0
	main.cam_rig.height = 1.6
	if over:
		overboard = true
		adrift = 9.0
		p.global_position = global_position + Vector3(-sin(main.cam_rig.yaw), 0, -cos(main.cam_rig.yaw)) * 1.9 + Vector3(0, 0.9, 0)
		p.velocity = Vector3(v.x, 3.0, v.z)
		return
	# Somewhere there's floor, for preference.
	var space := get_world_3d().direct_space_state
	p.velocity = Vector3.ZERO
	p.global_position = global_position + Vector3(0, 1.3, 0)
	for k in 8:
		var way := Vector3(-sin(main.cam_rig.yaw), 0, -cos(main.cam_rig.yaw)).rotated(Vector3.UP, k * TAU / 8.0) * 2.1
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + way + Vector3.UP * 2.4, global_position + way + Vector3.DOWN * 1.6, 1))
		if not hit.is_empty() and hit.normal.y > 0.7:
			p.global_position = hit.position + Vector3.UP * 0.2
			break
	_send_for_boat()
	main.save_game()


func _send_for_boat() -> void:
	## It finds you. Don't ask it how.
	overboard = false
	var p: Node3D = main.player
	if main.boat.global_position.distance_to(p.global_position) < 90.0 or p.in_boat:
		return
	var best: Dictionary = {}
	var near := INF
	for isl in main.islands:
		var d: float = Vector2(isl.pos.x - p.global_position.x, isl.pos.z - p.global_position.z).length() - Land.reach(isl, p.global_position)
		if d < near and isl.name != "" and isl.name != "The Lodger":
			near = d
			best = isl
	var spot: Vector3 = main.lease.berth(best.name) if near < 25.0 and main.lease.sites.has(best.name) else p.global_position + Vector3(7, 0, 4)
	spot = Land.afloat(spot, 5.0)
	main.boat.global_position = Vector3(spot.x, main.boat.global_position.y, spot.z)
	main.boat.speed = 0.0
	main.boat.anchored = true
	main.hud.toast("Your boat's come round to meet you. Nobody saw it do it.", "quest", 4.5)


func wind_at(h: float) -> Vector3:
	var a: float = main.wind_angle + clampf(h, 0.0, TOP) / TURN * TAU
	return Vector3(sin(a), 0, cos(a)) * (6.0 + 0.045 * h) * (1.0 + 0.35 * main.rain)


func prompt() -> String:
	if landed:
		return "Space  Up      E  Climb out"
	return "Space  Up      Shift  Down      E  Over the side"


func bombs_away() -> void:
	## Straight down. Mostly.
	var b := BombScript.new()
	b.main = main
	b.add_to_group("bombs")
	main.add_child(b)
	b.global_position = global_position + Vector3(0, -0.5, 0)
	b.velocity = v + Vector3.DOWN * 2.0
	main.play_sfx("whirr")


func _physics_process(delta: float) -> void:
	t += delta
	settle = maxf(settle - delta, 0.0)
	if overboard:
		var p: CharacterBody3D = main.player
		if p.is_on_floor() or p.swimming:
			_send_for_boat()
	if not going:
		_idle(delta)
		return
	var p: CharacterBody3D = main.player
	if p.health <= 0 or main.in_cave:
		_get_out(true)
		_go_home()
		return
	if main.state != "play":
		_place()
		return
	warned = maxf(warned - delta, 0.0)
	var free: bool = p.controls_enabled
	var up: bool = free and Input.is_action_pressed("jump")
	var down: bool = free and (Input.is_action_pressed("roll") or Input.is_action_pressed("shield"))
	burn = move_toward(burn, 1.0 if up else 0.0, delta * 4.0)
	var want := 4.6 if up else (-4.4 if down else 0.0)
	if global_position.y > TOP - 6.0 and want > 0.0:
		want *= clampf((TOP - global_position.y) / 6.0, 0.0, 1.0)
	v.y = move_toward(v.y, want, (3.2 if up or down else 2.0) * delta)
	var drift := wind_at(global_position.y)
	if free and not p.aiming:
		var lean := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if screw != null and lean.length() > 0.1:
			drift *= 0.35      # and never mind the wind
		drift += Vector3(lean.x, 0, lean.y).rotated(Vector3.UP, main.cam_rig.yaw) * (3.2 if screw == null else 9.5)
		spin = move_toward(spin, 5.0 + 20.0 * lean.length(), delta * 24.0)
	drift = _keep_in(drift)
	if landed:
		drift = Vector3.ZERO
		if up:
			landed = false
			main.play_sfx("wind")
	v.x = move_toward(v.x, drift.x, 3.0 * delta)
	v.z = move_toward(v.z, drift.z, 3.0 * delta)
	_bump(delta)
	global_position += v * delta
	_ground()
	if up:
		whoosh -= delta
		if whoosh <= 0.0:
			whoosh = 0.55
			main.play_sfx("wind")
	_place()
	_catch()
	if free and settle <= 0.0 and Input.is_action_just_pressed("interact"):
		if landed:
			_get_out()
		else:
			_get_out(true)


func _keep_in(drift: Vector3) -> Vector3:
	## The edge of the chart, and the edge of the weather.
	var p := global_position
	for q in [[p.x, Vector3.RIGHT], [p.z, Vector3.BACK]]:
		if absf(q[0]) > 385.0 and signf(q[0]) == signf(drift.dot(q[1])):
			drift -= q[1] * drift.dot(q[1]) * 1.6
			_warn("There's nothing on the chart past here. The wind seems to know it.")
	if not main.boss_defeated:
		var off: Vector3 = (p - main.STORM_CENTER) * Vector3(1, 0, 1)
		if off.length() < 95.0:
			drift += off.normalized() * (95.0 - off.length()) * 0.8
			_warn("The storm has a look at you, and puts you back.")
	return drift


func _warn(say: String) -> void:
	if warned <= 0.0:
		warned = 9.0
		main.hud.show_message(say, 3.0)


func _bump(delta: float) -> void:
	## The basket and the bag, against anything that isn't sky.
	var space := get_world_3d().direct_space_state
	for q in [[Vector3(0, 1.1, 0), 0.95], [Vector3(0, 8.6, 0), 3.9]]:
		var sh := SphereShape3D.new()
		sh.radius = q[1]
		var ask := PhysicsShapeQueryParameters3D.new()
		ask.shape = sh
		ask.collision_mask = 1
		ask.transform = Transform3D(Basis(), global_position + q[0])
		var hit := space.get_rest_info(ask)
		if hit.is_empty() or hit.normal.y > 0.75 and q[1] < 2.0:
			continue
		var n: Vector3 = hit.normal
		if v.dot(n) < -1.5:
			main.play_sfx("clang")
			main.shake_camera(0.2)
		v -= n * minf(v.dot(n), 0.0) * 1.3
		global_position += n * delta * 5.0


func _ground() -> void:
	var from := global_position + Vector3.UP * 1.6
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 130.0, 1))
	var sea: float = main.wave_height(global_position.x, global_position.z) - 0.1
	floor_ = maxf(hit.position.y, sea) if not hit.is_empty() else sea
	if global_position.y <= floor_ + 0.03 and v.y <= 0.0:
		if v.y < -2.6:
			main.play_sfx("clang")
			main.shake_camera(0.25)
		global_position.y = floor_
		v = Vector3.ZERO
		landed = true
	elif global_position.y > floor_ + 0.6:
		landed = false


func _place() -> void:
	hull.rotation = Vector3(clampf(v.z * 0.012, -0.12, 0.12) + 0.02 * sin(t * 0.9), 0, clampf(-v.x * 0.012, -0.12, 0.12) + 0.02 * sin(t * 1.1))
	flame.scale = Vector3(1, 0.25 + burn * (0.9 + 0.25 * sin(t * 47.0)), 1)
	flame.position.y = 2.62 + 0.5 * flame.scale.y
	fire.light_energy = 0.5 + 2.6 * burn
	skin.set_shader_parameter("emission_color", Color(1.0, 0.62, 0.30, 0.03 + (0.05 + 0.20 * main.night) * burn + 0.10 * main.night))
	if screw != null:
		screw.rotation.z += spin * get_physics_process_delta_time()
	if going:
		main.player.global_position = global_position + hull.basis * Vector3(0, 0.14, 0)
		main.player.velocity = Vector3.ZERO
		ladder.queue_redraw()


func _idle(delta: float) -> void:
	burn = move_toward(burn, 0.0, delta)
	spin = move_toward(spin, 0.0, delta * 12.0)
	hop.pos = global_position + Vector3(0, 0.6, 0)
	var away: float = global_position.distance_to(main.player.global_position)
	for i in kites:
		kites[i].visible = false
	if adrift > 0.0:
		# Up, and off home, once nobody's in it.
		adrift -= delta
		global_position += Vector3(0, 5.5 * delta, 0) + wind_at(global_position.y) * delta
		if adrift <= 0.0:
			_go_home()
	elif away > 170.0 and global_position.distance_to(berth) > 3.0:
		_go_home()
	if away < 240.0:
		_place()


func _go_home() -> void:
	global_position = berth
	v = Vector3.ZERO
	landed = true
	adrift = 0.0


# ---------------------------------------------------------------- kites

func _catch() -> void:
	for i in kites:
		var n: Node3D = kites[i]
		if got.has(i):
			n.visible = false
			continue
		n.visible = true
		var rest: Vector3 = n.get_meta("rest")
		var me := global_position + Vector3(0, 3.0, 0)
		var pull: Vector3 = n.get_meta("pull", Vector3.ZERO)
		var near := smoothstep(PULL + 8.0, PULL - 8.0, me.distance_to(rest))
		pull = pull.lerp((me - rest) * near * 0.7, 0.03)
		n.set_meta("pull", pull)
		n.global_position = rest + pull + Vector3(1.6 * sin(t * 0.5 + i), 0.8 * sin(t * 0.8 + i * 2.0), 1.6 * cos(t * 0.43 + i))
		n.rotation = Vector3(0.25, main.wind_angle + PI + 0.3 * sin(t * 0.7 + i), 0.18 * sin(t * 1.4 + i))
		var d := n.global_position - (global_position + Vector3(0, 2.0, 0))
		# The bag'll do. You can reach up.
		if Vector2(d.x, d.z).length() < CATCH and d.y > -4.0 and d.y < 13.0:
			_got(i)


func _got(i: int) -> void:
	got.append(i)
	main.glass += 25
	main.play_sfx("win")
	main.spawn_burst(kites[i].global_position, CLOTH[[1, 3, 5][i % 3]], 24, 0.2)
	var pages: Array = [str(KITES[i][3]) + "\n\n(A very old kite, with a tag on it. %d of %d.  +25 doubloons)" % [got.size(), KITES.size()]]
	if got.size() == KITES.size():
		main.glass += 200
		main.might.iron += 6
		_tie_one_on()
		pages.append("That's all of them. You tie one to the stern of your boat, where it can be seen from a long way off.\n(+200 doubloons, +6 storm iron. Old Wren, on Breezy Isle, might like to see it.)")
	main.save_game()
	main.open_dialog("", pages)


# ---------------------------------------------------------------- the ladder

func _draw_ladder() -> void:
	## Which way it's blowing at every height. Up the page is the way you're looking.
	if main.state != "play":
		return
	var size := ladder.get_viewport_rect().size
	var x := size.x - 62.0
	var top := 128.0
	var tall := size.y - top - 218.0
	var y := func(h: float) -> float: return top + tall * (1.0 - clampf(h / TOP, 0.0, 1.0))
	Kit.panel(ladder, "card", Rect2(x - 42, top - 26, 84, tall + 50))
	var low: float = y.call(maxf(floor_, 0.0))
	if low < top + tall - 1.0:
		ladder.draw_rect(Rect2(x - 34, low, 68, top + tall - low), Color(0.44, 0.34, 0.25, 0.75))
	ladder.draw_rect(Rect2(x - 34, top + tall, 68, 6), Color(0.20, 0.48, 0.60))
	var yaw: float = main.cam_rig.yaw
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	for k in 9:
		var h := 6.0 + k * 12.0
		var w := wind_at(h).normalized()
		var dir := Vector2(w.dot(right), -w.dot(fwd))
		var c := Vector2(x + 12, y.call(h))
		var here := clampf(1.0 - absf(global_position.y - h) / 9.0, 0.0, 1.0)
		# The one that's going your way's worth pointing out.
		var tint := Kit.DIM.lerp(Color(0.55, 0.92, 0.50), smoothstep(0.75, 0.97, -dir.y)).lerp(Kit.GOLD, here * 0.6)
		var side := dir.orthogonal()
		ladder.draw_line(c - dir * 10.0, c + dir * 6.0, tint, 2.6, true)
		ladder.draw_colored_polygon(PackedVector2Array([c + dir * 13.0, c + dir * 3.0 + side * 5.5, c + dir * 3.0 - side * 5.5]), tint)
	# Where she is, and where it's about to be unpleasant.
	if main.airship.built and main.airship.global_position.distance_to(global_position) < 230.0:
		var s := Vector2(x + 12, y.call(main.airship.ALT))
		ladder.draw_line(s + Vector2(-26, 0), s + Vector2(24, 0), Color(CLOTH[1], 0.8), 2.0, true)
	for q in main.airship.bursts:
		var k: float = clampf(1.0 - q.t / main.airship.FUSE, 0.0, 1.0)
		var hi: float = y.call(q.at.y + main.airship.BLAST - 1.4)
		var lo: float = y.call(q.at.y - main.airship.BLAST - 1.4)
		ladder.draw_rect(Rect2(x - 34, hi, 68, lo - hi), Color(1.0, 0.24, 0.14, 0.14 + 0.34 * k))
		ladder.draw_rect(Rect2(x - 34, hi, 68, lo - hi), Color(1.0, 0.42, 0.24, 0.55), false, 1.5)
	# You.
	var me := Vector2(x - 20, y.call(global_position.y))
	ladder.draw_line(Vector2(x - 34, me.y), Vector2(x - 4, me.y), Color(Kit.PARCH, 0.55), 1.5, true)
	ladder.draw_circle(me + Vector2(0, -3), 7.5, CLOTH[1])
	ladder.draw_circle(me + Vector2(0, -3), 3.4, CLOTH[0])
	ladder.draw_rect(Rect2(me + Vector2(-2.5, 6), Vector2(5, 4)), Color(0.66, 0.48, 0.29))
	Kit.text(ladder, Vector2(x - 42, top - 7), "%d m" % int(maxf(global_position.y - maxf(floor_, 0.0), 0.0)), 16, Kit.PARCH, HORIZONTAL_ALIGNMENT_CENTER, 84)


# ---------------------------------------------------------------- keeping it

func pack() -> Dictionary:
	return {"owned": owned, "got": got, "spoke": spoke, "told": told}


func unpack(d: Dictionary) -> void:
	owned = bool(d.get("owned", false))
	spoke = bool(d.get("spoke", false))
	told = bool(d.get("told", false))
	got = []
	for i in d.get("got", []):
		if int(i) >= 0 and int(i) < KITES.size() and not got.has(int(i)):
			got.append(int(i))
	if got.size() == KITES.size():
		_tie_one_on.call_deferred()
