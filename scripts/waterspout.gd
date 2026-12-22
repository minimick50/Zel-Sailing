extends Node3D
## A waterspout that forms at sea in heavy rain. It drifts toward the boat;
## get caught and it spins the boat around and soaks you. Two cannonballs
## burst it, and doubloons floats out of the spray.

const WaterspoutLook = preload("res://scripts/waterspout_look.gd")

var main: Node
var size := 3.0
var hp := 2
var life := 50.0
var grow := 0.0
var dying := false
var hurt := 0.0
var drift := Vector3.ZERO
var look: Node3D
var bite_cd := 0.0


func _ready() -> void:
	add_to_group("hittable")
	look = WaterspoutLook.new()
	look.main = main
	add_child(look)


func _process(delta: float) -> void:
	life -= delta
	hurt = maxf(hurt - delta, 0.0)
	bite_cd = maxf(bite_cd - delta, 0.0)
	if (life <= 0.0 or main.rain < 0.2) and not dying:
		dying = true
	grow = move_toward(grow, 0.0 if dying else 1.0, delta * 0.5)
	look.grow = grow
	if dying and grow <= 0.0:
		queue_free()
		return
	# Drift slowly, leaning toward the boat.
	var boat: Node3D = main.boat
	var to_b: Vector3 = boat.global_position - global_position
	to_b.y = 0.0
	var dist := to_b.length()
	drift = drift.lerp(to_b.normalized() * 3.2 if dist > 0.1 else drift, clampf(delta * 0.3, 0.0, 1.0))
	if main.state != "dialog":
		global_position += drift * delta
	global_position.y = main.wave_height(global_position.x, global_position.z)
	if dying or grow < 0.6 or not main.player.in_boat or main.state != "play":
		return
	# Pull the boat in and spin it once it's close.
	if dist < 14.0:
		boat.global_position -= to_b.normalized() * (14.0 - dist) * 0.35 * delta
	if dist < 5.0:
		boat.heading += delta * 6.0
		if bite_cd <= 0.0:
			bite_cd = 1.6
			main.sea_bite(to_b.normalized())
			main.spawn_burst(boat.global_position + Vector3.UP * 2.0, Color(0.9, 0.97, 1.0), 20, 0.25)


func hit(_dir: Vector3, dmg: int) -> void:
	if dying or hurt > 0.25 or grow < 0.6:
		return
	if dmg < 3:
		return
	hp -= 1
	hurt = 0.6
	main.play_sfx("splash")
	look.bite()
	if hp <= 0:
		look.burst()
		dying = true
		remove_from_group("hittable")
		main.on_waterspout_burst(global_position)
