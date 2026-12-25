extends Control
## Three pages of the pause menu: what you carry and how good it is, rank with its
## three ropes of knots, and medals.

const Kit = preload("res://scripts/hud_kit.gd")
const Renown = preload("res://scripts/renown.gd")
const RED := Color(0.50, 0.14, 0.10)
const ROPE_TINT := {"blade": Color(0.58, 0.16, 0.12), "powder": Color(0.62, 0.40, 0.10), "sea": Color(0.12, 0.36, 0.44)}
const COL_W := 236.0
const TOP := 236.0
const STEP := 58.0
const PER_SHEET := 24

var main: Node
var page := ""
var knots: Array = []
var turner: Button            # turns the medals over to the next sheet
var medal_sheet := 0
var cur := ["blade", 0]
var just := {"id": "", "t": 0.0}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	visible = false
	for c in 3:
		for i in 5:
			var b := Button.new()
			b.flat = true
			b.position = Vector2(70 + c * COL_W, TOP + i * STEP - 26)
			b.size = Vector2(COL_W - 8, STEP - 6)
			for st in ["normal", "hover", "pressed", "focus", "disabled"]:
				b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
			var rope: String = Renown.ROPES[c]
			var n: int = i
			b.focus_entered.connect(func(): _look(rope, n))
			b.mouse_entered.connect(func(): b.grab_focus())
			b.pressed.connect(func(): _tie(rope, n))
			add_child(b)
			knots.append(b)
	turner = Button.new()
	turner.flat = true
	turner.position = Vector2(560, 566)
	turner.size = Vector2(230, 34)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		turner.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	turner.focus_entered.connect(queue_redraw)
	turner.focus_exited.connect(queue_redraw)
	turner.mouse_entered.connect(func(): turner.grab_focus())
	turner.pressed.connect(turn)
	add_child(turner)


func show_page(p: String) -> void:
	page = p
	visible = p in ["isles", "gear", "errands", "daybook", "trials", "renown", "medals"]
	for b in knots:
		b.visible = p == "renown"
	turner.visible = p == "medals"
	queue_redraw()


func first() -> Button:
	## Where the pointer should land: the next knot you could tie, else the first.
	for c in 3:
		for i in 5:
			if main.renown.can_tie(Renown.ROPES[c], i):
				return knots[c * 5 + i]
	return knots[0]


func turn() -> void:
	medal_sheet = (medal_sheet + 1) % int(ceil(Renown.MEDALS.size() / float(PER_SHEET)))
	main.play_sfx("tick")
	queue_redraw()


func _look(rope: String, i: int) -> void:
	cur = [rope, i]
	queue_redraw()


func _tie(rope: String, i: int) -> void:
	if main.renown.tie(rope, i):
		just = {"id": Renown.KNOTS[rope][i][0], "t": 1.0}
		main.play_sfx("chime")
	else:
		main.play_sfx("tick")
	queue_redraw()


func _process(delta: float) -> void:
	if visible and just.t > 0.0:
		just.t = maxf(just.t - delta * 1.6, 0.0)
		queue_redraw()


func _draw() -> void:
	if page == "renown":
		_draw_ropes()
	elif page == "medals":
		_draw_medals()
	elif page == "trials":
		_draw_trials()
	elif page == "isles":
		_draw_isles()
	elif page == "gear":
		_draw_gear()
	elif page == "errands":
		_draw_errands()
	elif page == "daybook":
		_draw_daybook()


func _head(s: String, right: String) -> void:
	Kit.text(self, Vector2(76, 96), s, 48, RED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE)
	draw_line(Vector2(76, 110), Vector2(784, 110), Color(Kit.SEPIA, 0.45), 1.2)
	Kit.text(self, Vector2(434, 96), right, 18, Kit.FADED, HORIZONTAL_ALIGNMENT_RIGHT, 350)


func _draw_isles() -> void:
	## Who's got what, and what it'd take.
	var l: Node = main.lease
	_head("The Isles", "Yours: %d of %d" % [l.count(), l.sites.size()])
	var teal := Color(0.10, 0.40, 0.46)
	var i := 0
	for n in l.Leases.ids():
		if not l.sites.has(n):
			continue
		var at := Vector2(76 + 362 * (i / 8), 134 + 47 * (i % 8))
		var yours: bool = l.ours(n)
		var col := teal if yours else RED
		draw_line(at + Vector2(3, 0), at + Vector2(3, 34), Kit.SEPIA, 2.4)
		draw_colored_polygon(PackedVector2Array([at + Vector2(4, 1), at + Vector2(30, 1), at + Vector2(23, 9), at + Vector2(30, 17), at + Vector2(4, 17)]), col)
		Kit.text(self, at + Vector2(40, 17), n, 22, Kit.SEPIA, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE)
		if yours:
			var w: Dictionary = main.works.of_isle(n)
			var say := "Sends %s.  %s" % [l.info(n).ship[0], "" if w.is_empty() else w.name if main.works.has(w.id) else "They'd like %s" % w.short]
			Kit.text(self, at + Vector2(40, 34), say, 14 if Kit.width(say, 14, Kit.PLAIN) < 300.0 else 13, teal, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
			var g := int(l.guns.get(n, 0))
			if g > 0:
				Kit.text(self, at + Vector2(190, 17), "%d gun%s" % [g, "" if g == 1 else "s"], 15, Kit.FADED, HORIZONTAL_ALIGNMENT_RIGHT, 148)
		else:
			var r: Array = l.roster(n)
			var price: int = l.price(n)
			Kit.text(self, at + Vector2(190, 17), "danger %d" % l.danger(n), 15, RED if l.danger(n) > main.might.ready_for() else Kit.FADED, HORIZONTAL_ALIGNMENT_RIGHT, 148)
			Kit.text(self, at + Vector2(40, 34), "%d men,  %d supper%s,  %s,  %d in 10 with you" % [r[0] + r[1] + (1 if r[2] else 0), l.ships(n) - int(l.starved.get(n, 0)), "" if l.ships(n) - int(l.starved.get(n, 0)) == 1 else "s", "%d dbl" % price if int(l.info(n).price) > 0 else "not for sale", int(round(l.with_you(n) / 10.0))], 14, Kit.FADED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
		i += 1
	draw_line(Vector2(76, 516), Vector2(784, 516), Color(Kit.SEPIA, 0.3), 1.0)
	var next: String = l.next_isle()
	if next == "":
		Kit.text(self, Vector2(76, 544), "Every one of them. There isn't a table left standing.", 18, teal)
	else:
		Kit.text(self, Vector2(76, 540), "What'd bring %s round:" % next, 17, Kit.SEPIA)
		var todo: Array = l.Leases.DEEDS.get(next, []).filter(func(d): return not l.deed(d, next))
		for k in mini(todo.size(), 6):
			Kit.text(self, Vector2(76 + 238 * (k % 3), 562 + 21 * (k / 3)), "- " + str(todo[k][3]), 14, Kit.FADED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
	if l.paid > 0 and not l.beaten:
		Kit.text(self, Vector2(434, 540), "Fees paid so far: %d.  You've kept the receipts." % l.paid, 14, Kit.FADED, HORIZONTAL_ALIGNMENT_RIGHT, 350, Kit.PLAIN)


func _draw_gear() -> void:
	var m = main.might
	_head("What You Carry", "")
	Kit.icon(self, "iron", Vector2(664, 90), 1.0)
	Kit.text(self, Vector2(684, 96), "%d storm iron" % m.iron, 18, Kit.SEPIA)
	var y := 138.0
	for track in m.TRACKS:
		var g: int = m.grade(track)
		Kit.icon(self, "g_" + track, Vector2(108, y + 34), 1.35)
		Kit.text(self, Vector2(152, y + 24), m.title(track), 28, Kit.SEPIA, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE)
		Kit.text(self, Vector2(152, y + 46), m.SAYS[track], 16, Kit.FADED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
		for i in m.MAX_GRADE + 1:
			Kit.icon(self, "dang_ok" if i <= g else "dang_off", Vector2(566 + i * 21, y + 14), 1.0, Color(1, 1, 1, 1.0 if i <= g else 0.35))
		Kit.text(self, Vector2(484, y + 46), "Good for danger %d" % (g + 1), 17, Kit.SEPIA, HORIZONTAL_ALIGNMENT_RIGHT, 300)
		var p: Dictionary = m.price(track)
		var next := "As good as it gets."
		if not p.is_empty():
			next = "Next: %s.  %d storm iron, %d doubloons%s." % [m.title(track, p.grade), p.iron, p.coin, ", and %d great foes beaten" % p.proof if p.proof > m.beaten() else ""]
		Kit.text(self, Vector2(152, y + 68), next, 16, RED if not p.is_empty() and p.proof > m.beaten() else Kit.SEPIA, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
		draw_line(Vector2(76, y + 86), Vector2(784, y + 86), Color(Kit.SEPIA, 0.25), 1.0)
		y += 98.0
	Kit.text(self, Vector2(76, y + 18), "Clinker's Rock, west of home, is where it all gets better.", 17, Kit.FADED)
	if not main.boss_defeated:
		Kit.text(self, Vector2(76, y + 44), "Great foes beaten: %d of %d." % [m.beaten(), m.GREAT.size()], 17, Kit.SEPIA)
	elif m.raised > 0:
		Kit.text(self, Vector2(76, y + 44), "Storm signals flying: %d.  Everything out there is that much worse." % m.raised, 17, RED)


func _draw_daybook() -> void:
	## The pages in order, with gaps where they're missing.
	var all: Array = main.daybook.PAGES
	_head("The Windsmiths' Daybook", "")
	var y := 128.0
	for i in all.size():
		var got: bool = main.pages.has(i)
		Kit.text(self, Vector2(76, y + 12), "Day %d" % all[i].day if got else "Day ?", 16, RED if got else Color(Kit.SEPIA, 0.35), HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE)
		if got:
			var s: String = str(all[i].text).replace("\n\n", " ")
			var box: Vector2 = Kit.PLAIN.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, 636, 14)
			draw_multiline_string(Kit.PLAIN, Vector2(150, y + 11), s, HORIZONTAL_ALIGNMENT_LEFT, 636, 14, -1, Kit.SEPIA)
			y += maxf(box.y, 18.0) + 6.0
		else:
			draw_line(Vector2(150, y + 9), Vector2(480 + 40 * sin(i * 2.0), y + 9), Color(Kit.SEPIA, 0.18), 1.0)
			y += 24.0


func _draw_errands() -> void:
	## What you've said you'd do, and what's in your bag to do it with.
	_head("Errands", "%d of %d favours done" % [main.favours.done.size(), main.favours.LIST.size()])
	var y := 144.0
	Kit.text(self, Vector2(76, y), "Promised", 28, Kit.SEPIA, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE)
	y += 32.0
	var jobs: Array = []
	if main.hunts.active != "":
		var h: Dictionary = main.hunts.info(main.hunts.active)
		jobs.append(["c_hunt", "Hunt %s" % h.name, "%s, danger %d" % [h.isle, main.hunts.danger(h)], false])
	if main.mainland.met and not main.mainland.beaten:
		jobs.append(["quest", "Ishbel's goats, on the Mainland", main.mainland.errand(), main.mainland.called])
	for f in main.favours.LIST:
		if main.favours.active.has(f.id):
			var fit: bool = main.favours.ready(f)
			jobs.append(["letter", main.favours._short(f.who), ("Done. Go and tell them." if f.has("beat") or f.has("tally") else "You've got it. Take it to them.") if fit else main.favours.wants(f).left(1).to_upper() + main.favours.wants(f).substr(1), fit])
	if jobs.is_empty():
		Kit.text(self, Vector2(76, y), "Nothing. Nobody's asked, or you said not now.", 18, Kit.FADED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
		Kit.text(self, Vector2(76, y + 24), "People with a mark over their heads want something.", 18, Kit.FADED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
	for q in jobs.slice(0, 9):
		Kit.icon(self, q[0], Vector2(90, y + 4), 0.9)
		Kit.text(self, Vector2(114, y), q[1], 20, Kit.SEPIA)
		Kit.text(self, Vector2(114, y + 19), q[2], 16, Color(0.24, 0.42, 0.20) if q[3] else Kit.FADED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
		y += 46.0
	draw_line(Vector2(468, 126), Vector2(468, 592), Color(Kit.SEPIA, 0.3), 1.0)
	y = 144.0
	Kit.text(self, Vector2(492, y), "Larder", 28, Kit.SEPIA, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE)
	y += 30.0
	var g = main.galley
	var got: Array = g.FOOD.keys().filter(func(f): return int(g.larder.get(f, 0)) > 0)
	for f in got:
		Kit.text(self, Vector2(492, y), str(g.FOOD[f][1]).capitalize(), 18, Kit.SEPIA)
		Kit.text(self, Vector2(700, y), str(int(g.larder[f])), 18, Kit.SEPIA, HORIZONTAL_ALIGNMENT_RIGHT, 84)
		y += 23.0
	if got.is_empty():
		Kit.text(self, Vector2(492, y), "Nothing in it but the smell.", 17, Kit.FADED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
		Kit.text(self, Vector2(492, y + 22), "Fish go in it, and whatever foes drop.", 17, Kit.FADED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
		y += 46.0
	# What'd come of it, if there was a pot. Fewer of them the fuller the page is.
	var could: Array = g.MENU.filter(func(d): return g.enough(d))
	var room := int((592.0 - 60.0 - 40.0 * maxi(g.bag.size(), 1) - y - 40.0) / 19.0)
	if not could.is_empty() and room > 0:
		y += 10.0
		Kit.text(self, Vector2(492, y), "That'd make:", 17, Kit.SEPIA)
		for d in could.slice(0, room):
			y += 19.0
			Kit.text(self, Vector2(504, y), "- " + d.name, 16, Kit.FADED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
		if could.size() > room:
			Kit.text(self, Vector2(700, y), "and %d more" % (could.size() - room), 15, Kit.FADED, HORIZONTAL_ALIGNMENT_RIGHT, 84, Kit.PLAIN)
		y += 24.0
	y += 20.0
	Kit.text(self, Vector2(492, y), "Packed", 28, Kit.SEPIA, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE)
	y += 28.0
	if g.bag.is_empty():
		Kit.text(self, Vector2(492, y), "No meals. Any pot over a fire will do.", 17, Kit.FADED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
	for id in g.bag:
		Kit.icon(self, "meal", Vector2(504, y - 6), 0.8)
		Kit.text(self, Vector2(524, y), g.dish(id).name, 18, Kit.SEPIA)
		Kit.text(self, Vector2(524, y + 17), g.dish(id).what, 14, Kit.FADED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
		y += 40.0


func _draw_trials() -> void:
	## Sixteen stones, what you've had off each, and what you'd want for better.
	var tr = main.trials
	_head("Trials", "%d of %d stones, %d gold" % [tr.won(), tr.LIST.size(), tr.golds()])
	for i in tr.LIST.size():
		var q: Dictionary = tr.LIST[i]
		var known: bool = main.visited.has(q.isle) or tr.best.has(q.id)
		var m := int(tr.best.get(q.id, 0))
		var at := Vector2(92 + (i % 2) * 356, 146 + (i / 2) * 47)
		var ink := Kit.SEPIA if m > 0 else Color(Kit.SEPIA, 0.6 if known else 0.38)
		draw_circle(at, 12.5, Color(0.36, 0.26, 0.14, 0.9 if m > 0 else 0.25))
		draw_circle(at, 10.5, tr.TINTS[m] if m > 0 else Color(0.90, 0.83, 0.66))
		if m > 0:
			var pts := PackedVector2Array()
			for k in 26:
				var u := k / 25.0
				pts.append(at + Vector2(cos(u * 11.0), sin(u * 11.0)) * (1.0 + 6.4 * u))
			draw_polyline(pts, Color(0.30, 0.20, 0.08, 0.7), 1.3, true)
		Kit.text(self, at + Vector2(22, 0), q.name if known else "A stone you haven't found", 19, ink)
		var line := str(q.isle)
		if m > 0:
			line = "%s        %s" % [q.isle, tr.value(q, float(tr.marks.get(q.id, 0.0)))]
			if m < 3:
				line += "        %s for %s" % [tr.value(q, float(q.marks[m])), tr.MEDALS[m + 1].to_lower()]
		Kit.text(self, at + Vector2(22, 17), line if known or m > 0 else "", 14, Color(Kit.SEPIA, 0.8 if m > 0 else 0.5), HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
	draw_line(Vector2(76, 520), Vector2(784, 520), Color(Kit.SEPIA, 0.3), 1.0)
	var got: Array = [["rosette", 4, "Rosette for your sail"], ["steady", 8, "Steady Feet"], ["iron", 12, "Five storm iron"], ["court", 16, "The Last Trial"]]
	for i in 4:
		var x := 88.0 + i * 178.0
		var has: bool = tr.had.has(got[i][0])
		draw_arc(Vector2(x, 548), 8.0, 0.0, TAU, 22, Color(Kit.SEPIA, 0.9 if has else 0.4), 1.6, true)
		if has:
			draw_circle(Vector2(x, 548), 5.0, Color(0.72, 0.50, 0.16))
		Kit.text(self, Vector2(x + 16, 546), "%d stones" % got[i][1], 15, Kit.SEPIA if has else Kit.FADED)
		Kit.text(self, Vector2(x + 16, 563), got[i][2], 14, Kit.SEPIA if has else Kit.FADED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
	var last := "It's been judged. Your best is %s." % tr.court._clock(tr.court.best) if tr.beaten else "There's a new line at the bottom of every stone." if tr.had.has("court") else "The Windsmiths would like to see all sixteen."
	Kit.text(self, Vector2(76, 598), last, 17, RED if tr.had.has("court") and not tr.beaten else Kit.FADED)


func _draw_ropes() -> void:
	var rn = main.renown
	var r: int = rn.rank()
	var top: bool = r >= Renown.RANKS.size() - 1
	_head(Renown.RANKS[r], "Rank %d of %d" % [r + 1, Renown.RANKS.size()])
	var bar := Rect2(76, 126, 708, 12)
	draw_rect(bar, Color(Kit.SEPIA, 0.22))
	var f: float = 1.0 if top else float(rn.into_rank()) / Renown.need(r)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * f, bar.size.y)), Color(0.72, 0.50, 0.16))
	draw_rect(bar, Color(Kit.SEPIA, 0.6), false, 1.2)
	Kit.text(self, Vector2(76, 160), "Nobody left to impress" if top else "%d of %d renown to %s" % [rn.into_rank(), Renown.need(r), Renown.RANKS[r + 1]], 17, Kit.FADED)
	var n: int = rn.spare()
	Kit.text(self, Vector2(434, 160), "No knots to tie" if n == 0 else ("1 knot to tie" if n == 1 else "%d knots to tie" % n), 18, Kit.FADED if n == 0 else RED, HORIZONTAL_ALIGNMENT_RIGHT, 350)
	for c in 3:
		var rope: String = Renown.ROPES[c]
		var tint: Color = ROPE_TINT[rope]
		var x := 96.0 + c * COL_W
		Kit.text(self, Vector2(x - 20, 202), Renown.ROPE_NAMES[rope], 30, tint, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE)
		_rope(Vector2(x, TOP - 24), Vector2(x, TOP + 4 * STEP + 24), tint, rn)
		for i in 5:
			var k: Array = Renown.KNOTS[rope][i]
			var at := Vector2(x, TOP + i * STEP)
			var done: bool = rn.has(k[0])
			var open: bool = rn.can_tie(rope, i)
			var on: bool = cur[0] == rope and cur[1] == i
			if on:
				draw_rect(Rect2(x - 24, at.y - 24, COL_W - 12, 48), Color(0.72, 0.50, 0.16, 0.20))
				draw_rect(Rect2(x - 24, at.y - 24, COL_W - 12, 48), Color(0.62, 0.40, 0.10, 0.65), false, 1.4)
			_knot(at, tint, done, open, just.t if just.id == k[0] else 0.0)
			Kit.text(self, at + Vector2(27, 6), k[1], 19, Kit.SEPIA if done or open else Color(Kit.SEPIA, 0.5))
	var k: Array = Renown.KNOTS[cur[0]][cur[1]]
	var say := "Tied." if rn.has(k[0]) else ("Press to tie it." if rn.can_tie(cur[0], cur[1]) else ("Earn another rank first." if rn.spare() <= 0 else "Tie the knot above it first."))
	draw_line(Vector2(76, 520), Vector2(784, 520), Color(Kit.SEPIA, 0.3), 1.0)
	Kit.text(self, Vector2(76, 553), k[1], 27, ROPE_TINT[cur[0]], HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE)
	Kit.text(self, Vector2(434, 551), say, 17, Kit.FADED, HORIZONTAL_ALIGNMENT_RIGHT, 350)
	Kit.text(self, Vector2(76, 580), k[2], 19, Kit.SEPIA)


func _rope(a: Vector2, b: Vector2, tint: Color, _rn) -> void:
	draw_line(a, b, Color(0.42, 0.30, 0.18), 7.0)
	draw_line(a, b, Color(0.78, 0.63, 0.40), 4.6)
	var y := a.y
	while y < b.y:
		draw_line(Vector2(a.x - 2.4, y + 3.0), Vector2(a.x + 2.4, y), Color(0.50, 0.36, 0.20, 0.8), 1.3, true)
		y += 5.0
	draw_circle(a, 5.0, tint)


func _knot(at: Vector2, tint: Color, done: bool, open: bool, pop: float) -> void:
	var r := 13.0 + pop * 7.0
	if done:
		draw_circle(at, r + 2.0, Color(0.30, 0.20, 0.10))
		draw_circle(at, r, Color(0.86, 0.70, 0.44).lerp(Color.WHITE, pop))
		for k in 3:
			var a := k * PI / 3.0 + 0.4
			draw_arc(at + Vector2(cos(a), sin(a)) * 4.0, r * 0.62, a - 1.3, a + 1.3, 12, Color(0.50, 0.34, 0.18), 2.2, true)
		draw_circle(at, 4.2, tint)
	else:
		draw_circle(at, 11.0, Color(0.93, 0.86, 0.70))
		draw_arc(at, 11.0, 0.0, TAU, 24, tint if open else Color(Kit.SEPIA, 0.45), 2.6 if open else 1.6, true)
		if open:
			draw_circle(at, 4.0, tint)


func _draw_medals() -> void:
	var rn = main.renown
	_head("Medals", "%d of %d" % [rn.medals.size(), Renown.MEDALS.size()])
	var from := medal_sheet * PER_SHEET
	for i in range(from, mini(from + PER_SHEET, Renown.MEDALS.size())):
		var md: Array = Renown.MEDALS[i]
		var got: bool = rn.medals.has(md[0])
		var at := Vector2(90 + (i % 2) * 356, 142 + ((i - from) / 2) * 35)
		_medal(at, got, i)
		Kit.text(self, at + Vector2(24, 0), md[1], 19, Kit.SEPIA if got else Color(Kit.SEPIA, 0.55))
		Kit.text(self, at + Vector2(24, 15), md[2], 14, Color(Kit.SEPIA, 0.80 if got else 0.5), HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
	var on := turner.has_focus()
	Kit.text(self, Vector2(434, 590), "Turn over  (%d of %d)" % [medal_sheet + 1, int(ceil(Renown.MEDALS.size() / float(PER_SHEET)))], 21, RED if on else Kit.FADED, HORIZONTAL_ALIGNMENT_RIGHT, 350)


func _medal(at: Vector2, got: bool, i: int) -> void:
	var c := at + Vector2(2, 4)
	if not got:
		draw_arc(c, 8.5, 0.0, TAU, 20, Color(Kit.SEPIA, 0.4), 1.4, true)
		return
	var ribbon: Color = [Color(0.62, 0.15, 0.12), Color(0.14, 0.36, 0.46), Color(0.66, 0.44, 0.12), Color(0.24, 0.40, 0.22)][i % 4]
	draw_colored_polygon(PackedVector2Array([c + Vector2(-6, -12), c + Vector2(6, -12), c + Vector2(3, 0), c + Vector2(-3, 0)]), ribbon)
	draw_circle(c, 9.0, Color(0.45, 0.30, 0.10))
	draw_circle(c, 7.6, Color(0.93, 0.74, 0.34))
	var pts := PackedVector2Array()
	for k in 10:
		var a := k * TAU / 10.0 - PI * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * (5.6 if k % 2 == 0 else 2.5))
	draw_colored_polygon(pts, Color(0.60, 0.40, 0.12))
