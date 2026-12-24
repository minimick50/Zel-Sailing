extends RefCounted
## The Driftmarket Players have got hold of the first daybook. They've cut everybody out of card,
## put a lamp behind a sheet, and B. Flounce is doing the talking. Three parts, one every four pages.

const Toon = preload("res://scripts/toon.gd")
const Fighter = preload("res://scripts/fighter.gd")
const Rig = preload("res://scripts/rig.gd")
const ScreenShader = preload("res://shaders/screen.gdshader")
const AT := Vector3(-1700, 240, -2300)
const WHO := "B. Flounce"

var main: Node
var s: CanvasLayer             # scenes
var box: Node3D
var sheet: ShaderMaterial
var bits: Array = []           # [node, how it moves (called with time and delta)]
var dim := 1.0


# ---------------------------------------------------------------- the theatre

func _build() -> void:
	box = Node3D.new()
	box.position = AT
	s.stage().add_child(box)
	bits = []
	var screen := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(9.6, 5.4)
	screen.mesh = q
	sheet = ShaderMaterial.new()
	sheet.shader = ScreenShader
	screen.material_override = sheet
	screen.position = Vector3(0, 2.7, 0)
	box.add_child(screen)
	# The frame, the curtains, and the backs of three heads who've paid.
	var wood := Color(0.20, 0.11, 0.08)
	var red := Color(0.34, 0.06, 0.07)
	for p in [[Vector3(11.4, 0.7, 0.5), Vector3(0, -0.12, 0.5)], [Vector3(11.4, 0.8, 0.5), Vector3(0, 5.62, 0.5)], [Vector3(0.7, 6.4, 0.5), Vector3(-5.05, 2.7, 0.5)], [Vector3(0.7, 6.4, 0.5), Vector3(5.05, 2.7, 0.5)]]:
		_flat(Toon.box(p[0]), wood, p[1])
	for side in [-1.0, 1.0]:
		for k in 5:
			_flat(Toon.cyl(0.17, 0.21, 5.6, 8), red.darkened(0.16 * float(k % 2)), Vector3(side * (4.72 - k * 0.24), 2.7, 0.72 + 0.05 * float(k % 2)))
	for k in 11:
		_flat(Toon.sphere(0.52, 12, 7), red.darkened(0.16 * float(k % 2)), Vector3(-4.6 + k * 0.92, 5.34, 0.80), Vector3(1.0, 0.8, 0.4))
	for k in 5:
		var x: float = [-3.4, -1.9, 0.3, 2.0, 3.7][k]
		var h: float = [0.0, -0.18, 0.05, -0.24, -0.05][k]
		_flat(Toon.sphere(0.42, 14, 8), Color(0.035, 0.025, 0.03), Vector3(x, 0.10 + h, 2.6), Vector3(0.9, 1.05, 0.9))
		_flat(Toon.sphere(0.75, 14, 8), Color(0.035, 0.025, 0.03), Vector3(x, -0.72 + h, 2.6), Vector3(1.0, 0.8, 0.7))
		if k in [1, 4]:
			_flat(Toon.cyl(0.62, 0.62, 0.05, 16), Color(0.035, 0.025, 0.03), Vector3(x, 0.40 + h, 2.6))
			_flat(Toon.cyl(0.36, 0.40, 0.34, 14), Color(0.035, 0.025, 0.03), Vector3(x, 0.55 + h, 2.6))


func _flat(m: Mesh, c: Color, at: Vector3, scl := Vector3.ONE, to: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _card(c)
	mi.position = at
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(to if to != null else box).add_child(mi)
	return mi


static var _cards := {}

static func _card(c: Color) -> StandardMaterial3D:
	if not _cards.has(c):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_fog = true
		m.albedo_color = c
		_cards[c] = m
	return _cards[c]


const INK := Color(0.085, 0.045, 0.035)
const TEAL := Color(0.16, 0.62, 0.58)      # oiled paper lets a bit of colour through
const EMBER := Color(0.92, 0.36, 0.10)
const STORM := Color(0.30, 0.22, 0.42)


func clear_stage() -> void:
	for q in bits:
		if is_instance_valid(q[0]):
			q[0].queue_free()
	bits = []


func puppet(at: Vector3, how := Callable(), rods := 1) -> Node3D:
	## Something on a stick. `how` is told the time and moves it.
	var n := Node3D.new()
	n.position = at + Vector3(0, 0, 0.12 + 0.02 * bits.size())
	box.add_child(n)
	for k in rods:
		_flat(Toon.box(Vector3(0.028, 6.0, 0.01)), INK, Vector3((k - (rods - 1) * 0.5) * 0.5, -3.0, 0.0), Vector3.ONE, n)
	bits.append([n, how, n.position])
	return n


func cutout(n: Node3D, model: String, at := Vector3.ZERO, scl := 1.0, yaw := 0.0, c := INK) -> MeshInstance3D:
	## One of the game's own models, flat as a pancake.
	var hold := Node3D.new()
	hold.position = at
	hold.scale = Vector3(1, 1, 0.02)
	n.add_child(hold)
	return _flat(Toon.model(model), c, Vector3.ZERO, Vector3.ONE * scl, hold) if yaw == 0.0 else _turned(hold, model, scl, yaw, c)


func _turned(hold: Node3D, model: String, scl: float, yaw: float, c: Color) -> MeshInstance3D:
	var mi := _flat(Toon.model(model), c, Vector3.ZERO, Vector3.ONE * scl, hold)
	mi.rotation.y = yaw
	return mi


func cut_poly(n: Node3D, pts: Array, c := INK, z := 0.0) -> MeshInstance3D:
	## Straight out of a sheet, with scissors.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var poly := PackedVector2Array(pts)
	for i in Geometry2D.triangulate_polygon(poly):
		st.add_vertex(Vector3(poly[i].x, poly[i].y, z))
	return _flat(st.commit(), c, Vector3.ZERO, Vector3.ONE, n)


func person(at: Vector3, who: String, act: String, face := 1.0, size := 0.62, how := Callable()) -> Node3D:
	var n := puppet(at, how)
	var hold := Node3D.new()
	hold.scale = Vector3(size, size, 0.02)
	n.add_child(hold)
	var f := Fighter.make(hold, who, "")
	f.rotation.y = -PI * 0.5 * face
	f.auto = false
	var black: Array = []
	for k in 16:
		black.append(INK)
	f.rig.mat.set_shader_parameter("pal", black)
	f.rig.mat.set_shader_parameter("has_face", false)
	f.rig.mat.set_shader_parameter("cast", false)
	f.rig.mat.set_shader_parameter("emission_color", Color(INK.r, INK.g, INK.b, 1.0))
	n.set_meta("f", f)
	n.set_meta("act", act)
	return n


func waves(y: float, speed: float, c: Color, z: float, high := 0.16) -> void:
	var n := Node3D.new()
	n.position = Vector3(0, y, z)
	box.add_child(n)
	var pts: Array = [Vector2(-8, -3)]
	for i in 65:
		var x := -8.0 + i * 0.25
		pts.append(Vector2(x, high * absf(sin(x * 1.9))))
	pts.append(Vector2(8, -3))
	cut_poly(n, pts, c)
	bits.append([n, func(u: float, _d: float) -> void:
		n.position.x = fposmod(u * speed, PI / 1.9) - 0.8
		n.position.y = y + 0.05 * sin(u * 1.6 + z * 20.0), n.position])


func hills(pts: Array, c := INK, z := 0.06) -> Node3D:
	var n := Node3D.new()
	box.add_child(n)
	cut_poly(n, pts, c, z)
	bits.append([n, Callable(), n.position])
	return n


func swirl(at: Vector3, size: float, c := INK, spin := 1.6) -> Node3D:
	## Wind, as it's drawn on maps.
	var n := puppet(at, Callable(), 0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 46:
		var a0 := k * 0.21
		var a1 := (k + 1) * 0.21
		var w0 := 0.075 * (1.0 - k / 50.0) * size
		var w1 := 0.075 * (1.0 - (k + 1) / 50.0) * size
		var r0 := size * (1.0 - k / 50.0)
		var r1 := size * (1.0 - (k + 1) / 50.0)
		var p := [Vector3(cos(a0), sin(a0), 0) * (r0 + w0), Vector3(cos(a1), sin(a1), 0) * (r1 + w1), Vector3(cos(a1), sin(a1), 0) * (r1 - w1), Vector3(cos(a0), sin(a0), 0) * (r0 - w0)]
		for v in [p[0], p[1], p[2], p[0], p[2], p[3]]:
			st.add_vertex(v)
	var m := _flat(st.commit(), c, Vector3.ZERO, Vector3.ONE, n)
	var home := n.position
	bits[-1][1] = func(u: float, d: float) -> void:
		m.rotation.z -= spin * d
		n.position = home + Vector3(0.16 * sin(u * 1.3 + at.x), 0.10 * sin(u * 1.9 + at.y), 0)
	return n


func live(u: float, delta: float) -> void:
	for q in bits:
		if not is_instance_valid(q[0]):
			continue
		if (q[1] as Callable).is_valid():
			q[1].call(u, delta)
		var n: Node3D = q[0]
		if n.has_meta("f"):
			n.get_meta("f").animate(delta, n.get_meta("act"), n.get_meta("pace", 0.0))
	sheet.set_shader_parameter("glow", dim)


func jig(n: Node3D, much := 0.05, fast := 5.0) -> Callable:
	## The way anything moves when it's on the end of a stick.
	return func(u: float, _d: float) -> void:
		n.rotation.z = much * sin(u * fast)


func slide(from: Vector3, to: Vector3, secs: float, hop := 0.06, wait := 0.0) -> Callable:
	## On from the wings, a bit at a time.
	return func(u: float, _d: float) -> Vector3:
		var k := clampf((u - wait) / secs, 0.0, 1.0)
		return from.lerp(to, k) + Vector3(0, hop * absf(sin((u - wait) * 7.0)) * float(k > 0.0 and k < 1.0), 0)


func _on(n: Node3D, from: Vector3, to: Vector3, secs: float, wait := 0.0, hop := 0.06, lean := 0.05) -> void:
	var z := n.position.z
	var go := slide(from, to, secs, hop, wait)
	for q in bits:
		if q[0] == n:
			q[1] = func(u: float, d: float) -> void:
				var at: Vector3 = go.call(u, d)
				n.position = Vector3(at.x, at.y, z)
				var moving: bool = u > wait and u < wait + secs
				n.rotation.z = lean * sin(u * (9.0 if moving else 2.4)) * (1.0 if moving else 0.35)
	n.position = Vector3(from.x, from.y, z)


# ---------------------------------------------------------------- the plays

func _shot(words: String, dress: Callable, secs := 0.0, close := 0.0, light := 1.0) -> Dictionary:
	var eye := AT + Vector3(0, 2.62, 8.9 - close)
	return {"t": secs if secs > 0.0 else 2.6 + words.length() * 0.050, "from": eye + Vector3(-0.12, 0.05, 0.15), "to": eye + Vector3(0.12, 0, -0.35), "look": AT + Vector3(0, 2.62, 0), "fov": 37.0, "who": WHO, "say": words, "dip": true,
		"do": func():
			if box == null or not is_instance_valid(box):
				_build()
			clear_stage()
			dim = light
			dress.call(),
		"each": live}


func _show_card(part: String, title: String) -> Dictionary:
	var c := _shot("", func(): pass, 4.4)
	c.erase("say")
	c.erase("who")
	c["title"] = title
	c["line"] = "The Driftmarket Players, with a lamp and some card. " + part
	c["cue"] = "puppet"
	c["sfx"] = [[0.5, "clink"], [1.6, "creak1"]]
	return c


func part1() -> Array:
	box = null
	return [_show_card("Part the First.", "How the Wind Was Tidied Away"),
		_shot("Once, the wind went where it liked. It took hats. It took tents. It took the man holding the tent.", func():
			hills([Vector2(-6, -1), Vector2(-6, 0.9), Vector2(-3, 1.3), Vector2(-1, 1.05), Vector2(2, 1.25), Vector2(6, 0.8), Vector2(6, -1)])
			for k in 4:
				swirl(Vector3(-3.4 + k * 2.2, 3.9 + 0.4 * sin(k * 2.0), 0), 0.42 + 0.12 * float(k % 2))
			var tent := puppet(Vector3(0, 1.2, 0))
			cutout(tent, "tent_a", Vector3.ZERO, 0.42)
			_on(tent, Vector3(-2.0, 1.15, 0), Vector3(5.5, 4.4, 0), 4.0, 1.6, 0.25, 0.5)
			var man := person(Vector3(0, 1.2, 0), "ollie", "wave", -1.0, 0.55)
			_on(man, Vector3(-0.6, 1.10, 0), Vector3(6.6, 3.9, 0), 4.0, 1.9, 0.25, 0.7)
			person(Vector3(2.6, 1.15, 0), "quill", "cower", 1.0, 0.55)),
		_shot("So some people came who were good with their hands, and they decided that the wind was the problem.", func():
			waves(0.8, 0.5, INK, 0.05)
			var boat := puppet(Vector3.ZERO, Callable(), 2)
			cutout(boat, "skiff_hull", Vector3(0, 0.25, 0), 0.30, PI * 0.5)
			cut_poly(boat, [Vector2(-0.1, 0.5), Vector2(-0.1, 2.0), Vector2(0.95, 0.75)])
			_on(boat, Vector3(-5.4, 1.0, 0), Vector3(0.2, 1.0, 0), 5.5, 0.2, 0.05, 0.07)
			for k in 3:
				var p := person(Vector3.ZERO, ["tamsin", "quill", "clinker"][k], ["lookout", "idle", "wave"][k], 1.0, 0.36)
				_on(p, Vector3(-6.0 + k * 0.52, 1.36, 0), Vector3(-0.4 + k * 0.52, 1.36, 0), 5.5, 0.2, 0.05, 0.07)
			hills([Vector2(3.0, -1), Vector2(3.4, 1.3), Vector2(4.2, 1.6), Vector2(6, 1.5), Vector2(6, -1)])),
		_shot("They built a windmill, to use some of it up. The wind did not notice. There was a great deal of flour.", func():
			hills([Vector2(-6, -1), Vector2(-6, 0.9), Vector2(0, 1.2), Vector2(6, 0.9), Vector2(6, -1)])
			var mill := puppet(Vector3(-1.4, 1.1, 0), Callable(), 0)
			cutout(mill, "wm_core", Vector3.ZERO, 0.46)
			cutout(mill, "wm_stone", Vector3.ZERO, 0.46)
			cutout(mill, "wm_cap_a", Vector3.ZERO, 0.46)
			var hub := puppet(Vector3(-1.4, 3.65, 0), Callable(), 0)
			for k in 4:
				var arm := Node3D.new()
				arm.rotation.z = k * PI * 0.5
				hub.add_child(arm)
				cut_poly(arm, [Vector2(-0.03, 0), Vector2(-0.03, 1.5), Vector2(0.34, 1.5), Vector2(0.34, 0.35), Vector2(0.03, 0.3), Vector2(0.03, 0)])
			bits[-1][1] = func(u: float, _d: float) -> void: hub.rotation.z = -u * (0.8 + u * 0.55)
			for k in 7:
				var bag := puppet(Vector3.ZERO)
				_flat(Toon.sphere(0.24, 12, 7), INK, Vector3(0, 0.2, 0), Vector3(1, 0.95, 0.05), bag)
				_flat(Toon.box(Vector3(0.12, 0.12, 0.01)), INK, Vector3(0, 0.44, 0), Vector3.ONE, bag)
				_on(bag, Vector3(5.6, 1.1, 0), Vector3(3.4 - (k % 4) * 0.52 + (k / 4) * 0.26, 1.02 + (k / 4) * 0.42, 0), 0.8, 0.5 + k * 0.55)),
		_shot("They moved the workshop into a cave. There was a toad in it. The toad liked the tools.", func():
			hills([Vector2(-6, -1), Vector2(-6, 5.6), Vector2(6, 5.6), Vector2(6, -1), Vector2(4.4, -1), Vector2(4.2, 2.6), Vector2(2.6, 4.2), Vector2(0, 4.7), Vector2(-2.8, 4.1), Vector2(-4.3, 2.4), Vector2(-4.5, -1)], INK, 0.04)
			hills([Vector2(-6, -1), Vector2(-6, 0.95), Vector2(6, 0.95), Vector2(6, -1)])
			var toad := puppet(Vector3.ZERO)
			cutout(toad, "toad", Vector3.ZERO, 1.05, -PI * 0.5)
			_on(toad, Vector3(-4.0, 0.95, 0), Vector3(-1.0, 0.95, 0), 3.2, 0.8, 0.35, 0.08)
			person(Vector3(1.5, 0.95, 0), "clinker", "hammer", -1.0, 0.66)
			var anvil := puppet(Vector3(0.75, 0.95, 0), Callable(), 0)
			cutout(anvil, "dg_anvil", Vector3.ZERO, 0.62)),
		_shot("So somebody made it a little crown, out of a gear. Nobody had ever seen anything so pleased.", func():
			hills([Vector2(-6, -1), Vector2(-6, 0.95), Vector2(6, 0.95), Vector2(6, -1)])
			var toad := puppet(Vector3(0, 0.95, 0))
			cutout(toad, "toad", Vector3.ZERO, 2.1, -PI * 0.5)
			var home := toad.position
			bits[-1][1] = func(u: float, _d: float) -> void:
				toad.position.y = home.y + (0.30 * absf(sin(u * 4.4)) if u > 3.0 else 0.0)
				toad.rotation.z = 0.05 * sin(u * 4.4) if u > 3.0 else 0.0
			var crown := puppet(Vector3.ZERO, Callable(), 0)
			cut_poly(crown, [Vector2(-0.52, 0), Vector2(-0.62, 0.62), Vector2(-0.30, 0.34), Vector2(0, 0.78), Vector2(0.30, 0.34), Vector2(0.62, 0.62), Vector2(0.52, 0)], EMBER)
			var z := crown.position.z
			bits[-1][1] = func(u: float, _d: float) -> void:
				var k := smoothstep(0.6, 2.8, u)
				crown.position = Vector3(0.62, lerpf(5.4, 3.02, k) + (0.30 * absf(sin(u * 4.4)) if u > 3.0 else 0.0), z)
				crown.rotation.z = 0.10 * sin(u * 3.0) * (1.0 - k) - 0.10, 0.0, 1.2),
		_shot("And they put it in a shed. It took eleven of them, and a sack. That morning, you could hear people hanging out washing.", func():
			waves(0.6, 0.12, INK, 0.05, 0.06)
			hills([Vector2(-6, -1), Vector2(-6, 1.0), Vector2(6, 1.0), Vector2(6, -1)])
			var shed := puppet(Vector3(2.4, 1.0, 0))
			_shed(shed)
			bits[-1][1] = func(u: float, _d: float) -> void:
				var full := smoothstep(2.6, 3.6, u)
				shed.scale = Vector3(1.0 + full * 0.06 * sin(u * 9.0), 1.0 - full * 0.05 * sin(u * 9.0), 1.0)
				shed.rotation.z = full * 0.03 * sin(u * 13.0)
			for k in 4:
				var w := swirl(Vector3(0, 3, 0), 0.42, STORM, 4.0)
				var z := w.position.z
				bits[-1][1] = func(u: float, _d: float) -> void:
					var a := smoothstep(0.2 + k * 0.4, 2.0 + k * 0.4, u)
					w.position = Vector3(lerpf(-4.6, 2.4, a), 2.6 + 0.8 * sin(u * 2.0 + k) * (1.0 - a) - 0.9 * a, z)
					w.scale = Vector3.ONE * lerpf(1.2, 0.1, a)
					w.visible = a < 0.98
			var line := puppet(Vector3(0, 0, 0), Callable(), 0)
			_flat(Toon.box(Vector3(3.0, 0.02, 0.01)), INK, Vector3(-2.2, 2.3, 0), Vector3.ONE, line)
			for k in 4:
				_flat(Toon.box(Vector3(0.34, 0.46 - 0.1 * float(k % 2), 0.01)), INK, Vector3(-3.3 + k * 0.72, 2.05, 0), Vector3.ONE, line), 0.0, 0.0, 1.08)]


func _shed(on: Node3D) -> Node3D:
	## Four walls, a roof, and a door that opens.
	cut_poly(on, [Vector2(-0.80, 0), Vector2(-0.80, 1.25), Vector2(0, 1.85), Vector2(0.80, 1.25), Vector2(0.80, 0)])
	var door := Node3D.new()
	door.position = Vector3(-0.30, 0.02, 0.05)
	on.add_child(door)
	cut_poly(door, [Vector2(0, 0), Vector2(0, 0.98), Vector2(0.60, 0.98), Vector2(0.60, 0)], TEAL)
	_flat(Toon.sphere(0.05, 8, 5), EMBER, Vector3(0.50, 0.50, 0.03), Vector3(1, 1, 0.2), door)
	return door


func part2() -> Array:
	box = null
	return [_show_card("Part the Second.", "Where Did It Go, Though"),
		_shot("It was lovely. It was so lovely that nobody asked where they'd put it all.", func():
			waves(0.8, 0.06, INK, 0.05, 0.03)
			var boat := puppet(Vector3(-1.2, 1.0, 0), Callable(), 2)
			cutout(boat, "skiff_hull", Vector3(0, 0.25, 0), 0.30, PI * 0.5)
			cut_poly(boat, [Vector2(-0.1, 0.5), Vector2(-0.1, 2.0), Vector2(0.18, 0.7)])
			var p := person(Vector3(-1.5, 1.36, 0), "ollie", "sit", 1.0, 0.42)
			p.get_child(1).rotation.z = 0.0
			_flat(Toon.sphere(0.55, 20, 10), Color(0.98, 0.72, 0.30), Vector3(3.0, 3.9, 0.05), Vector3(1, 1, 0.02), puppet(Vector3.ZERO, Callable(), 0))),
		_shot("They built a forge, too hot for people, and a foreman to run it. He was extremely keen. They forgot to tell him to stop.", func():
			hills([Vector2(-6, -1), Vector2(-6, 1.1), Vector2(-3.6, 1.1), Vector2(-2.5, 3.6), Vector2(-1.7, 3.6), Vector2(-0.7, 1.1), Vector2(6, 1.1), Vector2(6, -1)])
			for k in 5:
				var ember := puppet(Vector3.ZERO, Callable(), 0)
				_flat(Toon.sphere(0.10 + 0.03 * k, 8, 5), EMBER, Vector3.ZERO, Vector3(1, 1, 0.05), ember)
				var z := ember.position.z
				bits[-1][1] = func(u: float, _d: float) -> void: ember.position = Vector3(-2.1 + 0.35 * sin(u * 2.0 + k), 3.6 + fposmod(u * 0.7 + k * 0.33, 1.7), z)
			var boss := puppet(Vector3(1.7, 1.1, 0))
			cutout(boss, "foreman", Vector3.ZERO, 0.62, -0.5)
			bits[-1][1] = func(u: float, _d: float) -> void:
				boss.rotation.z = 0.06 * sin(u * 6.0)
				boss.position.y = 1.1 + 0.14 * absf(sin(u * 6.0))),
		_shot("A hawk moved in on top of what was left. It was a normal size on Tuesday.", func():
			hills([Vector2(-1.0, -1), Vector2(-0.6, 2.2), Vector2(-0.8, 2.4), Vector2(0.8, 2.4), Vector2(0.6, 2.2), Vector2(1.0, -1)])
			for k in 3:
				swirl(Vector3(-2.6 + k * 2.6, 1.2 + 0.4 * float(k % 2), 0), 0.34, INK, 2.4)
			var hawk := puppet(Vector3(0, 2.4, 0))
			cutout(hawk, "thunderhawk", Vector3.ZERO, 0.42, -0.35)
			bits[-1][1] = func(u: float, _d: float) -> void:
				hawk.scale = Vector3.ONE * (0.18 + 0.95 * smoothstep(0.5, 5.2, u))
				hawk.position.y = 2.42 + 0.05 * sin(u * 3.0)),
		_shot("With no wind to push it along, the north stopped. The Jarl came down to complain, and while he was complaining, he stopped as well.", func():
			hills([Vector2(-6, -1), Vector2(-6, 1.2), Vector2(6, 1.2), Vector2(6, -1)])
			var hall := puppet(Vector3(-3.0, 1.15, 0), Callable(), 0)
			cutout(hall, "longhouse", Vector3.ZERO, 1.15, 0.0)
			var jarl := person(Vector3.ZERO, "jarl", "roar", 1.0, 0.64)
			_on(jarl, Vector3(-1.4, 1.2, 0), Vector3(1.0, 1.2, 0), 2.6, 0.2, 0.08, 0.06)
			person(Vector3(2.6, 1.2, 0), "quill", "idle", -1.0, 0.55)
			for k in 26:
				var fl := puppet(Vector3.ZERO, Callable(), 0)
				_flat(Toon.sphere(0.05, 6, 4), Color(1.0, 0.95, 0.82), Vector3.ZERO, Vector3(1, 1, 0.1), fl)
				var z := fl.position.z + 0.2
				bits[-1][1] = func(u: float, _d: float) -> void: fl.position = Vector3(-4.4 + fposmod(k * 1.37 + 0.25 * sin(u + k), 8.8), 5.2 - fposmod(u * (0.5 + 0.04 * (k % 5)) + k * 0.41, 4.0), z)
			var ice := puppet(Vector3(1.0, 1.2, 0), Callable(), 0)
			cut_poly(ice, [Vector2(-0.75, 0), Vector2(-0.62, 1.9), Vector2(-0.1, 2.25), Vector2(0.55, 1.95), Vector2(0.78, 0)], Color(0.46, 0.66, 0.72))
			bits[-1][1] = func(u: float, _d: float) -> void:
				ice.visible = u > 3.6
				if u > 3.6: jarl.set_meta("act", "stagger" if u < 3.7 else "still")),
		_shot("And then a man came, with a very neat hat, and asked if he could rent the shed. They said there was something in it. He said he'd take it as seen.", func():
			hills([Vector2(-6, -1), Vector2(-6, 1.0), Vector2(6, 1.0), Vector2(6, -1)])
			var shed := puppet(Vector3(2.4, 1.0, 0))
			_shed(shed)
			bits[-1][1] = func(u: float, _d: float) -> void: shed.rotation.z = 0.03 * sin(u * 13.0)
			var man := person(Vector3.ZERO, "redmane", "idle", 1.0, 0.64)
			_on(man, Vector3(-4.6, 1.0, 0), Vector3(-0.6, 1.0, 0), 3.0, 0.2, 0.06, 0.04)
			person(Vector3(0.7, 1.0, 0), "quill", "idle", -1.0, 0.60)
			var paper := puppet(Vector3(-0.1, 2.9, 0), Callable(), 0)
			_flat(Toon.box(Vector3(0.7, 0.95, 0.01)), INK, Vector3.ZERO, Vector3.ONE, paper)
			bits[-1][1] = func(u: float, _d: float) -> void:
				paper.visible = u > 3.6
				paper.rotation.z = 0.08 * sin(u * 2.0))]


func part3() -> Array:
	box = null
	return [_show_card("Part the Last.", "Sorry About the Toad"),
		_shot("He paid them an egg. He hadn't got an egg. He said he'd owe them. And he opened the door.", func():
			hills([Vector2(-6, -1), Vector2(-6, 1.0), Vector2(6, 1.0), Vector2(6, -1)])
			var shed := puppet(Vector3(1.6, 1.0, 0))
			var door := _shed(shed)
			bits[-1][1] = func(u: float, _d: float) -> void:
				door.rotation.y = -1.9 * smoothstep(3.0, 3.3, u)
				shed.rotation.z = 0.05 * sin(u * 17.0) * (1.0 - smoothstep(3.0, 5.0, u))
			var man := person(Vector3(-0.2, 1.0, 0), "redmane", "idle", 1.0, 0.64)
			bits[-1][1] = func(u: float, _d: float) -> void:
				var a := smoothstep(3.2, 4.6, u)
				man.position.x = -0.2 - 5.4 * a
				man.position.y = 1.0 + 1.6 * sin(a * PI)
				man.rotation.z = 3.4 * a
			for k in 5:
				var w := swirl(Vector3(1.6, 1.8, 0), 0.5, STORM, 5.0)
				var z := w.position.z
				bits[-1][1] = func(u: float, _d: float) -> void:
					var a := clampf((u - 3.1 - k * 0.22) / 1.8, 0.0, 1.0)
					w.visible = a > 0.0
					w.position = Vector3(1.6 - 7.0 * a, 1.7 + 0.5 * k * a + 0.4 * sin(u * 5.0 + k), z)
					w.scale = Vector3.ONE * (0.3 + 1.2 * a), 0.0, 0.0, 0.86),
		_shot("It leaned on the sea. The sea leaned on a town. They heard the bells go under.", func():
			for k in 4:
				var h := puppet(Vector3.ZERO, Callable(), 0)
				cutout(h, ["quiet_house_a", "steeple", "quiet_house_a", "quiet_house_a"][k], Vector3.ZERO, [0.42, 0.40, 0.48, 0.38][k])
				var x: float = [-2.9, -0.9, 0.9, 2.7][k]
				var z := h.position.z
				bits[-1][1] = func(u: float, _d: float) -> void: h.position = Vector3(x, 1.4 - 2.6 * smoothstep(1.4, 6.0, u) + 0.02 * sin(u * 5.0 + k), z)
			waves(1.5, 0.7, STORM.darkened(0.35), 0.6, 0.22)
			waves(1.1, -0.5, INK, 0.7, 0.26)
			var bell := puppet(Vector3(3.4, 4.5, 0), Callable(), 0)
			for k in 2:
				swirl(Vector3(-3.2 + k * 1.3, 4.2, 0), 0.5, STORM, 3.0), 0.0, 0.0, 0.82),
		_shot("It had come out all at once, and it had come out ANGRY. And it went into the first thing it found that was wearing a crown.", func():
			hills([Vector2(-6, -1), Vector2(-6, 0.95), Vector2(6, 0.95), Vector2(6, -1)])
			var toad := puppet(Vector3(0, 0.95, 0))
			cutout(toad, "toad", Vector3.ZERO, 1.0, -PI * 0.5)
			var crown := Node3D.new()
			crown.position = Vector3(0.30, 1.00, 0.04)
			crown.scale = Vector3.ONE * 0.48
			toad.add_child(crown)
			cut_poly(crown, [Vector2(-0.52, 0), Vector2(-0.62, 0.62), Vector2(-0.30, 0.34), Vector2(0, 0.78), Vector2(0.30, 0.34), Vector2(0.62, 0.62), Vector2(0.52, 0)], EMBER)
			var home := toad.position
			bits[-1][1] = func(u: float, _d: float) -> void:
				toad.position = home + Vector3(0.05 * sin(u * 37.0), 0.0, 0) * smoothstep(1.8, 5.0, u)
				toad.scale = Vector3.ONE * (1.0 + 0.5 * smoothstep(3.4, 6.2, u))
			for k in 6:
				var w := swirl(Vector3(0, 3, 0), 0.6, STORM, 5.0)
				var z := w.position.z
				var turn: Callable = bits[-1][1]
				bits[-1][1] = func(u: float, d: float) -> void:
					turn.call(u, d)
					var a := k * TAU / 6.0 + u * 1.1
					var r := lerpf(5.0, 0.2, smoothstep(0.2, 5.4, u))
					w.position = Vector3(cos(a) * r, 1.9 + sin(a) * r * 0.55, z)
					w.scale = Vector3.ONE * lerpf(1.2, 0.4, smoothstep(2.0, 5.4, u)), 0.0, 0.0, 0.7),
		_shot("He only ever wanted to help. He liked the tools. He'd been going to ask if anybody needed anything passing.", func():
			hills([Vector2(-6, -1), Vector2(-6, 0.7), Vector2(6, 0.7), Vector2(6, -1)])
			for k in 2:
				var c := puppet(Vector3(-2.6 + k * 5.2, 4.3, 0), Callable(), 0)
				cutout(c, "cloud_a", Vector3.ZERO, 0.42, 0.0, STORM)
				bits[-1][1] = func(u: float, _d: float) -> void: c.position.x = (-2.6 + k * 5.2) * (1.0 - 0.10 * sin(u * 0.4))
			var king := puppet(Vector3(0, 0.7, 0), Callable(), 2)
			cutout(king, "toad", Vector3.ZERO, 3.1, -PI * 0.5)
			var crown := Node3D.new()
			crown.position = Vector3(0.95, 3.05, 0.04)
			crown.scale = Vector3.ONE * 1.35
			king.add_child(crown)
			cut_poly(crown, [Vector2(-0.52, 0), Vector2(-0.62, 0.62), Vector2(-0.30, 0.34), Vector2(0, 0.78), Vector2(0.30, 0.34), Vector2(0.62, 0.62), Vector2(0.52, 0)], EMBER)
			bits[-1][1] = func(u: float, _d: float) -> void: king.rotation.z = 0.02 * sin(u * 1.4)
			var man := person(Vector3(-3.3, 0.7, 0), "quill", "cower", 1.0, 0.42), 0.0, 0.0, 0.74),
		_shot("Anyway. That's who's up there. And the man with the neat hat went home, and got out his piece of paper, and very carefully crossed out 'shed'.", func():
			hills([Vector2(-6, -1), Vector2(-6, 0.95), Vector2(6, 0.95), Vector2(6, -1)])
			var toad := puppet(Vector3(0.6, 0.95, 0))
			cutout(toad, "toad", Vector3.ZERO, 0.8, -PI * 0.5)
			bits[-1][1] = jig(toad, 0.03, 1.6)
			var crown := Node3D.new()
			crown.position = Vector3(0.24, 0.80, 0.04)
			crown.scale = Vector3.ONE * 0.38
			toad.add_child(crown)
			cut_poly(crown, [Vector2(-0.52, 0), Vector2(-0.62, 0.62), Vector2(-0.30, 0.34), Vector2(0, 0.78), Vector2(0.30, 0.34), Vector2(0.62, 0.62), Vector2(0.52, 0)], EMBER), 0.0, 1.4, 0.92),
		_shot("(The lamp goes out. Somebody in the second row blows their nose.)", func():
			var lamp := puppet(Vector3.ZERO, func(u: float, _d: float) -> void: dim = maxf(0.92 - u * 0.42, 0.0), 0), 4.6)]
