import sys; sys.path.insert(0,'${S:-$HOME/bench}')
from ed import rep
rep('scripts/places.gd',[
('	var level := _land(p, mid)\n	var d := 0.0\n	while d < 15.0:\n','	var level := _land(p, mid)\n	for low in [0.9, 1.8, 9.0]:\n		if _stone_near(p, how, want, mid, level - low):\n			return\n	dropped.append([p.isl.name, "sw_stone", want.x, want.y, why])\n\n\nfunc _stone_near(p: Plot, how: Dictionary, want: Vector2, mid: Vector2, low: float) -> bool:\n	var d := 0.0\n	while d < 13.0:\n'),
('			if y < -8.0 or y < level - 0.9:\n','			if y < -8.0 or y < low:\n'),
('				p.mown.append([at + look * 1.6, 1.2])\n				return\n		d += 0.7\n	dropped.append([p.isl.name, "sw_stone", want.x, want.y, why])\n','				p.mown.append([at + look * 1.6, 1.2])\n				return true\n		d += 0.7\n	return false\n'),
])
rep('scripts/trials.gd',[
('"n": 8, "reach": 62.0, "low": true, "marks": [84.0, 62.0, 50.0]','"n": 7, "reach": 46.0, "low": true, "marks": [84.0, 60.0, 46.0]'),
('Eight knots want checking','Seven knots want checking'),('All eight before the kettle','All seven before the kettle'),
('"beast": "sheep", "n": 7, "low": true, "marks": [130.0, 86.0, 56.0]','"beast": "sheep", "n": 6, "low": true, "marks": [140.0, 95.0, 62.0]'),
('"Seven sheep, going in there.','"Six sheep, going in there.'),('"FIVE", "SIX"], "after": ["You','"FIVE"], "after": ["You'),('"Seven in a string','"Six in a string'),
('"marks": [8, 14, 20], "unit": "Fish"','"marks": [10, 17, 24], "unit": "Fish"'),
("If a bit goes under, another bit turns up. Fifty seconds.","If a bit goes under, another bit turns up. Falling in costs you six seconds and your dignity."),
('"You\'re the one that got away. From the ice. Downwards."','"You\'re the one that got away. Mostly downwards."'),
])
rep('scripts/trial_ice.gd',[('func line() -> String:','''func wet() -> void:
	## Out you come. It's six seconds before you can feel your feet.
	t += 6.0
	var can: Array = floes.filter(func(f): return f.down <= 0.0 and f.weight < 0.3)
	can.sort_custom(func(a, b): return a.at.length() < b.at.length())
	var f: Dictionary = can[0] if not can.is_empty() else floes[floes.size() / 2]
	f.down = 0.0
	f.weight = 0.0
	f.body.position.y = 0.0
	main.play_sfx("splash")
	main._teleport(to_global(f.at) + Vector3.UP * 0.1, main.cam_rig.yaw)
	say("BRRR")
	score = got
	over = t >= LONG


func line() -> String:''')])
rep('scripts/trial_beast.gd',[('if to_gate.length() < 4.5 and','if to_gate.length() < 6.5 and'),('* 0.35 + to_gate.normalized()','* 0.45 + to_gate.normalized()'),('limit_length(1.0) * 0.35','limit_length(1.0) * 0.5')])
