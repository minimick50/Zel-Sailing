extends Node3D
## Somebody who's come. Every isle that's its own again sends what it's got, and what it's got is
## generally a boat with something daft on it. They keep up with you, they shoot at what you're
## shooting at, and when they've had enough they go and sit down for a bit.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Fighter = preload("res://scripts/fighter.gd")
const WakeTrail = preload("res://scripts/wake_trail.gd")
const Leases = preload("res://scripts/leases.gd")
const Land = preload("res://scripts/land.gd")
const FX = preload("res://scripts/fx.gd")

# hull: beam, height, length. paint: hull, rail. sail: width, height, mast, colour, mark. crew: who, doing what, where.
# load: whose paint, piece, where, which way, how big.
const LOOKS := {
	"Home Isle": {"hull": [1.5, 0.8, 4.4], "paint": [Color(0.52, 0.36, 0.22), Color(0.93, 0.86, 0.70)], "sail": [1.7, 1.6, 3.0, Color(0.93, 0.89, 0.78), Color(0.16, 0.42, 0.50)], "crew": [["brine", "tiller", Vector3(0, 0, 1.4)]], "load": [["isle", "oar", Vector3(0.75, 0.5, 0.2), 0.3, 1.0]]},
	"Breezy Isle": {"hull": [3.4, 1.2, 8.0], "paint": [Color(0.60, 0.46, 0.28), Color(0.95, 0.80, 0.36)], "sail": [], "crew": [["mags", "tiller", Vector3(0, 0, 3.0)]], "load": [["isle", "dg_sacks", Vector3(-0.8, 0, 1.6), 0.4, 0.8], ["isle", "dg_sacks", Vector3(0.9, 0, -2.6), 2.0, 0.7]], "mill": true},
	"Stone Isle": {"hull": [3.2, 0.9, 6.8], "paint": [Color(0.50, 0.46, 0.42), Color(0.68, 0.64, 0.60)], "sail": [], "crew": [["tamsin", "hammer", Vector3(1.0, 0, 2.2)], ["marlo", "tiller", Vector3(-0.8, 0, 2.6)]], "load": [["rock", "rock_a", Vector3(0.55, 0.25, -2.35), 0.6, 0.46], ["rock", "rock_c", Vector3(-0.45, 0.22, -2.15), 1.8, 0.42], ["rock", "rock_d", Vector3(0.05, 0.62, -2.25), 0.4, 0.34]], "sling": true},
	"Gull Rock": {"hull": [2.2, 1.0, 6.2], "paint": [Color(0.24, 0.42, 0.52), Color(0.94, 0.92, 0.86)], "sail": [2.6, 2.4, 4.8, Color(0.86, 0.88, 0.86), Color(0.90, 0.55, 0.20)], "crew": [["pell", "tiller", Vector3(0, 0, 2.2)]], "load": [["isle", "net_rack", Vector3(0, 0, -1.6), 1.57, 0.7], ["isle", "gull_nest", Vector3(0.5, 0.1, 1.0), 0, 0.7]], "gulls": 9},
	"Clinker's Rock": {"hull": [2.8, 1.5, 6.6], "paint": [Color(0.26, 0.26, 0.30), Color(0.78, 0.50, 0.24)], "sail": [2.4, 2.0, 4.4, Color(0.42, 0.36, 0.34), Color(0.98, 0.60, 0.22)], "crew": [["clinker", "tiller", Vector3(0, 0, 2.3)]], "load": [["isle", "cook_pot", Vector3(0, 0, -1.4), 0, 0.9], ["isle", "pan", Vector3(1.45, 0.3, 0.2), 0, 1.4]], "plates": true},
	"Ruin Isle": {"hull": [1.8, 0.8, 6.4], "paint": [Color(0.36, 0.30, 0.34), Color(0.80, 0.70, 0.46)], "sail": [1.9, 1.8, 3.6, Color(0.88, 0.84, 0.72), Color(0.36, 0.30, 0.34)], "crew": [["quill", "tiller", Vector3(0, 0, 2.3)]], "load": [["isle", "ls_shelf", Vector3(0, 0, -1.2), 1.57, 0.8]]},
	"Windspire Islet": {"hull": [1.2, 0.7, 2.4], "paint": [Color(0.62, 0.50, 0.32), Color(0.90, 0.84, 0.66)], "sail": [], "crew": [["pike", "lookout", Vector3(0, 0, 0.2)]], "load": [["isle", "dg_keg", Vector3(0.3, 0, -0.7), 0, 0.7]], "up": 9.0},
	"Hookspire": {"hull": [2.3, 1.1, 6.4], "paint": [Color(0.56, 0.40, 0.24), Color(0.82, 0.70, 0.46)], "sail": [2.7, 2.5, 5.0, Color(0.80, 0.66, 0.42), Color(0.44, 0.28, 0.16)], "crew": [["mags", "tiller", Vector3(0, 0, 2.2)]], "load": [["isle", "dg_coil", Vector3(-0.5, 0, 0.8), 0, 1.0], ["isle", "dg_coil", Vector3(0.5, 0, -0.4), 1, 1.1], ["isle", "dg_coil", Vector3(-0.4, 0, -1.7), 2, 1.2], ["isle", "dg_tackle", Vector3(0.4, 0.9, 1.6), 0, 0.8]]},
	"Emberwick Isle": {"hull": [2.0, 1.0, 5.6], "paint": [Color(0.22, 0.16, 0.14), Color(0.90, 0.36, 0.14)], "sail": [2.1, 2.0, 4.0, Color(0.32, 0.20, 0.18), Color(1.0, 0.55, 0.16)], "crew": [], "load": [["isle", "dg_keg", Vector3(-0.4, 0, -0.9), 0, 0.8], ["isle", "dg_keg", Vector3(0.4, 0, 0.9), 0, 0.8]], "alight": true},
	"Brawler's Ring": {"hull": [2.7, 1.0, 7.4], "paint": [Color(0.62, 0.22, 0.18), Color(0.95, 0.80, 0.40)], "sail": [], "crew": [["marlo", "lookout", Vector3(0, 0, -2.4)], ["pudding", "lookout", Vector3(-0.8, 0, -0.8)], ["wrecker", "lookout", Vector3(0.8, 0, -0.8)], ["pudding", "lookout", Vector3(0.8, 0, 0.9)], ["wrecker", "lookout", Vector3(-0.8, 0, 0.9)], ["pudding", "tiller", Vector3(0, 0, 2.6)]], "load": [["isle", "oar", Vector3(1.3, 0.6, 0.4), 0.4, 1.4], ["isle", "chapel_bell", Vector3(0, 0.9, 1.9), 0, 0.5]]},
	"Lanternmire": {"hull": [1.7, 0.8, 6.0], "paint": [Color(0.28, 0.34, 0.24), Color(0.52, 0.60, 0.34)], "sail": [], "crew": [["morel", "tiller", Vector3(0, 0, 2.0)]], "load": [["mire", "great_lantern", Vector3(0, 0, -1.8), 0, 0.42], ["mire", "shroom_cluster", Vector3(0.3, 0, 0.2), 0, 0.7]], "fog": true},
	"Lenswick": {"hull": [3.0, 0.9, 6.2], "paint": [Color(0.32, 0.36, 0.50), Color(0.94, 0.78, 0.36)], "sail": [], "crew": [["ines", "lookout", Vector3(0.9, 0, 1.6)]], "load": [["isle", "mirror_stand", Vector3(0, 0, -0.6), 0, 1.5], ["isle", "mirror_frame", Vector3(0, 0, -0.6), 0, 1.5]]},
	"Wreckers' Reach": {"hull": [2.9, 1.6, 5.8], "paint": [Color(0.42, 0.34, 0.28), Color(0.30, 0.46, 0.44)], "sail": [], "crew": [["tamsin", "tiller", Vector3(0, 0, 1.9)]], "load": [["isle", "dg_pipe", Vector3(0, 0, 0.2), 0, 1.0], ["isle", "wreck_plank", Vector3(0.6, 0.1, -1.6), 0.3, 0.7], ["isle", "wreck_plank", Vector3(-0.6, 0.2, -1.4), 2.6, 0.7]], "funnel": true},
	"The Mainland": {"hull": [3.4, 0.9, 7.2], "paint": [Color(0.46, 0.40, 0.26), Color(0.62, 0.70, 0.36)], "sail": [], "crew": [["wren", "tiller", Vector3(0.6, 0, 2.7)]], "load": [["isle", "pl_haystack", Vector3(-0.6, 0, 1.8), 0, 0.5]], "ram": true},
	"Rimehold": {"hull": [2.2, 1.2, 9.4], "paint": [Color(0.36, 0.26, 0.20), Color(0.52, 0.74, 0.86)], "sail": [3.4, 2.6, 5.0, Color(0.92, 0.94, 0.96), Color(0.30, 0.56, 0.74)], "crew": [["halla", "tiller", Vector3(0, 0, 3.4)], ["jarl", "lookout", Vector3(0, 0, -2.6)]], "load": [["frost", "ice_spikes", Vector3(0, -0.1, -3.8), 0, 0.5]]},
	"Redsail Fort": {"hull": [3.0, 1.5, 8.6], "paint": [Color(0.44, 0.44, 0.46), Color(0.16, 0.42, 0.50)], "sail": [3.0, 2.6, 5.6, Color(0.94, 0.92, 0.86), Color(0.16, 0.42, 0.50)], "crew": [["tess", "lookout", Vector3(0, 0, -2.6)], ["ollie", "tiller", Vector3(0, 0, 3.0)]], "load": [["isle", "gun_carriage", Vector3(0.7, 0, -1.2), -1.57, 0.6], ["isle", "naval_gun", Vector3(0.7, 0.44, -1.2), -1.57, 0.6], ["isle", "gun_carriage", Vector3(-0.7, 0, -1.2), 1.57, 0.6], ["isle", "naval_gun", Vector3(-0.7, 0.44, -1.2), 1.57, 0.6], ["isle", "gun_carriage", Vector3(0.7, 0, 1.2), -1.57, 0.6], ["isle", "naval_gun", Vector3(0.7, 0.44, 1.2), -1.57, 0.6]]},
	"turncoat": {"hull": [2.3, 1.1, 6.4], "paint": [Color(0.45, 0.28, 0.16), Color(0.16, 0.42, 0.50)], "sail": [2.9, 2.7, 5.2, Color(0.85, 0.18, 0.16), Color(0.95, 0.92, 0.85)], "crew": [["redsail", "tiller", Vector3(0, 0, 2.2)]], "load": [], "patch": true},
}

const SLING := 0.74            # how big a one
const SLING_AT := Vector3(0, 2.36, 0)
const SLING_REST := 0.60

var main: Node
var battle: Node
var isle := ""
var called := ""
var spot := Vector2.ZERO       # beside you, or behind
var heading := 0.0
var fast := 0.0
var fire_t := 4.0
var hurt := 0
var out := 0.0                 # sat down
var busy := 0.0                # doing what they came to do
var goal := Vector3.INF
var visual: Node3D
var spin: Node3D
var sling: Node3D
var ram: Node3D
var flock: Array = []
var smoke: CPUParticles3D
var tag: Label3D
var t := 0.0
var lift := 0.0


func _ready() -> void:
	add_to_group("always_awake")
	var look: Dictionary = LOOKS.get(isle, LOOKS["turncoat"])
	called = Leases.ISLES[isle].ship[0] if Leases.ISLES.has(isle) else called
	visual = Node3D.new()
	add_child(visual)
	lift = look.get("up", 0.0)
	var h: Array = look.hull
	var deck: float = 0.30 + float(h[1]) * 0.40
	Toon.ship_parts(visual, h[0], h[1], h[2], Vector3(0, 0.3, -0.3), look.paint[0], look.paint[1], Color(0.68, 0.54, 0.36))
	if lift == 0.0:
		WakeTrail.attach(main, self, h[2] * 0.42, h[0] * 0.36, WakeTrail.ship_outline(h[2] * 0.47, h[0] * 0.44, -0.4))
	else:
		_balloon()
	var dark := Color(0.34, 0.24, 0.15)
	if not look.sail.is_empty():
		var s: Array = look.sail
		Toon.add(visual, Toon.cyl(0.08, 0.12, s[2], 8), dark, Vector3(0, deck + s[2] * 0.5, -0.4))
		var cloth := Toon.add(visual, Toon.sail_mesh(), s[3], Vector3(0, deck + s[2] * 0.62, -0.40), Vector3.ZERO, Vector3(s[0], s[1], 2.0))
		cloth.material_override = Toon.mat_cloth(s[3], s[4], Color(0, 0, 0, 0), 6.0, 0, s[4], true)
		Toon.add(visual, Toon.cyl(0.05, 0.05, s[0] + 0.3, 6), dark, Vector3(0, deck + s[2] * 0.62 + s[1] * 0.5, -0.36), Vector3(0, 0, 90))
		Toon.flag(visual, Vector2(1.2, 0.6), Leases.TEAL, Vector3(0, deck + s[2] + 0.4, -0.4), -90.0, Leases.CREAM, 0, Leases.CREAM, 0.0, 0.3)
	else:
		Toon.add(visual, Toon.cyl(0.05, 0.07, 2.6, 7), dark, Vector3(0, deck + 1.3, h[2] * 0.36))
		Toon.flag(visual, Vector2(1.2, 0.6), Leases.TEAL, Vector3(0, deck + 2.5, h[2] * 0.36), -90.0, Leases.CREAM, 0, Leases.CREAM, 0.0, 0.3)
	for c in look.crew:
		Fighter.crew(visual, c[0], c[1], c[2] + Vector3.UP * deck, 0.0, 0.92, Fighter.raider(randi()) if c[0] == "redsail" else {})
	for q in look.load:
		var at: Vector3 = q[2] + Vector3.UP * deck
		match q[0]:
			"frost": Beasts.frost(visual, q[1], at, q[3], q[4])
			"rock": Toon.add(visual, Toon.model(q[1]), Color(0.56, 0.54, 0.53), at, Vector3(0, rad_to_deg(q[3]), 0), Vector3.ONE * q[4])
			"mire": Beasts.mire(visual, q[1], at, q[3], q[4])
			_: Beasts._scenery(visual, "isle", DressScript.BASE, q[1], at, q[3], q[4], {14: Color(0.80, 0.68, 0.45), 6: Color(0.80, 0.68, 0.45)} if q[1] == "dg_coil" else {})
	if look.has("mill"):
		_mill(deck)
	if look.has("sling"):
		_catapult(deck)
	if look.has("ram"):
		ram = Beasts.make(visual, "goat", {0: Color(0.36, 0.30, 0.26), 2: Color(0.80, 0.70, 0.50)})
		ram.position = Vector3(0.2, deck, -1.4)
		ram.scale = Vector3.ONE * 2.1
	if look.has("alight"):
		visual.add_child(_flame(Vector3(0, deck, 0.4), 1.1, 22))
	if look.has("fog"):
		var mist := _puff(Vector3(0, deck - 0.1, 0), Color(0.72, 0.80, 0.76, 0.17), 14, 3.2)
		mist.gravity = Vector3.ZERO
		mist.initial_velocity_max = 0.35
		mist.initial_velocity_min = 0.1
		visual.add_child(mist)
	if look.has("funnel"):
		Toon.add(visual, Toon.cyl(0.30, 0.36, 2.0, 12), Color(0.24, 0.24, 0.27), Vector3(0, deck + 1.4, -0.2))
		Toon.add(visual, Toon.cyl(0.34, 0.34, 0.24, 12), Color(0.78, 0.26, 0.18), Vector3(0, deck + 2.1, -0.2))
		visual.add_child(_puff(Vector3(0, deck + 2.6, -0.2), Color(0.26, 0.25, 0.26, 0.5), 10, 1.2))
	if look.has("plates"):
		for s in [-1.0, 1.0]:
			for k in 5:
				# The good plates and the other plates, turn about.
				var z := -2.0 + k * 0.95
				var plate := Node3D.new()
				plate.position = Vector3((_side(h, z) + 0.10) * s, 0.86 + 0.1 * (k % 2), z)
				plate.rotation = Vector3(0, atan2(_side(h, z + 0.2) - _side(h, z - 0.2), 0.4) * s, -PI * 0.5 * s)
				visual.add_child(plate)
				var tin := Color(0.62, 0.62, 0.66) if k % 2 == 0 else Color(0.95, 0.94, 0.90)
				Toon.add(plate, Toon.cyl(0.28, 0.20, 0.05, 28), tin, Vector3(0, 0.00, 0))
				Toon.add(plate, Toon.cyl(0.43, 0.27, 0.06, 28), tin.darkened(0.10), Vector3(0, -0.02, 0))
				Toon.add(plate, Toon.torus(0.385, 0.435, 28, 8), tin, Vector3(0, 0.015, 0), Vector3.ZERO, Vector3(1, 0.7, 1))
				Toon.add(plate, Toon.torus(0.245, 0.275, 28, 6), tin.darkened(0.22) if k % 2 == 0 else Leases.TEAL, Vector3(0, 0.022, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
	if look.has("patch"):
		Toon.add(visual, Toon.box(Vector3(0.9, 0.8, 0.05)), Color(0.90, 0.84, 0.66), Vector3(0.4, deck + 3.3, -1.0), Vector3(0, 0, 9))
	for i in int(look.get("gulls", 0)):
		flock.append(battle.gull(self))
	smoke = _puff(Vector3(0, deck, 0), Color(0.2, 0.19, 0.19, 0.6), 14, 1.6)
	smoke.emitting = false
	visual.add_child(smoke)
	tag = Label3D.new()
	tag.text = called
	tag.font_size = 46
	tag.pixel_size = 0.011
	tag.outline_size = 13
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.modulate = Color(0.86, 0.96, 0.98)
	tag.position.y = 4.4 + (look.sail[2] if not look.sail.is_empty() else 0.4)
	tag.visible = false
	add_child(tag)
	fire_t = randf_range(3.0, 9.0)


static func _side(hull: Array, z: float) -> float:
	## How far out its side is, that far along.
	var y := -(z + 0.3) / float(hull[2])
	var w := 0.5 * pow(maxf(1.0 - pow((y + 0.1) / 0.6, 2.2), 0.0), 0.6) if y > -0.1 else 0.5 - 0.09 * pow((-0.1 - y) / 0.4, 2.0)
	return w * float(hull[0])


func _balloon() -> void:
	var skin := Color(0.92, 0.82, 0.46)
	for i in 10:
		var gore := Toon.add(visual, Toon.sphere(1.0, 14, 9), skin if i % 2 == 0 else Color(0.22, 0.46, 0.52), Vector3(0, 4.7, 0), Vector3(0, i * 36.0, 0), Vector3(0.70, 2.5, 2.15))
		gore.visibility_range_end = 0.0
	for x in [-0.45, 0.45]:
		for z in [-0.8, 0.8]:
			Toon.add(visual, Toon.cyl(0.02, 0.02, 2.4, 5), Color(0.36, 0.26, 0.16), Vector3(x, 1.8, z))


func _mill(deck: float) -> void:
	## Mags's own, or one just like it. She's not said which.
	var tower := Node3D.new()
	tower.position = Vector3(0, deck - 0.02, -0.4)
	tower.scale = Vector3.ONE * 0.52
	visual.add_child(tower)
	for q in [["wm_core", Color(0.42, 0.40, 0.38)], ["wm_stone", Color(0.88, 0.83, 0.72)], ["wm_cap_a", Color(0.70, 0.32, 0.20)], ["wm_cap_b", Color(0.78, 0.40, 0.25)]]:
		Toon.part(tower, q[0], q[1], Vector3.ZERO)
	Toon.part(tower, "wm_trim", Color(0.36, 0.25, 0.17), Vector3.ZERO, 4)
	for q in [["arch_door", Leases.TEAL], ["arch_straps", Color(0.20, 0.20, 0.22)], ["arch_frame", Color(0.50, 0.48, 0.45)]]:
		Toon.add(tower, Toon.model(q[0]), q[1], Vector3(0, 0, -1.78), Vector3(-3.8, 180, 0), Vector3(0.95, 1.05, 1.0))
	spin = Node3D.new()
	spin.position = Vector3(0, 5.6, -1.75)
	tower.add_child(spin)
	Toon.part(spin, "wm_hub", Color(0.86, 0.66, 0.30))
	for k in 4:
		var arm := Node3D.new()
		arm.rotation.z = k * PI * 0.5
		spin.add_child(arm)
		Toon.part(arm, "wm_arm", Color(0.42, 0.29, 0.19), Vector3.ZERO, 4)
		var cloth := MeshInstance3D.new()
		var sheet := QuadMesh.new()
		sheet.size = Vector2(0.88, 2.9)
		cloth.mesh = sheet
		cloth.material_override = Toon.mat_cloth(Color(0.95, 0.90, 0.78), Leases.TEAL, Color(0, 0, 0, 0), 2.0, -1, Color(0, 0, 0), true)
		cloth.position = Vector3(0.53, 2.24, 0.06)
		arm.add_child(cloth)


func _catapult(deck: float) -> void:
	## The same people who built the big spoon.
	Beasts._scenery(visual, "isle", DressScript.BASE, "wk_sling", Vector3(0, deck + 0.06, 0.1), 0.0, SLING, {})
	sling = Node3D.new()
	sling.position = Vector3(0, deck + 0.06, 0.1) + SLING_AT * SLING
	sling.rotation.x = SLING_REST
	visual.add_child(sling)
	Beasts._scenery(sling, "isle", DressScript.BASE, "wk_slingarm", Vector3.ZERO, 0.0, SLING, {})


func _flame(at: Vector3, s: float, n: int) -> CPUParticles3D:
	var f := _puff(at, Color.WHITE, n, 0.8)
	f.mesh = Toon.fire(1.5)
	f.scale_amount_min = 0.5 * s
	f.scale_amount_max = 1.1 * s
	f.gravity = Vector3(0, 2.6, 0)
	f.emission_box_extents = Vector3(0.4, 0.1, 1.2)
	return f


func _puff(at: Vector3, c: Color, n: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.position = at
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.7, 0.2, 1.8)
	p.direction = Vector3.UP
	p.spread = 24.0
	p.gravity = Vector3(0, 0.7, 0)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.3
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.7
	p.mesh = Toon.smoke(Color(c, minf(c.a * 1.5, 0.86)), 1.9)
	return p


func deck_at() -> Vector3:
	return visual.global_position + Vector3.UP * 1.6


func struck() -> void:
	if out > 0.0:
		return
	hurt += 1
	main.spawn_burst(deck_at(), Color(0.85, 0.66, 0.42), 14, 0.22)
	if hurt >= 4:
		out = 40.0
		smoke.emitting = true
		main.hud.toast("%s has stopped for a sit-down." % called, "quest", 3.5)


func patch_up() -> void:
	hurt = 0
	out = 0.0
	smoke.emitting = false


func _process(delta: float) -> void:
	t += delta
	busy = maxf(busy - delta, 0.0)
	if out > 0.0:
		out -= delta
		if out <= 0.0:
			patch_up()
	if spin:
		spin.rotation.z += delta * (7.0 if battle.fair > 0.0 else 1.3)
	if sling:
		sling.rotation.x = lerpf(sling.rotation.x, SLING_REST, delta * 1.2)
	for i in flock.size():
		if is_instance_valid(flock[i]):
			battle.wheel(flock[i], deck_at() + Vector3.UP * 2.4, t, i, 2.6)
	var b: Node3D = main.boat
	var foe: Node3D = battle.nearest(global_position, 46.0) if out <= 0.0 else null
	var want := Vector3.ZERO
	if goal != Vector3.INF:
		want = goal - global_position
	elif foe != null and Vector2(foe.global_position.x - b.global_position.x, foe.global_position.z - b.global_position.z).length() < 78.0:
		var to: Vector3 = foe.global_position - global_position
		to.y = 0.0
		var r := to / maxf(to.length(), 0.1)
		var turn := 1.0 if spot.x > 0.0 else -1.0
		want = (Vector3(-r.z, 0, r.x) * turn + r * clampf((to.length() - (24.0 if not battle.at_flag() else 38.0)) / 8.0, -1.0, 1.0)) * 16.0
		fire_t -= delta
		if fire_t <= 0.0 and main.state == "play":
			fire_t = randf_range(5.0, 9.0)
			battle.volley(self, foe)
	else:
		var f: Vector3 = b.forward()
		want = b.global_position + f.cross(Vector3.UP).normalized() * spot.x - f * spot.y - global_position
	want.y = 0.0
	# Not through each other, nor through you.
	for o in battle.friends + [b]:
		if o != self and is_instance_valid(o):
			var gap: Vector3 = (global_position - o.global_position) * Vector3(1, 0, 1)
			if gap.length() < 8.5 and gap.length() > 0.01:
				want += gap.normalized() * (8.5 - gap.length()) * 3.4
	var pace := clampf(want.length() * 0.8, 0.0, 13.5) * (0.35 if out > 0.0 else 1.0)
	fast = move_toward(fast, pace, delta * 7.0)
	if want.length() > 0.6:
		var dir := want.normalized()
		for isl in main.managers.shoals():
			var off: Vector3 = (global_position - isl.pos) * Vector3(1, 0, 1)
			if off.length() < Land.reach(isl, global_position) + 7.0:
				dir = (dir + off.normalized() * 2.0).normalized()
		heading = lerp_angle(heading, atan2(-dir.x, -dir.z), clampf(delta * 1.8, 0.0, 1.0))
	rotation.y = heading
	global_position += Vector3(-sin(heading), 0, -cos(heading)) * fast * delta
	global_position.y = main.wave_height(global_position.x, global_position.z) - 0.25
	visual.position.y = lift + (0.35 * sin(t * 0.8) if lift > 0.0 else 0.0)
	visual.rotation.z = sin(t * 1.2 + spot.x) * 0.06 + (0.16 if out > 0.0 else 0.0)
	visual.rotation.x = sin(t * 0.9 + spot.y) * 0.05
	tag.visible = main.hud.visible and global_position.distance_to(b.global_position) < 42.0 and not battle.main.scenes.on
	tag.position.y = lift + 5.0


func _exit_tree() -> void:
	for g in flock:
		if is_instance_valid(g):
			g.queue_free()
