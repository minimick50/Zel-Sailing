extends Node3D
## What the open sea throws at you once you leave the shallows: game fish and
## drifting crates for the harpoon, star showers by night, and Old Shipback.

const BigGameScript = preload("res://scripts/biggame.gd")
const FlotsamScript = preload("res://scripts/flotsam.gd")
const ShipbackScript = preload("res://scripts/shipback.gd")

const DECK_FISH := 3

var main: Node
var fish_t := 14.0
var crate_t := 24.0
var star_t := 40.0
var falling := 0
var fall_t := 0.0
var shipback: Node3D
var full_hint := 0.0


func _ready() -> void:
	if not main.shipback_beaten:
		shipback = ShipbackScript.new()
		shipback.main = main
		add_child(shipback)


func _process(delta: float) -> void:
	if main.state != "play" or main.player == null or not main.player.in_boat or main.in_cave:
		return
	full_hint = maxf(full_hint - delta, 0.0)
	if main.hud.boss_name != "" or main.race_state != "":
		return
	var tree := get_tree()
	if main.has_harpoon:
		fish_t -= delta
		if fish_t <= 0.0:
			fish_t = randf_range(26.0, 48.0)
			if tree.get_nodes_in_group("biggame").size() < 2 and tree.get_nodes_in_group("sloops").is_empty():
				var p = main._open_sea_spot(38.0, 70.0, 1.2, 24.0)
				if p != null:
					spawn_fish(p)
		crate_t -= delta
		if crate_t <= 0.0:
			crate_t = randf_range(35.0, 60.0)
			var p = main._open_sea_spot(35.0, 70.0, 0.9, 14.0)
			if p != null and tree.get_nodes_in_group("flotsam").size() < 3:
				drop("crate", p)
	if main.night > 0.55 and main.rain < 0.3:
		star_t -= delta * (1.6 if main.figure == "Stag" else 1.0)
		if star_t <= 0.0:
			star_t = randf_range(95.0, 140.0)
			shower()
	if falling > 0:
		fall_t -= delta
		if fall_t <= 0.0:
			fall_t = randf_range(0.7, 1.5)
			falling -= 1
			var p = main._open_sea_spot(24.0, 62.0, 1.1, 10.0)
			if p != null:
				drop("star", p)


func shower() -> void:
	falling = 5 if main.figure == "Stag" else 4
	fall_t = 0.6
	main.hud.show_message("A star shower! Catch them before they fizzle out!", 3.0)
	main.play_sfx("chime")


func spawn_fish(p: Vector3, kind := "") -> Node3D:
	var f := BigGameScript.new()
	f.main = main
	if kind == "":
		var r := randf()
		kind = "gildfin" if r < 0.5 else ("moonfish" if r < 0.78 else "marlin")
	f.kind = kind
	var sp: Dictionary = BigGameScript.KINDS[kind]
	f.weight = int(lerpf(float(sp.lo), float(sp.hi), pow(randf(), 1.5)))
	f.position = p
	main.add_child(f)
	return f


func drop(kind: String, p: Vector3) -> Node3D:
	var f := FlotsamScript.new()
	f.main = main
	f.kind = kind
	f.position = p
	main.add_child(f)
	return f
