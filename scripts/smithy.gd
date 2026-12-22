extends Node3D
## Clinker's Rock: a forge, a chimney and Ma Clinker, who will make anything you
## carry better if you bring her storm iron. The hunt board stands outside.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Gear = preload("res://scripts/gear.gd")
const FX = preload("res://scripts/fx.gd")
const TuftScript = preload("res://scripts/tuft.gd")

const POS := Vector3(-88, 0, 40)
const AT := Vector3(-2.4, 1.83, 0.4)          # the smithy itself, its open front to the east
const YAW := -PI * 0.5
const SAY := {
	"blade": ["There. That'll take an edge off a cliff.", "Mind the sharp end. That's most of it, now.", "I've put a bit of thunder in the fold. Don't lick it."],
	"coat": ["Double-stitched. If something bites through that, you've earned it.", "It'll be stiff for a week. So will whatever hits it."],
	"powder": ["Sieved it twice and only lost the one eyebrow.", "Keep it dry, keep it shut, keep it away from me."],
	"cannon": ["She'll kick like a mule in a cupboard. Hold on to something.", "Bored her out myself. You could post a goose down that."],
}

var main: Node
var body: StaticBody3D
var spark_t := 2.0
var fire: OmniLight3D
var told := 0


func build() -> void:
	body = main._island(POS, 12.0, false, "Clinker's Rock")
	var stone := {0: Color(0.50, 0.48, 0.47), 1: Color(0.33, 0.33, 0.37), 3: Color(0.44, 0.31, 0.22), 4: Color(0.28, 0.20, 0.16), 9: Color(0.24, 0.32, 0.40), 11: Color(0.24, 0.24, 0.28)}
	# No grass comes up through a floor she's swept.
	for c in main.get_children():
		if c.get_script() == TuftScript and _indoors(c.position - POS):
			c.queue_free()
	for c in body.get_children():
		if c.is_in_group("flowers") and _indoors(c.position):
			c.queue_free()
	_put("smithy", Vector3.ZERO, 0.0, 1.0, stone)
	_put("dg_forge", Vector3(0, 0.05, 0.62), 0.0, 0.80, {0: Color(0.42, 0.38, 0.37), 11: Color(0.22, 0.22, 0.26), 13: Color(0.62, 0.36, 0.24)})
	_put("dg_anvil", Vector3(-1.45, 0.05, -0.75), 0.5, 1.0, stone)
	_put("dg_bench", Vector3(2.45, 0.05, 0.35), -PI * 0.5, 0.86, {})
	_put("dg_kegrack", Vector3(-2.1, 0.05, 1.45), 0.0, 0.62, {})
	_put("dg_coil", Vector3(1.5, 0.05, 1.45), 0.7, 0.7, {})
	# Coal, a trough, and a rack of things waiting to be collected.
	_put("dg_rubble", Vector3(2.35, 0.03, 1.55), 1.2, 0.72, {0: Color(0.13, 0.12, 0.14), 1: Color(0.08, 0.08, 0.10)})
	for i in 4:
		var blade := Gear.make(body, "cutlass", {11: [Color(0.80, 0.83, 0.88), Color(0.30, 0.40, 0.50), Color(0.62, 0.52, 0.34), Color(0.72, 0.76, 0.80)][i]})
		blade.transform = _frame() * Transform3D(Basis.from_euler(Vector3(0, PI * 0.5, PI + 0.16)), Vector3(-2.75 + 0.36 * i, 1.95, 1.98))
	Toon.add(body, Toon.box(Vector3(0.07, 0.10, 1.7)), Color(0.28, 0.20, 0.16), _frame() * Vector3(-2.2, 1.98, 2.02))
	var wall := func(p: Vector3, size: Vector3): main._collider(body, _frame() * p, main._box_shape(size), Vector3(0, rad_to_deg(YAW), 0))
	wall.call(Vector3(0, 1.4, 2.1), Vector3(6.4, 2.8, 0.2))
	wall.call(Vector3(3.1, 1.4, 0), Vector3(0.2, 2.8, 4.2))
	wall.call(Vector3(-3.1, 0.6, 0.7), Vector3(0.2, 1.2, 2.8))
	wall.call(Vector3(0, 1.4, 1.2), Vector3(2.2, 2.8, 1.6))
	wall.call(Vector3(2.45, 0.5, 0.35), Vector3(1.0, 1.0, 2.2))
	wall.call(Vector3(-1.45, 0.5, -0.75), Vector3(0.8, 1.0, 0.6))
	for x in [-3.1, -1.0, 1.0, 3.1]:
		main._collider(body, _frame() * Vector3(x, 1.4, -2.1), main._cyl_shape(0.17, 2.8))
	fire = OmniLight3D.new()
	fire.light_color = Color(1.0, 0.56, 0.24)
	fire.omni_range = 8.0
	fire.light_energy = 2.2
	fire.position = _frame() * Vector3(0, 1.4, -0.5)
	body.add_child(fire)
	_smoke(_frame() * Vector3(0, 6.2, 1.52))
	# Out front: a gun she is boring, a cog she is keeping, a crate of shot.
	_out("gun_carriage", Vector3(5.0, 1.84, 5.2), 0.9, 1.15, {4: Color(0.34, 0.22, 0.16)})
	_out("naval_gun", Vector3(5.0, 2.62, 5.2), 0.9, 1.15, {11: Color(0.22, 0.22, 0.26)})
	main._collider(body, Vector3(5.0, 2.3, 5.2), main._cyl_shape(0.85, 1.4))
	_out("shot_stack", Vector3(6.6, 1.84, 3.6), 0.3, 0.85, {})
	var cog := _out("fg_gear", Vector3(-5.35, 2.78, -2.4), -PI * 0.5, 1.05, {})
	cog.rotation.x = 0.16
	for q in [[Vector3(-4.6, 1.84, 5.0), 0.4], [Vector3(-3.4, 1.84, 5.9), 1.7]]:
		_out("dg_crates", q[0], q[1], 0.62, {})
		main._collider(body, q[0] + Vector3(0, 0.5, 0), main._box_shape(Vector3(1.0, 1.0, 0.9)))
	main._npc("smith", POS + _frame() * Vector3(-0.35, 0.05, -1.35), "Ma Clinker", talk)
	main._sign(body, Vector3(4.4, 1.85, -6.0), "\"M. CLINKER. Blades, Coats, Powder, Guns.\"\nBring storm iron. Speak up.\nNo I won't do you a toasting fork.")
	_board(Vector3(5.6, 1.84, -2.4))
	main._chest(POS + Vector3(-6.8, 1.85, 3.0), "clinker", "iron", 3)


func _indoors(p: Vector3) -> bool:
	var q := _frame().affine_inverse() * p
	return absf(q.x) < 3.7 and absf(q.z) < 2.8


func _frame() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, YAW), AT)


func _put(model: String, p: Vector3, yaw: float, s: float, over: Dictionary) -> MeshInstance3D:
	return Beasts._scenery(body, "smithy", DressScript.BASE, model, _frame() * p, YAW + yaw, s, over)


func _out(model: String, p: Vector3, yaw: float, s: float, over: Dictionary) -> MeshInstance3D:
	return Beasts._scenery(body, "smithy", DressScript.BASE, model, p, yaw, s, over)


func _smoke(p: Vector3) -> void:
	var s := CPUParticles3D.new()
	s.amount = 16
	s.lifetime = 5.0
	s.preprocess = 5.0
	s.direction = Vector3.UP
	s.spread = 9.0
	s.gravity = Vector3(0.35, 0.3, -0.15)
	s.initial_velocity_min = 0.7
	s.initial_velocity_max = 1.2
	s.scale_amount_min = 0.7
	s.scale_amount_max = 1.9
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	q.material = Toon.soft(Color(0.42, 0.40, 0.42, 0.36))
	s.mesh = q
	s.position = p
	body.add_child(s)


func _board(c: Vector3) -> void:
	## Paper on planks, facing the beach.
	var turn := Basis(Vector3.UP, 1.15)
	var wood := Color(0.36, 0.25, 0.18)
	for x in [-1.15, 1.15]:
		Toon.add(body, Toon.box(Vector3(0.18, 2.5, 0.18)), wood.darkened(0.2), c + turn * Vector3(x, 1.25, 0), Vector3(0, rad_to_deg(1.15), 0))
	for k in 4:
		Toon.add(body, Toon.box(Vector3(2.5, 0.33, 0.09)), wood.lightened(0.05 * (k % 2)), c + turn * Vector3(0, 0.86 + 0.36 * k, 0), Vector3(0, rad_to_deg(1.15), 0.7 * (k - 1.5))).material_override = Toon.mat_surface(wood.lightened(0.06 * (k % 2)), 4)
	Toon.add(body, Toon.box(Vector3(2.8, 0.12, 0.5)), Color(0.50, 0.16, 0.13), c + turn * Vector3(0, 2.52, 0.05), Vector3(8, rad_to_deg(1.15), 0))
	var g := RandomNumberGenerator.new()
	g.seed = 6
	for k in 7:
		var p := Vector3(-0.84 + 0.56 * (k % 4) + 0.3 * (k / 4), 1.75 - 0.72 * (k / 4), 0.065)
		var tilt := g.randf_range(-9, 9)
		Toon.add(body, Toon.box(Vector3(0.44, 0.58, 0.02)), Color(0.93, 0.88, 0.74).darkened(g.randf() * 0.12), c + turn * p, Vector3(0, rad_to_deg(1.15), tilt))
		Toon.add(body, Toon.cyl(0.10, 0.10, 0.012, 10), Color(0.52, 0.15, 0.11), c + turn * (p + Vector3(0, 0.07, 0.016)), Vector3(90, rad_to_deg(1.15), 0))
	main._collider(body, c + Vector3(0, 1.2, 0), main._box_shape(Vector3(2.6, 2.4, 0.3)), Vector3(0, rad_to_deg(1.15), 0))
	main.add_interactable(POS + c + turn * Vector3(0, 0, 0.9), 2.7, "E  Read the hunt board", func(): main.hunts.read_board())


func _process(delta: float) -> void:
	var d: float = main.player.global_position.distance_to(POS)
	if d > 60.0:
		return
	fire.light_energy = 2.2 + 0.5 * sin(main.time * 9.0) * sin(main.time * 5.3)
	spark_t -= delta
	if spark_t <= 0.0:
		spark_t = randf_range(2.4, 5.0)
		if d < 26.0 and main.state == "play":
			FX.sparks(main, POS + _frame() * Vector3(-1.45, 1.05, -0.75), Color(1.0, 0.72, 0.30), 9, 0.05)


# ---------------------------------------------------------------- Ma Clinker

func talk() -> void:
	var m: Node = main.might
	var pages: Array = []
	if m.told("clinker"):
		pages = ["WHAT? SPEAK UP! Bell cracked in eighty-one, haven't heard a thing since. Lovely and quiet.",
			"Clinker. I make things hit harder. That sword of yours is a butter knife. A nice butter knife. You'll want it better before you go poking anything with more than two flags over its head.",
			"Bring me STORM IRON. It falls where lightning's been busy, and big nasty things swallow it. Bring it here with a few coins, and I'll see to your blade, your coat, your powder or your guns."]
	else:
		pages = [["WHAT?", "Mind the anvil. It bites.", "If it's about the noise, I can't hear it.", "Still got all your fingers? Good. Count them again on the way out."][told % 4]]
		told += 1
	if m.iron == 0:
		pages.append("No storm iron on you. Try the great foes, the hunt board out front, or the bottom of that horrible Stair.")
	else:
		pages.append("You've %d storm iron. What wants seeing to?" % m.iron)
	_counter(pages)


func _counter(pages: Array) -> void:
	var m: Node = main.might
	var rows: Array = []
	for track in m.TRACKS:
		var p: Dictionary = m.price(track)
		if p.is_empty():
			rows.append({"text": m.title(track), "extra": "as good as it gets", "note": "There's nothing more I can do with that. There's nothing more anyone can.", "can": false})
			continue
		var short := ""
		if m.beaten() < p.proof:
			short = "Beat %d great foes first. My fire needs something fierce to burn. You've done %d." % [p.proof, m.beaten()]
		elif m.iron < p.iron:
			short = "That's %d storm iron, and you've %d." % [p.iron, m.iron]
		rows.append({"text": m.title(track, p.grade), "price": p.coin, "extra": "%d iron   good for danger %d" % [p.iron, p.grade + 1],
			"note": short if short != "" else "%s Yours is the %s, good for danger %d." % [m.SAYS[track], m.title(track), m.grade(track) + 1], "can": short == ""})
	rows.append("Nothing today, Ma")
	main.open_dialog("Ma Clinker", pages, rows, func(c: int):
		if c >= m.TRACKS.size():
			return
		_make(m.TRACKS[c]))


func _make(track: String) -> void:
	var m: Node = main.might
	var p: Dictionary = m.price(track)
	if p.is_empty():
		_counter(["Leave it be. You'll only spoil it."])
		return
	if m.beaten() < p.proof:
		_counter(["Can't be done. Not with this fire. Go and beat something dreadful, then come back smelling of it. %d great foes, that one wants." % p.proof])
		return
	if m.iron < p.iron or main.glass < p.coin:
		_counter(["I can't make it out of thin air! %d storm iron and %d doubloons." % [p.iron, p.coin]])
		return
	m.forge(track)
	main.play_sfx("clang")
	main.play_sfx("pearl")
	main.shake_camera(0.2)
	main.hud.flash(Color(1.0, 0.75, 0.4, 0.45), 0.5)
	FX.sparks(main, POS + _frame() * Vector3(-1.45, 1.05, -0.75), Color(1.0, 0.78, 0.36), 34, 0.07)
	var lines: Array = SAY[track]
	main.hud.show_card(m.title(track), "Good for danger %d." % (m.grade(track) + 1))
	_counter([lines[m.grade(track) % lines.size()], "You've %d storm iron left. Anything else?" % m.iron])
