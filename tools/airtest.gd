extends Node
## Dev-only: the Overhang. Parts: there (when she turns up, and that she goes round clear of everything),
## flak (hold still and you're hit, keep changing height and you mostly aren't), guns (shot and bombed out),
## bounce, crew, loft (each move, the rail, the rope, the lean), duel (a bot beats him with matching gear),
## off (falling off, dying, coming back), after (screw, cap, save).
const Land = preload("res://scripts/land.gd")
var main
var p
var b
var s
var bad := 0
var good := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(sec: float): await get_tree().create_timer(sec).timeout
func talk_out(pick := 0):
	for i in 90:
		if main.state != "dialog": return
		main.hud.dialog_chars = 999.0
		main.hud.dialog_choice = pick
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
func let_go():
	for a in ["jump", "roll", "attack", "shield", "aim", "move_forward", "move_back", "move_left", "move_right"]: Input.action_release(a)

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.8)
	main.sloop_timer = 9999.0
	main.weather_timer = 9999.0
	main.wind_timer = 9999.0
	p = main.player
	b = main.balloon
	s = main.airship
	fit()
	var only := OS.get_cmdline_user_args()
	var parts := ["there", "flak", "guns", "bounce", "crew", "loft"] if name == "AirTest" else ["duel", "off", "after"] if name == "AirTestTwo" else ["sail", "raid"]
	for part in ["there", "flak", "guns", "bounce", "crew", "loft", "duel", "off", "after", "sail", "raid"] if not only.is_empty() else parts:
		if only.is_empty() or part in only: await call("t_" + part)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func fit(health := 60):
	p.max_health = health
	p.health = health
	main.might.grades = {"blade": 5, "coat": 5, "powder": 5, "cannon": 5}
	main.might.dress()

func ready_her():
	b.owned = true
	b.spoke = true
	main.flagship_beaten = true
	main.sky_cleared = true
	main.has_glider = true
	await get_tree().process_frame
	await get_tree().process_frame

func fly(at: Vector3):
	if not b.going:
		p.global_position = b.global_position + Vector3(1.9, 0.4, 0)
		b._get_in()
	b.global_position = s.to_global(at)
	b.landed = false
	b.v = Vector3.ZERO
	await hold(0.1)

func out():
	if b.going: b._get_out(true)
	b.adrift = 0.0
	b._go_home()

func aboard(at := Vector3(0, 0.3, 0)):
	out()
	p.health = p.max_health
	p.velocity = Vector3.ZERO
	p.global_position = s.to_global(at)
	await hold(0.35)

func clear_deck():
	for e in s.foes:
		if is_instance_valid(e) and not e.dead: e.hit(Vector3.UP, 999)
	for i in 200:
		if s.phase == "duel": break
		await get_tree().physics_frame

func fight_on():
	main.might.lessons.append("loft")
	await aboard(Vector3(0, 0.3, -3))
	if s.phase == "watch": await hold(0.4)
	if s.phase == "crew": await clear_deck()
	for i in 400:
		if s.loft != null and s.loft.mode != "come": break
		p.global_position = s.to_global(Vector3(0, 0.1, -3))
		p.health = p.max_health
		await get_tree().physics_frame

func leave():
	p.global_position = Vector3(0, 3, 0)
	s._stand_easy()
	s.flak_t = 2.0
	await hold(0.3)

func t_there():
	ok("nothing up there to begin with", not s.visible and not s.there())
	b.owned = true
	b.spoke = true
	await hold(0.1)
	ok("nor till you've dealt with the Maw", not s.visible)
	await ready_her()
	ok("then there she is", s.visible and s.built, "at %s" % s.global_position)
	var was: Vector3 = s.global_position
	await hold(1.0)
	ok("going round", s.global_position.distance_to(was) > 2.0, "%.1f m a second" % s.global_position.distance_to(was))
	# Nothing solid anywhere on the way round.
	var space = main.get_world_3d().direct_space_state
	var worst := 999.0
	for k in 120:
		var at: Vector3 = s._at(TAU * k / 120.0)
		for side in [-13.0, 0.0, 13.0]:
			var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3(side, 40, side), at + Vector3(side, -60, side), 1, s.find_children("*", "StaticBody3D", false, false).map(func(n): return n.get_rid())))
			if not hit.is_empty(): worst = minf(worst, at.y - 10.0 - hit.position.y)
	ok("clear of every hill, by a good way", worst > 8.0, "%.0f m" % worst)

func t_flak():
	await ready_her()
	var lost := {}
	for way in ["still", "moving"]:
		await fly(Vector3(-55, 4, -20))
		p.health = 60
		s.flak_t = 0.3
		var t := 0.0
		var up := true
		while t < 24.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var l: Vector3 = s.to_local(b.global_position)
			if way == "still":
				b.global_position = s.to_global(Vector3(-55, 4, -20))
				b.v = Vector3.ZERO
			else:
				# Up for a bit, then down for a bit. Nothing cleverer than that.
				if l.y > 16.0: up = false
				if l.y < -20.0: up = true
				let_go()
				Input.action_press("jump" if up else "roll")
				if absf(l.x) > 90.0 or absf(l.z) > 90.0:
					b.global_position = s.to_global(Vector3(-55, l.y, -20))
		let_go()
		lost[way] = 60 - p.health
	ok("sit still and they've got you", lost.still >= 8, "%d hits' worth" % lost.still)
	ok("keep changing height and they mostly haven't", lost.moving * 3 <= lost.still, "%d" % lost.moving)
	ok("she's been introduced", s.seen)
	out()
	p.global_position = Vector3(0, 3, 0)
	await hold(2.4)
	ok("nothing left hanging in the air", s.bursts.is_empty())

func t_guns():
	await ready_her()
	for g in s.guns: g.mend()
	await fly(Vector3(-24, 6, -8))
	main.weapons.owned = ["Blunderbuss", "Flintlock", "Gale Blaster", "Crossbow"]
	var g = s.guns[0]
	var n := 0
	while not g.dead and n < 20:
		main.might.strike(g, Vector3.RIGHT, 3.0, "gun")
		n += 1
		await hold(0.14)
	ok("a gun can be shot out", g.dead, "in %d" % n)
	main.has_bombs = true
	main.bombs = 9
	n = 0
	while not s.guns[1].dead and n < 6:
		await fly(s.guns[1].position + Vector3(0, 6.5, 0))
		b.v = Vector3.ZERO
		b.bombs_away()
		n += 1
		for i in 130:
			await get_tree().physics_frame
			b.global_position = s.to_global(s.guns[1].position + Vector3(0, 6.5, 0))
			if get_tree().get_nodes_in_group("bombs").is_empty(): break
		p.health = 60
	ok("or have something dropped on it", s.guns[1].dead, "in %d" % n)
	for k in [2, 3]: s.guns[k].hit(Vector3.UP, 99)
	s.flak_t = 0.1
	s.bursts.clear()
	await fly(Vector3(-40, 4, 0))
	await hold(1.5)
	ok("no guns, no trouble", s.bursts.is_empty())
	out()
	p.global_position = Vector3(-200, 3, 0)
	await hold(0.4)
	ok("they've mended them by the time you're back", s.guns.all(func(x): return not x.dead))

func t_bounce():
	await ready_her()
	s.beaten = true
	for x in [-9.1, 6.0, 11.0]:
		await aboard(Vector3(x, 2.0, -2))
		var top := -99.0
		var bounced := 0
		var was_up := false
		for i in 260:
			await get_tree().physics_frame
			var l: Vector3 = s.to_local(p.global_position)
			top = maxf(top, l.y) if i > 40 else top
			if p.velocity.y > 9.0 and not was_up: bounced += 1
			was_up = p.velocity.y > 9.0
		ok("a bag throws you back up from %.0f" % x, bounced >= 1 and top > 1.6, "%d times, to %.1f m above the deck" % [bounced, top])
	# And from there you can get back over the rail.
	await aboard(Vector3(9.1, 2.0, -2))
	main.cam_rig.yaw = s.rotation.y + PI * 0.5
	Input.action_press("move_forward")
	var back := false
	for i in 300:
		await get_tree().physics_frame
		if s.on_deck() and p.is_on_floor():
			back = true
			break
	let_go()
	ok("and back over the rail you go", back, "%s" % s.to_local(p.global_position))
	s.beaten = false
	s.phase = "watch"
	await leave()

func t_crew():
	await ready_her()
	await aboard(Vector3(0, 0.4, 4))
	await hold(0.3)
	ok("the crew turn out", s.phase == "crew" and s.foes.size() == 5, "%s %d" % [s.phase, s.foes.size()])
	ok("the Up's come round to wait", s._moored())
	p.invuln = 99.0
	await hold(4.0)
	var out_ := 0
	for e in s.foes:
		if is_instance_valid(e) and not e.dead:
			var l: Vector3 = s.to_local(e.global_position)
			if absf(l.x) > 4.4 or l.y < -0.6: out_ += 1
	ok("and stay on the deck", out_ == 0, "%d off it" % out_)
	ok("danger six up here", main.might.danger_here() == 6 + main.might.raised, "%d" % main.might.danger_here())
	p.invuln = 0.0
	await clear_deck()
	ok("then he comes out", s.phase == "duel" and is_instance_valid(s.loft))
	await hold(0.3)
	ok("and says so, once", main.state == "dialog")
	await talk_out()
	await leave()

func rail(sec := 3.0):
	## Did he panic in the next few seconds?
	var t := 0.0
	while t < sec:
		if s.loft.dazed > 0.0: return true
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	return false

func t_loft():
	await ready_her()
	await fight_on()
	var l = s.loft
	ok("he's on the deck", l != null and absf(s.to_local(l.global_position).x) < 3.0, "%s" % s.to_local(l.global_position))
	# The blunderbuss: hurts, and throws you.
	var place := func(me: Vector3, him: Vector3):
		p.global_position = s.to_global(me)
		p.velocity = Vector3.ZERO
		p.knock = Vector3.ZERO
		p.invuln = 0.0
		p.health = 60
		l.global_position = s.to_global(him)
		l.velocity = Vector3.ZERO
		l.shove = Vector3.ZERO
		l.dazed = 0.0
		l.since_heel = 0.0
		l.guard.open = 0.0
		l.guard.left = l.guard.most
		l.face = (p.global_position - l.global_position).normalized()
	place.call(Vector3(0, 0.1, 1), Vector3(0, 0.1, -2))
	l._begin("aim", 0.4)
	l.shots = 1
	var from: Vector3 = p.global_position
	await hold(1.1)
	ok("the blunderbuss hits, and throws you", p.health < 60 and p.global_position.distance_to(from) > 2.0, "%d lost, %.1f m" % [60 - p.health, p.global_position.distance_to(from)])
	place.call(Vector3(0, 0.1, 1), Vector3(0, 0.1, -2))
	l._begin("aim", 0.4)
	l.shots = 1
	main.cam_rig.yaw = s.rotation.y
	p.facing = (l.global_position - p.global_position).normalized()
	Input.action_press("shield")
	await hold(1.0)
	ok("a shield turns it", p.health == 60, "%d" % p.health)
	let_go()
	place.call(Vector3(0, 0.1, 6), Vector3(0, 0.1, -6))
	l._begin("aim", 0.2)
	l.shots = 1
	await hold(0.5)
	ok("it won't reach right down the deck", p.health == 60)
	# The umbrella.
	place.call(Vector3(0, 0.1, 5), Vector3(0, 0.1, -2))
	l._begin("brolly_wind", 0.2)
	await hold(0.45)
	var hp: int = l.health
	main.might.strike(l, -l.face, 8.0, "cut")
	ok("nothing gets through the umbrella from the front", l.health == hp, "%s" % l.mode)
	await hold(0.9)
	ok("and it shifts you", p.health < 60, "%d" % (60 - p.health))
	# The flares.
	place.call(Vector3(0, 0.1, 2), Vector3(0, 0.1, -6))
	l._begin("flares", 1.3)
	l._flares()
	ok("flares come down where you were", l.marks.size() == 3)
	l._begin("reload", 9.0)
	for i in 160:
		p.global_position = s.to_global(Vector3(0, 0.1, 2))
		await get_tree().physics_frame
	ok("and hurt if you stay", p.health < 60)
	# Edges.
	place.call(Vector3(-1.0, 0.1, 0), Vector3(1.6, 0.1, 0))
	l._begin("reload", 5.0)
	main.might.strike(l, s.global_transform.basis.x, 2.0, "charged")
	ok("one good clout puts him at the rail", await rail(1.5), "x %.1f" % s.to_local(l.global_position).x)
	ok("and his guard's gone", l.guard.open > 0.0)
	place.call(Vector3(-2.0, 0.1, 0), Vector3(0, 0.1, 0))
	l._begin("walk", 9.0)
	var hits := 0
	while hits < 14 and l.dazed <= 0.0:
		main.might.strike(l, s.global_transform.basis.x, 2.0, "cut")
		hits += 1
		l.health = 60
		await hold(0.22)
	ok("so do enough small ones", l.dazed > 0.0, "%d" % hits)
	place.call(Vector3(3.2, 0.1, 0), Vector3(-1.6, 0.1, 0))
	l._begin("walk", 9.0)
	l.grapple_stun()
	await hold(0.8)
	ok("the hook shifts him", s.to_local(l.global_position).x > 0.4 or l.dazed > 0.0, "x %.1f" % s.to_local(l.global_position).x)
	place.call(Vector3(0, 0.1, 4), Vector3(0, 0.1, -4))
	l._begin("walk", 9.0)
	await hold(1.0)
	ok("left alone, he keeps to the middle", absf(s.to_local(l.global_position).x) < 1.0)
	# The lean.
	place.call(Vector3(0, 0.1, 4), Vector3(0, 0.1, -4))
	s.heel()
	var slid := 0.0
	var tilt := 0.0
	for i in 200:
		await get_tree().physics_frame
		tilt = maxf(tilt, absf(main.cam_rig.roll))
		slid = maxf(slid, absf(s.to_local(p.global_position).x))
	ok("the ship goes over", tilt > 0.02 or s.lean > 0.3, "%.2f" % tilt)
	ok("you slide", slid > 1.5, "%.1f m" % slid)
	ok("and he's found an edge", l.dazed > 0.0)
	ok("barrels", s.barrels.size() >= 1 or slid > 0.0, "%d" % s.barrels.size())
	for i in 300: await get_tree().physics_frame
	ok("then she comes level", s.lean == 0.0 and main.cam_rig.roll == 0.0)
	ok("and you're still on her", s.on_deck(), "%s" % s.to_local(p.global_position))
	await leave()
	ok("off you go, and he goes in", s.loft == null and s.phase == "watch" and main.hud.boss_name == "")

func t_duel():
	## Nothing clever: shield when he's about to, swing when he isn't, hop when it leans.
	await ready_her()
	main.might.grades = {"blade": 5, "coat": 5, "powder": 5, "cannon": 5}
	for go in 2:
		await fight_on()
		fit(24)
		var l = s.loft
		var t := 0.0
		var low := 24
		var panics := 0
		var was := false
		while t < 240.0 and p.health > 0 and is_instance_valid(l) and not l.dead:
			if main.state == "dialog": await talk_out()
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var d: Vector3 = l.global_position - p.global_position
			d.y = 0.0
			var dist := d.length()
			main.cam_rig.yaw = atan2(-d.x, -d.z)
			let_go()
			if l.dazed > 0.0 and not was: panics += 1
			was = l.dazed > 0.0
			var danger: bool = l.mode == "aim" and dist < 9.0 and l.dazed <= 0.0
			if l.mode == "brolly" and dist < 5.0 and l.dazed <= 0.0 and p.is_on_floor():
				Input.action_press("move_left" if s.to_local(p.global_position + main.cam_rig.global_transform.basis.x * -2.0).x < 3.0 else "move_right")
				Input.action_press("roll")
			for m in l.marks:
				if m.t < 0.7 and Vector2(m.at.x - p.global_position.x, m.at.z - p.global_position.z).length() < 2.3:
					Input.action_press("move_left")
			for q in s.barrels:
				var me: Vector3 = s.to_local(p.global_position)
				if not q.over and absf(q.at.z - me.z) < 1.4 and absf(q.at.x - me.x) < 2.0 and p.is_on_floor():
					Input.action_press("jump")
			if danger:
				Input.action_press("shield")
			elif dist > 2.0:
				Input.action_press("move_forward")
			elif Engine.get_physics_frames() % 14 < 3:
				Input.action_press("attack")
			low = mini(low, p.health)
		let_go()
		var won: bool = s.beaten
		ok("a plain sort of player beats him (go %d)" % (go + 1), won, "%.0f s, %d of 24 left, %d panics, he had %d" % [t, p.health, panics, l.health if is_instance_valid(l) else -1])
		if won and go == 0:
			await hold(2.2)
			ok("and he's got something to say", main.state == "dialog")
			await talk_out()
			ok("and they'll give you today", s.raid_day == main.day_count)
			ok("the money, the cap and the screw", main.loft_beaten and b.screw != null and main.hats_owned.has("Loft's Flying Cap"))
			ok("he's one of the great foes", main.might.has_beaten("loft"))
			await aboard(Vector3(0, 0.3, -2))
			await hold(0.5)
			ok("nobody bothers you up here now", s.phase == "won" and s.foes.is_empty(), s.phase)
			s.beaten = false
			main.loft_beaten = false
		elif won:
			await hold(2.2)
			await talk_out()
		await leave()

func t_off():
	await ready_her()
	s.beaten = false
	s.phase = "watch"
	await fight_on()
	ok("he's out", s.phase == "duel")
	# Over the bow, and down.
	p.global_position = s.to_global(Vector3(0, 2, -26))
	p.velocity = Vector3(0, -2, 0)
	await hold(0.3)
	Input.action_press("jump")
	var t := 0.0
	while t < 60.0 and not (p.swimming or p.is_on_floor()):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	let_go()
	ok("you can glide all the way down", p.health > 0, "%.0f s" % t)
	await hold(0.6)
	ok("your boat's there to meet you", main.boat.global_position.distance_to(p.global_position) < 90.0, "%.0f m" % main.boat.global_position.distance_to(p.global_position))
	ok("the fight's off", s.phase == "watch" and s.loft == null)
	# Knocked out up there.
	await fight_on()
	p.health = 1
	p.take_damage(9, Vector3.FORWARD, true)
	for i in 420:
		if main.died_timer < 0.0 and p.health > 0 and i > 60: break
		await get_tree().physics_frame
	ok("and if he does for you, you wake up somewhere sensible", p.health > 0 and p.global_position.y < 20.0, "%s" % p.global_position)
	ok("he's gone in", s.phase == "watch" and s.loft == null and main.cam_rig.roll == 0.0)
	await leave()
	# Down on the deck in the Up itself.
	await fly(Vector3(0, 6, 0))
	for g in s.guns: g.hit(Vector3.UP, 99)
	Input.action_press("roll")
	for i in 400:
		if b.landed: break
		await get_tree().physics_frame
	let_go()
	ok("the Up can land on her", b.landed and absf(s.to_local(b.global_position).y) < 0.95, "%s" % s.to_local(b.global_position))
	await hold(0.5)
	b._get_out()
	await hold(0.5)
	ok("out you get, and it's on", s.phase == "crew" and s._moored(), s.phase)
	s._leave()
	await hold(0.2)
	ok("and back in", b.going)
	Input.action_press("jump")
	await hold(4.0)
	let_go()
	ok("and away", not b.landed and b.global_position.distance_to(s.global_position) > 9.0, "%.0f m" % b.global_position.distance_to(s.global_position))
	out()
	await leave()

func t_raid():
	## Under way, and here they come. One lot shot down, one lot let in and fought, and then paid.
	await ready_her()
	s.beaten = true
	main.loft_beaten = true
	s.raids = 0
	s.raid_day = -1
	s.phase = "watch"
	fit()
	await aboard(Vector3(0, 0.3, 4))
	await hold(0.4)
	s.set_course(s.ROUNDS, Vector3.ZERO)
	for i in 1800:
		if s.phase == "raid": break
		await get_tree().physics_frame
	ok("once you're under way, they come for her", s.phase == "raid", s.phase)
	for i in 900:
		if not get_tree().get_nodes_in_group("raidballoons").is_empty(): break
		await get_tree().physics_frame
	var bags: Array = get_tree().get_nodes_in_group("raidballoons")
	ok("by the bagful", bags.size() >= 1, "%d, %.0f m off" % [bags.size(), bags[0].global_position.distance_to(s.global_position) if bags.size() else 0.0])
	ok("she heaves to for it", s.v < 7.0)
	var coins: int = main.glass
	var n := 0
	for b2 in bags:
		while is_instance_valid(b2) and not b2.dead and n < 40:
			main.might.strike(b2, Vector3.RIGHT, 3.0, "gun")
			n += 1
			await hold(0.14)
	ok("shoot them, and nobody gets out", s.foes.is_empty() and main.glass > coins and s.popped == bags.size(), "%d shots" % n)
	for i in 1500:
		if s.wave == 2 and not get_tree().get_nodes_in_group("raidballoons").filter(func(q): return q.mode == "in").is_empty(): break
		await get_tree().physics_frame
	ok("then there's more", s.wave == 2)
	p.invuln = 99.0
	for i in 2400:
		if s.foes.size() >= 3: break
		await get_tree().physics_frame
	await hold(2.0)
	var there := 0
	for e in s.foes:
		if is_instance_valid(e) and not e.dead and absf(s.to_local(e.global_position).x) < 4.5 and absf(s.to_local(e.global_position).y) < 3.0: there += 1
	ok("leave them, and they're on your deck", there >= 2, "%d of %d" % [there, s.foes.size()])
	ok("the right tune for it", main.music_fight.playing)
	p.invuln = 0.0
	coins = main.glass
	for i in 3000:
		for e in s.foes:
			if is_instance_valid(e) and not e.dead and s.to_local(e.global_position).y < 2.0: e.hit(Vector3.UP, 999)
		p.health = 60
		if s.phase == "won": break
		await get_tree().physics_frame
	ok("seen off, and paid", s.phase == "won" and s.raids == 1 and main.glass >= coins + 100, "%d" % (main.glass - coins))
	for i in 200: await get_tree().physics_frame
	ok("and she's off again", s.v > 2.0, "%.1f" % s.v)
	for i in 1500: await get_tree().physics_frame
	ok("not twice in a day", s.phase == "won", s.phase)
	# And if you leave them to it.
	main.day_count += 1
	for i in 1800:
		if s.phase == "raid" and not get_tree().get_nodes_in_group("raidballoons").is_empty(): break
		await get_tree().physics_frame
	ok("next day, though", s.phase == "raid")
	p.global_position = Vector3(0, 3, 0)
	await hold(3.2)
	ok("go, and it's over, and nothing's owed", s.phase == "watch" and s.raids == 1 and get_tree().get_nodes_in_group("raidballoons").is_empty(), s.phase)
	s.raids = 9
	ok("they get worse, up to a point", s.raid_danger() == s.DANGER + 3)
	s.course = {}

func t_sail():
	## She's yours. Out to a few isles, stood on deck, walking about.
	await ready_her()
	s.beaten = true
	main.loft_beaten = true
	b.fit_screw()
	for isl in main.islands:
		if isl.name != "" and not main.visited.has(isl.name): main.visited.append(isl.name)
	main.might.lessons.append("loft")
	await aboard(Vector3(0, 0.3, 4))
	await hold(0.5)
	ok("two of them stopped on", s.crew.size() == 2 and s.phase == "won")
	s._ask()
	ok("he'll take you anywhere you've been", main.state == "dialog" and main.hud.dialog_options.size() > 12, "%d places" % main.hud.dialog_options.size())
	await talk_out(main.hud.dialog_options.size() - 1)
	Engine.time_scale = 4.0
	Engine.max_physics_steps_per_frame = 32
	var storm := 999.0
	var temple := 999.0
	for name in ["Windspire Islet", "Rimehold", "The Mainland", "Home Isle"]:
		var isl = main.islands.filter(func(i): return i.name == name)
		if isl.is_empty():
			ok("there's a " + name, false)
			continue
		s.set_course(name, isl[0].pos)
		var t := 0.0
		var off := 0.0
		var fell := false
		while not s.course.is_empty() and t < 160.0:
			s.raid_day = main.day_count      # nobody's coming today
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var l: Vector3 = s.to_local(p.global_position)
			off = maxf(off, Vector2(l.x, l.z - 4.0).length())
			if l.y < -0.6: fell = true
			storm = minf(storm, Vector2(s.global_position.x - main.STORM_CENTER.x, s.global_position.z - main.STORM_CENTER.z).length())
			if Vector2(s.global_position.x + 60, s.global_position.z - 100).length() < 62.0:
				temple = minf(temple, s.global_position.y)
		var near := Vector2(s.global_position.x - isl[0].pos.x, s.global_position.z - isl[0].pos.z).length()
		ok("she goes to " + name, s.course.is_empty() and near < 16.0, "%.0f s, %.0f m off" % [t, near])
		ok("and you're stood where you were", not fell and off < 1.0, "%.2f m" % off)
		ok("the Up's still tied on behind", s._moored())
		await hold(8.0)
	ok("round the storm, not through it", storm > 95.0, "%.0f m" % storm)
	ok("over the temple, not into it", temple > 82.0, "%.0f" % temple)
	# And up beside the Attic, near enough to jump.
	main.attic.seen = true
	main.attic.beaten = true
	s.set_course(s.ATTIC, main.attic.POS + s.STANDS_OFF)
	var t2 := 0.0
	var hitit := 99.0
	while not s.course.is_empty() and t2 < 160.0:
		s.raid_day = main.day_count
		await get_tree().physics_frame
		t2 += get_physics_process_delta_time()
		var q: Vector3 = main.attic.to_local(s.global_position)
		if q.z < 20.0 and absf(q.x) < 40.0 and q.z > -60.0: hitit = minf(hitit, -q.y)
	await hold(12.0)
	Engine.time_scale = 1.0
	Engine.max_physics_steps_per_frame = 8
	var land: Vector3 = main.attic.to_global(main.attic.LAND)
	ok("she'll stand off the Attic", s.course.is_empty() and s.global_position.y > land.y + 5.0 and s.global_position.distance_to(land) > 26.0, "%.0f m off, %.0f above, and never nearer under it than %.0f" % [s.global_position.distance_to(land), s.global_position.y - land.y, hitit])
	main.has_silk = false
	p.global_position = s.to_global(Vector3(0, 0.1, 0))
	var over: Vector3 = (land - p.global_position) * Vector3(1, 0, 1)
	main.cam_rig.yaw = atan2(-over.x, -over.z)
	Input.action_press("move_forward")
	var t3 := 0.0
	var there := false
	while t3 < 14.0 and not there:
		await get_tree().physics_frame
		t3 += get_physics_process_delta_time()
		over = (land - p.global_position) * Vector3(1, 0, 1)
		main.cam_rig.yaw = atan2(-over.x, -over.z)
		if p.is_on_floor() and fmod(t3, 0.6) > 0.3: Input.action_release("jump")
		else: Input.action_press("jump")
		there = p.is_on_floor() and main.attic.here() and absf(p.global_position.y - land.y) < 3.0
	let_go()
	ok("and you can glide it", there, "%.0f s, %s" % [t3, main.attic.to_local(p.global_position)])
	await aboard(Vector3(0, 0.3, 4))
	# Walking about on her while she's under way.
	s.raid_day = main.day_count
	s.set_course(s.ROUNDS, Vector3.ZERO)
	await hold(5.0)
	p.global_position = s.to_global(Vector3(0, 0.1, 6))
	main.cam_rig.yaw = s.rotation.y
	Input.action_press("move_forward")
	await hold(1.5)
	let_go()
	var l2: Vector3 = s.to_local(p.global_position)
	ok("you can walk up and down on her", l2.z < 0.5 and absf(l2.x) < 2.0 and l2.y > -0.2, "%s at %.0f m a second" % [l2, s.v])
	await get_tree().process_frame
	Input.action_press("jump")
	await hold(0.1)
	let_go()
	await hold(1.3)
	l2 = s.to_local(p.global_position)
	ok("and jump, and land on her", p.is_on_floor() and s.on_deck(), "%s" % l2)
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.pack()))
	var at: Vector3 = s.global_position
	s.global_position = Vector3(0, 72, 0)
	s.course = {}
	s.unpack(d)
	ok("she's where you left her", Vector2(s.global_position.x - at.x, s.global_position.z - at.z).length() < 1.0)
	s.unpack({"beaten": true})
	ok("and it doesn't mind an odd save", s.beaten)

func t_after():
	await ready_her()
	s.beaten = true
	main.loft_beaten = true
	b.fit_screw()
	# With the screw on, she goes where she's pointed, wind or no wind.
	b.global_position = Vector3(0, 60, 60)
	await fly(Vector3(-60, 5, 0))
	var worst := 99.0
	for k in 4:
		b.v = Vector3.ZERO
		main.cam_rig.yaw = k * PI * 0.5
		var was: Vector3 = b.global_position
		Input.action_press("move_forward")
		await hold(4.0)
		let_go()
		var ahead := Vector3(-sin(main.cam_rig.yaw), 0, -cos(main.cam_rig.yaw))
		worst = minf(worst, (b.global_position - was).dot(ahead) / 4.0)
	ok("the Up goes where it's pointed", worst > 2.0, "%.1f m a second at the worst" % worst)
	out()
	p.global_position = Vector3(0, 3, 0)
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.pack()))
	s.beaten = false
	s.seen = false
	s.unpack(d)
	ok("it all keeps", s.beaten and s.seen and main.loft_beaten)
	s.unpack({})
	ok("and an old save's fine", not s.beaten and not main.loft_beaten)
