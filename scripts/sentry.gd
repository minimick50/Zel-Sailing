extends "res://scripts/pirate.gd"
## A Redsail indoors, going from here to there and back until his shift's up. He's got ears, and one
## end of him's got eyes in. Come at him from the other end.

const HUMS := ["Hmm hmm hmmm.", "...forty-one, forty-two...", "\"Lovely day. I expect.\"", "\"What was THAT. Oh. Me.\"", "\"I could have been a baker.\"", "Hm. Hm hm. Hm.", "\"Nobody's going to nick it. It's a CAVE.\""]

var post: Node3D               # who he answers to
var beat: Array = []
var leg := 0
var pause := 0.0
var wary := 0.0
var awake := false
var peer := 0.0
var bang: Label3D
var hum_t := 6.0


func _ready() -> void:
	truce = true
	super._ready()
	add_to_group("sentries")
	bang = Label3D.new()
	bang.font_size = 150
	bang.outline_size = 38
	bang.pixel_size = 0.0055
	bang.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bang.no_depth_test = true
	bang.outline_modulate = Color(0.14, 0.10, 0.10)
	bang.position.y = 2.65
	bang.visible = false
	add_child(bang)
	hum_t = randf_range(3.0, 10.0)


func sees() -> bool:
	if player.health <= 0 or main.state != "play":
		return false
	var to: Vector3 = player.global_position - global_position
	var d := to.length()
	if d > 12.0 or absf(to.y) > 5.0:
		return false
	var flat := (to * Vector3(1, 0, 1)).normalized()
	# Up on a beam's as good as not being there, as long as you're not dangling in front of him.
	if to.y > 2.4 and d > 5.0:
		return false
	if d > 1.8 and face.dot(flat) < 0.42:
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.6, player.global_position + Vector3.UP * 1.1, 1)).is_empty()


func hear(at: Vector3) -> void:
	if awake or dead or global_position.distance_to(at) > 20.0:
		return
	var to: Vector3 = (at - global_position) * Vector3(1, 0, 1)
	if to.length() > 0.2:
		face = to.normalized()
	wary = maxf(wary, 0.72)
	peer = 2.4


func wake() -> void:
	if awake or dead:
		return
	awake = true
	truce = false
	bang.visible = false
	add_to_group("enemies")
	add_to_group("boarders")
	home_radius = 16.0
	mode = "approach"


func _physics_process(delta: float) -> void:
	if awake or dead or fled > 0.0:
		super._physics_process(delta)
		return
	t += delta
	hurt = maxf(hurt - delta, 0.0)
	velocity.y -= 24.0 * delta
	var spot := sees()
	if spot:
		var d := global_position.distance_to(player.global_position)
		wary += delta * (2.6 if d < 3.5 else 1.3 if d < 7.5 else 0.7)
		peer = 1.4
	else:
		wary = maxf(wary - delta * 0.30, 0.0)
	peer = maxf(peer - delta, 0.0)
	if wary >= 1.0:
		bang.text = "!"
		main.play_sfx("squawk")
		main.hitmarks.shout(["OI", "WHO'S THAT", "YOU'RE NOT ON THE LIST"][randi() % 3], global_position + Vector3.UP * 2.6)
		post.spotted(self)
		return
	bang.visible = wary > 0.22
	bang.text = "?"
	bang.modulate = Color(1.0, 0.92, 0.55).lerp(Color(1.0, 0.45, 0.25), wary)
	var move := Vector3.ZERO
	if peer > 0.0 and wary > 0.22:
		if spot:
			var to: Vector3 = (player.global_position - global_position) * Vector3(1, 0, 1)
			face = _turn(face, to.normalized(), clampf(5.0 * delta, 0.0, 1.0))
	elif pause > 0.0:
		pause -= delta
		face = face.rotated(Vector3.UP, sin(t * 1.1) * 0.8 * delta)
	elif not beat.is_empty():
		var way: Vector3 = (beat[leg] - global_position) * Vector3(1, 0, 1)
		if way.length() < 0.5:
			leg = (leg + 1) % beat.size()
			pause = randf_range(1.2, 2.8)
		else:
			move = way.normalized() * 1.7
			face = _turn(face, way.normalized(), clampf(5.0 * delta, 0.0, 1.0))
	velocity.x = move_toward(velocity.x, move.x, 20.0 * delta)
	velocity.z = move_toward(velocity.z, move.z, 20.0 * delta)
	main.might.step(self)
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(8.0 * delta, 0.0, 1.0))
	body.animate(delta, "idle", Vector2(velocity.x, velocity.z).length())
	hum_t -= delta
	if hum_t <= 0.0:
		hum_t = randf_range(9.0, 18.0)
		if global_position.distance_to(player.global_position) < 13.0 and wary <= 0.0:
			main.crew.subs.line("Redsail", HUMS[randi() % HUMS.size()])


func hit(dir: Vector3, dmg: int) -> void:
	if awake or dead:
		super.hit(dir, dmg)
		return
	# He never knew.
	main.renown.count("napped")
	main.hitmarks.shout(["NIGHT NIGHT", "HAVE A LIE DOWN", "SHH"][randi() % 3], global_position + Vector3.UP * 2.4)
	bang.visible = false
	_die(true)


func caught(dir: Vector3, dmg: int) -> void:
	if awake:
		super.caught(dir, dmg)
	else:
		hit(dir, dmg)


func tripped() -> void:
	if awake:
		super.tripped()
	else:
		hit(Vector3.ZERO, 1)
