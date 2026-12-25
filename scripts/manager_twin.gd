extends "res://scripts/manager.gd"
## Mr Debit and Miss Credit, Regional Managers (Accounts). Whatever's taken off one of them turns up on
## the other, so it always comes to the same. Unless you tie the two of them together, in which case
## there's nowhere for it to go.

const TIED := 6.6

var partner: Node3D
var lead := true               # which of them has the sums
var man: Node3D
var role := "sword"            # or pen
var lunge := Vector3.ZERO
var got := false
var stagger := 0.0
var swap := 7.0
var next := 1.5
var off := Vector3.ZERO


func build() -> void:
	size = 1.0
	most = 66
	capsule(0.42, 1.9)
	var red := lead
	man = Fighter.make(visual, "ines", "rapier", {2: Color(0.58, 0.14, 0.14) if red else Color(0.15, 0.14, 0.19), 3: Color(0.12, 0.10, 0.13) if red else Color(0.62, 0.16, 0.15), 1: Color(0.14, 0.11, 0.12), 0: Color(0.93, 0.76, 0.68)})
	var hat: Node3D = preload("res://scripts/gear.gd").make(man.j["head"], "hat_bowler", {3: Color(0.13, 0.11, 0.14), 9: Color(0.58, 0.14, 0.14) if red else Color(0.88, 0.84, 0.74)})
	hat.scale = preload("res://scripts/people.gd").HAT
	visual.scale = Vector3.ONE * 1.1


func who() -> String:
	return "Mr Debit" if lead else "Miss Credit"


func advice() -> String:
	return "\"It balances. It always balances.\"\nWhat comes off one goes on the other. Get a rope on one (X), and then on the other (X again)."


func begin() -> void:
	mode = "ready"
	timer = 1.0
	role = "sword" if lead else "pen"
	next = 1.2 if lead else 2.6


func pool() -> Node3D:
	return self if lead else partner


func hit(dir: Vector3, dmg: int) -> void:
	if dead or mode == "sat":
		return
	if not lead and open > 0.0:
		# One set of books.
		if hurt > 0.12:
			return
		hurt = 0.22
		partner.hurt = 0.0
		partner.hit(dir, dmg)
		return
	if open > 0.0:
		super.hit(dir, dmg)
		return
	if hurt > 0.0:
		return
	hurt = 0.3
	main.play_sfx("clang")
	velocity = dir * 4.0
	main.hitmarks.shout("-%d" % dmg, global_position + Vector3.UP * 2.3)
	if is_instance_valid(partner):
		main.hitmarks.shout("+%d" % dmg, partner.global_position + Vector3.UP * 2.3)
		main.spawn_burst(partner.global_position + Vector3.UP, Color(0.6, 0.95, 0.6), 8, 0.1)
	if hinted <= 0.0:
		hinted = 9.0
		partner.hinted = 9.0
		main.hud.show_message(advice(), 4.0)


func tripped() -> void:
	if mode == "tied" or dead:
		return
	stagger = 1.0
	mode = "ready"


func off_guard() -> bool:
	return mode == "wind"


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not lead and not dead:
		main.hud.set_boss(title, float(partner.health) / partner.most) if is_instance_valid(partner) and mode != "sat" else null


func act(delta: float, to: Vector3, dist: float) -> void:
	if lead and mode != "tied" and is_instance_valid(partner):
		_look_for_rope()
		swap -= delta
		if swap <= 0.0:
			swap = randf_range(5.5, 8.0)
			role = "pen" if role == "sword" else "sword"
			partner.role = "pen" if role == "sword" else "sword"
	stagger = maxf(stagger - delta, 0.0)
	velocity.y -= 24.0 * delta
	var go := Vector3.ZERO
	match mode:
		"ready":
			turn_to(to, 6.0 * delta)
			next -= delta
			if stagger > 0.0:
				pass
			elif role == "sword":
				if dist > 2.6:
					go = to.normalized() * (4.4 + 0.5 * pool().stage())
				elif next <= 0.0:
					mode = "wind"
					timer = 0.55
					main.play_sfx("tick")
			else:
				# Well back, with the ledger, and never the same side as the other one.
				var away := -to.normalized()
				if is_instance_valid(partner):
					away = (away + flat_to(partner.global_position).normalized() * -0.7).normalized()
				if dist < 7.0:
					go = away * 4.0
				elif dist > 10.0:
					go = to.normalized() * 3.0
				if next <= 0.0:
					next = 3.2 - 0.5 * pool().stage()
					_interest(2 + pool().stage())
		"wind":
			turn_to(to, 7.0 * delta)
			if timer <= 0.0:
				mode = "lunge"
				timer = 0.34
				lunge = face
				got = false
				main.play_sfx("swing")
		"lunge":
			go = lunge * 13.0
			if not got and dist < 1.6:
				got = true
				if hurt_you(1, lunge):
					stagger = 1.1
			if timer <= 0.0:
				mode = "ready"
				next = randf_range(0.7, 1.3) - 0.2 * pool().stage()
		"tied":
			go = Vector3.ZERO
			if lead and fmod(t, 1.7) < delta:
				main.hitmarks.shout(["YOU'RE STANDING ON ME", "CARRY THE ONE", "THIS IS A CONFLICT OF INTEREST", "LEFT. NO, MY LEFT"][randi() % 4], global_position + Vector3.UP * 2.7)
	velocity.x = move_toward(velocity.x, go.x, (60.0 if mode == "lunge" else 26.0) * delta)
	velocity.z = move_toward(velocity.z, go.z, (60.0 if mode == "lunge" else 26.0) * delta)
	if mode == "tied":
		velocity.x = 0.0
		velocity.z = 0.0
	move_and_slide()


func _look_for_rope() -> void:
	for l in main.rope.lines:
		var a: Variant = l.a.get("node")
		var b: Variant = l.b.get("node")
		if (a == self and b == partner) or (a == partner and b == self):
			bound(l)
			return


func bound(l: Node) -> void:
	main.rope._drop(l)
	main.renown.count("tied")
	main.play_sfx("whip")
	var mid := (global_position + partner.global_position) * 0.5
	var y := maxf(global_position.y, partner.global_position.y)
	for q in [[self, 1.0], [partner, -1.0]]:
		var n: Node3D = q[0]
		n.mode = "tied"
		n.off = Vector3(0, 0, 0.36 * q[1])
		n.velocity = Vector3.ZERO
		var tw := n.create_tween()
		tw.tween_property(n, "global_position", Vector3(mid.x, y, mid.z) + Vector3(0, 0.05, 0.36 * q[1]), 0.28).set_trans(Tween.TRANS_BACK)
		n.face = Vector3(0, 0, q[1])
	partner.open = TIED
	partner.round_ = round_
	down(TIED)
	main.spawn_burst(mid + Vector3.UP, Color(0.95, 0.90, 0.74), 40, 0.2)


func get_up() -> void:
	super.get_up()
	mode = "ready"
	next = 1.0
	hurt = 0.0
	velocity = Vector3(randf_range(-1, 1), 0.4, face.z * 1.4) * 5.0
	if lead:
		main.play_sfx("whip")
		main.hitmarks.shout("SNIP", global_position + Vector3.UP * 2.4)


func _interest(n: int) -> void:
	## It comes down on you in small change.
	main.play_sfx("whirr")
	for i in n:
		var p: Vector3 = main.player.global_position + main.player.velocity * Vector3(1, 0, 1) * 0.35 * i
		p += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 1.4 * i
		mark(p, 1.45, 0.95 + 0.25 * i, func(at: Vector3, r: float):
			main.play_sfx("chime")
			main.spawn_burst(at + Vector3.UP * 0.4, Color(0.98, 0.82, 0.36), 26, 0.14)
			if on_you(at, r):
				hurt_you(1, flat_to(main.player.global_position)), "gold")


func _beaten() -> void:
	if lead and is_instance_valid(partner):
		partner.dead = true
		partner.remove_from_group("hittable")
		partner.remove_from_group("enemies")
	super._beaten()


func pose(delta: float) -> void:
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(14.0 * delta, 0.0, 1.0))
	visual.rotation.z = 0.08 * sin(t * 17.0 + (0.0 if lead else 2.0)) if mode == "tied" else 0.0
	var doing := "stagger" if stagger > 0.0 or mode == "tied" else str({"wind": "lunge_wind", "lunge": "lunge"}.get(mode, "idle"))
	if role == "pen" and mode == "ready" and next < 0.5:
		doing = "slam_wind"
	man.animate(delta, doing, Vector2(velocity.x, velocity.z).length() if mode == "ready" else 0.0)
	man.flash(Color(1, 0.35, 0.25, 0.3 + 0.3 * sin(t * 30.0)) if mode == "wind" else Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 0.8)))
