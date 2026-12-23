extends "res://scripts/stray.gd"
## A wasps' nest, and the wasps. The nest does nothing. The wasps do everything, all at once, and they've
## voted. A blade gets two or three at a time; a roll shakes them off; the sea finishes the argument.

const MANY := 14

var hive: Node3D
var swarm: MultiMeshInstance3D
var at: PackedVector3Array = []
var own: PackedVector3Array = []
var alive := MANY
var cloud := Vector3.ZERO      # the middle of them
var out := 0.0                 # how far out of the nest they've come
var sting := 0.0
var lost := 0.0
var hum: AudioStreamPlayer3D
var nest_left := 4
var hang := 0.0
var bees: Node3D               # what a sword hits, when it's the wasps it's hitting


func _ready() -> void:
	health = 4
	size = 1.0
	debris = Color(0.72, 0.64, 0.50)
	_embody(0.42, 1.0)
	hive = Node3D.new()
	visual.add_child(hive)
	var paper := Beasts.piece(hive, "wasp_nest")
	paper.scale = Vector3.ONE * 1.1
	# On a crooked stick that somebody's stuck in the ground so nobody else will walk into it.
	Toon.add(visual, Toon.cyl(0.05, 0.08, 2.9, 7), Color(0.40, 0.29, 0.20), Vector3(0.55, 1.45, 0.1), Vector3(0, 0, 4))
	Toon.add(visual, Toon.cyl(0.035, 0.05, 0.95, 7), Color(0.40, 0.29, 0.20), Vector3(0.14, 2.78, 0.05), Vector3(0, 0, 78))
	hive.position = Vector3(-0.12, 1.45, 0.0)
	rig = null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Toon.model("wasp")
	mm.instance_count = MANY
	mm.custom_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 30, 80))
	swarm = MultiMeshInstance3D.new()
	swarm.multimesh = mm
	swarm.material_override = Toon.mat_pal(Beasts.colors("wasp"))
	swarm.top_level = true
	swarm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(swarm)
	for i in MANY:
		at.append(Vector3.ZERO)
		own.append(Vector3(randfn(0, 0.34), randfn(0, 0.26), randfn(0, 0.34)))
	hum = AudioStreamPlayer3D.new()
	hum.stream = main.sounds._all.get("buzz")
	hum.bus = "SFX"
	hum.unit_size = 4.0
	hum.max_distance = 34.0
	hum.volume_db = -14.0
	swarm.add_child(hum)
	hum.top_level = true
	bees = preload("res://scripts/bees.gd").new()
	bees.owner_ = self
	add_child(bees)
	mode = "in"
	cloud = global_position + Vector3.UP * 1.7


func hole() -> Vector3:
	return global_position + hive.position + Vector3.UP * 0.6


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	sting = maxf(sting - delta, 0.0)
	lost = maxf(lost - delta, 0.0)
	hang = maxf(hang - delta * 1.4, 0.0)
	hive.rotation = Vector3(0.05 * sin(t * 1.7), 0, 0.06 * sin(t * 1.3) + 0.35 * hang * sin(t * 14.0))
	var you := player.global_position + Vector3.UP * 1.1
	var near := cloud.distance_to(you)
	match mode:
		"in":
			out = move_toward(out, 0.15, delta)
			cloud = cloud.lerp(hole(), clampf(delta * 3.0, 0.0, 1.0))
			if alive < MANY and timer <= 0.0:
				alive += 1
				timer = 3.0
			if keen(5.0) and alive > 4:
				_vote()
		"out":
			out = move_toward(out, 1.0, delta * 1.5)
			var to := you - cloud
			var fast := 0.0 if lost > 0.0 else 4.9
			cloud += to.limit_length(1.0) * fast * delta
			if lost > 0.0:
				cloud += Vector3(sin(t * 3.1), 0.2 * sin(t * 5.0), cos(t * 2.7)) * 1.4 * delta
			if near < 0.95 and sting <= 0.0 and lost <= 0.0 and player.health > 0:
				sting = 1.15
				player.take_damage(1, (player.global_position - cloud) * Vector3(1, 0, 1), true)
			if player.roll_timer > 0.0 and near < 1.6 and lost <= 0.0:
				lost = 1.7
			if player.swimming or player.in_boat:
				lost = 1.0
				timer = minf(timer, 1.0)
			var gone := cloud.distance_to(global_position) > home_radius + 15.0
			if timer <= 0.0 and not keen(20.0) or gone or player.health <= 0 or alive <= 0:
				mode = "in"
				timer = 6.0
	hum.global_position = cloud
	var loud := alive > 0 and global_position.distance_to(player.global_position) < 45.0
	if loud != hum.playing:
		if loud: hum.play(randf() * 2.0)
		else: hum.stop()
	hum.pitch_scale = lerpf(hum.pitch_scale, 1.28 if mode == "out" and lost <= 0.0 else 0.92, clampf(delta * 3.0, 0.0, 1.0))
	bees.global_position = cloud - Vector3.UP * 0.5
	_buzz(delta, you)


func _vote() -> void:
	mode = "out"
	timer = 9.0
	main.hitmarks.shout("CARRIED!", hole() + Vector3.UP * 0.7)
	if main.might.told("wasps"):
		main.hud.toast("Wasps! Roll and you'll shake them off. They won't follow you into the sea. And they can't do it all without a nest.", "quest", 7.0)


func _buzz(delta: float, you: Vector3) -> void:
	var mm := swarm.multimesh
	for i in MANY:
		if i >= alive:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), cloud - Vector3.UP * 60.0))
			continue
		var w := t * (5.0 + i * 0.37) + i * 2.4
		var to := cloud + (own[i] + Vector3(sin(w), 0.7 * sin(w * 1.3 + 1.0), cos(w * 0.9)) * 0.34) * (0.25 + 0.75 * out) * (1.0 + 0.9 * minf(lost, 1.0))
		var was := at[i] if at[i] != Vector3.ZERO else to
		at[i] = was.lerp(to, clampf(delta * 11.0, 0.0, 1.0))
		var f := (you - at[i]) if mode == "out" and lost <= 0.0 else (at[i] - was)
		f.y *= 0.4
		if f.length() < 0.001:
			f = Vector3.FORWARD
		f = f.normalized()
		var b := Basis.looking_at(f, Vector3.UP).rotated(f, 0.5 * sin(t * 60.0 + i))
		mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * 1.15), at[i]))


func swat(dmg: int) -> void:
	## A blow through the middle of them.
	var n := mini(alive, 2 + dmg)
	for i in n:
		alive -= 1
		main.spawn_burst(at[alive], Color(1.0, 0.80, 0.24), 5, 0.07)
	main.play_sfx("pop")
	lost = maxf(lost, 0.45)
	if alive <= 0:
		alive = 0
		mode = "in"
		timer = 12.0
		main.hitmarks.shout("ADJOURNED", cloud + Vector3.UP * 0.5)
		main.enemy_drop(cloud, 1.0)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	hang = 1.0
	if mode == "in":
		_vote()
	super.hit(dir, dmg)
	velocity = Vector3.ZERO


func _die(drop: bool) -> void:
	if dead:
		return
	bees.remove_from_group("hittable")
	hum.stop()
	swarm.visible = false
	main.galley.put_by("honey")
	super._die(drop)
