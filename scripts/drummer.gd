extends "res://scripts/stray.gd"
## A Redsail drummer. He doesn't fight. He just makes everybody else do it faster, from over there.
## Stop the drumming first. You'll know it's stopped, because you'll be able to hear yourself.

const Fighter = preload("res://scripts/fighter.gd")
const HURRY := 15.0
const WHOM := ["pirate", "musketeer", "powdermonkey", "captain"]

var body: Node3D
var kit: Node3D
var beat := 0.0
var sticks: Array = []
var stride := 0.0


func _ready() -> void:
	health = 4
	size = 1.0
	debris = Color(0.80, 0.24, 0.20)
	_embody(0.40, 1.7)
	body = Fighter.make(visual, "redsail", "", Fighter.raider(randi()))
	rig = body.rig
	kit = Node3D.new()
	rig.joint("chest").add_child(kit)
	kit.position = Vector3(0, -0.26, -0.40)
	kit.rotation.x = 0.28
	Beasts.piece(kit, "drum")
	for s in ["r", "l"]:
		var st := Toon.add(rig.joint("hand_" + s), Toon.cyl(0.013, 0.018, 0.42, 6), Color(0.86, 0.74, 0.54), Vector3(0, -0.06, -0.18), Vector3(80, 0, 0))
		sticks.append(st)
	mode = "idle"


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	var to := to_player()
	var dist := to.length()
	var move := Vector3.ZERO
	if keen(22.0):
		if mode != "drum":
			mode = "drum"
			beat = 0.0
			main.hitmarks.shout("!", global_position + Vector3.UP * 2.3)
			if main.might.told("drummer"):
				main.hud.toast("A drummer! While he's at it, the rest of them don't stop for breath. See to him first.", "quest", 6.0)
		turn(to, 6.0, delta)
		# Near enough to hear, too far to reach.
		if dist < 6.5:
			move = -to.normalized() * 3.3
			if is_on_wall():
				move = to.normalized().rotated(Vector3.UP, 1.4) * 3.3
		elif dist > 13.0:
			move = to.normalized() * 2.4
		beat -= delta
		if beat <= 0.0 and hurt <= 0.0:
			beat = 0.96
			main.sounds.at("rattat", global_position, 5.0)
			FX.shock_ring(main, global_position + Vector3.UP * 0.12, 1.7)
		if hurt <= 0.0:
			for e in get_tree().get_nodes_in_group("enemies"):
				if e != self and "timer" in e and main.might._kind(e) in WHOM and e.global_position.distance_to(global_position) < HURRY:
					e.timer -= delta * 0.75
	else:
		mode = "idle"
		move = amble(1.8)
		turn(move, 5.0, delta)
	tread(move if hurt <= 0.0 else Vector3.ZERO, 30.0, delta)
	look_along(delta, 10.0)
	body.animate(delta, "idle", Vector2(velocity.x, velocity.z).length() if hurt <= 0.0 else 0.0)
	var on := 1.0 if mode == "drum" and hurt <= 0.0 else 0.0
	var i := 0
	for s in ["r", "l"]:
		var out := 1.0 if s == "r" else -1.0
		var tap := absf(sin(t * 13.0 + i * PI * 0.5)) * on
		rig.joint("arm_" + s).rotation = Vector3(0.62 + 0.10 * tap, -0.30 * out, 0.22 * out)
		rig.joint("fore_" + s).rotation = Vector3(0.95 + 0.5 * tap, 0, 0)
		rig.joint("hand_" + s).rotation = Vector3(-0.2 - 0.5 * tap, 0, 0)
		i += 1
	rig.joint("head").rotation.x += 0.12 * sin(t * 6.5) * on
	kit.position.y = -0.26 + 0.008 * sin(t * 26.0) * on
	rig.pose()
	body.flash(Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 0.9)))


func _die(drop: bool) -> void:
	if not dead and drop:
		main.sounds.at("wood0", global_position, 4.0)
	super._die(drop)
