extends Node3D
## The Brawler's Ring: an island arena run by Marlo. Five waves of foes.
## Win once for the Gale Blade (stronger sword), and again for doubloons.

const Toon = preload("res://scripts/toon.gd")
const TuftScript = preload("res://scripts/tuft.gd")

const CENTER := Vector3(170, 0, 150)
const R := 10.5
const WAVES := [
	[["gloop", 3]],
	[["crab", 2], ["gloop", 2]],
	[["shell", 1], ["moss", 1]],
	[["bird", 2], ["biggloop", 1]],
	[["shell", 1], ["moss", 1], ["crab", 1], ["huge", 1]],
]

# For proven champions: faster foes, nastier company.
const GAUNTLET := [
	[["wolf", 3]],
	[["rime", 3]],
	[["monkey", 2], ["spine", 2]],
	[["shell", 2], ["wolf", 2]],
	[["pirate", 4]],
	[["moss", 2], ["hush", 2]],
	[["huge", 2], ["wolf", 2], ["gun", 1]],
]
const GAUNTLET_PAY := 200

# Great foes who'd like a word. Each time you win, the next one comes back a danger worse.
const GRUDGES := [
	{"id": "mother", "name": "The Bogtoad Mother", "danger": 2, "cry": "She's had time to think about it."},
	{"id": "ironshell", "name": "The Ironshell", "danger": 3, "cry": "It's been polished. That's not a good sign."},
	{"id": "barnacle", "name": "The Barnacle King", "danger": 3, "cry": "New barnacles. Same king. Bring your hook."},
	{"id": "redmane", "name": "Captain Redmane", "danger": 4, "cry": "\"I slipped. LAST time, I slipped.\""},
	{"id": "gulper", "name": "Old Gulper", "danger": 4, "cry": "They had to bring the pool as well."},
	{"id": "hawk", "name": "The Thunderhawk", "danger": 4, "cry": "Nobody's sure how they got it into the envelope."},
	{"id": "jarl", "name": "The Rime Jarl", "danger": 5, "cry": "It is a great deal warmer here than he'd like."},
	{"id": "foreman", "name": "The Foreman", "danger": 5, "cry": "\"YOU ARE STILL LATE.\""},
	{"id": "king", "name": "The Squall King", "danger": 6, "cry": "He's brought his own weather."},
	{"id": "crake", "name": "Admiral Crake", "danger": 7, "cry": "\"I've cleared my afternoon.\""},
]

const BossScript = preload("res://scripts/boss.gd")
const HawkScript = preload("res://scripts/thunderhawk.gd")
const GulperScript = preload("res://scripts/gulper.gd")
const QueenScript = preload("res://scripts/queen.gd")
const IronshellScript = preload("res://scripts/ironshell.gd")
const BarnacleScript = preload("res://scripts/barnacle.gd")
const CaptainScript = preload("res://scripts/captain.gd")
const JarlScript = preload("res://scripts/jarl.gd")
const ForemanScript = preload("res://scripts/foreman.gd")
const CrakeScript = preload("res://scripts/crake.gd")
const ApprenticeScript = preload("res://scripts/apprentice.gd")
const WolfScript = preload("res://scripts/rimewolf.gd")
const PirateScript = preload("res://scripts/pirate.gd")
const MusketeerScript = preload("res://scripts/musketeer.gd")

var main: Node
var hard := false
var active := false
var wave := 0
var foes: Array = []
var gap := 0.0
var flags: Array = []
var t := 0.0
var grudge := {}               # the match being fought, empty for the ordinary waves
var rival: Node3D
var beaten_t := 0.0
var wins := {}                 # great foe: how many rematches you've won


func build() -> void:
	var body: StaticBody3D = main._island(CENTER, 16.0, false, "Brawler's Ring")
	# Trampled dirt floor inside a rope ring.
	var sand := Color(0.66, 0.54, 0.4)
	Toon.add(body, Toon.cyl(R, R + 0.1, 0.1, 48), sand, Vector3(0, 1.88, 0)).material_override = Toon.mat_surface(sand, 2)
	for c in main.get_children():
		if c.get_script() == TuftScript and Vector2(c.position.x - CENTER.x, c.position.z - CENTER.z).length() < R + 0.3:
			c.queue_free()
	for c in body.get_children():
		if c.is_in_group("flowers") and Vector2(c.position.x, c.position.z).length() < R + 0.5:
			c.queue_free()
	var ring := TorusMesh.new()
	ring.inner_radius = R - 0.25
	ring.outer_radius = R + 0.1
	Toon.add(body, ring, Color(0.62, 0.52, 0.36), Vector3(0, 1.92, 0), Vector3.ZERO, Vector3(1, 0.3, 1))
	for k in 8:
		var a := k * TAU / 8.0 + PI / 8.0
		var pp := Vector3(cos(a) * (R + 1.6), 1.85, sin(a) * (R + 1.6))
		Toon.add(body, Toon.cyl(0.3, 0.38, 3.2, 7), Color(0.34, 0.25, 0.18), pp + Vector3(0, 1.6, 0), Vector3(0, k * 25, 0))
		Toon.add(body, Toon.cyl(0.5, 0.3, 0.35, 8), Color(0.2, 0.2, 0.22), pp + Vector3(0, 3.3, 0))
		var ember := Toon.add(body, Toon.sphere(0.32, 8, 4), Color(1.0, 0.55, 0.2), pp + Vector3(0, 3.5, 0), Vector3.ZERO, Vector3(1, 0.6, 1))
		ember.material_override = Toon.unshaded(Color(1.0, 0.6, 0.25))
		for rh in [1.0, 2.0]:
			var a2 := a + TAU / 8.0
			var pq := Vector3(cos(a2) * (R + 1.6), 1.85, sin(a2) * (R + 1.6))
			var mid := (pp + pq) * 0.5 + Vector3(0, rh - 0.15, 0)
			var span := pq - pp
			var rope := Toon.add(body, Toon.cyl(0.04, 0.04, span.length(), 5), Color(0.7, 0.6, 0.42), mid)
			rope.basis = Basis.looking_at(span.normalized(), Vector3.UP) * Basis(Vector3.RIGHT, PI / 2.0)
		main._collider(body, pp + Vector3(0, 1.6, 0), main._cyl_shape(0.5, 3.2))
		var flag := Node3D.new()
		flag.position = pp + Vector3(0, 3.45, 0)
		body.add_child(flag)
		Toon.add(flag, Toon.cyl(0.04, 0.04, 1.6, 6), Color(0.45, 0.3, 0.16), Vector3(0, 0.8, 0))
		Toon.flag(flag, Vector2(1.25, 0.62), Color(0.76, 0.2, 0.17) if k % 2 == 0 else Color(0.92, 0.72, 0.3), Vector3(0.03, 1.28, 0), 0.0, Color(0.95, 0.9, 0.76) if k % 2 == 0 else Color(0.5, 0.14, 0.12), 2, Color(0.95, 0.9, 0.76), 0.0, 0.35)
		flags.append(flag)
	var host_pos := CENTER + Vector3(0, 1.66, R + 1.5)
	main._npc("brawler", host_pos, "Marlo", talk)
	main._sign(body, Vector3(3.2, 1.85, R + 3.4), "\"The Brawler's Ring\"\nFive waves. No leaving the ring!\nGRUDGES SETTLED. Enquire within.")


func talk() -> void:
	if active:
		main.open_dialog("Marlo", ["Don't chat, FIGHT! Wave %d of %d!" % [wave, waves().size()]])
		return
	var pages: Array
	if not main.arena_won:
		pages = ["HAH! A challenger! Welcome to the Brawler's Ring.",
			"Five waves of beasts. Beat them all without stepping out of the ring, and the Gale Blade is yours. A sword that cuts like the wind itself!"]
	else:
		pages = ["Back for more, champion? Clear the ring again and I'll pay you 50 doubloons."]
	if main.arena_won:
		if not main.gauntlet_won:
			pages.append("Or are you ready for the GAUNTLET? Seven waves. Wolves from the frozen north, gunmen, the lot. Danger 5, mind. Win that and there's %d doubloons and a wolf pelt in it." % GAUNTLET_PAY)
		if not owed().is_empty():
			if not main.bell.owed().is_empty() and main.bell.wins.is_empty():
				pages.append("The BIG ones won't fit in my ring. I measured. There's a bell for those, straight out from the landing. Take your boat, give it a ring, and stand back.")
			pages.append("And I've had LETTERS. There's great foes out there who say you got lucky. I said I'd pass it on.")
		main.open_dialog("Marlo", pages, ["The usual five waves", "Run the Gauntlet", "Grudge matches", "Not yet"] if not owed().is_empty() else ["The usual five waves", "Run the Gauntlet", "Not yet"], func(choice):
			if choice <= 1:
				hard = choice == 1
				start()
			elif choice == 2 and not owed().is_empty():
				_letters())
		return
	hard = false
	main.open_dialog("Marlo", pages, ["Bring it on!", "Not yet"], func(choice):
		if choice == 0:
			start())


func owed() -> Array:
	## Everyone you've beaten who could be got onto the island.
	return GRUDGES.filter(func(g): return main.might.has_beaten(g.id))


func worth(g: Dictionary) -> Dictionary:
	var d := level(g)
	return {"iron": 1 + d / 2 + main.might.raised, "coin": 40 + 25 * d}


func standing(g: Dictionary) -> int:
	## Nobody answers a letter unless they fancy their chances: at least a match for your blade and coat.
	return maxi(int(g.danger), main.might.ready_for()) + int(wins.get(g.id, 0))


func level(g: Dictionary) -> int:
	return standing(g) + main.might.raised


func danger() -> int:
	## How bad it is inside the ropes while a match is on, before any storm signals.
	if not grudge.is_empty():
		return standing(grudge)
	return 5 if hard else 2


func _letters() -> void:
	var list := owed()
	var rows: Array = []
	for g in list:
		var w := worth(g)
		var n := int(wins.get(g.id, 0))
		rows.append({"text": g.name, "extra": "danger %d" % level(g), "price": 0, "can": true,
			"note": "%s\nPays %d storm iron and %d doubloons.%s" % [g.cry, w.iron, w.coin, "" if n == 0 else "  Beaten here %s, and angrier for it." % ("once" if n == 1 else "%d times" % n)]})
	rows.append("Not today")
	main.open_dialog("Marlo", ["One of them, one of you, one ring. They come back WORSE every time you win, so think on. (Your blade and coat are good for danger %d.)" % main.might.ready_for()], rows, func(c: int):
		if c < list.size():
			call_out(list[c]))


func call_out(g: Dictionary) -> void:
	## A great foe, on its own, in the ring.
	grudge = g
	hard = false
	active = true
	wave = 0
	beaten_t = 0.0
	main._teleport(CENTER + Vector3(0, 2.2, R - 2.5), 0.0)
	main.hud.flash(Color(0, 0, 0, 1), 0.8)
	var ground := CENTER + Vector3(0, 1.95, 0)
	var at := ground + Vector3(0, 0.3, -5.0)
	match g.id:
		"mother", "king":
			rival = QueenScript.new() if g.id == "mother" else BossScript.new()
			rival.player = main.player
			rival.home = ground
			rival.home_radius = R - 1.5
			rival.size = 2.6 if g.id == "mother" else 3.2
			rival.color = Color(0.95, 0.4, 0.7) if g.id == "mother" else Color(0.32, 0.34, 0.6)
			rival.damage = 2
			at.y += 4.0
		"ironshell":
			rival = IronshellScript.new()
			rival.roof = false
			rival.home = ground
			rival.home_radius = R - 1.5
		"barnacle":
			rival = BarnacleScript.new()
			rival.home = ground
			rival.home_radius = R - 2.0
			rival.health = 28
			rival.max_health = 28
		"redmane", "crake":
			rival = CaptainScript.new() if g.id == "redmane" else CrakeScript.new()
			rival.ship = self
			rival.area_center = ground
			rival.area_half = Vector2(6.8, 6.8)
		"gulper":
			rival = GulperScript.new()
			rival.pond = self
			rival.home = ground
			rival.home_radius = R - 2.0
		"hawk":
			rival = HawkScript.new()
			rival.nest = self
			rival.arena_center = ground
			rival.arena_r = R - 0.5
		"jarl":
			rival = JarlScript.new()
			rival.lair = self
			rival.home = ground
			rival.home_radius = R - 1.0
		"foreman":
			rival = ForemanScript.new()
			rival.hall = self
			rival.home = ground
			rival.home_radius = R - 1.2
	rival.main = main
	rival.position = at
	rival.set_meta("danger", danger())
	rival.set_meta("grudge", true)
	rival.set_meta("looked", true)
	rival.add_to_group("always_awake")
	main.add_child(rival)
	rival.set_meta("danger", danger())
	main.play_sfx("squawk")
	main.hud.show_boss_card(g.name, g.cry, "Danger %d" % level(g))


func _ring_foes() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e): return is_instance_valid(e) and not e.is_queued_for_deletion() and Vector2(e.global_position.x - CENTER.x, e.global_position.z - CENTER.z).length() < R + 5.0)


func _grudge_on(delta: float) -> void:
	if grudge.id == "barnacle" and is_instance_valid(rival) and not rival.dead:
		main.hud.set_boss(grudge.name, float(rival.health) / rival.max_health)
	var down: bool = not is_instance_valid(rival) or rival.dead
	if not down or not _ring_foes().is_empty():
		beaten_t = 0.0
		return
	beaten_t += delta
	if beaten_t < 1.8:
		return
	var w := worth(grudge)
	var g := grudge
	_clear_rival()
	active = false
	grudge = {}
	wins[g.id] = int(wins.get(g.id, 0)) + 1
	main.glass += w.coin
	main.play_sfx("pearl")
	main.hud.flash(Color(1, 1, 1, 0.6), 0.8)
	main.hud.show_message("%s is carried out by the ankles!\n+%d doubloons. Next time it'll be danger %d." % [g.name, w.coin, level(g)], 4.0)
	main.might.earn(w.iron, "Marlo's purse")
	main.renown.count("grudges")
	main.save_game()


func _clear_rival() -> void:
	if is_instance_valid(rival):
		rival.queue_free()
	rival = null
	main.hud.set_boss("", 0.0)


# What a great foe expects of whoever owns the place.

func summon_crew() -> void:
	main.hud.show_message("Redmane whistles, and two of the crowd turn out not to be the crowd.", 2.4)
	for x in [-6.0, 6.0]:
		_helper(PirateScript.new(), x)


func second_wave() -> void:
	main.hud.show_message("Marines, to the Admiral!", 2.0)
	for x in [-6.0, 6.0]:
		_helper(MusketeerScript.new() if x > 0.0 else PirateScript.new(), x)


func call_wolves(n: int) -> void:
	for i in n:
		_helper(WolfScript.new(), -6.0 + 12.0 * (i % 2))


func call_apprentices(n: int) -> void:
	for i in n:
		_helper(ApprenticeScript.new(), -6.0 + 12.0 * (i % 2))


func _helper(foe: Node3D, x: float) -> void:
	foe.set_meta("danger", maxi(danger() - 1, 1))
	foe.set_meta("looked", true)
	_enter(foe, CENTER + Vector3(x, 2.6, randf_range(-3.0, 3.0)))


func on_hawk_defeated() -> void:
	pass


func on_gulper_beaten(_at: Vector3) -> void:
	pass


func jarl_rest() -> void:
	pass


func on_jarl_beaten(_at: Vector3) -> void:
	pass


func on_captain_defeated() -> void:
	pass


func on_crake_beaten() -> void:
	var a := rival
	get_tree().create_timer(1.4).timeout.connect(func():
		if is_instance_valid(a):
			main.spawn_burst(a.global_position + Vector3.UP, Color(0.9, 0.9, 0.95), 24, 0.2)
			a.queue_free())


func waves() -> Array:
	return GAUNTLET if hard else WAVES


func start() -> void:
	grudge = {}
	active = true
	wave = 0
	gap = 1.5
	# You can talk to Marlo from outside the ropes.
	main._teleport(CENTER + Vector3(0, 2.2, R - 2.5), 0.0)
	main.play_sfx("squawk")
	main.hud.show_message("THE GAUNTLET!\nStay inside the ring!" if hard else "FIGHT!\nStay inside the ring!", 2.0)


func _spawn_wave() -> void:
	wave += 1
	foes.clear()
	for group in waves()[wave - 1]:
		for i in group[1]:
			var a := randf() * TAU
			var pos := CENTER + Vector3(cos(a) * 6.5, 2.8, sin(a) * 6.5)
			var foe: Node3D
			match group[0]:
				"gloop":
					foe = main.spawn_enemy(pos, CENTER, R, Color(0.85, 0.3, 0.3))
				"biggloop":
					foe = main.spawn_enemy(pos, CENTER, R, Color(0.85, 0.3, 0.3), 1.6)
				"huge":
					foe = main.spawn_enemy(pos, CENTER, R, Color(0.55, 0.15, 0.2), 2.2)
				"crab":
					foe = main.spawn_crab(pos, CENTER, R)
				"shell":
					foe = main.spawn_shellback(pos, CENTER, R)
				"bird":
					foe = main.spawn_divebird(CENTER, R * 0.6)
				"wolf":
					foe = _enter(WolfScript.new(), pos)
				"pirate":
					foe = _enter(PirateScript.new(), pos)
				"rime":
					var rb := PirateScript.new()
					rb.frozen_crew = true
					rb.health = 5
					foe = _enter(rb, pos)
				"gun":
					foe = _enter(MusketeerScript.new(), pos)
				"moss":
					foe = main.spawn_mossguard(pos, CENTER, R)
				"monkey", "spine", "hush":
					foe = _enter(main.STRAY_SCRIPTS[group[0]].new(), pos)
			foes.append(foe)
			main.spawn_burst(pos, Color(1.0, 0.9, 0.6), 14, 0.18)
	main.play_sfx("tick")
	main.hud.show_message("Wave %d / %d!" % [wave, waves().size()] if wave < waves().size() else "FINAL WAVE!", 2.0)


func _enter(foe: Node3D, pos: Vector3) -> Node3D:
	foe.main = main
	foe.home = CENTER
	foe.home_radius = R
	foe.position = pos
	main.add_child(foe)
	return foe


func _process(delta: float) -> void:
	t += delta
	for i in flags.size():
		flags[i].rotation.y = sin(t * 1.7 + i) * 0.35
	if not active:
		return
	var p: Node3D = main.player
	var d: Vector3 = p.global_position - CENTER
	d.y = 0.0
	if d.length() > R + 3.0 or p.in_boat or p.health <= 0:
		_fail()
		return
	if not grudge.is_empty():
		_grudge_on(delta)
		return
	foes = foes.filter(func(f): return is_instance_valid(f) and not f.dead)
	if foes.is_empty():
		gap -= delta
		if gap <= 0.0:
			if wave >= waves().size():
				_win()
			else:
				_spawn_wave()
				gap = 1.6


func _fail() -> void:
	active = false
	if not grudge.is_empty():
		grudge = {}
		for e in _ring_foes():
			e.queue_free()
		_clear_rival()
	for f in foes:
		if is_instance_valid(f):
			f.queue_free()
	foes.clear()
	if main.player.health > 0:
		main.hud.show_message("You left the ring! Talk to Marlo to try again.", 3.0)


func _win() -> void:
	active = false
	main.play_sfx("pearl")
	main.hud.flash(Color(1, 1, 1, 0.6), 0.8)
	main.spawn_burst(main.player.global_position + Vector3.UP * 2.0, Color(1.0, 0.85, 0.35), 50, 0.2)
	if hard:
		var first: bool = not main.gauntlet_won
		main.gauntlet_won = true
		main.glass += GAUNTLET_PAY if first else 100
		main.might.earn(6 if first else 3, "the Gauntlet")
		if first:
			if not main.hats_owned.has("Wolf Hood"):
				main.hats_owned.append("Wolf Hood")
			main.hat = "Wolf Hood"
			main.apply_hat()
			main.open_dialog("Marlo", ["I... I've never seen anything like it. Nobody's ever walked out of the Gauntlet!",
				"Take the purse, and take this: a WOLF HOOD, cut from the biggest rimewolf I ever fought. You've earned the right to wear it."])
		else:
			main.hud.show_message("The Gauntlet falls again! +100 doubloons", 3.0)
	elif not main.arena_won:
		main.arena_won = true
		main.sword_level = 1
		main.might.dress()
		main.open_dialog("Marlo", ["WHAT A BRAWL! You're the new champion of the ring!",
			"This is the Gale Blade. It cuts a whole grade above whatever you were swinging before, and it'll take a smith's work as well as any. Wield it well!"], [],
			func(_c): main.hud.show_message("You got the Gale Blade!\nYour sword is worth one grade more from now on.", 4.0))
	else:
		main.glass += 50
		main.hud.show_message("Champion again! +50 doubloons", 3.0)
	main.save_game()


func pack() -> Dictionary:
	return wins


func unpack(d: Dictionary) -> void:
	wins = d
