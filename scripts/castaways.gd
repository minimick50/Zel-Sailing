extends Node3D
## Shipwrecked sailors adrift on rafts. Slow down to haul one aboard, then put
## them ashore at the isle they ask for.

const Land = preload("res://scripts/land.gd")
const Toon = preload("res://scripts/toon.gd")
const Fighter = preload("res://scripts/fighter.gd")

const GOAL := 3
const PORTS := ["Home Isle", "Breezy Isle", "Stone Isle", "Ruin Isle", "Gull Rock", "Emberwick Isle", "Clinker's Rock", "Windspire Islet", "Hookspire"]
const THANKS := ["I'd about given up. Bless you, skipper!", "Four days on salt fish and rainwater. Never again.", "Land! Real land! I could kiss it.",
	"Tell nobody I cried when I saw your sail.", "My mother's going to want to feed you."]

var main: Node
var raft: Node3D
var who: Node3D
var timer := 70.0
var aboard: Node3D
var port := ""
var look := {}
var t := 0.0
var flare_t := 0.0
var slow_hint := 0.0


func active() -> bool:
	return aboard != null


func _process(delta: float) -> void:
	t += delta
	slow_hint = maxf(slow_hint - delta, 0.0)
	if main.state != "play" or main.player == null:
		return
	if aboard != null:
		_update_passenger()
		return
	if raft == null:
		if main.player.in_boat and not main.in_cave and main.race_state == "" and main.lease.stage() >= 1 and main.get_tree().get_nodes_in_group("sloops").is_empty():
			timer -= delta
			if timer <= 0.0:
				timer = 30.0
				var p = main._open_sea_spot(55.0, 80.0, 1.3, 18.0)
				if p != null:
					spawn(p)
		return
	raft.global_position.y = main.wave_height(raft.global_position.x, raft.global_position.z) + 0.05
	raft.rotation = Vector3(sin(t * 0.9) * 0.06, raft.rotation.y + delta * 0.05, cos(t * 0.8) * 0.06)
	flare_t -= delta
	if flare_t <= 0.0:
		flare_t = 3.2
		main.spawn_burst(raft.global_position + Vector3(0, 4.5, 0), Color(1.0, 0.45, 0.25), 14, 0.22)
	var d: Vector3 = main.boat.global_position - raft.global_position
	d.y = 0.0
	if d.length() > 170.0:
		_clear_raft()
		timer = 60.0
	elif main.player.in_boat and d.length() < 6.5 and absf(main.boat.speed) < 5.0:
		pick_up()
	elif main.player.in_boat and slow_hint <= 0.0 and d.length() < 28.0 and main.boat.speed > (7.0 if d.length() > 8.0 else 5.0) and d.dot(main.boat.forward()) < 0.0:
		slow_hint = 5.0
		main.hud.show_message("Slow down! Lower the sail and hold S.", 1.8)


func spawn(p: Vector3) -> void:
	var r := RandomNumberGenerator.new()
	r.randomize()
	look = {0: [Color(0.90, 0.67, 0.51), Color(0.62, 0.42, 0.29), Color(0.80, 0.57, 0.41), Color(0.46, 0.30, 0.22)][r.randi() % 4],
		1: [Color(0.30, 0.17, 0.10), Color(0.70, 0.36, 0.14), Color(0.12, 0.10, 0.10), Color(0.80, 0.66, 0.36)][r.randi() % 4],
		2: [Color(0.52, 0.24, 0.20), Color(0.26, 0.42, 0.34), Color(0.62, 0.50, 0.28), Color(0.34, 0.30, 0.46)][r.randi() % 4],
		12: [Color(0.24, 0.40, 0.52), Color(0.80, 0.56, 0.22), Color(0.50, 0.22, 0.26)][r.randi() % 3]}
	raft = Node3D.new()
	raft.position = p
	add_child(raft)
	for k in 5:
		Toon.add(raft, Toon.cyl(0.17, 0.19, 2.6, 8), Color(0.50, 0.37, 0.25).darkened(0.05 * (k % 2)), Vector3(-0.72 + k * 0.36, 0.05, 0), Vector3(90, 0, 0))
	for z in [-0.8, 0.8]:
		Toon.add(raft, Toon.cyl(0.07, 0.07, 1.9, 6), Color(0.40, 0.28, 0.18), Vector3(0, 0.24, z), Vector3(0, 0, 90))
	Toon.add(raft, Toon.cyl(0.04, 0.05, 2.2, 6), Color(0.40, 0.28, 0.18), Vector3(-0.6, 1.2, 0.9))
	Toon.flag(raft, Vector2(0.9, 0.55), Color(0.93, 0.50, 0.22), Vector3(-0.6, 2.05, 0.9), 0.0, Color(1, 1, 1), -1, Color(1, 1, 1), 0.0, 0.0)
	Toon.add(raft, Toon.model("crate_frame"), Color(0.46, 0.34, 0.22), Vector3(0.62, 0.52, 0.75), Vector3(0, 20, 0), Vector3.ONE * 0.62)
	who = Fighter.crew(raft, "ollie", "wave", Vector3(0.05, 0.20, -0.1), randf() * TAU, 0.92, look)
	main.hud.show_message("Someone's adrift out there! Look for the red flares.", 3.5)
	main.play_sfx("chime")


func pick_up() -> void:
	_clear_raft()
	main.boat.speed *= 0.5
	aboard = Fighter.crew(main.boat.visual, "ollie", "sit", Vector3(0.72, main.boat.DECK_Y, -0.35), PI * 0.5, 0.92, look)
	var near_ports: Array = []
	for isl in main.islands:
		if isl.name in PORTS and main.boat.global_position.distance_to(isl.pos) > 70.0:
			near_ports.append(isl.name)
	near_ports.sort_custom(func(a, b): return _isle(a).pos.distance_to(main.boat.global_position) < _isle(b).pos.distance_to(main.boat.global_position))
	port = near_ports[randi() % mini(3, near_ports.size())] if not near_ports.is_empty() else "Home Isle"
	main.play_sfx("win")
	main.hud.show_message("You haul the castaway aboard.\n\"Thank the tides! Can you take me to %s?\"" % port, 4.0)


func _isle(n: String) -> Dictionary:
	for isl in main.islands:
		if isl.name == n:
			return isl
	return {"pos": Vector3.ZERO, "r": 16.0}


func target_pos() -> Vector3:
	return _isle(port).pos


func _update_passenger() -> void:
	var isl := _isle(port)
	var d: Vector3 = main.boat.global_position - isl.pos
	d.y = 0.0
	if d.length() < Land.reach(isl, main.boat.global_position) + float(isl.r) * 0.45 + 9.0 and absf(main.boat.speed) < 6.0:
		put_ashore()


func put_ashore() -> void:
	aboard.queue_free()
	aboard = null
	main.castaways_saved += 1
	main.landed["saved:" + port] = int(main.landed.get("saved:" + port, 0)) + 1
	var pay := 45 + randi() % 4 * 10
	main.glass += pay
	main.play_sfx("win")
	var msg := "\"%s\"\n+%d doubloons" % [THANKS[main.castaways_saved % THANKS.size()], pay]
	if main.castaways_saved == GOAL:
		main.sail_dye = "Lifeline"
		main.apply_sail()
		msg = "Three souls saved! The isles have made you a LIFELINE sail.\nChange it any time at Pell's shop.  +%d doubloons" % pay
	elif main.castaways_saved % 2 == 0 and main.planks < main.plank_cap():
		main.planks = mini(main.planks + 3, main.plank_cap())
		msg += ", and 3 planks from the raft"
	main.hud.show_message(msg, 4.5)
	timer = randf_range(110.0, 170.0)
	port = ""
	main.save_game()


func lose() -> void:
	## The boat went home without its passenger.
	if aboard == null:
		return
	aboard.queue_free()
	aboard = null
	port = ""
	timer = 90.0


func _clear_raft() -> void:
	if is_instance_valid(raft):
		raft.queue_free()
	raft = null
	who = null


func hud_text() -> String:
	return "Take the castaway to %s" % port
