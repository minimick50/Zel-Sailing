extends "res://scripts/trial.gd"
## The floor's on. Some of it's on more than the rest. Stand on the rest.

const STEP := 1.86
const LIVES := 3
const MOST := 24

var plates: Array = []         # {"i", "k", "at", "mat", "hot"}
var on := "rest"               # rest, warm, burn
var left := 1.0
var wave := 0
var full := 1.5
var scorched := 0
var sparks: Array = []


func set_up() -> void:
	for i in range(-4, 5):
		for k in range(-4, 5):
			var at := Vector3(i * STEP, 0.05, k * STEP)
			if Vector2(at.x, at.z).length() > 7.0:
				continue
			var n := prop("sw_plate", at, (posmod(i * 3 + k * 5, 4)) * PI / 2.0, 1.12, {0: Color(0.40, 0.36, 0.37), 5: Color(0.26, 0.20, 0.20)})
			n.visibility_range_end = 90.0
			var m := Toon.unshaded(Color(1.0, 0.36, 0.08, 0.0), true)
			var cover := Toon.add(self, Toon.box(Vector3(1.70, 0.02, 1.70)), Color.WHITE, at + Vector3(0, 0.13, 0))
			cover.material_override = m
			cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			plates.append({"i": i, "k": k, "at": at, "mat": m, "hot": false})


func from() -> Vector3:
	return global_position + Vector3(0, 0.25, 0)


func play(delta: float) -> void:
	left -= delta
	match on:
		"rest":
			if left <= 0.0:
				_choose()
				on = "warm"
				full = maxf(1.75 - wave * 0.045, 0.85)
				left = full
				main.play_sfx("tick")
		"warm":
			var u := 1.0 - left / full
			for p in plates:
				p.mat.albedo_color.a = (0.15 + 0.55 * u * u + 0.10 * sin(t * 22.0) * u) if p.hot else 0.0
			if left <= 0.0:
				_burn()
				on = "burn"
				left = 0.30
		"burn":
			for p in plates:
				p.mat.albedo_color = Color(1.0, 0.85, 0.45, maxf(left / 0.30, 0.0)) if p.hot else Color(1, 0.4, 0.1, 0.0)
			if left <= 0.0:
				for p in plates:
					p.hot = false
					p.mat.albedo_color = Color(1.0, 0.36, 0.08, 0.0)
				wave += 1
				score = wave
				on = "rest"
				left = maxf(0.55 - wave * 0.014, 0.2)
				over = over or wave >= MOST
	score = wave


func _choose() -> void:
	## Something you can see the point of, up to a point.
	var kind := g.randi() % (4 if wave < 5 else 7)
	var j := g.randi() % 3
	var safe := []
	if kind >= 5:
		# All of it but a few. They're there. Look.
		var deck := plates.duplicate()
		deck.shuffle()
		var near: Array = deck.filter(func(p): return flat(to_global(p.at)).length() < 5.0)
		safe = near.slice(0, 1) + deck.slice(0, maxi(5 - wave / 6, 2))
	for p in plates:
		var i: int = p.i
		var k: int = p.k
		match kind:
			0: p.hot = posmod(i + j, 2) == 0
			1: p.hot = posmod(k + j, 2) == 0
			2: p.hot = posmod(i + k + j, 2) == 0
			3: p.hot = maxi(absi(i), absi(k)) % 2 == j % 2
			4: p.hot = posmod(i + k + j, 3) != 0
			_: p.hot = not safe.has(p)


func _burn() -> void:
	main.play_sfx("boom")
	main.shake_camera(0.25)
	var p: CharacterBody3D = main.player
	var here := to_local(p.global_position)
	var n := 0
	for q_ in plates:
		if not q_.hot:
			continue
		if n % 3 == 0 and n < 24:
			main.spawn_burst(to_global(q_.at) + Vector3.UP * 0.3, Color(1.0, 0.56, 0.2), 4, 0.16)
		n += 1
		if absf(here.x - q_.at.x) < STEP * 0.5 and absf(here.z - q_.at.z) < STEP * 0.5 and here.y < 0.75:
			scorched += 1
			var in_ := flat(global_position)
			shove(in_ if in_.length() > 0.5 else Vector3.BACK, 4.0, 10.0)
			say(["OW", "HOT", "OUT"][mini(scorched, LIVES) - 1])
			main.spawn_burst(p.global_position, Color(1.0, 0.6, 0.2), 20, 0.2)
			if scorched >= LIVES:
				over = true


func line() -> String:
	return "Goes  %d      Scorched  %d of %d" % [wave, scorched, LIVES]
