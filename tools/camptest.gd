extends Node
## Dev-only: Redsail camps. Parts: stand (nothing buried, nobody in the sea, the lookout's up top),
## horn (stop him, and don't), take (a bot takes them with a match for them), back (they return), save.
const C = preload("res://scripts/camps.gd")
const Land = preload("res://scripts/land.gd")
var main
var p
var c
var bad := 0
var good := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func talk_out():
	for i in 90:
		if main.state != "dialog": return
		main.hud.dialog_chars = 999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(1.0)
	main.sloop_timer = 9999.0
	main.weather_timer = 9999.0
	main.might.lessons.append_array(["lookout", "camp", "guard"])
	p = main.player
	c = main.camps
	p.max_health = 20
	p.health = 20
	var only := OS.get_cmdline_user_args()
	for part in ["stand", "horn", "take", "back", "save"]:
		if only.is_empty() or part in only or (part == "take" and only.size() > 0 and only[0].begins_with("take=")): await call("t_" + part)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func strays(at: Vector3):
	# Only the camp's own, please.
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(at) < 60.0 and not c.sites.values().any(func(s): return e in s.foes): e.queue_free()

func go(id: String, far := 40.0) -> Dictionary:
	var s: Dictionary = c.sites[id]
	p.global_position = s.at + Vector3(0, 30, 0)
	p.velocity = Vector3.ZERO
	p.invuln = 99.0
	for i in 40:
		p.global_position = s.at + Vector3(0, 30, 0)
		p.velocity = Vector3.ZERO
		await get_tree().physics_frame
		if s.up: break
	strays(s.at)
	return s

func t_stand():
	ok("nine camps", c.sites.size() == C.LIST.size(), str(c.sites.size()))
	for id in c.sites:
		var s: Dictionary = await go(id)
		p.global_position = s.at + Vector3(0, 40, 0)
		ok("%s: they turn out" % id, s.up and s.foes.size() >= 4, "%d" % s.foes.size())
		for i in 70:
			p.global_position = s.at + Vector3(0, 40, 0)
			p.velocity = Vector3.ZERO
			await get_tree().physics_frame
		var out: Array = []
		for e in s.foes:
			if not is_instance_valid(e): out.append("gone"); continue
			var g: float = Land.ground(s.isl, e.global_position)
			if e.global_position.y < 0.3 or e.global_position.y < g - 0.9: out.append("%s at %s, ground %.1f" % [e.get_script().resource_path.get_file(), (e.global_position - s.isl.pos).snapped(Vector3.ONE * 0.1), g])
		ok("%s: on their feet" % id, out.is_empty(), str(out))
		var up = s.foes[0]
		ok("%s: the lookout's up top" % id, up.global_position.y > s.at.y + 1.2 or up.global_position.y > Land.ground(s.isl, up.global_position) + 1.7, "%.1f over the ground" % (up.global_position.y - Land.ground(s.isl, up.global_position)))
		ok("%s: the chest's shut" % id, not s.chest.opened)
		c._stand_down(s)
		await get_tree().process_frame

func t_horn():
	var s: Dictionary = await go("hookspire")
	var up = s.foes[0]
	var n: int = s.foes.size()
	# Stood where he can see, a good way off.
	var off := Vector3(0, 1.0, 14.0)
	for k in 16:
		off = Vector3(cos(k * TAU / 16.0) * (up.eyes - 1.6), 0.6, sin(k * TAU / 16.0) * (up.eyes - 1.6))
		p.global_position = up.global_position + off
		await get_tree().physics_frame
		if up._sees(): break
	for i in 240:
		p.global_position = up.global_position + off
		p.velocity = Vector3.ZERO
		await get_tree().physics_frame
		if up.horn_t >= 0.0: break
	ok("he sees you", up.horn_t >= 0.0, "%.1f" % up.horn_t)
	up.hit(Vector3.RIGHT, 1)
	ok("hit him and he forgets what he was doing", up.horn_t < 0.0 and not s.called)
	await hold(1.0)
	ok("knocked off his perch, he's lost it", up.blown and not s.called)
	c._stand_down(s)
	s = await go("hookspire")
	up = s.foes[0]
	n = s.foes.size()
	for i in 500:
		p.global_position = up.global_position + off
		p.velocity = Vector3.ZERO
		await get_tree().physics_frame
		if s.called: break
	ok("leave him be and he blows it", s.called)
	await hold(2.8)
	ok("and more of them turn up", s.foes.size() > n, "%d, was %d" % [s.foes.size(), n])
	c._stand_down(s)

func t_take():
	var ids: Array = c.sites.keys()
	var arg: Array = Array(OS.get_cmdline_user_args()).filter(func(a): return a.begins_with("take="))
	if not arg.is_empty(): ids = Array(arg[0].get_slice("=", 1).split(","))
	elif OS.get_cmdline_user_args().is_empty(): ids = ["stone"]
	for id in ids:
		for k in ["blade", "coat"]: main.might.grades[k] = mini(C.info(id).danger - 1, 6)
		var s: Dictionary = await go(id)
		p.global_position = s.at + Vector3(0, 1.5, 3.0)
		p.invuln = 0.0
		var t := 0.0
		var hurts := 0
		var swings := 0
		var falls := 0
		var was: int = p.health
		var stuck := 0.0
		var round_t := 0.0
		var side := 1.0
		var last := Vector3.ZERO
		while s.up and t < 70.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if p.health < was: hurts += 1
			p.health = 20
			was = 20
			if main.state == "dialog": main.hud.dialog_input(true, 0)
			var near = null
			for e in s.foes:
				if is_instance_valid(e) and not e.dead and (near == null or e.global_position.distance_to(p.global_position) < near.global_position.distance_to(p.global_position)): near = e
			if near == null: continue
			if Vector2(p.global_position.x - s.at.x, p.global_position.z - s.at.z).length() > 11.0 or absf(p.global_position.y - s.at.y) > 5.0:
				# Off the edge. Walk back up, in less time than it would take.
				p.global_position = s.at + Vector3(0, 1.5, 0)
				falls += 1
				continue
			var d: Vector3 = near.global_position - p.global_position
			var to := d * Vector3(1, 0, 1)
			# Round the tents. All the way round, if it's been a while.
			if t > 25.0 and int(t * 60.0) % 300 == 0:
				p.global_position = near.global_position - to.normalized() * 1.5 + Vector3.UP * 0.6
				continue
			stuck = stuck + 1.0 / 60.0 if to.length() > 1.9 and p.global_position.distance_to(last) < 0.05 else maxf(stuck - 1.0 / 60.0, 0.0)
			last = p.global_position
			if stuck > 0.3:
				stuck = 0.0
				round_t = 0.7
				side = -side
			if round_t > 0.0:
				round_t -= 1.0 / 60.0
				p.velocity = to.normalized().rotated(Vector3.UP, 1.4 * side) * 7.5 + Vector3.UP * (7.0 if p.is_on_floor() else p.velocity.y)
				continue
			if to.length() > 1.9: p.velocity = to.normalized() * 7.5 + Vector3.UP * p.velocity.y
			elif p.attack_timer <= 0.0:
				p.facing = to.normalized()
				p._attack()
				swings += 1
			if d.y > 1.0 and to.length() < 3.0 and p.is_on_floor(): p.velocity.y = 9.0
			if to.length() < 2.4 and d.y > 1.6 and int(t * 60.0) % 40 == 0: near.hit(to.normalized(), 2)
		for e in s.foes:
			if is_instance_valid(e) and not e.dead: print("still there: %s, %s from the middle, %s from you, health %d, mode %s, asleep %s" % [e.get_script().resource_path.get_file(), (e.global_position - s.at).snapped(Vector3.ONE * 0.1), (e.global_position - p.global_position).snapped(Vector3.ONE * 0.1), e.health, e.get("mode"), not e.is_physics_processing()])
		ok("%s can be taken with a match for it" % id, c.mine.has(id), "%.0f s, %d swings, hurt %d times, off the edge %d times, %d left" % [t, swings, hurts, falls, s.foes.size()])
		if c.mine.has(id): ok("%s: your flag's up" % id, s.flags[1].visible and not s.flags[0].visible)
		else:
			for e in s.foes: print("      left: %s hp %d at %s" % [e.get_script().resource_path.get_file(), e.health, (e.global_position - s.at).snapped(Vector3.ONE * 0.1)])
			c._stand_down(s)

func t_back():
	c.mine = {"stone": true, "gull": true, "ember": true}
	p.global_position = Vector3(0, 3, 4)
	c.take_back("stone")
	ok("they take one back", not c.mine.has("stone") and c.danger(C.info("stone")) == 3)
	ok("and there's a red flag on it", c.sites.stone.flags[0].visible)
	var n: int = 0
	var s: Dictionary = await go("stone")
	ok("with one more in it", s.foes.size() == 1 + 2 + 1 + 1, str(s.foes.size()))
	c._stand_down(s)
	n = c.mine.size()
	seed(4)
	for i in 30: c._morning()
	ok("they don't bother with under three", c.mine.size() == n)

func t_save():
	c.mine = {"stone": true, "gull": true}
	c.tier = {"gull": 2}
	c.taken = 5
	var d: Dictionary = JSON.parse_string(JSON.stringify(c.pack()))
	c.unpack({})
	ok("an old save's no trouble", c.mine.is_empty() and c.tier.is_empty() and c.taken == 0)
	c.unpack(d)
	ok("camps are kept", c.mine.size() == 2 and c.danger(C.info("gull")) == 5 and c.taken == 5 and c.sites.gull.flags[1].visible)
	c.unpack({"mine": ["nowhere"], "tier": {"nowhere": 3}})
	ok("silly ones aren't", c.mine.is_empty() and c.tier.is_empty())
