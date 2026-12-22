extends "res://scripts/stray.gd"
## The smallest of the Redsails, and the one you should be watching. Keeps well back,
## lobs bombs, and runs if you come at it. A bomb in the air can be batted home.

const Fighter = preload("res://scripts/fighter.gd")
const LobScript = preload("res://scripts/lobbed.gd")

var body: Node3D
var run := Vector3.ZERO
var scared := 0.0
var thrown := false


func _ready() -> void:
	health = 3
	size = 0.8
	debris = Color(0.85, 0.35, 0.28)
	_embody(0.34, 1.3)
	set_meta("hit_offset", 0.8)
	visual.scale = Vector3.ONE * 0.78
	body = Fighter.make(visual, "redsail", "", Fighter.raider(get_instance_id()))
	rig = body.rig
	# A keg on its back half the size it is.
	var keg := Node3D.new()
	body.j["chest"].add_child(keg)
	keg.position = Vector3(0, 0.10, 0.27)
	Toon.add(keg, Toon.cyl(0.17, 0.17, 0.40, 12), Color(0.40, 0.26, 0.17), Vector3.ZERO, Vector3(0, 0, 90))
	for x in [-0.13, 0.13]:
		Toon.add(keg, Toon.cyl(0.178, 0.178, 0.035, 12), Color(0.30, 0.30, 0.34), Vector3(x, 0, 0), Vector3(0, 0, 90))
	Toon.add(keg, Toon.cyl(0.018, 0.018, 0.16, 6), Color(0.86, 0.80, 0.62), Vector3(0, 0.22, 0), Vector3(0, 0, 20))
	timer = randf_range(0.8, 1.8)


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	scared = maxf(scared - delta, 0.0)
	hurt = maxf(hurt - delta, 0.0)
	var to := to_player()
	var dist := to.length()
	var move := Vector3.ZERO
	match mode:
		"idle":
			if keen(16.0):
				mode = "fight"
				main.play_sfx("squawk")
			else:
				move = amble(1.8)
				turn(move, 6.0, delta)
		"fight":
			if not keen(20.0):
				mode = "idle"
			elif dist < 4.6 or scared > 0.0:
				# Off it goes, round you rather than off the edge.
				if scared <= 0.0:
					scared = 0.9
				var away := -to.normalized()
				var edge := global_position + away * 2.0 - home
				edge.y = 0.0
				if edge.length() > home_radius - 0.5:
					away = (away + away.cross(Vector3.UP) * 1.6).normalized()
				move = away * 4.7
				turn(move, 11.0, delta)
			else:
				turn(to, 8.0, delta)
				if dist > 11.0:
					move = face * 3.0
				if timer <= 0.0:
					mode = "wind"
					timer = 0.62
					thrown = false
					main.play_sfx("tick")
		"wind":
			turn(to, 7.0, delta)
			if not thrown and timer <= 0.22:
				thrown = true
				_lob()
			if timer <= 0.0:
				mode = "fight"
				timer = randf_range(1.9, 3.0)
	tread(move if hurt <= 0.0 else Vector3.ZERO, 34.0, delta)
	look_along(delta, 12.0)
	body.animate(delta, "windup" if mode == "wind" and not thrown else ("slash" if mode == "wind" else ("stagger" if hurt > 0.1 else "idle")), Vector2(velocity.x, velocity.z).length())
	glint()


func _lob() -> void:
	var b := LobScript.new()
	b.main = main
	b.shooter = self
	b.position = global_position + Vector3.UP * 1.4 + face * 0.4
	var to := player.global_position + player.velocity * Vector3(1, 0, 1) * 0.35 - b.position
	var flight := clampf(to.length() / 9.0, 0.55, 1.2)
	b.velocity = Vector3(to.x, to.y + 0.5 * 16.0 * flight * flight, to.z) / flight
	main.add_child(b)
	main.play_sfx("swing")


func _die(drop: bool) -> void:
	if not dead and drop:
		# The keg goes with it. Not straight away.
		var b := LobScript.new()
		b.main = main
		b.position = global_position + Vector3.UP * 0.7
		b.velocity = Vector3(randf_range(-1.5, 1.5), 4.0, randf_range(-1.5, 1.5))
		b.fuse = 1.3
		main.add_child(b)
	super._die(drop)
