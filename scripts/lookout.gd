extends "res://scripts/musketeer.gd"
## The one on the crates. If he sees you he puts the gun down and picks the horn up, and you've got
## a couple of seconds to change his mind. After that he's got friends, and he picks the gun up again.

const SEES := 23.0
const BREATH := 2.3            # how long it takes him to blow it

var camp: Node3D
var where := {}                # his camp
var blown := false
var horn_t := -1.0             # counting down to it; under nothing if he isn't
var spotted := 0.0
var eyes := SEES               # how far this one looks
var perch := 0.0
var horn: Node3D
var bang: Label3D


func _ready() -> void:
	super()
	perch = position.y
	horn = Node3D.new()
	horn.position = Vector3(0.12, 1.52, -0.34)
	horn.rotation = Vector3(-0.25, 0, 0)
	horn.visible = false
	visual.add_child(horn)
	Toon.add(horn, Toon.cyl(0.13, 0.03, 0.62, 12), Color(0.90, 0.74, 0.42), Vector3(0, 0, -0.30), Vector3(-90, 0, 0))
	Toon.add(horn, Toon.torus(0.11, 0.155, 16, 6), Color(0.78, 0.26, 0.20), Vector3(0, 0, -0.60), Vector3(90, 0, 0))
	bang = Label3D.new()
	bang.text = "!"
	bang.font_size = 160
	bang.outline_size = 40
	bang.pixel_size = 0.006
	bang.modulate = Color(1.0, 0.80, 0.25)
	bang.outline_modulate = Color(0.14, 0.10, 0.10)
	bang.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bang.no_depth_test = true
	bang.position.y = 2.75
	bang.visible = false
	add_child(bang)


func _sees() -> bool:
	if player.in_boat or player.health <= 0 or main.state != "play":
		return false
	var eye := global_position + Vector3.UP * 1.6
	var at: Vector3 = player.global_position + Vector3.UP * 1.1
	if eye.distance_to(at) > eyes:
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at, 1)).is_empty()


func _physics_process(delta: float) -> void:
	if dead:
		return
	if blown:
		super(delta)
		return
	if global_position.y < perch - 1.1:
		# Off the crates, and the horn's gone the other way.
		blown = true
		horn.visible = false
		bang.visible = false
		main.hitmarks.shout("DROPPED THE HORN", global_position + Vector3.UP * 2.6)
		return
	var sees := _sees()
	if horn_t < 0.0:
		spotted = minf(spotted + delta, 1.0) if sees else maxf(spotted - delta * 0.5, 0.0)
		# Up close there's no time for music.
		if sees and global_position.distance_to(player.global_position) < 4.0:
			blown = true
			return
		if spotted > 0.55:
			horn_t = BREATH
			main.play_sfx("squawk")
			if main.might.told("lookout"):
				main.hud.show_message("The lookout's seen you! Stop him before he blows that horn. Shoot him, or get a rope on him.", 3.5)
	else:
		horn_t -= delta
		if horn_t < 0.0:
			blown = true
			camp.alarm(where)
	horn.visible = horn_t >= 0.0
	bang.visible = horn_t >= 0.0 and fmod(horn_t, 0.3) > 0.1
	hurt = maxf(hurt - delta, 0.0)
	velocity.y -= 24.0 * delta
	if hurt <= 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
	main.might.step(self)
	if sees:
		var to: Vector3 = (player.global_position - global_position) * Vector3(1, 0, 1)
		if to.length() > 0.2:
			face = face.slerp(to.normalized(), clampf(7.0 * delta, 0.0, 1.0)).normalized()
	visual.rotation.y = atan2(-face.x, -face.z)
	body.animate(delta, "lookout" if horn_t < 0.0 else "parry", 0.0)
	var glow := Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0))
	if horn_t >= 0.0 and hurt <= 0.0:
		glow = Color(1.0, 0.75, 0.25, 0.18 + 0.22 * (1.0 - horn_t / BREATH) * (1.0 + sin(horn_t * 26.0)))
	body.flash(glow)


func _put_off() -> void:
	if horn_t >= 0.0:
		horn_t = -1.0
		spotted = -2.2         # he has to find it again
		main.hitmarks.shout("NOT TODAY", global_position + Vector3.UP * 2.6)
	bang.visible = false
	horn.visible = false


func hit(dir: Vector3, dmg: int) -> void:
	_put_off()
	super(dir, dmg)


func tripped() -> void:
	_put_off()
	super()
