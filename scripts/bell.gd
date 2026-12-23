extends Node3D
## The Grudge Bell. The great foes of the sea won't fit in Marlo's ring, so there's a bell
## on a buoy, out where you'd have to mean it. Ring it, say who, and they come up again in
## their own waters: worse every time, and with something new from the second time on.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const GhostshipScript = preload("res://scripts/ghostship.gd")
const TidecoilScript = preload("res://scripts/tidecoil.gd")
const ShipbackScript = preload("res://scripts/shipback.gd")
const KrakenScript = preload("res://scripts/kraken.gd")

const POS := Vector3(170, 0, 190)
const FOES := [
	{"id": "phantom", "name": "The Phantom Ship", "pair": "The Phantom Ship, and Company", "danger": 4, "tough": 2.0, "where": "astern of you", "glow": Color(0.45, 1.0, 0.66),
		"cry": "She was only supposed to come out at night. She's had a word with somebody.", "again": "She isn't coming on her own this time."},
	{"id": "coil", "name": "The Tidecoil", "pair": "Both Tidecoils", "danger": 5, "tough": 1.6, "where": "the Coilwater, a long way north-west", "glow": Color(0.35, 0.86, 1.0),
		"cry": "It's been sulking at the bottom, thinking of things to do to you.", "again": "There are two of them. There have always been two of them."},
	{"id": "shipback", "name": "Old Shipback", "pair": "", "danger": 6, "tough": 1.25, "where": "the wreck, far to the north-east", "glow": Color(1.0, 0.72, 0.30),
		"cry": "It's been round the scrapyards. New plates. Bring the harpoon.", "again": "It's found out how to put the plates back on."},
	{"id": "many", "name": "Old Many", "pair": "", "danger": 7, "tough": 1.25, "where": "the Long Dark, to the south-west", "glow": Color(0.80, 0.52, 1.0),
		"cry": "It has counted again, and it still makes it one short.", "again": "Some of the arms stay up this time."},
]
const PAINT := {1: Color(0.36, 0.62, 0.54), 2: Color(0.74, 0.62, 0.42), 3: Color(0.52, 0.41, 0.30), 5: Color(1.0, 0.84, 0.46, 1.8), 6: Color(0.24, 0.40, 0.22), 7: Color(0.62, 0.20, 0.17),
	8: Color(0.74, 0.50, 0.22), 11: Color(0.25, 0.25, 0.29), 12: Color(0.76, 0.68, 0.52), 15: Color(0.82, 0.80, 0.74)}
const HANG := Vector3(0, 5.1, 0)
const NEAR := 13.0

var main: Node
var wins := {}                 # who: how many times you've settled it
var seen := false
var plated := false            # all four answered: bell-bronze on your hull
var called := ""               # who's up and waiting for you
var foe: Node3D
var mate: Node3D
var fulls := [0, 0]
var buoy: Node3D
var bell: Node3D
var clap: Node3D
var lamps: Array = []
var glow: OmniLight3D
var angle := 0.0
var swing := 0.0
var lag := 0.0
var t := 0.0
var idle_t := 6.0


func build() -> void:
	position = POS
	set_meta("loose", true)
	var body := StaticBody3D.new()
	body.collision_layer = 2
	body.collision_mask = 0
	add_child(body)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = 2.8
	cy.height = 5.0
	cs.shape = cy
	body.add_child(cs)
	buoy = Node3D.new()
	add_child(buoy)
	Beasts._scenery(buoy, "bell", PAINT, "gb_buoy", Vector3.ZERO, 0.0, 1.0, {})
	bell = Node3D.new()
	bell.position = HANG
	buoy.add_child(bell)
	Beasts._scenery(bell, "bell", PAINT, "gb_bell", Vector3.ZERO, 0.0, 1.0, {})
	clap = Node3D.new()
	clap.position = HANG
	buoy.add_child(clap)
	Beasts._scenery(clap, "bell", PAINT, "gb_clap", Vector3.ZERO, 0.0, 1.0, {})
	for i in 4:
		var a := i * PI * 0.5
		var b := Toon.add(buoy, Toon.sphere(0.15, 12, 8), Color.WHITE, Vector3(sin(a) * 2.45, 1.70, cos(a) * 2.45))
		var m: StandardMaterial3D = Toon.unshaded(Color.WHITE).duplicate()
		b.material_override = m
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamps.append(m)
	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.80, 0.46)
	glow.omni_range = 15.0
	glow.light_energy = 0.0
	glow.position = Vector3(0, 6.4, 0)
	buoy.add_child(glow)
	_light_up()


func _light_up() -> void:
	for i in lamps.size():
		lamps[i].albedo_color = FOES[i].glow if wins.has(FOES[i].id) else Color(0.13, 0.15, 0.17)


# ---------------------------------------------------------------- ringing it

func can_ring() -> bool:
	var d: Vector3 = main.boat.global_position - POS
	return main.player.in_boat and main.race_state == "" and main.hud.boss_name == "" and Vector2(d.x, d.z).length() < NEAR


func owed() -> Array:
	return FOES.filter(func(f): return main.might.has_beaten(f.id))


func times(id: String) -> int:
	return int(wins.get(id, 0))


func standing(f: Dictionary) -> int:
	## They've heard about your cannon. Nobody comes up who isn't a match for it.
	return maxi(int(f.danger), main.might.grade("cannon") + 1) + times(f.id)


func level(f: Dictionary) -> int:
	return standing(f) + main.might.raised


func worth(f: Dictionary) -> Dictionary:
	var d := level(f)
	return {"iron": 2 + d / 2 + main.might.raised, "coin": 60 + 30 * d}


func settled() -> int:
	return FOES.filter(func(f): return wins.has(f.id)).size()


func toll(hard := true) -> void:
	swing = 3.4 if hard else 0.9
	main.play_sfx("toll")
	if hard:
		main.shake_camera(0.25)


func ring() -> void:
	seen = true
	toll()
	if called != "":
		var f := info(called)
		main.open_dialog("", ["It rings, and nothing new happens. %s is still up, and still waiting for you: %s." % [f.name, f.where]], ["Leave them waiting", "Ring them off"], func(c: int):
			if c == 1:
				send_home()
				main.hud.toast("%s goes back down. You'd swear it tutted." % f.name, "quest", 4.0))
		return
	var list := owed()
	if list.is_empty():
		main.open_dialog("", ["THE GRUDGE BELL. You ring it. It goes on for a long time.", "Nobody comes. It's for settling old scores with whatever lives out here, and you haven't got any. Yet."])
		return
	var rows: Array = []
	for f in FOES:
		if not f in list:
			rows.append({"text": "Somebody you've not beaten yet", "extra": "", "price": 0, "can": false, "note": "It only calls back what you've already put down once."})
			continue
		var w := worth(f)
		var n := times(f.id)
		rows.append({"text": f.name, "extra": "danger %d" % level(f), "price": 0, "can": true,
			"note": "%s\nPays %d storm iron and %d doubloons.%s" % [f.cry if n == 0 else f.again, w.iron, w.coin, "" if n == 0 else "  Settled %s so far." % ("once" if n == 1 else "%d times" % n)]})
	rows.append("Let it hang")
	main.open_dialog("", ["THE GRUDGE BELL. There are four faces cast in the bronze, all looking out to sea. Who do you want to have it out with?\n(Your cannon is good for danger %d.)" % (main.might.grade("cannon") + 1)], rows, func(c: int):
		if c < FOES.size() and FOES[c] in list:
			call_up(FOES[c]))


static func info(id: String) -> Dictionary:
	for f in FOES:
		if f.id == id:
			return f
	return {}


func call_up(f: Dictionary) -> void:
	send_home()
	called = f.id
	foe = _make(f.id, float(f.tough))
	fulls = [foe.full, 0]
	main.play_sfx("eerie")
	main.shake_camera(0.4)
	main.hud.flash(Color(f.glow, 0.35), 0.7)
	if f.id == "phantom":
		main.hud.show_card(f.name, f.cry if times(f.id) == 0 else f.again, "Danger %d" % level(f))
	else:
		main.hud.show_message("A long way off, something hears that.", 3.0)
		main.hud.toast("%s is waiting: %s. It's marked on your chart." % [f.name, f.where], "c_foe", 8.0)


func _make(id: String, size: float) -> Node3D:
	var n: Node3D
	var most := 0
	match id:
		"phantom":
			n = GhostshipScript.new()
			most = GhostshipScript.MAX_HP
			var p = main._open_sea_spot(52.0, 72.0, 1.6, 18.0)
			n.position = p if p != null else POS + Vector3(0, 0, 45)
			# If she's out tonight anyway, she goes round the back and comes in again.
			if is_instance_valid(main.phantom) and main.phantom.bell == null:
				main.phantom.leaving = true
			main.phantom = n
		"coil":
			n = TidecoilScript.new()
			most = TidecoilScript.MAX_HP
			main.tidecoil = n
		"shipback":
			n = ShipbackScript.new()
			most = ShipbackScript.MAX_HP
		"many":
			n = KrakenScript.new()
			most = KrakenScript.MAX_HP
			main.kraken = n
	n.main = main
	n.bell = self
	n.anger = times(id)
	# A cannonball takes three, so it comes out in whole ones.
	n.full = ceili(most * size / 3.0) * 3
	n.health = n.full
	main.add_child(n)
	n.set_meta("danger", standing(info(id)))
	n.set_meta("grudge", true)
	return n


func send_home() -> void:
	## Nobody won. Whoever's up goes back where they came from.
	for n in [foe, mate]:
		if is_instance_valid(n) and not n.dead:
			if n.has_method("_give_up"):
				n._give_up()
			n.queue_free()
	if foe != null or mate != null:
		main.hud.set_boss("", 0.0)
	foe = null
	mate = null
	called = ""


# ---------------------------------------------------------------- while it's on

func bar() -> void:
	## One bar between them, if there's a pair.
	var have := 0
	var all := 0
	for i in 2:
		var n = [foe, mate][i]     # may have sunk and gone
		all += fulls[i]
		if is_instance_valid(n) and not n.dead:
			have += maxi(int(n.health), 0)
	var f := info(called)
	if all > 0 and not f.is_empty():
		main.hud.set_boss(f.pair if fulls[1] > 0 else f.name, float(have) / all)


func half(who: Node3D) -> void:
	## Whoever it is has been knocked down to half. From the second time, that's when the other one turns up.
	if who != foe or fulls[1] > 0 or times(called) < 1 or str(info(called).pair) == "":
		return
	mate = _make(called, float(info(called).tough) * 0.5)
	fulls[1] = mate.full
	main.play_sfx("roar")
	main.shake_camera(0.6)
	main.hud.show_message("Here comes the other one!" if called == "coil" else "Another set of lanterns. She's brought a friend!", 3.2)


func on_phantom_sunk(pos: Vector3) -> void:
	_down(pos)


func on_tidecoil_slain(pos: Vector3) -> void:
	_down(pos)


func on_shipback_beaten(pos: Vector3) -> void:
	_down(pos)


func on_kraken_beaten(pos: Vector3) -> void:
	_down(pos)


func _down(pos: Vector3) -> void:
	for n in [foe, mate]:
		if is_instance_valid(n) and not n.dead:
			main.play_sfx("howl")
			main.hud.show_message("That's one. The other one saw.", 2.6)
			return
	var f := info(called)
	if f.is_empty():
		return
	var w := worth(f)
	wins[f.id] = times(f.id) + 1
	called = ""
	foe = null
	mate = null
	_light_up()
	main.glass += int(w.coin)
	main.play_sfx("pearl")
	main.hud.flash(Color(f.glow, 0.5), 0.8)
	for i in 6:
		main.spawn_pickup("glass", 5, pos + Vector3(randf_range(-5, 5), 0.5, randf_range(-5, 5)), false, true)
	main.spawn_pickup("plank", 3, pos + Vector3(randf_range(-4, 4), 0.5, randf_range(-4, 4)), false, true)
	main.hud.show_card("Settled", "%s goes back down. For now." % f.name, "+%d doubloons" % w.coin)
	main.might.earn(int(w.iron), f.name)
	if settled() >= FOES.size() and not plated:
		plated = true
		get_tree().create_timer(5.5).timeout.connect(_plate)
	elif times(f.id) == 1:
		main.hud.toast("A lamp's lit on the Grudge Bell.  (%d of %d)" % [settled(), FOES.size()], "quest", 6.0)
	main.save_game()


func _plate() -> void:
	# Not in the middle of somebody else's sentence.
	while main.state != "play":
		await get_tree().create_timer(0.5).timeout
	main.open_dialog("", ["Far away, a bell rings four times, and there's nobody near it.",
		"There's something in the bilge that wasn't there this morning: a stack of bronze plates, each with a face on. They fit your hull as if they'd been measured.",
		"(BELL-BRONZE PLATES! One hit in four on your boat now rings, and does nothing else at all.)"])


func _process(delta: float) -> void:
	t += delta
	# The Phantom Ship's the only one who'll leave of her own accord.
	if called != "" and not is_instance_valid(foe) and not is_instance_valid(mate):
		var f := info(called)
		called = ""
		foe = null
		mate = null
		main.hud.toast("%s has gone back down. Ring again when you're ready." % f.name, "quest", 5.0)
	# Sail off with two of them up and they both go home; it'll be one again when you're back.
	if fulls[1] > 0 and called == "coil" and is_instance_valid(foe) and is_instance_valid(mate) and not foe.dead and not foe.engaged and not mate.engaged:
		mate.queue_free()
		mate = null
		fulls[1] = 0
		main.tidecoil = foe
	var d: float = Vector2(main.boat.global_position.x - POS.x, main.boat.global_position.z - POS.z).length()
	if d > 260.0:
		return
	var sea: float = main.wave_height(POS.x, POS.z)
	buoy.position.y = sea * 0.8 - 0.1
	buoy.rotation.x = 0.045 * sin(t * 0.83) + 0.02 * sin(t * 1.9)
	buoy.rotation.z = 0.05 * sin(t * 0.71 + 1.0)
	# It swings on its yoke, and the clapper's always a bit behind.
	swing += (-9.0 * angle - 0.55 * swing + 0.5 * sin(t * 0.83)) * delta
	angle = clampf(angle + swing * delta, -0.62, 0.62)
	lag = lerpf(lag, angle, clampf(delta * 5.0, 0.0, 1.0))
	bell.rotation.x = angle
	clap.rotation.x = clampf(lag * 1.5 - buoy.rotation.x, angle - 0.34, angle + 0.34)
	glow.light_energy = 1.7 * main.night
	if main.state != "play":
		return
	if not seen and d < 62.0 and main.player.in_boat:
		seen = true
		main.hud.toast("A bell on a buoy, all on its own. You'd have to mean it, to ring that.", "quest", 6.0)
	idle_t -= delta
	if idle_t <= 0.0:
		idle_t = randf_range(9.0, 17.0)
		if d < 45.0 and main.hud.boss_name == "" and main.race_state == "":
			toll(false)


func where() -> Variant:
	## For the chart.
	for n in [foe, mate]:
		if called != "" and is_instance_valid(n) and not n.dead:
			return n.global_position
	return null


func pack() -> Dictionary:
	return {"wins": wins, "seen": seen, "plated": plated}


func unpack(d: Dictionary) -> void:
	wins = {}
	var had: Dictionary = Dictionary(d.get("wins", {}))
	for f in FOES:
		if int(had.get(f.id, 0)) > 0:
			wins[f.id] = int(had[f.id])
	seen = bool(d.get("seen", false))
	plated = bool(d.get("plated", false))
	_light_up()
