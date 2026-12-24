extends "res://scripts/trial.gd"
## Barrel Night. They start over there, they finish over there, and you're in between.

const CAP := 60.0
const LANE := 2.05
const LIVES := 3

var next := 0.4
var wave := 0
var kegs: Array = []
var bumps := 0
var broke := 0


class Keg:
	extends Node3D
	var game: Node3D
	var size := 1.0
	var way := Vector3.FORWARD
	var speed := 7.0
	var wait := 0.8
	var gone := 0.0
	var turn := 0.0
	var look: Node3D
	var mark: Node3D
	var hop := 0.0
	var t := 0.0
	var hit_you := false
	var dead := false

	func hit(_dir: Vector3, _dmg: int) -> void:
		if not dead and wait <= 0.0:
			dead = true
			game.broken(self)

	func roll(delta: float) -> void:
		t += delta
		if wait > 0.0:
			wait -= delta
			look.rotation.x = 0.08 * sin(t * 40.0)
			mark.material_override.albedo_color.a = 0.20 + 0.16 * sin(t * 20.0)
			if wait <= 0.0:
				mark.visible = false
				game.main.sounds.at("wood%d" % (randi() % 3), global_position, 5.0)
			return
		position += way * speed * delta
		gone += speed * delta
		turn += speed * delta / 0.5
		look.rotation.x = -turn
		var out := Vector2(position.x, position.z).length()
		var y := 0.52 + hop * absf(sin(t * 4.2))
		if gone > 8.0 and out > 8.4:
			position.y -= delta * 9.0 * (1.0 + (out - 8.4))
		else:
			position.y = y


func from() -> Vector3:
	return global_position + Vector3(0, 0.05, 0)


func set_up() -> void:
	for i in 8:
		var a := (i + 0.5) * TAU / 8.0
		Toon.add(self, Toon.model("barrel_body"), Color(0.52, 0.36, 0.22), Vector3(sin(a) * 8.0, 0.75, cos(a) * 8.0), Vector3.ZERO, Vector3(0.8, 0.95, 0.8))


func play(delta: float) -> void:
	next -= delta
	if next <= 0.0:
		_send()
	var p: CharacterBody3D = main.player
	for k in kegs.duplicate():
		if k.dead:
			kegs.erase(k)
			continue
		k.roll(delta)
		var to: Vector3 = p.global_position - k.global_position
		if not k.hit_you and k.wait <= 0.0 and Vector2(to.x, to.z).length() < 0.92 and to.y < 0.35 and to.y > -1.6 and p.roll_timer <= 0.0:
			k.hit_you = true
			bumps += 1
			shove(k.way, 10.0, 5.0)
			say(["BOWLED", "THAT'S TWO", "OUT"][mini(bumps, LIVES) - 1])
			if bumps >= LIVES:
				over = true
		if k.position.y < -3.0 or k.gone > 26.0:
			kegs.erase(k)
			main.spawn_burst(Vector3(k.global_position.x, 0.1, k.global_position.z), Color(0.9, 0.97, 1.0), 10, 0.16)
			k.queue_free()
	score = t
	over = over or t >= CAP


func _send() -> void:
	wave += 1
	next = maxf(2.5 - t * 0.026, 1.05)
	var a := (g.randi() % 8) * TAU / 8.0
	var way := Vector3(sin(a), 0, cos(a))
	var side := way.cross(Vector3.UP)
	var lanes: Array = [-3, -2, -1, 0, 1, 2, 3]
	# One gap to begin with a lot of choice about it, and less as it goes on.
	var n := clampi(2 + int(t / 9.0), 2, 6)
	lanes.shuffle()
	var speed := minf(6.5 + t * 0.085, 11.5)
	for i in n:
		var k := Keg.new()
		k.game = self
		k.way = way
		k.speed = speed
		k.hop = 1.3 if t > 24.0 and g.randf() < 0.25 else 0.0
		k.wait = maxf(1.05 - t * 0.008, 0.6) + (0.28 * i if wave % 4 == 0 else 0.0)
		k.look = Node3D.new()
		k.add_child(k.look)
		var c := Color(0.62, 0.41, 0.24) if k.hop == 0.0 else Color(0.70, 0.24, 0.18)
		Toon.add(k.look, Toon.model("barrel_body"), c, Vector3.ZERO, Vector3(0, 0, 90), Vector3(0.95, 1.2, 0.95))
		Toon.add(k.look, Toon.model("barrel_hoops"), Color(0.30, 0.28, 0.28), Vector3.ZERO, Vector3(0, 0, 90), Vector3(0.95, 1.2, 0.95))
		add_child(k)
		k.position = side * lanes[i] * LANE - way * 9.6 + Vector3.UP * 0.52
		k.rotation.y = atan2(-way.x, -way.z)
		k.mark = Toon.add(k, Toon.box(Vector3(1.1, 0.02, 15.0)), Color.WHITE, Vector3(0, -0.40, -9.4))
		k.mark.material_override = Toon.unshaded(Color(1.0, 0.55, 0.25, 0.3), true)
		k.mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.add_to_group("hittable")
		k.set_meta("hit_offset", 0.0)
		kegs.append(k)


func broken(k: Keg) -> void:
	broke += 1
	main.play_sfx("hit")
	main.spawn_burst(k.global_position, Color(0.66, 0.44, 0.26), 22, 0.2)
	k.queue_free()


func line() -> String:
	return "Still up  %s      Bowled over  %d of %d" % [clock(t), bumps, LIVES]
