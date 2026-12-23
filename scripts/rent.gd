extends Node3D
## Rent Day. The Redsails have sent a letter: the Mainland's theirs, it always has been, and they'll
## take what's owing in goats. They land all over the place at once, and it's a big isle to be all
## over the place on. That's what the ram's for. Every time you see them off, the rent goes up.

const Toon = preload("res://scripts/toon.gd")
const BailiffScript = preload("res://scripts/bailiff.gd")
const PirateScript = preload("res://scripts/pirate.gd")
const MusketeerScript = preload("res://scripts/musketeer.gd")
const TraitsScript = preload("res://scripts/traits.gd")
const GuardScript = preload("res://scripts/guard.gd")

# where they come ashore: what to shout, where the boat sits, and the way from there to the pen
const BEACHES := {
	"harbour": ["the HARBOUR", Vector2(22.6, 9.4), [Vector2(19, 8), Vector2(15, 5), Vector2(9, 3), Vector2(2, 4), Vector2(-3, 5.4)]],
	"north": ["the NORTH BAY, through the wood", Vector2(6, -41.5), [Vector2(6, -37), Vector2(6, -30), Vector2(9.5, -22), Vector2(7.5, -13), Vector2(-1, -8), Vector2(-4, 5)]],
	"south": ["the SOUTH BAY, right behind the pen", Vector2(-3, 32.6), [Vector2(-3, 28.4), Vector2(-3, 23), Vector2(-4, 15.6)]],
	"tower": ["the TOWER, a long way west", Vector2(-101, 63), [Vector2(-96, 70.4), Vector2(-90, 67), Vector2(-68, 55), Vector2(-63, 48), Vector2(-55, 38), Vector2(-42, 27), Vector2(-29, 18), Vector2(-21, 12), Vector2(-13.4, 3), Vector2(-7.4, 6)]],
}
# each lot: beach, how many with sacks, how many without (they're for you), and guns
const LOTS := [
	[["harbour", 2, 0, 0]],
	[["north", 2, 1, 0], ["harbour", 1, 0, 0]],
	[["south", 2, 0, 0], ["north", 1, 0, 1]],
	[["tower", 2, 1, 0], ["harbour", 1, 0, 0]],
	[["south", 1, 1, 0], ["north", 2, 0, 1], ["tower", 2, 0, 0]],
	[["harbour", 2, 1, 1], ["south", 2, 0, 0], ["north", 2, 1, 0]],
	[["tower", 3, 1, 1], ["south", 2, 1, 0], ["harbour", 2, 0, 1]],
]
const FIRST := 4               # lots the first time; one more each time after, up to all of them

var main: Node
var den: Node3D                # the Mainland
var on := false
var level := 0                 # times you've seen them off
var best := 0                  # most goats you've had left
var lot := 0
var wait := 0.0
var foes: Array = []
var boats: Array = []
var gone := 0
var chief: Node3D
var t := 0.0
var idle := 0.0                # seconds with nobody left who's here for a goat


func danger() -> int:
	return maxi(5 + level, main.might.ready_for())


func lots() -> int:
	return mini(FIRST + level, LOTS.size())


func pay(left: int) -> Dictionary:
	var d: int = danger() + int(main.might.raised)
	return {"coin": int((90 + 45 * d) * left / 6.0), "iron": int(ceil((2 + d / 2.0) * left / 6.0))}


func ready_to() -> bool:
	return den.beaten and main.fort_freed


func offer() -> void:
	var p := pay(6)
	var pages: Array = ["\"DEAR MUCKLE. Re: the island. It is ours. We enclose a map with OURS written on it.\" Then there's a drawing of a goat, with a number next to it." if level == 0 \
			else "They've written again. \"DEAR MUCKLE. Further to our last visit, which we did not enjoy.\" The rent's gone up.",
		"They'll come in at the harbour, and the bays, and the far tower, all at once. They're after the GOATS. If they get one to a boat, it's gone. Well. Till they've had it a week.\nYou'd want to be quick on your feet. Or on somebody else's.",
		"(RENT DAY. %d lots of Redsails, danger %d. You're good for %d. Pays up to %d doubloons and %d storm iron: a sixth for every goat still in the pen.)" % [lots(), danger() + main.might.raised, main.might.ready_for(), p.coin, p.iron]]
	main.open_dialog(den.WHO, pages, ["Let them come", "Not today"], func(c: int):
		if c == 0:
			begin())


func begin() -> void:
	_tidy()
	on = true
	lot = 0
	gone = 0
	wait = 3.0
	for id in den.goats:
		var g: Node3D = den.goats[id]
		g.state = "pen"
		g.visible = true
		g._go(den.pen_spot(g.slot))
	main.play_sfx("toll")
	main.hud.show_boss_card("Rent Day", "They've brought sacks.", "Danger %d" % (danger() + main.might.raised))


func left() -> int:
	return 6 - gone


func _land(q: Array) -> void:
	var b: Array = BEACHES[q[0]]
	var way: Array = b[2].map(func(v): return den.on(v, 0.2))
	var at: Vector3 = den.POS + Vector3(b[1].x, 0, b[1].y)
	var n := Node3D.new()
	add_child(n)
	n.global_position = at
	var d: Vector3 = way[0] - at
	n.rotation.y = atan2(-d.x, -d.z)
	Toon.ship_parts(n, 1.7, 0.85, 4.2, Vector3(0, 0.15, -0.2), Color(0.46, 0.14, 0.13), Color(0.80, 0.70, 0.50), Color(0.36, 0.24, 0.18))
	Toon.add(n, Toon.cyl(0.05, 0.07, 2.6, 7), Color(0.30, 0.21, 0.16), Vector3(0, 1.7, 0.6))
	Toon.flag(n, Vector2(1.1, 0.7), Color(0.80, 0.16, 0.14), Vector3(0, 2.7, 0.66), 0.0, Color(0.95, 0.9, 0.78), 1, Color(0.12, 0.1, 0.12), 0.0, 0.25)
	var boat := {"n": n, "crew": [], "beach": q[0], "t": 0.0}
	boats.append(boat)
	var k := 0
	for kind in ["sack", "blade", "gun"]:
		for i in int(q[1 + ["sack", "blade", "gun"].find(kind)]):
			var e: CharacterBody3D
			if kind == "sack":
				e = BailiffScript.new()
				e.job = self
				e.way = [at + d.normalized() * 1.5 + Vector3.UP] + way
			elif kind == "gun":
				e = MusketeerScript.new()
			else:
				e = PirateScript.new()
			e.main = main
			e.home = way[1]
			e.home_radius = 7.0 if kind == "gun" else 14.0
			var off := Vector3(sin(k * 2.4), 0, cos(k * 2.4)) * 1.1
			if den.ground(Vector2(way[0].x + off.x - den.POS.x, way[0].z + off.z - den.POS.z)) < 0.2:
				off = Vector3.ZERO
			e.position = way[0] + off + Vector3.UP * 0.8
			e.set_meta("ashore", way[1])
			e.set_meta("danger", danger())
			e.add_to_group("always_awake")
			# The last lot's got somebody in charge.
			if kind == "sack" and lot == lots() - 1 and chief == null:
				_in_charge(e)
			main.add_child(e)
			foes.append(e)
			boat.crew.append(e)
			main.spawn_burst(e.position, Color(0.9, 0.97, 1.0), 14, 0.2)
			k += 1
	main.play_sfx("splash")


func _in_charge(e: Node3D) -> void:
	chief = e
	e.brute = true
	e.health = 14 + 3 * danger()
	e.scale = Vector3.ONE * 1.4
	e.set_meta("looked", true)
	e.set_meta("hunt", "agent")
	e.ready.connect(func():
		TraitsScript.put(main, e, ["iron" if level % 2 == 0 else "swift"])
		GuardScript.put(main, e, "The Letting Agent", 9.0, 4.0))
	main.hud.toast("The LETTING AGENT is here in person. He's got the big sack.", "c_foe", 6.0)


# ---------------------------------------------------------------- what the bailiffs ask for

func take_one(who: Node3D) -> Node3D:
	var pick: Node3D = null
	var near := 99.0
	for id in den.goats:
		var g: Node3D = den.goats[id]
		if g.state in ["pen", "loose"]:
			var d: float = g.global_position.distance_to(who.global_position)
			if d < near:
				near = d
				pick = g
	if pick == null:
		return null
	pick.pick_up()
	main.play_sfx("bleat")
	main.hud.toast("They've got %s! Heading for %s." % [pick.title, BEACHES[_beach_of(who)][0]], "c_foe", 4.0)
	return pick


func _beach_of(who: Node3D) -> String:
	for b in boats:
		if who in b.crew:
			return b.beach
	return "harbour"


func away(who: Node3D) -> void:
	## Back at the boat. If he's got one, that's one gone.
	if who.goat != null:
		var g: Node3D = who.goat
		who.goat = null
		g.state = "gone"
		g.visible = false
		gone += 1
		main.play_sfx("bleat")
		main.shake_camera(0.2)
		main.hud.toast("%s's in the boat. %d left." % [g.title, left()], "c_foe", 5.0)
	foes.erase(who)
	who.dead = true
	who.queue_free()


func spot() -> Array:
	## Where you're wanted most: whoever's got a goat and is nearest his boat; failing that, whoever's nearest the pen.
	var pick: Node3D = null
	var worst := 1e9
	for e in foes:
		if not is_instance_valid(e) or e.dead:
			continue
		var s := 1e6
		if e is BailiffScript:
			s = e.global_position.distance_to(e.way[0]) if e.goat != null else 400.0 + e.global_position.distance_to(den.pen_middle())
		if s < worst:
			worst = s
			pick = e
	if pick == null:
		return [den.pen_middle(), "the pen", false]
	return [pick.global_position, "the one with the goat" if pick is BailiffScript and pick.goat != null else "the Redsails", false]


# ---------------------------------------------------------------- all the time

func _physics_process(delta: float) -> void:
	if not on:
		return
	t += delta
	var p: Node3D = main.player
	for b in boats:
		b.t += delta
		b.n.position.y = 0.10 * sin(b.t * 1.4)
		b.n.rotation.z = 0.04 * sin(b.t * 1.1)
	if p.health <= 0 or Vector2(p.global_position.x - den.POS.x, p.global_position.z - den.POS.z).length() > 170.0:
		_tidy()
		main.hud.show_message("They take the lot, and leave a receipt.\nIshbel will have them back by teatime. She always does.", 4.0)
		return
	if main.state != "play":
		return
	foes = foes.filter(func(e): return is_instance_valid(e) and not e.dead)
	for e in foes:
		# Knocked in the sea, they come up the beach again, dripping. Otherwise you'd be here all day.
		var wet: float = float(e.get_meta("wet", 0.0)) + delta if e.global_position.y < -0.7 else 0.0
		e.set_meta("wet", wet)
		if wet > 1.2:
			e.global_position = (e.get_meta("ashore") as Vector3) + Vector3.UP * 0.6
			e.velocity = Vector3.ZERO
			e.set_meta("wet", 0.0)
			main.spawn_burst(e.global_position, Color(0.9, 0.97, 1.0), 14, 0.2)
	if left() <= 0:
		_tidy()
		main.play_sfx("bellow")
		main.open_dialog(den.WHO, ["That's all six. They'll be back in a week, with ribbons on, and I'll never hear the end of it.", "Don't you fret. Get your breath, and come and see me."])
		return
	idle = 0.0 if foes.is_empty() or foes.any(func(e): return e is BailiffScript) else idle + delta
	if not foes.is_empty() and idle < 14.0:
		wait = 2.6
		return
	if idle >= 14.0 and lot >= lots():
		# The ones with no sacks can see how this is going.
		main.hud.toast("The rest of them get back in the boat, and say they were leaving anyway.", "quest", 4.0)
		for e in foes:
			main.spawn_burst(e.global_position + Vector3.UP, Color(0.9, 0.97, 1.0), 14, 0.2)
			e.dead = true
			e.queue_free()
		foes.clear()
	wait -= delta
	if wait > 0.0:
		return
	if lot >= lots():
		_won()
		return
	idle = 0.0
	_row_off()
	var names: Array = []
	for q in LOTS[lot]:
		_land(q)
		names.append(BEACHES[q[0]][0])
	main.play_sfx("toll")
	main.hud.show_message("%s  They're landing at %s!" % ["LAST LOT." if lot == lots() - 1 else "Lot %d of %d." % [lot + 1, lots()], " and ".join(names)], 4.0)
	lot += 1
	wait = 2.6


func _row_off() -> void:
	for b in boats:
		b.n.queue_free()
	boats.clear()


func _won() -> void:
	var n := left()
	var q := pay(n)
	_tidy()
	level += 1
	best = maxi(best, n)
	main.glass += q.coin
	main.might.earn(q.iron, "Rent Day")
	main.play_sfx("pearl")
	main.hud.show_card("Paid in Full", ["", "One goat. She's very smug.", "Two goats, and they're not speaking.", "Half of them. It's a start.", "Four! Four's a flock.", "Five. Somebody'll have to tell Clarence's friend.", "All six. The Redsails left their sacks."][n], "Goats kept  %d of 6      +%d doubloons" % [n, q.coin])
	if not den.horn:
		den.horn = true
		get_tree().create_timer(5.0).timeout.connect(func():
			main.open_dialog(den.WHO, ["You'll have earned this, then. It's off his father.", "(THE LAIRD'S HORN! Lock on to something out of doors and press Y, and the Laird goes straight through it. Then he needs a minute.)"]))
	main.save_game()


func _tidy() -> void:
	on = false
	for e in foes:
		if is_instance_valid(e) and not e.dead:
			e.dead = true
			e.queue_free()
	foes.clear()
	chief = null
	_row_off()
	for id in den.goats:
		var g: Node3D = den.goats[id]
		if den.home.has(id):
			g.state = "pen"
			g.visible = true
			g._go(den.pen_spot(g.slot))


func pack() -> Dictionary:
	return {"level": level, "best": best}


func unpack(d: Dictionary) -> void:
	level = maxi(int(d.get("level", 0)), 0)
	best = clampi(int(d.get("best", 0)), 0, 6)
