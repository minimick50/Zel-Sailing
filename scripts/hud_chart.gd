extends Control
## The sea chart: isles you know are inked in, the rest are only pencilled.

const Kit = preload("res://scripts/hud_kit.gd")
const Land = preload("res://scripts/land.gd")
const Lore = preload("res://scripts/isle_lore.gd")
const Keys = preload("res://scripts/key_names.gd")
const ROSE = preload("res://art/hud/rose.png")
const WORLD := 820.0
const NORTH := -0.015          # how much more of it is above the middle than below
const PAGE := Vector2(860, 650)
const SEA := Rect2(38, 40, 572, 572)
const BLUE := Color(0.25, 0.42, 0.52)
const RED := Color(0.66, 0.16, 0.12)

var main: Node
var fresh := {}
var _coasts := {}
var _names: Array = []         # the isles, waiting for somewhere to be written
var _words: Array = []         # and everything else
var _spots: Array = []         # little pictures, that it'd be a shame to write over
var _legend: Array = []
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func refresh(delta: float, open: bool) -> void:
	visible = open
	if not open:
		return
	_t += delta
	for k in fresh.keys():
		fresh[k] -= delta
		if fresh[k] <= 0.0:
			fresh.erase(k)
	queue_redraw()


func to_sheet(p: Vector3) -> Vector2:
	return SEA.position + Vector2((p.x / WORLD + 0.5) * SEA.size.x, (p.z / WORLD + 0.5 + NORTH) * SEA.size.y)


func _coast(isl: Dictionary, r: float) -> Array:
	## Outlines on the sheet, round (0, 0). The real coast if it's land; a wobbly ring if it isn't.
	var key := "%s%d%d" % [isl.name, int(isl.pos.x), int(isl.pos.z)]
	if _coasts.has(key):
		return _coasts[key]
	var out: Array = []
	var land: Dictionary = isl.get("land", {})
	if land.is_empty():
		var ring := PackedVector2Array()
		var seed_n := float(absi(key.hash()) % 1000)
		for i in 40:
			var a := i * TAU / 40.0
			var k := 1.0 + 0.10 * sin(a * 3.0 + seed_n) + 0.07 * sin(a * 5.0 + seed_n * 1.7) + 0.035 * sin(a * 11.0 + seed_n * 0.3)
			ring.append(Vector2(cos(a), sin(a)) * k * r)
		out.append(ring)
	else:
		for ring in Land.coasts(land):
			var on := PackedVector2Array()
			for p in ring:
				on.append(p * SEA.size.x / WORLD * 1.08)
			# A sea stack's a dot at this size.
			if absf(_area(on)) > 1.5:
				out.append(on)
	_coasts[key] = out
	return out


static func _area(p: PackedVector2Array) -> float:
	var sum := 0.0
	for i in p.size():
		sum += p[i].cross(p[(i + 1) % p.size()])
	return sum * 0.5


func _grown(isl: Dictionary, coast: Array, by: float) -> Array:
	## The same outlines, swelled or shrunk by so many dots.
	var key := "%s%d%d|%.1f" % [isl.name, int(isl.pos.x), int(isl.pos.z), by]
	if not _coasts.has(key):
		var out: Array = []
		for ring in coast:
			for q in Geometry2D.offset_polygon(ring, by, Geometry2D.JOIN_ROUND):
				if q.size() > 2 and absf(_area(q)) > 3.0:
					out.append(q)
		_coasts[key] = out
	return _coasts[key]


func _moved(pts: PackedVector2Array, at: Vector2, k := 1.0, close := true) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(at + p * k)
	if close:
		out.append(out[0])
	return out


func _note(s: String, at: Vector2, col := Kit.SEPIA, size := 14, font: Font = Kit.BODY) -> void:
	## What something's called, about there: a couple of dozen under the middle of it. It gets written when everything's been
	## drawn, and moves over if there's something written there already.
	_words.append({"say": s, "at": at, "ink": col, "size": size, "font": font})


func _write(s: String, at: Vector2, col: Color, size: int, font: Font) -> void:
	draw_string_outline(font, at - Vector2(80, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 160, size, 5, Color(0.93, 0.86, 0.70, 0.85 * col.a))
	draw_string(font, at - Vector2(80, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 160, size, col)


func _mark(piece: String, p: Vector3, meaning: String, zoom := 1.0, tint := Color.WHITE) -> Vector2:
	var at := to_sheet(p)
	Kit.icon(self, piece, at, zoom, tint)
	_spots.append(Rect2(at - Vector2(11, 11) * zoom, Vector2(22, 22) * zoom))
	if meaning != "":
		var known := false
		for l in _legend:
			known = known or l[1] == meaning
		if not known:
			_legend.append([piece, meaning, zoom, tint])
	return at


func _pail(b: Vector2) -> void:
	var tin := PackedVector2Array([b + Vector2(-6.5, -5), b + Vector2(6.5, -5), b + Vector2(4.8, 6), b + Vector2(-4.8, 6)])
	draw_colored_polygon(tin, Color(0.36, 0.62, 0.68))
	tin.append(tin[0])
	draw_polyline(tin, Kit.SEPIA, 1.3, true)
	draw_arc(b + Vector2(0, -5), 6.5, PI, TAU, 12, Kit.SEPIA, 1.3, true)


func _known(n: String) -> bool:
	return Lore.KNOWN.has(n) or main.visited.has(n) or main.rumours.has(n)


func _draw() -> void:
	_legend.clear()
	draw_rect(Rect2(-position, get_parent_control().size), Color(0.03, 0.03, 0.05, 0.55))
	draw_texture_rect(Kit.parchment, Rect2(Vector2.ZERO, PAGE), false)
	_draw_grid()
	_names.clear()
	_words.clear()
	_spots.clear()
	for isl in main.islands:
		_draw_isle(isl)
	_draw_perils()
	_draw_marks()
	_draw_errands()
	_draw_us()
	_place_names()
	_draw_margin()


func _draw_grid() -> void:
	var mid := SEA.get_center()
	var faint := Color(0.36, 0.24, 0.13, 0.17)
	for i in 16:
		var a := i * TAU / 16.0
		var d := Vector2(sin(a), -cos(a))
		var far := minf(SEA.size.x * 0.5 / maxf(absf(d.x), 0.001), SEA.size.y * 0.5 / maxf(absf(d.y), 0.001))
		draw_line(mid, mid + d * far, faint, 1.0, true)
	for i in range(1, 4):
		var f := i / 4.0
		draw_line(SEA.position + Vector2(f * SEA.size.x, 0), SEA.position + Vector2(f * SEA.size.x, SEA.size.y), faint, 1.0)
		draw_line(SEA.position + Vector2(0, f * SEA.size.y), SEA.position + Vector2(SEA.size.x, f * SEA.size.y), faint, 1.0)
	draw_rect(SEA, Kit.SEPIA, false, 1.6)
	draw_rect(SEA.grow(5), Kit.SEPIA, false, 0.9)
	for i in 32:
		if i % 2 == 0:
			var u := SEA.size.x / 32.0
			for r in [Rect2(SEA.position + Vector2(i * u, -5), Vector2(u, 5)), Rect2(SEA.position + Vector2(i * u, SEA.size.y), Vector2(u, 5)),
					Rect2(SEA.position + Vector2(-5, i * u), Vector2(5, u)), Rect2(SEA.position + Vector2(SEA.size.x, i * u), Vector2(5, u))]:
				draw_rect(r, Color(Kit.SEPIA, 0.75))
	Kit.icon(self, "c_ship", SEA.position + Vector2(86, 62), 0.95, Color(1, 1, 1, 0.75))


func _draw_isle(isl: Dictionary) -> void:
	var n: String = isl.name
	var c := to_sheet(isl.pos)
	var r: float = isl.r * SEA.size.x / WORLD * 1.18
	var coast := _coast(isl, r)
	if n == "":
		for ring in coast:
			draw_colored_polygon(_moved(ring, c, 1.0, false), Color(0.86, 0.78, 0.58))
			draw_polyline(_moved(ring, c), Color(Kit.SEPIA, 0.6), 1.0, true)
		return
	if not _known(n):
		# Something's there. Nobody's said what shape it is.
		var guess := PackedVector2Array()
		for i in 41:
			var a := i * TAU / 40.0
			guess.append(c + Vector2(cos(a), sin(a)) * r * (1.05 + 0.10 * sin(a * 3.0 + c.x) + 0.06 * sin(a * 5.0 + c.y)))
		for i in range(0, guess.size() - 1, 2):
			draw_line(guess[i], guess[i + 1], Color(Kit.SEPIA, 0.34), 1.2, true)
		Kit.text(self, c + Vector2(-20, 7), "?", 21, Color(Kit.SEPIA, 0.42), HORIZONTAL_ALIGNMENT_CENTER, 40, Kit.TITLE)
		return
	var low := r
	var high := -r
	for ring in coast:
		for p in ring:
			low = maxf(low, p.y)
			high = minf(high, p.y)
	var wide := r
	for ring in coast:
		for p in ring:
			wide = maxf(wide, absf(p.x))
	if fresh.has(n):
		var beat := fmod(_t * 0.9, 1.0)
		draw_arc(c, r + 4.0 + beat * 22.0, 0.0, TAU, 40, Color(RED, 1.0 - beat), 3.0, true)
	if main.visited.has(n):
		for k in 2:
			for ring in _grown(isl, coast, 2.6 + k * 2.6):
				draw_polyline(_moved(ring, c), Color(BLUE, 0.42 - k * 0.17), 1.1, true)
		var tint: Color = Color(0.93, 0.96, 1.0) if n in ["Rimehold", "Wolf Skerry", "The Calving"] else (Color(0.44, 0.46, 0.64) if n == "Lanternmire" else Color(0.74, 0.54, 0.36) if n == "Driftmarket" else (isl.get("tint", Color(0.5, 0.72, 0.35)) as Color).lightened(0.10))
		for ring in coast:
			draw_colored_polygon(_moved(ring, c, 1.0, false), (isl.get("shore", Color(0.97, 0.9, 0.65)) as Color).lerp(Color(0.98, 0.92, 0.72), 0.35))
		for ring in _grown(isl, coast, -2.6):
			draw_colored_polygon(_moved(ring, c, 1.0, false), tint)
			draw_polyline(_moved(ring, c), Color(Kit.SEPIA, 0.35), 0.9, true)
		_hachures(isl, c)
		for ring in coast:
			draw_polyline(_moved(ring, c), Kit.SEPIA, 1.6, true)
		_names.append({"say": n, "at": c, "low": low, "high": high, "wide": wide, "ink": Kit.SEPIA, "size": 15, "font": Kit.BODY})
	else:
		for ring in coast:
			draw_colored_polygon(_moved(ring, c, 1.0, false), Color(0.97, 0.91, 0.75, 0.75))
			draw_polyline(_moved(ring, c), Color(Kit.SEPIA, 0.8), 1.3, true)
		_names.append({"say": n, "at": c, "low": low, "high": high, "wide": wide, "ink": Color(Kit.SEPIA, 0.72), "size": 14, "font": Kit.PLAIN})


func _place_names() -> void:
	## Each isle's name goes under it, or over it, or beside it: wherever it can be read.
	var taken: Array = []
	for wp in get_tree().get_nodes_in_group("whirlpools"):
		taken.append(Rect2(to_sheet(wp.global_position) + Vector2(-13, -13), Vector2(26, 26)))
	var isles: Array = _names.map(func(q): return Rect2(q.at + Vector2(-q.wide, q.high), Vector2(q.wide * 2.0, q.low - q.high)))
	for i in _names.size():
		var q: Dictionary = _names[i]
		var w: float = Kit.width(q.say, q.size, q.font) + 8.0
		var beside: float = q.wide + w * 0.5 + 3.0
		var mid: float = (q.low + q.high) * 0.5 + 5.0
		var best := Vector2.ZERO
		var least := INF
		var k := 0
		for off in [Vector2(0, q.low + 13.0), Vector2(0, q.high - 5.0), Vector2(beside, mid), Vector2(-beside, mid), Vector2(w * 0.35, q.low + 13.0), Vector2(-w * 0.35, q.low + 13.0), Vector2(w * 0.35, q.high - 5.0), Vector2(-w * 0.35, q.high - 5.0), Vector2(0, q.low + 27.0)]:
			var at: Vector2 = q.at + off
			var box := Rect2(at.x - w * 0.5, at.y - 12.0, w, 16.0)
			var cost := k * 5.0
			for t in taken:
				cost += box.intersection(t).get_area() * 2.0
			for t in _spots:
				cost += box.intersection(t).get_area() * 0.8
			for j in isles.size():
				if j != i:
					cost += box.intersection(isles[j]).get_area() * 0.45
			if not SEA.encloses(box):
				cost += 900.0
			k += 1
			if cost < least:
				least = cost
				best = at
		taken.append(Rect2(best.x - w * 0.5, best.y - 12.0, w, 16.0))
		_write(q.say, best, q.ink, q.size, q.font)
	for q in _words:
		var w: float = Kit.width(q.say, q.size, q.font) + 8.0
		var best: Vector2 = q.at
		var least := INF
		var k := 0
		for off in [Vector2.ZERO, Vector2(0, -44), Vector2(w * 0.5 + 12.0, -19), Vector2(-w * 0.5 - 12.0, -19), Vector2(w * 0.35, 0), Vector2(-w * 0.35, 0), Vector2(w * 0.35, -44), Vector2(-w * 0.35, -44), Vector2(0, 13)]:
			var at: Vector2 = q.at + off
			var box := Rect2(at.x - w * 0.5, at.y - 12.0, w, 16.0)
			var cost := k * 6.0
			for t in taken:
				cost += box.intersection(t).get_area() * 2.0
			for t in _spots:
				cost += box.intersection(t).get_area() * 0.8
			for t in isles:
				cost += box.intersection(t).get_area() * 0.1
			if not SEA.encloses(box):
				cost += 900.0
			k += 1
			if cost < least:
				least = cost
				best = at
		taken.append(Rect2(best.x - w * 0.5, best.y - 12.0, w, 16.0))
		_write(q.say, best, q.ink, q.size, q.font)


func _hachures(isl: Dictionary, c: Vector2) -> void:
	## Little pen strokes down the steep sides, the way hills used to be drawn.
	var land: Dictionary = isl.get("land", {})
	if land.is_empty():
		return
	var key := "%s%d|h" % [isl.name, int(isl.pos.x)]
	if not _coasts.has(key):
		var lines := PackedVector2Array()
		var g: Array = land.grid
		var s := SEA.size.x / WORLD * 1.08
		for k in range(2, int(g[3]) - 2, 4):
			for i in range(2, int(g[2]) - 2, 4):
				var x: float = float(g[0]) + i + (2.0 if (k / 4) % 2 == 0 else 0.0)
				var z: float = float(g[1]) + k
				if Land.y_at(land, x, z) < 2.6:
					continue
				var slope := Vector2(Land.y_at(land, x + 1.5, z) - Land.y_at(land, x - 1.5, z), Land.y_at(land, x, z + 1.5) - Land.y_at(land, x, z - 1.5)) / 3.0
				if slope.length() < 0.35:
					continue
				var at := Vector2(x, z) * s
				lines.append(at)
				lines.append(at - slope.normalized() * minf(1.6 + slope.length() * 1.4, 4.0))
		_coasts[key] = lines
	var pts: PackedVector2Array = _coasts[key]
	for i in pts.size() / 2:
		draw_line(c + pts[i * 2], c + pts[i * 2 + 1], Color(Kit.SEPIA, 0.5), 1.0, true)


func _draw_perils() -> void:
	for wp in get_tree().get_nodes_in_group("whirlpools"):
		var c := to_sheet(wp.global_position)
		Kit.icon(self, "c_whirl", c, 1.0, Color.WHITE, _t * 1.4)
		_note("Whirlpool", c + Vector2(0, 26), Color(BLUE, 0.9), 12)
	var lair: Vector3 = main.TidecoilScript.LAIR
	if main.tide_slain or main.rumours.has(Lore.COIL):
		var cw := to_sheet(lair)
		var r: float = main.TidecoilScript.LAIR_R * SEA.size.x / WORLD
		for i in 24:
			draw_arc(cw, r, i * TAU / 24.0, (i + 0.55) * TAU / 24.0, 4, Color(Kit.SEPIA, 0.55), 1.4, true)
		if not main.tide_slain:
			Kit.icon(self, "c_serpent", cw + Vector2(0, -6), 1.0)
		_note(Lore.COIL, cw + Vector2(0, 20), RED if not main.tide_slain else Kit.SEPIA, 14)
	if main.many_beaten or main.rumours.has(Lore.DARK):
		var dk := to_sheet(main.KrakenScript.LAIR)
		var dr: float = main.KrakenScript.LAIR_R * SEA.size.x / WORLD
		for i in 24:
			draw_arc(dk, dr, i * TAU / 24.0, (i + 0.55) * TAU / 24.0, 4, Color(Kit.SEPIA, 0.55), 1.4, true)
		if not main.many_beaten:
			Kit.icon(self, "c_serpent", dk + Vector2(0, -6), 1.0)
		_note(Lore.DARK, dk + Vector2(0, 20), RED if not main.many_beaten else Kit.SEPIA, 14)
	if main.storm_clouds.size() > 0:
		var sc := to_sheet(main.STORM_CENTER)
		Kit.icon(self, "c_foe", sc + Vector2(0, -28), 0.9 + 0.06 * sin(_t * 5.0))
	if is_instance_valid(main.squall):
		var qc := to_sheet(main.squall.global_position)
		var qr: float = main.squall.radius * SEA.size.x / WORLD
		for k in 5:
			var ang := k * TAU / 5.0 + _t * 0.4
			draw_circle(qc + Vector2(cos(ang), sin(ang)) * qr * 0.45, qr * 0.5, Color(0.25, 0.27, 0.32, 0.30))
		_note("Squall", qc + Vector2(0, 5), Color(0.15, 0.16, 0.22))


func _draw_marks() -> void:
	for sv in get_tree().get_nodes_in_group("salvage"):
		if main.treasure_chart or main.rumours.has("wreck:" + str(sv.salvage_id)):
			_mark("c_wreck", sv.global_position, "Sunken treasure")
	if main.washing_known:
		for ft in get_tree().get_nodes_in_group("washing"):
			if absf(ft.global_position.x) < 400.0:
				var c := to_sheet(ft.global_position)
				draw_line(c + Vector2(-3, 5), c + Vector2(3, -5), Color(0.98, 0.98, 1.0), 4.0, true)
				draw_line(c + Vector2(-4, 6), c + Vector2(3, -5), Color(0.25, 0.4, 0.6), 1.2, true)
	if main.letters_known:
		for bt in get_tree().get_nodes_in_group("bottles"):
			_mark("letter", bt.global_position, "Pell's letters", 0.62)
	if main.treasure_chart:
		for ch in get_tree().get_nodes_in_group("chests"):
			if ch.opened or not ch.is_inside_tree():
				continue
			var cp: Vector3 = ch.global_position
			if absf(cp.x) < 400.0 and absf(cp.z) < 400.0 and cp.y < 100.0:
				_mark("c_cross", cp, "Unopened chest", 0.72)
	if main.trials.met:
		# A ring for each stone you know of, in the colour of what you've had off it.
		for q in main.trials.LIST:
			if main.trials.stones.has(q.id) and _known(q.isle):
				var c := to_sheet(main.trials.stones[q.id].at)
				var m := int(main.trials.best.get(q.id, 0))
				draw_circle(c, 5.4, Color(0.22, 0.16, 0.10, 0.9))
				draw_circle(c, 4.0, main.trials.TINTS[m] if m > 0 else Color(0.93, 0.87, 0.72))
				draw_circle(c, 1.5, Color(0.22, 0.16, 0.10, 0.9))
				if not _legend.any(func(l): return l[1] == "Trial stones"):
					_legend.append(["trial", "Trial stones", 1.0, Color.WHITE])
	for fs in get_tree().get_nodes_in_group("fallen_stars"):
		_mark("quest", fs.global_position, "Fallen star", 0.62 + 0.06 * sin(_t * 8.0))


func _draw_errands() -> void:
	main.lease.draw_on_chart(self, to_sheet, Kit.BODY)
	main.works.draw_on_chart(self, to_sheet, Kit.BODY)
	main.towage.draw_on_chart(self, to_sheet, Kit.BODY)
	main.managers.draw_on_chart(self, to_sheet, Kit.BODY)
	if is_instance_valid(main.phantom) and not main.phantom.dead:
		_note("Phantom Ship", _mark("c_foe", main.phantom.global_position, "", 0.8, Color(0.55, 1.6, 1.1)) + Vector2(0, 24), Color(0.1, 0.35, 0.25))
	if is_instance_valid(main.flagship) and not main.flagship_beaten:
		_note("Crimson Maw", _mark("c_foe", main.flagship.global_position, "") + Vector2(0, 26), RED)
	if main.wanted_active != "":
		var wi: Dictionary = main.wanted_info(main.wanted_active)
		if not wi.is_empty():
			_note(str(wi.ship), _mark("c_foe", wi.lair, "") + Vector2(0, 26), RED)
	if main.hunts.active != "":
		_note(main.hunts.info(main.hunts.active).name, _mark("c_hunt", main.hunts.target()[0], "Your hunt") + Vector2(0, 26), RED)
	if main.visited.has("Clinker's Rock") or main.rumours.has("Clinker's Rock"):
		_mark("c_anvil", main.smithy.POS + Vector3(16, 0, -16), "Ma Clinker's forge", 0.8)
	for id in main.camps.sites:
		# A tent. Red's theirs.
		var s: Dictionary = main.camps.sites[id]
		if main.visited.has(s.isl.name):
			var c := to_sheet(s.at)
			var ours: bool = main.camps.mine.has(id)
			var ink2 := Color(0.24, 0.15, 0.09)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 5), c + Vector2(0, -7), c + Vector2(7, 5)]), Color(0.24, 0.48, 0.55) if ours else Color(0.76, 0.22, 0.18))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-2, 5), c + Vector2(0, -1), c + Vector2(2, 5)]), ink2)
			draw_polyline(PackedVector2Array([c + Vector2(-7, 5), c + Vector2(0, -7), c + Vector2(7, 5), c + Vector2(-7, 5)]), ink2, 1.3, true)
	if main.regatta.seen:
		# A flag on a stick, chequered.
		var f := to_sheet(main.regatta.POS)
		draw_line(f + Vector2(-6, 9), f + Vector2(-6, -10), Color(0.24, 0.15, 0.09), 2.0, true)
		for i in 4:
			for k in 3:
				draw_rect(Rect2(f + Vector2(-5 + i * 4, -10 + k * 4), Vector2(4, 4)), Color(0.14, 0.12, 0.14) if (i + k) % 2 else Color(0.97, 0.95, 0.90))
		draw_rect(Rect2(f + Vector2(-5, -10), Vector2(16, 12)), Color(0.24, 0.15, 0.09), false, 1.0)
		_spots.append(Rect2(f + Vector2(-7, -11), Vector2(20, 21)))
		_note("The Regatta", f + Vector2(0, 21), Kit.SEPIA)
	if main.bell.seen:
		var g := to_sheet(main.bell.POS)
		var ink := Color(0.24, 0.15, 0.09)
		var bl := PackedVector2Array([g + Vector2(-2.5, -9), g + Vector2(2.5, -9), g + Vector2(5, -4), g + Vector2(5.5, 2), g + Vector2(8.5, 6), g + Vector2(-8.5, 6), g + Vector2(-5.5, 2), g + Vector2(-5, -4)])
		draw_colored_polygon(bl, Color(0.80, 0.58, 0.26))
		bl.append(bl[0])
		draw_polyline(bl, ink, 1.3, true)
		draw_circle(g + Vector2(0, 8), 2.2, ink)
		draw_arc(g + Vector2(0, -11), 2.4, 0.0, TAU, 12, ink, 1.3, true)
		_spots.append(Rect2(g - Vector2(9, 12), Vector2(18, 23)))
		_note("Grudge Bell", g + Vector2(0, 21), Kit.SEPIA, 13)
	if main.reef.bucket > 0:
		for i in 3:
			_pail(to_sheet(main.reef.floats[i][1]))
		_legend.append(["bucket", "Somewhere to dive", 1.0, Color.WHITE])
	if main.attic.seen:
		_note("The Attic", _mark("c_foe" if not main.attic.beaten else "quest", main.attic.POS, "", 0.7) + Vector2(0, 24), RED if not main.attic.beaten else Kit.SEPIA, 13)
	if main.airship.built and main.airship.seen:
		_note("The Overhang", _mark("c_foe" if not main.airship.beaten else "c_boat", main.airship.global_position, "", 0.8) + Vector2(0, 26), RED if not main.airship.beaten else Kit.SEPIA, 13)
	if main.bell.called != "" and main.bell.called != "phantom" and main.bell.where() != null:
		_note(main.bell.info(main.bell.called).name, _mark("c_foe", main.bell.where(), "Waiting for you") + Vector2(0, 26), RED)
	if main.homestead.has("cottage"):
		var q := to_sheet(main.homestead.POS)
		draw_colored_polygon(PackedVector2Array([q + Vector2(-8, -3), q + Vector2(0, -11), q + Vector2(8, -3)]), Color(0.58, 0.20, 0.15))
		draw_rect(Rect2(q + Vector2(-6, -3), Vector2(12, 9)), Color(0.93, 0.86, 0.70))
		draw_rect(Rect2(q + Vector2(-1.5, 0), Vector2(4, 6)), Color(0.35, 0.22, 0.14))
		draw_polyline(PackedVector2Array([q + Vector2(-6, -3), q + Vector2(-6, 6), q + Vector2(6, 6), q + Vector2(6, -3)]), Color(0.24, 0.15, 0.09), 1.2, true)
		draw_polyline(PackedVector2Array([q + Vector2(-8, -3), q + Vector2(0, -11), q + Vector2(8, -3), q + Vector2(-8, -3)]), Color(0.24, 0.15, 0.09), 1.2, true)
	if main.caches and main.caches.active():
		_note("Cache", _mark("c_cross", main.caches.dig_pos(), "") + Vector2(0, -13), RED)
	if main.castaways and is_instance_valid(main.castaways.raft):
		_note("Adrift", _mark("quest", main.castaways.raft.global_position, "", 0.8) + Vector2(0, -14), RED)
	var ring: Variant = null
	var say := "Where to next"
	if main.castaways and main.castaways.active():
		ring = main.castaways.target_pos()
		say = "Take them here"
	elif main.cargo and main.cargo.active():
		ring = main.cargo.target_pos()
		say = "Deliver here"
	else:
		ring = get_parent().get_parent().goal_point()
	if ring != null:
		var c := to_sheet(ring)
		if SEA.has_point(c):
			var rr := 17.0 + sin(_t * 5.0) * 2.0
			draw_arc(c, rr, 0.0, TAU, 40, Color(0.98, 0.92, 0.72), 5.0, true)
			draw_arc(c, rr, 0.0, TAU, 40, Color(0.82, 0.50, 0.10), 2.8, true)
			_legend.push_front(["ring", say, 1.0, Color.WHITE])


func _draw_us() -> void:
	var aboard: bool = main.player.in_boat
	var b := to_sheet(main.boat.global_position)
	if aboard:
		var f: Vector3 = main.boat.forward()
		Kit.icon(self, "boat_top", b, 0.62, Color.WHITE, atan2(f.x, -f.z))
	else:
		_mark("c_boat", main.boat.global_position, "Your boat", 0.78)
		var fp: Vector3 = main.player.facing
		Kit.icon(self, "you", to_sheet(main.player.global_position).clamp(SEA.position, SEA.end), 0.78, Color(1.0, 0.55, 0.45), atan2(fp.x, -fp.z))


func _draw_margin() -> void:
	var x := 636.0
	Kit.text(self, Vector2(x, 82), "Sea Chart", 46, Color(0.50, 0.14, 0.10), HORIZONTAL_ALIGNMENT_CENTER, 186, Kit.TITLE)
	var seen := 0
	for n in main.CHART_ISLES:
		seen += 1 if main.visited.has(n) else 0
	Kit.text(self, Vector2(x, 106), "%d of %d isles charted" % [seen, main.CHART_ISLES.size()], 16, Kit.SEPIA, HORIZONTAL_ALIGNMENT_CENTER, 186)
	var rc := Vector2(x + 93, 206)
	draw_texture_rect(ROSE, Rect2(rc - Vector2(85, 85), Vector2(170, 170)), false)
	var w: Vector3 = main.wind_dir
	var wa := atan2(w.x, -w.z)
	Kit.icon(self, "windarrow", rc + Vector2(-sin(wa), cos(wa)) * (66.0 - 3.0 * sin(_t * 3.0)), 0.92, Color(0.72, 0.86, 0.95), wa + PI)
	Kit.text(self, Vector2(x, 316), "Wind from the " + compass_word(-w), 15, Kit.SEPIA, HORIZONTAL_ALIGNMENT_CENTER, 186)
	draw_line(Vector2(x + 16, 332), Vector2(x + 170, 332), Color(Kit.SEPIA, 0.4), 1.0)
	var y := 356.0
	for l in _legend:
		if y > 560.0:
			break
		var at := Vector2(x + 26, y)
		if l[0] == "ring":
			draw_arc(at, 9.0, 0.0, TAU, 28, Color(0.82, 0.50, 0.10), 2.8, true)
		elif l[0] == "trial":
			draw_circle(at, 7.0, Color(0.22, 0.16, 0.10, 0.9))
			draw_circle(at, 5.3, main.trials.TINTS[3])
			draw_circle(at, 2.0, Color(0.22, 0.16, 0.10, 0.9))
		elif l[0] == "bucket":
			_pail(at)
		else:
			Kit.icon(self, l[0], at, minf(l[2], 0.85), l[3])
		Kit.text(self, Vector2(x + 48, y + 5.5), l[1], 16, Kit.SEPIA)
		y += 28.0
	var seen_all := true
	for isl in main.islands:
		seen_all = seen_all and (isl.name == "" or _known(isl.name))
	if not seen_all and y < 566.0:
		Kit.text(self, Vector2(x + 12, y + 8), "?", 24, Color(Kit.SEPIA, 0.55), HORIZONTAL_ALIGNMENT_CENTER, 28, Kit.TITLE)
		Kit.text(self, Vector2(x + 48, y + 5.5), "Unknown isle", 16, Kit.SEPIA)
	var k := Keys.one("M")
	var tw := Kit.key_width(k) + 8.0 + Kit.width("close", 16)
	var kx := x + 93 - tw * 0.5
	Kit.key(self, Vector2(kx, 588), k, Color.WHITE, Keys.pad)
	Kit.key_text(self, Vector2(kx, 588), k)
	Kit.text(self, Vector2(kx + Kit.key_width(k) + 8.0, 607), "close", 16, Kit.SEPIA)


static func compass_word(v: Vector3) -> String:
	var i := int(round(atan2(v.x, -v.z) / (TAU / 8.0)))
	return ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"][posmod(i, 8)]
