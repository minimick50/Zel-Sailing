extends Node3D
## Snapfin: a sea predator that circles its patch of ocean and rams boats.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Land = preload("res://scripts/land.gd")
const DRAUGHT := -1.4          # shallower than this and it turns back

var main: Node
var center := Vector3.ZERO
var size := 1.2
var health := 2
var dead := false
var angle := 0.0
var speed := 7.0
var lunge := 0.0
var bite_cooldown := 0.0
var hurt_timer := 0.0
var visual: Node3D
var rig: Node3D
var bite := 0.0
var mat: ShaderMaterial
var heading := 0.0
var retreat := 0.0


func _ready() -> void:
	add_to_group("hittable")
	angle = randf() * TAU
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, "snapfin")
	mat = rig.mat
	visual.scale = Vector3.ONE * size


func _fair_game(at: Vector3) -> bool:
	## They don't bother anybody just out of harbour, nor anybody who's never been out of one.
	return main.visited.any(func(n): return n != "Home Isle") and at.distance_to(main.BOAT_DOCK) > 40.0


func _physics_process(delta: float) -> void:
	if dead:
		return
	hurt_timer = maxf(hurt_timer - delta, 0.0)
	bite_cooldown = maxf(bite_cooldown - delta, 0.0)
	var target_node: Node3D = main.boat if main.player.in_boat else main.player
	var tp := target_node.global_position
	var to_t := tp - global_position
	to_t.y = 0.0
	# They leave a race alone. Too many boats, too much shouting.
	var hunting: bool = main.state == "play" and main.race_state == "" and to_t.length() < 45.0 and (main.player.in_boat or main.player.swimming) and (tp - center).length() < 90.0 and _fair_game(tp)
	var dir: Vector3
	retreat = maxf(retreat - delta, 0.0)
	if retreat > 0.0:
		dir = -to_t.normalized() if to_t.length() > 0.1 else Vector3.FORWARD
		global_position += dir * 12.0 * delta
	elif hunting:
		if main.might.told("fin"):
			# The first one gives you a moment to see what it is.
			bite_cooldown = 3.2
			main.hud.show_message("A fin, and it's coming this way. It doesn't care for the swivel gun (Click).", 4.0)
		dir = to_t.normalized()
		var spd := 11.0 if lunge <= 0.0 else 20.0
		if to_t.length() < 9.0 and lunge <= 0.0 and bite_cooldown <= 0.0:
			lunge = 0.6
		lunge = maxf(lunge - delta, 0.0)
		global_position += dir * spd * delta
		if to_t.length() < 2.6 and bite_cooldown <= 0.0:
			bite_cooldown = 3.5
			retreat = 1.6
			lunge = 0.0
			main.sea_bite(to_t.normalized())
	else:
		angle += delta * speed / 18.0
		var goal := center + Vector3(cos(angle), 0, sin(angle)) * 18.0
		var d := goal - global_position
		d.y = 0.0
		dir = d.normalized()
		global_position += dir * minf(speed * delta, d.length())
	_off_the_beach(delta)
	if dir.length() > 0.1:
		heading = lerp_angle(heading, atan2(-dir.x, -dir.z), clampf(6.0 * delta, 0.0, 1.0))
	rotation.y = heading
	var wy: float = main.wave_height(global_position.x, global_position.z)
	global_position.y = wy + (0.4 if lunge > 0.0 else 0.0)
	var t := Time.get_ticks_msec() * 0.001 + angle
	var fast := 2.0 if lunge > 0.0 else (1.35 if hunting else 1.0)
	visual.rotation.z = sin(t * 4.0) * 0.12
	bite = lerpf(bite, 0.75 if lunge > 0.0 else 0.06 + 0.05 * sin(t * 2.0), clampf(12.0 * delta, 0.0, 1.0))
	rig.joint("jaw").rotation.x = -bite
	rig.joint("body").rotation = Vector3(0.22 if lunge > 0.0 else 0.0, -0.10 * sin(t * 5.0 * fast), 0)
	rig.joint("tail").rotation.y = 0.32 * sin(t * 5.0 * fast + 0.6)
	rig.joint("fluke").rotation.y = 0.55 * sin(t * 5.0 * fast + 0.1)
	rig.joint("flip_r").rotation.z = 0.20 * sin(t * 2.4)
	rig.joint("flip_l").rotation.z = -0.20 * sin(t * 2.4)
	rig.pose()
	mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt_timer * 3.0, 0.0, 1.0)))


func _off_the_beach(delta: float) -> void:
	for isl in main.islands:
		if isl.get("land", {}).is_empty():
			continue
		var away: Vector3 = global_position - isl.pos
		away.y = 0.0
		if away.length() > 130.0 or Land.ground(isl, global_position) < DRAUGHT:
			continue
		lunge = 0.0
		# Whichever way it gets deeper. Straight out from the middle can be straight up a spit.
		var out := away.normalized()
		var low := INF
		for k in 8:
			var way := away.normalized().rotated(Vector3.UP, k * TAU / 8.0)
			var y: float = Land.ground(isl, global_position + way * 5.0) + (0.0 if k == 0 else 0.15)
			if y < low:
				low = y
				out = way
		global_position += out * 26.0 * delta


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt_timer > 0.2:
		return
	health -= dmg
	hurt_timer = 0.35
	global_position += dir * 2.0
	main.spawn_burst(global_position + Vector3.UP * 0.5, Color(1, 0.95, 0.5), 10, 0.15)
	if health <= 0:
		dead = true
		remove_from_group("hittable")
		main.spawn_burst(global_position, Color(0.9, 0.97, 1.0), 30, 0.3)
		main.play_sfx("pop")
		for i in 3:
			main.spawn_pickup("glass", 5, global_position + Vector3(randf_range(-1.5, 1.5), 0.5, randf_range(-1.5, 1.5)), false, true)
		var tw := create_tween()
		tw.tween_property(visual, "position:y", -3.0, 0.6)
		tw.tween_callback(queue_free)
