extends Node
## Plays Lanternmire through: wisps, lanterns, bounces, sporelings, Old Gulper,
## the tame wisp and a reload. Arg "pics" saves screenshots at full detail.
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var main
var ok := 0
var bad := 0
var pics := false
func check(name_: String, good: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if good else "FAIL", name_, note])
	if good: ok += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func pic(n: String):
	if not pics: return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "mt_" + n + ".png")
func stand(at: Vector3):
	main.player.global_position = at
	main.player.velocity = Vector3.ZERO
func close():
	var g := 0
	while main.state == "dialog" and g < 60:
		main.hud.dialog_chars = 9999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
func _ready():
	pics = OS.get_cmdline_user_args().has("pics")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	if not pics: get_viewport().scaling_3d_scale = 0.3
	await hold(1.0)
	var p = main.player
	var m = main.lanternmire
	var c: Vector3 = m.POS
	p.max_health = 40
	p.health = 40
	main.tod = 0.5
	stand(c + Vector3(13.8, 2.4, 0.2))
	main.cam_rig.yaw = -0.9
	await hold(1.2)
	check("on solid ground", p.is_on_floor(), str(p.global_position - c))
	if pics:
		var cam := Camera3D.new()
		cam.far = 1500
		main.add_child(cam)
		cam.make_current()
		main.hud.visible = false
		main.cam_rig.set_process(false)
		for q in [["a", Vector3(26, 10, 24), Vector3(0, 3, 0), 0.5], ["b", Vector3(13.5, 4.4, 3.5), Vector3(-2, 3.2, -3), 0.5], ["c", Vector3(9.4, 3.6, -4.6), Vector3(12.4, 2.7, -6.8), 0.5], ["d", Vector3(13, 5, 9), Vector3(-3, 3.5, -2), 0.95]]:
			main.tod = q[3]
			cam.global_position = c + q[1]
			cam.look_at(c + q[2])
			main.cam_rig.global_position = cam.global_position
			await hold(0.8)
			await pic("view_" + q[0])
		main.tod = 0.5
		cam.queue_free()
		main.cam_rig.cam.make_current()
		main.cam_rig.set_process(true)
		main.hud.visible = true
	m.talk()
	check("Morel talks", main.state == "dialog")
	await close()
	# Sporelings: wake, run, burst.
	var sp: Array = get_tree().get_nodes_in_group("sporelings")
	check("sporelings planted", sp.size() >= 6, str(sp.size()))
	var s0 = sp[0]
	stand(s0.global_position + Vector3(2.5, 0.4, 0))
	p.invuln = 0.0
	var h0: int = p.health
	await hold(0.9)
	await pic("spore")
	await hold(1.6)
	check("sporeling bursts on you", p.health < h0 and (not is_instance_valid(s0) or s0.dead), "%d -> %d" % [h0, p.health])
	for s in get_tree().get_nodes_in_group("sporelings"): s._die(false)
	# Bounce up to the stash.
	var pad: Dictionary = m.pads[1]
	stand(pad.at + Vector3(0, 0.6, 0))
	var top := 0.0
	for i in 90:
		await get_tree().physics_frame
		top = maxf(top, p.global_position.y)
	check("bounces high enough for the stash", top > 9.6, "%.1f" % top)
	stand(c + Vector3(-3.6, 10.0, 8.6))
	await hold(0.7)
	check("stash cap is solid", p.is_on_floor() and p.global_position.y > 8.0, "%.1f" % p.global_position.y)
	# Wisps: dazed by a hit, carried, lost when hurt, then home.
	var w = m.lamps["north"].wisp
	if m.carried: m.carried._escape()
	w.slip = 0.0
	stand(c + m.HAUNTS["north"] + Vector3(1.0, 0, 0))
	w.global_position = c + m.HAUNTS["north"] + Vector3(-1.5, 0, 0)
	w.hit(Vector3.FORWARD, 1)
	check("a hit dazes a wisp", w.mode == "dazed")
	w.global_position = p.global_position + Vector3(0.6, 1.0, 0)
	await hold(0.2)
	check("caught it", m.carried == w)
	await pic("carry")
	p.invuln = 0.0
	p.take_damage(1, Vector3.FORWARD)
	await hold(0.3)
	check("it bolts when you're hurt", m.carried == null and w.mode == "wild")
	for id in m.lamps:
		var v = null
		for k in m.lamps:
			if not m.lamps[k].lit and m.lamps[k].wisp.mode != "lamp": v = m.lamps[k].wisp
		v._catch()
		p.health = 40
		v.last_hp = 40
		stand(m.lamps[id].at + Vector3(1.6, -0.6, 0.6))
		await hold(0.25)
	check("four lanterns lit", main.mire_lamps.size() == 4 and m.carried == null, str(main.mire_lamps))
	await pic("lamp")
	# Old Gulper.
	p.health = 40
	stand(c + Vector3(0, 2.4, 6.6))
	main.cam_rig.yaw = 0.0
	await hold(0.4)
	check("Old Gulper rises", m.gulper != null)
	await hold(1.0)
	await pic("rise")
	var g = m.gulper
	var seen := {}
	var got := {}
	var choked := false
	for i in 1500:
		await get_tree().physics_frame
		if not is_instance_valid(g) or g.dead: break
		seen[g.mode] = true
		if g.mode == "choking": choked = true
		if not got.has(g.mode) and g.mode in ["inhale", "leap", "winded", "choking"] and (g.mode != "inhale" or g.timer < 2.0) and (g.mode != "leap" or g.leap_k > 0.4):
			got[g.mode] = true
			await pic(g.mode)
		if g.mode == "inhale" and not choked and i % 30 == 0 and get_tree().get_nodes_in_group("sporelings").size() > 0:
			pass
		var away: Vector3 = p.global_position - g.global_position
		away.y = 0.0
		if away.length() < 5.0 or away.length() > 12.0: stand(g.home + Vector3(sin(i * 0.004) * 8.5, 0.4, cos(i * 0.004) * 8.5))
		if p.health < 15: p.health = 40
		if seen.has("inhale") and seen.has("winded") and choked: break
	check("breathes in, flops, chokes", seen.has("inhale") and seen.has("winded") and choked, str(seen.keys()))
	if is_instance_valid(g):
		g.mode = "winded"; g.timer = 3.0; g.hurt = 0.0; g.health = 2
		g.hit(Vector3.FORWARD, 3)
	await hold(3.2)
	check("beaten, wisp joins you", main.gulper_beaten and m.pal != null and main.state == "dialog")
	await close()
	stand(c + Vector3(-10.0, 2.4, -7.0))
	await hold(0.5)
	m.pal.global_position = p.global_position + Vector3.UP * 2.0
	m.pal.seek_t = 0.0
	await hold(1.0)
	check("wisp points at a chest", m.pal.lead_t > 0.0 and m.pal.lead.length() > 0.5, str(m.pal.lead))
	await pic("pal")
	main.save_game()
	main.queue_free()
	await hold(0.3)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await hold(0.5)
	check("save keeps it all", main.gulper_beaten and main.mire_lamps.size() == 4 and main.lanternmire.pal != null)
	print("[done] ok=%d fail=%d" % [ok, bad])
	get_tree().quit(1 if bad > 0 else 0)
