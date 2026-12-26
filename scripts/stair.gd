extends Node3D
## The Stair, under the well at Redsail Fort. It goes down. Every floor is a fight
## in the same square room, which isn't the same room; clear it, take one thing
## from the ledge by the steps, and choose: further down, or out with your winnings.

const Toon = preload("res://scripts/toon.gd")
const Kit = preload("res://scripts/dungeonkit.gd")
const FX = preload("res://scripts/fx.gd")
const PrizeScript = preload("res://scripts/prize.gd")
const PirateScript = preload("res://scripts/pirate.gd")
const WolfScript = preload("res://scripts/rimewolf.gd")
const MusketeerScript = preload("res://scripts/musketeer.gd")
const SporeScript = preload("res://scripts/sporeling.gd")
const ApprenticeScript = preload("res://scripts/apprentice.gd")
const TraitsScript = preload("res://scripts/traits.gd")
const GuardScript = preload("res://scripts/guard.gd")

const ORIGIN := Vector3(700, 300, 2300)
const HALF := 10.0
const H := 9.0
# kind: [cost, first floor]
const FOES := {"gloop": [1.0, 1], "crab": [1.5, 2], "spore": [0.8, 2], "wolf": [1.7, 3], "bird": [1.6, 3], "shell": [2.2, 4], "pirate": [2.1, 4], "moss": [2.6, 5], "gun": [2.3, 6], "biggloop": [2.6, 5], "rime": [2.8, 7], "tin": [1.9, 11], "spine": [1.6, 4], "monkey": [2.0, 6], "hush": [2.2, 8]}
const NAMES := {"gloop": "toads", "crab": "crabs", "spore": "sporelings", "wolf": "wolves", "bird": "divebirds", "shell": "shellbacks", "pirate": "pirates", "moss": "mossguards", "gun": "musketeers", "biggloop": "big toads", "rime": "frozen crew", "tin": "apprentices", "spine": "spinejacks", "monkey": "powder monkeys", "hush": "hushlights"}
# Every fifth floor has a keeper: name, what it is, traits, health, who's with it, what it does when it sees you.
const KEEPERS := [
	["The Cellarman", "moss", ["warded"], 22, ["biggloop", "biggloop"], "He's been counting the barrels. He's one short."],
	["The Lock-keeper", "shell", ["iron", "giant"], 26, ["crab", "crab"], "Nothing goes down past here without a ticket."],
	["The Old Apprentice", "tin", ["burning", "volatile"], 30, ["tin", "tin"], "It was promoted once. It didn't take."],
	["What Lives at the Bottom", "huge", ["storm", "brood"], 38, ["rime"], "This isn't the bottom. It just likes the name."],
]
const TWISTS := {"dark": "Somebody's been round and put the torches out.", "powder": "Careful. It's a powder store.", "vents": "The floor's warm. Keep moving when it glows."}
const BOONS := {
	"bread": ["Bread and cheese", "six health back"], "whet": ["A whetstone", "your sword cuts deeper, all the way down"], "powder": ["Dry powder", "your guns hit harder, all the way down"],
	"coat": ["A dead man's coat", "one blow in four glances off"], "boots": ["Somebody's boots", "you move a tenth faster"], "purse": ["A purse", "more doubloons in the pot"], "feather": ["A lucky feather", "get up once when you fall"], "bombs": ["A box of bombs", "five more bombs"],
}
const MARKS := {5: "150 doubloons", 10: "a Vigor Charm", 15: "a new sail", 20: "500 doubloons"}

# Every five floors the Stair is somebody else's: its stone, its fire, what is lying
# about, and what stands along the walls (see _furnish).
const BANDS := [
	{"name": "The Cellars", "stone": {}, "fire": Color(1.0, 0.62, 0.20), "tint": Color(1, 1, 1),
		"clutter": [["dg_crates", Vector3(1.5, 1.6, 1.3)], ["dg_rubble", Vector3(1.0, 0.5, 1.0)], ["dg_keg", Vector3(0.9, 1.0, 0.9)], ["dg_sacks", Vector3(1.2, 0.7, 1.0)]]},
	{"name": "The Flooded Cellars", "stone": {0: Color(0.48, 0.57, 0.54), 1: Color(0.26, 0.35, 0.38), 2: Color(0.22, 0.46, 0.34), 3: Color(0.42, 0.34, 0.25), 8: Color(0.46, 0.66, 0.54)}, "fire": Color(0.80, 1.0, 0.70), "tint": Color(0.82, 1.08, 1.02),
		"clutter": [["coral_tube", Vector3(1.1, 1.1, 1.1)], ["dg_coral_b", Vector3(1.2, 0.9, 0.8)], ["dg_keg", Vector3(0.9, 1.0, 0.9)], ["dg_rubble", Vector3(1.0, 0.5, 1.0)]]},
	{"name": "The Smithy", "stone": {0: Color(0.50, 0.43, 0.41), 1: Color(0.28, 0.25, 0.28), 2: Color(0.30, 0.24, 0.20), 8: Color(0.86, 0.48, 0.26)}, "fire": Color(1.0, 0.54, 0.26), "tint": Color(1.16, 0.92, 0.86),
		"clutter": [["dg_anvil", Vector3(0.9, 1.0, 0.7)], ["dg_crates", Vector3(1.5, 1.6, 1.3)], ["dg_coil", Vector3(1.3, 0.5, 1.1)], ["dg_sacks", Vector3(1.2, 0.7, 1.0)]]},
	{"name": "The Bottom of Things", "stone": {0: Color(0.50, 0.50, 0.62), 1: Color(0.26, 0.26, 0.38), 2: Color(0.30, 0.34, 0.56), 8: Color(0.66, 0.72, 0.86)}, "fire": Color(0.74, 0.82, 1.0), "tint": Color(0.94, 0.94, 1.16),
		"clutter": [["dg_crystal_a", Vector3(1.0, 1.5, 1.0)], ["dg_crystal_b", Vector3(1.1, 0.8, 1.1)], ["gravestone", Vector3(0.8, 1.2, 0.35)], ["dg_rubble", Vector3(1.0, 0.5, 1.0)]]},
]

var main: Node
var body: StaticBody3D
var kit: Node3D
var inside := false
var floor_n := 0
var best := 0
var phase := "idle"     # idle, enter, fight, clear
var foes: Array = []
var pot := 0
var boons := {}
var twist := ""
var gap := 0.0
var props: Array = []
var shutter: Node3D
var shut_body: StaticBody3D
var vents: Array = []
var torches: Array = []
var sets: Array = []
var rng := RandomNumberGenerator.new()
var warm := 0.0
var keeper: Node3D
var keeper_top := 1


func _ready() -> void:
	position = ORIGIN
	body = StaticBody3D.new()
	add_child(body)
	kit = Kit.make(self, "stair")
	kit.build()
	for q in kit.flickers:
		torches.append([q[0], q[1]])
	_box(Vector3(24, 1, 40), Vector3(0, -0.5, -4))
	_box(Vector3(24, 1, 24), Vector3(0, H + 0.5, 0))
	for s in [-1.0, 1.0]:
		_box(Vector3(1, H, 22), Vector3(s * 10.5, H * 0.5, 0))
	_box(Vector3(22, H, 1), Vector3(0, H * 0.5, 10.5))
	for s in [-1.0, 1.0]:
		_box(Vector3(8.6, H, 1), Vector3(s * 6.4, H * 0.5, -10.5))
		_box(Vector3(1, H, 7), Vector3(s * 2.6, H * 0.5, -14))
	_box(Vector3(5, 5, 1), Vector3(0, 6.5, -10.5))
	_box(Vector3(6, H, 1), Vector3(0, H * 0.5, -16.5))
	# The grille over the steps down.
	shutter = Node3D.new()
	shutter.position = Vector3(0, 0, -10.5)
	add_child(shutter)
	kit.bars(shutter)
	shut_body = StaticBody3D.new()
	add_child(shut_body)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(4.4, 4.4, 0.5)
	cs.shape = sh
	cs.position = Vector3(0, 2.2, -10.5)
	shut_body.add_child(cs)
	main.add_interactable(to_global(Vector3(0, 0.8, -13.2)), 3.2, "E  Look at the ledge", _ledge, func(): return inside and phase == "clear")
	main.add_interactable(to_global(Vector3(0, 0.8, 8.6)), 2.2, "E  Climb out", _climb, func(): return inside and phase != "fight")
	_furnish()
	_build_well()


func _furnish() -> void:
	## What stands along the walls, one lot for each band. Only one lot is out at a time.
	var r := Rect2(-10.5, -10.5, 21, 21)
	var west: Transform3D = kit.wall("w", r).frame
	var east: Transform3D = kit.wall("e", r).frame
	for b in BANDS:
		var lot := StaticBody3D.new()
		add_child(lot)
		sets.append(lot)
	# The Cellars: kegs racked up, and somebody's bench.
	for x in [-1.4, 1.4]:
		_stand(sets[0], "dg_kegrack", west * Transform3D(Basis(), Vector3(x, 0, -0.75)), {}, Vector3(2.3, 2.3, 0.9))
	_stand(sets[0], "dg_bench", east * Transform3D(Basis(), Vector3(0, 0, -0.45)), {}, Vector3(2.6, 1.0, 1.0))
	_stand(sets[0], "dg_pegboard", east * Transform3D(Basis(), Vector3(0, 2.05, -0.12)))
	# The Flooded Cellars: water over the flags, weed, coral, and two spouts that never stopped.
	kit.zone = sets[1]
	kit.pool(r.grow(-0.5), 0.05, "dg_puddle", {"wet": 0.74, "shine": 0.5})
	for w in [west, east]:
		_stand(sets[1], "dg_spout", w * Transform3D(Basis().scaled(Vector3.ONE * 1.2), Vector3(0, 3.3, -0.05)))
		for q in [[-1.7, 1.25, 0.2], [1.5, 1.05, -0.3]]:
			_stand(sets[1], "dg_coral_a" if q[0] < 0.0 else "dg_coral_b", w * Transform3D(Basis(Vector3.UP, q[2]).scaled(Vector3.ONE * q[1]), Vector3(q[0], 0, -0.55)), {}, Vector3(1.7, 1.0, 0.7))
		for x in [-7.4, -2.9, 3.1, 7.0]:
			_stand(sets[1], "dg_weed", w * Transform3D(Basis(), Vector3(x, 1.9 + 0.5 * sin(x), -0.10)))
	# The Smithy: a forge still lit, an anvil, bellows pipe up the wall.
	_stand(sets[2], "dg_forge", west * Transform3D(Basis(), Vector3(0, 0, 0.12)), {}, Vector3(2.7, 3.0, 1.3))
	_stand(sets[2], "dg_anvil", west * Transform3D(Basis(Vector3.UP, 0.4), Vector3(2.4, 0, -1.0)), {}, Vector3(0.9, 1.0, 0.7))
	_stand(sets[2], "dg_bench", east * Transform3D(Basis(), Vector3(0, 0, -0.45)), {}, Vector3(2.6, 1.0, 1.0))
	_stand(sets[2], "dg_pegboard", east * Transform3D(Basis(), Vector3(0, 2.05, -0.12)))
	for k in 3:
		_stand(sets[2], "dg_pipe", west * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 4.3 + k * 2.0, -0.2)))
	kit.zone = sets[2]
	kit.lamp(west * Vector3(0, 1.35, -0.9), Color(1.0, 0.42, 0.14), 2.4, 7.0, null, 0.10)
	# The Bottom of Things: crystal grown out of the walls, and stones with other people's names on.
	var lit := {5: Color(0.62, 0.72, 1.0, 2.2), 1: Color(0.24, 0.24, 0.42)}
	for w in [west, east]:
		_stand(sets[3], "dg_crystal_a", w * Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 1.7), Vector3(0.5, -0.1, -0.5)), lit, Vector3(1.4, 1.5, 1.2))
		_stand(sets[3], "dg_crystal_b", w * Transform3D(Basis(Vector3.UP, 2.0).scaled(Vector3.ONE * 1.3), Vector3(-1.3, 0, -0.6)), lit, Vector3(1.0, 0.8, 1.0))
		for x in [-2.9, 2.7]:
			_stand(sets[3], "gravestone", w * Transform3D(Basis(Vector3.UP, 0.15 * x), Vector3(x, 0, -0.7)), {}, Vector3(0.8, 1.2, 0.35))
		kit.zone = sets[3]
		kit.lamp(w * Vector3(0.2, 1.4, -1.3), Color(0.56, 0.68, 1.0), 1.7, 7.0)
	_band(0)


func _stand(lot: StaticBody3D, model: String, xf: Transform3D, over := {}, solid := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.model(model)
	mi.material_override = kit.mat(over) if not model.begins_with("dg_crystal") else Toon.crystal(Color(0.58, 0.68, 1.0), Color(0.24, 0.24, 0.42))
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lot.add_child(mi)
	if solid != Vector3.ZERO:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = solid
		cs.shape = sh
		cs.transform = Transform3D(xf.basis.orthonormalized(), xf.origin + Vector3(0, solid.y * 0.5, 0))
		lot.add_child(cs)


func _band(i: int) -> void:
	for k in sets.size():
		sets[k].visible = k == i
		sets[k].process_mode = Node.PROCESS_MODE_INHERIT if k == i else Node.PROCESS_MODE_DISABLED
	kit.repaint(BANDS[i].stone)
	kit.burn(BANDS[i].fire)
	kit.tint = BANDS[i].tint


func _build_well() -> void:
	var home := Vector3(-main.FORT_C.x, 0, -main.FORT_C.z).normalized()
	var p: Vector3 = main.FORT_C + home * 3.4 + Vector3(home.z, 0, -home.x) * 5.2 + Vector3(0, 1.82, 0)
	var b := StaticBody3D.new()
	b.position = p
	main.add_child(b)
	Toon.sculpt(b, "well", preload("res://scripts/beasts.gd")._pal(preload("res://scripts/dress.gd").BASE, {7: Color(0.30, 0.28, 0.32)}))
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 1.1
	cy.height = 1.4
	cs.shape = cy
	cs.position.y = 0.6
	b.add_child(cs)
	main.add_interactable(p + Vector3(0, 0.6, 0), 2.8, "E  Look down the well", look, func(): return main.fort_freed)
	well_at = p + home * -2.2 + Vector3(0, 0.6, 0)


var well_at := Vector3.ZERO


func _box(size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = pos
	body.add_child(cs)


# ------------------------------------------------------------------ in and out

func starts() -> Array:
	## Floors you may begin on: the first, and one past every fifth you've cleared.
	var out: Array = [1]
	var f := 5
	while f <= best:
		out.append(f + 1)
		f += 5
	return out.slice(maxi(out.size() - 4, 0))


func look() -> void:
	var pages := ["The bucket goes down, and down. After a while you stop hearing it.", "There are steps cut into the side. Somebody has scratched a number by the top one: %s." % ("a nought" if best == 0 else str(best))]
	var next := 0
	for k in MARKS:
		if k > best:
			next = k
			break
	if next > 0:
		pages.append("(Clear floor %d for %s. You keep the doubloons in the pot if you climb out. Fall, and you keep half.)" % [next, MARKS[next]])
	var from := starts()
	var opts: Array = from.map(func(f): return "Start at floor %d" % f)
	opts.append("Leave it alone")
	main.open_dialog("", pages, opts, func(c):
		if c < from.size():
			go_down(from[c]))


func go_down(from := 1) -> void:
	inside = true
	main.in_cave = true
	pot = 0
	boons = {}
	floor_n = from - 1
	main._teleport(to_global(Vector3(0, 0.3, 7.5)), 0.0)
	main.hud.flash(Color(0, 0, 0, 1), 1.0)
	if is_instance_valid(main.phantom):
		main.phantom.leaving = true
	_next()


func _climb() -> void:
	if floor_n <= 1 and phase != "clear":
		_out(1.0)
		return
	main.open_dialog("", ["Out, with %d doubloons in the pot?" % pot], ["Climb out", "Not yet"], func(c):
		if c == 0:
			_out(1.0))


func _out(share: float) -> void:
	var got := int(pot * share)
	main.glass += got
	leave()
	main.in_cave = false
	main._teleport(well_at, 0.0)
	main.hud.flash(Color(0, 0, 0, 1), 1.0)
	main.hud.show_message("Daylight. +%d doubloons.  (Deepest: floor %d)" % [got, best], 4.0)
	main.save_game()


func leave() -> void:
	inside = false
	phase = "idle"
	_sweep()
	boons = {}
	pot = 0


func fell() -> void:
	## Knocked out down here: half the pot comes home with you.
	var got := pot / 2
	main.glass += got
	leave()
	main.hud.show_message("Somebody hauled you up in the bucket, with %d doubloons." % got, 4.5)


# ------------------------------------------------------------------ floors

func _sweep() -> void:
	for f in foes:
		if is_instance_valid(f):
			f.queue_free()
	foes.clear()
	if keeper != null:
		keeper = null
		main.hud.set_boss("", 0.0)
	for p in props:
		if is_instance_valid(p):
			p.queue_free()
	props.clear()
	vents.clear()


func danger() -> int:
	## A step worse every four floors, and it doesn't stop.
	return 2 + maxi(floor_n - 1, 0) / 4


func keeper_of(n: int) -> Array:
	return KEEPERS[(n / 5 - 1) % KEEPERS.size()]


func plan(n: int) -> Dictionary:
	## What waits on a floor. The same floor is never quite the same twice.
	var list: Array = []
	if n % 5 == 0:
		var k: Array = keeper_of(n)
		return {"list": ["keeper"] + k[4], "twist": "", "name": k[0], "line": k[5]}
	var open: Array = FOES.keys().filter(func(k): return FOES[k][1] <= n)
	var fresh: Array = open.filter(func(k): return FOES[k][1] == n)
	var a: String = fresh[rng.randi() % fresh.size()] if not fresh.is_empty() else open[rng.randi() % open.size()]
	var b: String = open[rng.randi() % open.size()]
	var budget := 3.0 + minf(n, 14) * 0.85
	while budget > 0.6 and list.size() < 9:
		var k: String = a if rng.randf() < 0.6 else b
		list.append(k)
		budget -= FOES[k][0]
	var tw := ""
	if n >= 3 and rng.randf() < 0.55:
		tw = TWISTS.keys()[rng.randi() % TWISTS.size()]
	return {"list": list, "twist": tw, "name": "%s%s" % [str(NAMES[a]).capitalize(), "" if a == b or not list.has(b) or not list.has(a) else " and " + str(NAMES[b])]}


func _next() -> void:
	floor_n += 1
	_sweep()
	rng.randomize()
	var p := plan(floor_n)
	twist = p.twist
	phase = "enter"
	gap = 1.4
	_dress()
	_grille(true)
	main.player.global_position = to_global(Vector3(0, 0.3, 7.5))
	main.player.velocity = Vector3.ZERO
	main.cam_rig.yaw = 0.0
	main.cam_rig.snap()
	var what: String = TWISTS[twist] if twist != "" else str(p.name) + "."
	if p.has("line"):
		main.hud.show_boss_card(p.name, p.line, "Floor %d    Danger %d" % [floor_n, main.might.danger_here()])
	else:
		main.hud.show_card("Floor %d" % floor_n, "%s. %s" % [band().name, what] if floor_n % 5 == 1 else what, "Danger %d" % main.might.danger_here() if floor_n % 4 == 1 else "")
	_queue = p.list


var _queue: Array = []


func _grille(down: bool) -> void:
	shut_body.process_mode = Node.PROCESS_MODE_INHERIT if down else Node.PROCESS_MODE_DISABLED
	var tw := create_tween()
	tw.tween_property(shutter, "position:y", 0.0 if down else 4.3, 0.2 if down else 1.0).set_trans(Tween.TRANS_BOUNCE if down else Tween.TRANS_SINE)


func band() -> Dictionary:
	return BANDS[((floor_n - 1) / 5) % BANDS.size()]


func _dress() -> void:
	## Clutter to fight round, laid out afresh.
	var spots: Array = []
	for i in 40:
		if spots.size() >= 6:
			break
		var p := Vector3(rng.randf_range(-7.8, 7.8), 0, rng.randf_range(-7.5, 4.5))
		if Vector2(p.x, p.z).length() < 2.4 or (absf(absf(p.x) - 5.0) < 1.9 and absf(absf(p.z) - 4.5) < 1.9):
			continue
		if spots.all(func(q): return p.distance_to(q) > 3.6):
			spots.append(p)
	for i in spots.size():
		if twist == "powder" and i < 5:
			var k := preload("res://scripts/keg.gd").new()
			k.main = main
			add_child(k)
			k.position = spots[i]
			props.append(k)
			continue
		var b := StaticBody3D.new()
		b.position = spots[i]
		b.rotation.y = rng.randf() * TAU
		add_child(b)
		props.append(b)
		var what: Array = band().clutter[rng.randi() % 4]
		kit.piece_on(b, what[0])
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = what[1]
		cs.shape = sh
		cs.position.y = what[1].y * 0.5
		b.add_child(cs)
	for q in torches:
		q[0].visible = twist != "dark"
	kit.dim = 0.35 if twist == "dark" else 1.0
	_band(((floor_n - 1) / 5) % BANDS.size())


func _spawn(kind: String, at: Vector3) -> Node3D:
	if kind == "keeper":
		var k: Array = keeper_of(floor_n)
		keeper = _spawn(k[1], to_global(Vector3(0, 0.9, -5.0)))
		keeper_top = k[3]
		keeper.health = keeper_top
		# Whoever has the keys is always a good deal bigger than the rest.
		keeper.scale *= {"moss": 1.4, "tin": 1.7}.get(k[1], 1.0)
		var bad: Array = k[2].duplicate()
		if floor_n > 20:
			bad.append(["swift", "frost", "leech"][floor_n / 5 % 3])
		TraitsScript.put(main, keeper, bad)
		GuardScript.put(main, keeper, k[0], 9.0 + 1.2 * danger(), 4.0)
		main.hud.set_boss(k[0], 1.0)
		return keeper
	var c := to_global(Vector3.ZERO)
	var foe: Node3D
	match kind:
		"gloop": foe = main.spawn_enemy(at, c, HALF, Color(0.85, 0.3, 0.3))
		"biggloop": foe = main.spawn_enemy(at, c, HALF, Color(0.85, 0.3, 0.3), 1.6)
		"huge": foe = main.spawn_enemy(at, c, HALF, Color(0.45, 0.15, 0.35), 2.3)
		"crab": foe = main.spawn_crab(at, c, HALF)
		"shell": foe = main.spawn_shellback(at, c, HALF)
		"moss": foe = main.spawn_mossguard(at, c, HALF)
		"bird": foe = main.spawn_divebird(c, 6.0, ORIGIN.y)
		_:
			foe = {"wolf": WolfScript, "pirate": PirateScript, "rime": PirateScript, "gun": MusketeerScript, "spore": SporeScript, "tin": ApprenticeScript, "spine": main.STRAY_SCRIPTS.spine, "monkey": main.STRAY_SCRIPTS.monkey, "hush": main.STRAY_SCRIPTS.hush}[kind].new()
			if kind == "rime":
				foe.frozen_crew = true
				foe.health = 5
			foe.main = main
			foe.home = c
			foe.home_radius = HALF
			foe.position = at
			main.add_child(foe)
			if kind == "spore":
				foe.wake()
	foe.add_to_group("always_awake")
	foe.set_meta("looked", true)
	# Deeper means more danger (see danger()), and a touch more to get through besides.
	var tough := 1.0 + maxf(floor_n - 3, 0) * 0.025
	foe.health = int(ceil(foe.health * tough))
	main.spawn_burst(at + Vector3.UP * 0.5, Color(0.6, 0.9, 1.0), 14, 0.18)
	return foe


func _process(delta: float) -> void:
	if inside and not main.in_cave:
		fell()
	if not inside or main.state != "play":
		return
	match phase:
		"enter":
			gap -= delta
			if gap <= 0.0:
				phase = "fight"
				var i := 0
				for k in _queue:
					var a := i * TAU / _queue.size() + rng.randf() * 0.4
					foes.append(_spawn(k, to_global(Vector3(sin(a) * 6.0, 0.9, cos(a) * 5.0 - 2.5))))
					i += 1
				main.play_sfx("tick")
		"fight":
			_vents(delta)
			if keeper != null:
				if is_instance_valid(keeper) and not keeper.dead:
					main.hud.set_boss(keeper_of(floor_n)[0], float(keeper.health) / keeper_top)
				else:
					keeper = null
					main.hud.set_boss("", 0.0)
			foes = foes.filter(func(f): return is_instance_valid(f) and not f.dead)
			if foes.is_empty():
				_cleared()


func _vents(delta: float) -> void:
	if twist != "vents":
		return
	warm -= delta
	if warm <= 0.0:
		warm = 1.5
		var p: Vector3 = to_local(main.player.global_position)
		for i in 3:
			var at := Vector3(clampf(p.x + (0.0 if i == 0 else rng.randf_range(-6, 6)), -9, 9), 0.06, clampf(p.z + (0.0 if i == 0 else rng.randf_range(-6, 6)), -9, 9))
			var m := MeshInstance3D.new()
			m.mesh = Toon.cyl(1.35, 1.35, 0.03, 24)
			m.material_override = Toon.unshaded(Color(1.0, 0.42, 0.14, 0.15), true).duplicate()
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.position = at
			add_child(m)
			vents.append({"node": m, "t": 0.0})
			props.append(m)
	vents = vents.filter(func(v): return is_instance_valid(v.node))
	for v in vents:
		v.t += delta
		v.node.material_override.albedo_color.a = 0.15 + 0.5 * clampf(v.t / 1.2, 0.0, 1.0)
		if v.t > 1.2 and not v.has("gone"):
			v.gone = true
			FX.fireball(main, v.node.global_position + Vector3(0, 0.5, 0), 1.2)
			main.play_sfx("pop")
			var d: Vector3 = main.player.global_position - v.node.global_position
			if Vector2(d.x, d.z).length() < 1.4 and d.y < 1.6:
				main.player.take_damage(1, Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else Vector3.BACK, true)
			for f in foes:
				if is_instance_valid(f) and not f.dead and Vector2(f.global_position.x - v.node.global_position.x, f.global_position.z - v.node.global_position.z).length() < 1.4:
					for k in ["hurt", "hurt_timer"]:
						if k in f:
							f.set(k, 0.0)
					f.hit(Vector3.BACK, 2)
			v.node.queue_free()
	vents = vents.filter(func(v): return not v.has("gone"))


func _cleared() -> void:
	phase = "clear"
	pot += 10 + floor_n * 5 + (25 if boons.has("purse") else 0)
	main.play_sfx("win")
	_grille(false)
	for q in torches:
		q[0].visible = true
	kit.dim = 1.0
	if floor_n % 5 == 0:
		main.might.earn((2 + floor_n / 5) if floor_n > best else 1, keeper_of(floor_n)[0])
	if floor_n > best:
		best = floor_n
		_mark(best)
	else:
		main.hud.show_message("Floor %d clear.  %d doubloons in the pot." % [floor_n, pot], 2.6)
	main.save_game()


func _mark(n: int) -> void:
	match n:
		5:
			main.glass += 150
		10:
			main.heart_upgrades += 1
			main.crew.refresh()
			main.player.health = main.player.max_health
		15:
			if not main.sail_dyes.has("Deepwell"):
				main.sail_dyes.append("Deepwell")
			main.sail_dye = "Deepwell"
			main.apply_sail()
		20:
			main.glass += 500
	if MARKS.has(n):
		main.hud.flash(Color(1, 0.95, 0.7, 0.6), 0.8)
		main.hud.show_message("FLOOR %d!  Somebody's left you %s." % [n, MARKS[n]], 4.5)
	else:
		main.hud.show_message("Floor %d clear, your deepest yet.  %d doubloons in the pot." % [n, pot], 3.0)


func _ledge() -> void:
	## One thing from the ledge, and then the steps.
	var pool: Array = BOONS.keys().filter(func(k): return not boons.has(k) or k in ["bread", "whet", "powder", "bombs"])
	if not main.has_bombs:
		pool.erase("bombs")
	if int(boons.get("whet", 0)) >= 2:
		pool.erase("whet")
	if int(boons.get("powder", 0)) >= 2:
		pool.erase("powder")
	pool.shuffle()
	var pick: Array = pool.slice(0, 3)
	var opts: Array = pick.map(func(k): return "%s: %s" % [BOONS[k][0], BOONS[k][1]])
	opts.append("Climb out with %d doubloons" % pot)
	main.open_dialog("", ["Three things on a ledge, and room in your pocket for one. Then down."], opts, func(c):
		if c >= pick.size():
			_out(1.0)
			return
		take(pick[c])
		_next())


func take(k: String) -> void:
	boons[k] = int(boons.get(k, 0)) + 1
	main.play_sfx("chime")
	match k:
		"bread":
			main.player.heal(6)
		"bombs":
			main.bombs = mini(main.bombs + 5, main.bomb_cap())


func objective() -> String:
	if phase == "fight":
		return "Floor %d:  %d left" % [floor_n, foes.size()]
	return "Take something from the ledge, or climb out" if phase == "clear" else "Floor %d" % floor_n


# ------------------------------------------------------------------ what the finds do

func edge() -> int:
	return int(boons.get("whet", 0)) if inside else 0


func powder() -> int:
	return int(boons.get("powder", 0)) if inside else 0


func pace() -> float:
	return 1.1 if inside and boons.has("boots") else 1.0


func glance() -> bool:
	return inside and boons.has("coat") and randf() < 0.25


func revive() -> bool:
	if not inside or not boons.has("feather"):
		return false
	boons.erase("feather")
	main.player.health = maxi(main.player.max_health / 2, 2)
	main.player.invuln = 2.5
	main.play_sfx("heart")
	main.hud.flash(Color(1, 1, 0.8, 0.7), 0.8)
	main.hud.show_message("The feather goes up in smoke, and you don't.", 2.6)
	return true
