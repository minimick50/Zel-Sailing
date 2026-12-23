extends "res://scripts/pirate.gd"
## A Redsail with a sack and a list. He isn't here for you: he goes from his boat to the pen, picks
## up a goat, and goes back with it under his arm. Hit him and he'll put it down and discuss it.

const COMES := 3.7
const LEAVES := 2.9

var job: Node3D                # Rent Day
var way: Array = []            # Vector3s, from the boat to the pen
var leg := 1
var back := false
var goat: Node3D
var cross := 0.0               # seconds left of being angry with you in particular
var slow := 0.0
var dodge := 0.0
var brute := false
var mark: MeshInstance3D
static var _red: StandardMaterial3D


func _ready() -> void:
	super()
	if _red == null:
		_red = StandardMaterial3D.new()
		_red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_red.albedo_color = Color(1.0, 0.27, 0.20)
		_red.no_depth_test = true
		_red.render_priority = 4
		_red.disable_fog = true
	# Trees or no trees, you can see who's got one.
	mark = Toon.add(self, Toon.cyl(0.30, 0.0, 0.55, 4), Color.RED, Vector3(0, 3.0, 0))
	mark.material_override = _red
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.visible = false


func _physics_process(delta: float) -> void:
	if dead:
		return
	if cross > 0.0:
		cross -= delta
		home = global_position
		home_radius = 30.0
		super(delta)
		return
	t += delta
	hurt = maxf(hurt - delta, 0.0)
	if mode in ["windup", "slash", "staggered", "approach"]:
		stars.visible = false
		mode = "idle"
	velocity.y -= 24.0 * delta
	var to: Vector3 = (way[leg] - global_position) * Vector3(1, 0, 1)
	var pace := (LEAVES if goat != null else COMES) * (0.86 if brute else 1.0)
	if to.length() < 1.3:
		_next()
	var dir := to.normalized()
	if dodge > 0.0:
		dodge -= delta
		dir = dir.rotated(Vector3.UP, 1.1 if get_instance_id() % 2 == 0 else -1.1)
	face = _turn(face, dir, clampf(8.0 * delta, 0.0, 1.0))
	velocity.x = move_toward(velocity.x, dir.x * pace, 30.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * pace, 30.0 * delta)
	move_and_slide()
	# Trees, mostly. Round it or over it.
	slow = slow + delta if Vector2(velocity.x, velocity.z).length() < pace * 0.4 else 0.0
	if slow > 0.35:
		slow = 0.0
		dodge = 0.6
		if is_on_floor():
			velocity.y = 7.5
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(12.0 * delta, 0.0, 1.0))
	body.animate(delta, "idle", Vector2(velocity.x, velocity.z).length())
	body.flash(Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)))
	mark.visible = goat != null
	mark.position.y = 3.0 + 0.16 * sin(t * 6.0)
	mark.rotation.y = t * 2.4
	if goat != null:
		goat.global_position = global_position + Vector3.UP * 1.28 * scale.y
		goat.face = face.cross(Vector3.UP)
	if global_position.y < -4.0:
		_die(false)


func _next() -> void:
	if back:
		if leg == 0:
			job.away(self)
			return
		leg -= 1
		return
	if leg < way.size() - 1:
		leg += 1
		return
	goat = job.take_one(self)
	back = true
	leg = way.size() - 2


func drop() -> void:
	mark.visible = false
	if goat != null:
		goat.put_down(global_position + face * 0.8)
		goat = null
		# There's others. He'll have another go once he's dealt with you.
		back = false
		leg = way.size() - 1


func hit(dir: Vector3, dmg: int) -> void:
	drop()
	if cross <= 0.0:
		mode = "approach"
		timer = 0.5
	cross = 5.0
	super(dir, dmg)


func counter_hit(dir: Vector3, dmg: int) -> void:
	drop()
	cross = 5.0
	super(dir, dmg)


func grapple_stun() -> void:
	drop()
	cross = 5.0
	super()


func _die(drops: bool) -> void:
	drop()
	super(drops)
