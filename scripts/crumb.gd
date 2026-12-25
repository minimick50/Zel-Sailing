extends "res://scripts/goat.gd"
## Crumb. Nobody asked her. She was in the locker, she'd eaten the lunch, and she's been here ever
## since. She smells things: a buried chest, a bottle a long way off. She also has views on pirates.

const NOSE := 26.0             # how far off she'll smell a chest
const SEA_NOSE := 80.0
const SPOT := Vector3(-0.42, 0.62, -1.72)     # up at the front, in the way
const SAYS := ["Crumb leans on you. She's heavier than she looks.", "Crumb closes her eyes. Then she eats your sleeve.", "That's the place. That's the place exactly.", "Crumb makes a noise like a very small door.", "She'd like it known that this changes nothing.", "You've got hair on you now. That's hers. That's yours now."]

var met := false
var with := false              # she's with you, not at Ishbel's
var sail_t := 0.0
var aboard := false
var sniff := 0.0
var scent: Node3D
var scent_t := 0.0
var told_of := {}              # what she's already told you about, and when
var butt := 4.0
var dash := 0.0
var prey: Node3D
var still := 0.0
var may_scratch := false
var fed := 0.0
var penned := false
var cross := 0.0               # somebody's started something
var mark: Label3D


func _ready() -> void:
	id = "crumb"
	title = "Crumb"
	slot = 1
	over = {0: Color(0.93, 0.80, 0.60), 1: Color(0.78, 0.70, 0.60), 2: Color(0.66, 0.42, 0.24)}
	super()
	visual.scale = Vector3.ONE * 0.66
	rig.joint("head").scale = Vector3.ONE * 1.22
	mark = Label3D.new()
	mark.font = preload("res://fonts/PirataOne-Regular.ttf")
	mark.text = "!"
	mark.font_size = 150
	mark.outline_size = 34
	mark.pixel_size = 0.0045
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.modulate = Color(1.0, 0.83, 0.38)
	mark.outline_modulate = Color(0.16, 0.09, 0.05)
	mark.visible = false
	add_child(mark)
	visible = false


func _physics_process(delta: float) -> void:
	t += delta
	fed = maxf(fed - delta, 0.0)
	if not met:
		_stow_away(delta)
		return
	mark.visible = false
	if ask.is_empty():
		main.add_interactable(global_position, 1.7, "E  Scratch Crumb", _scratch, func(): return may_scratch)
		ask = main.interactables.back()
	if not with:
		if not penned:
			stay()
		may_scratch = false
		visible = main.player.global_position.distance_to(global_position) < 90.0
		if visible:
			state = "pen"
			slot = 6
			super(delta)
		return
	slot = 1
	state = "follow"
	var p: CharacterBody3D = main.player
	if main.in_cave or p.diving or main.theatre.on:
		# Not down there, thank you.
		visible = false
		aboard = false
		return
	if not visible:
		if not (p.is_on_floor() or p.swimming or p.in_boat):
			return
		visible = true
		_come_here()
	if p.in_boat:
		_sail(delta)
		return
	if p.cart != null:
		_balance(delta)
		return
	if aboard:
		aboard = false
		collision_mask = 1
		global_position = p.global_position
		_come_here()
	_run_about(delta)
	ask.pos = global_position


func _come_here() -> void:
	_pop_up()
	velocity = Vector3.ZERO
	var p: Node3D = main.player
	if global_position.distance_to(p.global_position) > 10.0:
		# Nowhere to stand. She can paddle.
		_go(p.global_position + Vector3(sin(main.cam_rig.yaw), 0.0, cos(main.cam_rig.yaw)) * 1.6)
		global_position.y = maxf(global_position.y, main.wave_height(global_position.x, global_position.z) - 0.2)


func _run_about(delta: float) -> void:
	var p: CharacterBody3D = main.player
	var far := global_position.distance_to(p.global_position)
	var wet: float = main.wave_height(global_position.x, global_position.z)
	var afloat: bool = global_position.y < wet - (0.40 if is_on_floor() else 0.15)
	velocity.y = move_toward(velocity.y, (wet - 0.22 - global_position.y) * 6.0, 30.0 * delta) if afloat else velocity.y - 24.0 * delta
	var want := Vector3.ZERO
	dash = maxf(dash - delta, 0.0)
	butt -= delta * (2.0 if main.works.law() == "goat" else 1.0)
	if dash > 0.0 and is_instance_valid(prey):
		want = _have_a_go()
	elif is_instance_valid(scent) and scent_t > 0.0:
		want = _point(delta)
	else:
		scent_t = 0.0
		want = _keep_up(delta, far)
		if afloat:
			want = want.limit_length(4.6)
			stuck = 0.0
		cross = 5.0 if p.attack_timer > 0.0 or p.hurt_t > 0.0 else maxf(cross - delta, 0.0)
		if butt <= 0.0 and cross > 0.0 and main.state == "play":
			_pick_a_fight(p)
		sniff -= delta
		if sniff <= 0.0 and main.state == "play":
			sniff = 0.8
			_smell(p.global_position, NOSE, false)
	velocity.x = move_toward(velocity.x, want.x, 40.0 * delta)
	velocity.z = move_toward(velocity.z, want.z, 40.0 * delta)
	move_and_slide()
	if global_position.y < wet - 4.0 or far > 40.0:
		if p.is_on_floor() or p.swimming:
			_come_here()
		else:
			# You're falling off something. She'll be along when you've landed.
			velocity = Vector3.ZERO
			visible = false
			return
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(10.0 * delta, 0.0, 1.0))
	pose(rig, delta, self, Vector2(velocity.x, velocity.z).length() + (3.0 if afloat else 0.0), is_on_floor() or afloat, 0.58)
	still = still + delta if Vector2(p.velocity.x, p.velocity.z).length() < 0.3 else 0.0
	may_scratch = still > 1.2 and far < 2.4 and scent_t <= 0.0 and is_on_floor() and main.state == "play" and _nothing_else_to_do(p.global_position)


func _nothing_else_to_do(at: Vector3) -> bool:
	## She'll not get between you and a chest. Not when it matters.
	if Engine.get_physics_frames() % 15 != 0:
		return may_scratch
	for it in main.interactables:
		if it != ask and at.distance_squared_to(it.pos) < (it.r + 0.4) * (it.r + 0.4) and (not it.has("valid") or it.valid.call()):
			return false
	return at.distance_to(main.boat.global_position) > 5.4


# ---------------------------------------------------------------- how she came

func _stow_away(delta: float) -> void:
	## All six home, and you put to sea. There's a noise from the locker.
	if den.home.size() < den.HERD.size() or den.rent.on or not main.player.in_boat or main.state != "play" or main.hud.boss_name != "" or main.race_state != "":
		return
	if main.boat.global_position.distance_to(den.POS) < 60.0 or main.boat.speed < 1.0:
		return
	sail_t += delta
	if sail_t < 5.0:
		return
	met = true
	with = true
	visible = true
	aboard = true
	bleat()
	main.play_sfx("clang")
	main.save_game()
	main.open_dialog("", ["There's a noise from the locker. You know what's in the locker. It's lunch.",
		"It WAS lunch. It's a goat now. A very small one, with a biscuit on its nose, and it's looking at you as if you're the one who's got some explaining to do.",
		"(CRUMB has joined you! She can smell a chest from a long way off, and things in the water from further. If you stand about, she'll want scratching. Ishbel will mind her, if you'd rather.)"])


# ---------------------------------------------------------------- at sea

func _sail(delta: float) -> void:
	aboard = true
	may_scratch = false
	collision_mask = 0
	velocity = Vector3.ZERO
	var b: Node3D = main.boat
	global_position = b.global_transform * SPOT
	var look: Vector3 = b.forward()
	sniff -= delta
	scent_t = maxf(scent_t - delta, 0.0)
	if is_instance_valid(scent) and scent_t > 0.0:
		look = (scent.global_position - global_position) * Vector3(1, 0, 1)
		mark.visible = true
		mark.position.y = 1.5 + 0.06 * sin(t * 6.0)
	elif sniff <= 0.0 and main.state == "play" and main.race_state == "" and main.hud.boss_name == "":
		sniff = 1.0
		_smell(b.global_position, SEA_NOSE, true)
	face = look.normalized() if look.length() > 0.1 else face
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(6.0 * delta, 0.0, 1.0))
	pose(rig, delta, self, 0.0, true, 0.58)
	ask.pos = global_position


func _balance(delta: float) -> void:
	## Up on the rim of the basket. Naturally.
	aboard = true
	may_scratch = false
	collision_mask = 0
	velocity = Vector3.ZERO
	var b: Node3D = main.player.cart
	global_position = b.global_transform * (b.hull.basis * Vector3(0.70, 1.16, -0.70))
	face = face.lerp(Vector3(b.v.x, 0, b.v.z).normalized() if Vector2(b.v.x, b.v.z).length() > 0.5 else face, clampf(2.0 * delta, 0.0, 1.0)).normalized()
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(6.0 * delta, 0.0, 1.0))
	pose(rig, delta, self, 0.0, true, 0.58)
	ask.pos = global_position


# ---------------------------------------------------------------- the nose

func _smell(from: Vector3, reach: float, wet: bool) -> void:
	var best: Node3D = null
	var near := reach
	for g in (["salvage", "bottles", "fallen_stars"] if wet else ["chests", "pages", "washing"]):
		for e in get_tree().get_nodes_in_group(g):
			if not is_instance_valid(e) or not e.is_visible_in_tree() or ("opened" in e and e.opened):
				continue
			if main.time - float(told_of.get(e.get_instance_id(), -999.0)) < (120.0 if wet else 60.0):
				continue
			var d: float = e.global_position.distance_to(from)
			if d < near and d > (14.0 if wet else 5.0) and (wet or absf(e.global_position.y - from.y) < 14.0):
				near = d
				best = e
	if best == null:
		return
	scent = best
	scent_t = 6.0 if wet else 4.5
	told_of[best.get_instance_id()] = main.time
	bleat()
	if wet:
		var to := (best.global_position - from) * Vector3(1, 0, 1)
		var off := rad_to_deg(main.boat.forward().signed_angle_to(to.normalized(), Vector3.UP))
		var where := "dead ahead" if absf(off) < 25.0 else ("behind you" if absf(off) > 150.0 else ("off to port" if off > 0.0 else "off to starboard"))
		main.hud.toast("Crumb's smelled something, %s." % where, "quest", 4.5)


func _point(delta: float) -> Vector3:
	## Out in front, nose first, making sure you've seen her do it.
	scent_t -= delta
	mark.visible = true
	mark.position.y = 1.5 + 0.06 * sin(t * 6.0)
	var to := (scent.global_position - global_position) * Vector3(1, 0, 1)
	var p: Node3D = main.player
	face = to.normalized() if to.length() > 0.2 else face
	if to.length() < 1.6 or (global_position - p.global_position).length() > 6.0:
		return Vector3.ZERO
	# Not off a cliff, though.
	var ahead := global_position + face * 0.9
	var under := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ahead + Vector3.UP * 0.8, ahead + Vector3.DOWN * 2.2, 1))
	return face * 5.0 if not under.is_empty() else Vector3.ZERO


# ---------------------------------------------------------------- views on pirates

func _pick_a_fight(p: Node3D) -> void:
	butt = 0.5
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(p.global_position) < 6.5 and e.global_position.distance_to(global_position) < 8.0 and absf(e.global_position.y - global_position.y) < 1.6 and not ("dead" in e and e.dead) and e.has_method("hit"):
			prey = e
			dash = 1.1
			butt = 6.5
			bleat()
			return


func _have_a_go() -> Vector3:
	var to := (prey.global_position - global_position) * Vector3(1, 0, 1)
	face = to.normalized() if to.length() > 0.1 else face
	var size: float = prey.size if "size" in prey else 1.0
	if to.length() < 0.9 + size * 0.5:
		dash = 0.0
		main.might.strike(prey, face, 1.0, "butt")
		main.play_sfx("hit")
		main.spawn_burst(global_position + Vector3.UP * 0.6 + face * 0.5, Color(1.0, 0.92, 0.7), 8, 0.1)
		velocity = -face * 5.0 + Vector3.UP * 4.0
		return Vector3.ZERO
	return face * 11.0


func _scratch() -> void:
	still = 0.0
	bleat()
	main.player.facing = ((global_position - main.player.global_position) * Vector3(1, 0, 1)).normalized()
	main.spawn_burst(global_position + Vector3.UP * 0.8, Color(1.0, 0.62, 0.68), 9, 0.1)
	if fed <= 0.0 and main.player.health < main.player.max_health:
		fed = 60.0
		main.player.health = mini(main.player.health + 2, main.player.max_health)
		main.play_sfx("heart")
	main.hud.show_message(SAYS[randi() % SAYS.size()], 2.4)


# ---------------------------------------------------------------- at Ishbel's

func stay() -> void:
	with = false
	penned = true
	aboard = false
	collision_mask = 1
	state = "pen"
	_go(den.pen_spot(6) + Vector3.UP * 0.3)
	bleat()


func come() -> void:
	with = true
	penned = false
	visible = false


func pack() -> Dictionary:
	return {"met": met, "with": with}


func unpack(d: Dictionary) -> void:
	met = bool(d.get("met", false))
	with = bool(d.get("with", false))
