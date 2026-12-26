extends RefCounted
## Names the buttons on whichever device was touched last. The game's text is
## written for the keyboard; with a gamepad in hand it is turned into pad names
## read from the input map, so it stays right if the bindings change.
## And which key does what, for anybody who'd rather it was a different one: the game goes on talking about E all the way
## through, and this turns it into whatever E is now. It goes by where a key is, and calls it what's printed on it.

const PAD := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start",
	JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down", JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right"}
const AXIS := {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT", JOY_AXIS_LEFT_X: "Left stick", JOY_AXIS_LEFT_Y: "Left stick", JOY_AXIS_RIGHT_X: "Right stick", JOY_AXIS_RIGHT_Y: "Right stick"}
const ACTION := {"E": "interact", "Space": "jump", "Shift": "roll", "F": "shield", "C": "order", "J": "attack", "Click": "attack", "Left click": "attack", "Right click": "aim", "V": "aim",
	"Q": "shove", "X": "rope", "G": "bomb", "Z": "spyglass", "R": "anchor", "T": "warp", "H": "repair", "B": "ammo", "M": "map", "Esc": "pause", "Tab": "map", "K": "papers", "Y": "whistle"}

const SLOTS := [["W", KEY_W, "Forward, or raise the sail"], ["S", KEY_S, "Back, or lower the sail"], ["A", KEY_A, "Left"], ["D", KEY_D, "Right"],
	["Space", KEY_SPACE, "Jump"], ["Shift", KEY_SHIFT, "Roll"], ["E", KEY_E, "Use, talk, get aboard"], ["F", KEY_F, "Shield"],
	["Q", KEY_Q, "Shove, or a broadside"], ["X", KEY_X, "Rope"], ["R", KEY_R, "Change blade, or the anchor"], ["G", KEY_G, "Bomb, or the harpoon"],
	["J", KEY_J, "Sword, as well as the mouse"], ["V", KEY_V, "Aim, as well as the mouse"], ["C", KEY_C, "Point your crew"], ["T", KEY_T, "Eat, or signal the fleet"],
	["H", KEY_H, "Patch a hole"], ["B", KEY_B, "Change shot"], ["Z", KEY_Z, "Spyglass"], ["M", KEY_M, "Sea chart"],
	["K", KEY_K, "Renown"], ["Y", KEY_Y, "Whistle"], ["P", KEY_P, "Take a picture"]]
const TAKEN := [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_TAB, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_F1, KEY_F11, KEY_META, KEY_MENU, KEY_PRINT,
	KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7]
const PRINTED := {"Semicolon": ";", "Comma": ",", "Period": ".", "Slash": "/", "BackSlash": "\\", "Apostrophe": "'", "BracketLeft": "[", "BracketRight": "]",
	"Minus": "-", "Equal": "=", "QuoteLeft": "`", "CapsLock": "Caps", "NumberSign": "#", "Less": "<"}

static var own := {}                   # which ones have been moved: what it's called here -> the key it's on now
static var same := true                # nothing's moved, and it all says what it says here
static var _where: Array = []
static var pad := false
static var _press: RegEx
static var _phrases: Array = []


static func home(label: String) -> int:
	for s in SLOTS:
		if s[0] == label:
			return s[1]
	return 0


static func code(label: String) -> int:
	## The key that does what the one called that does.
	return int(own.get(label, home(label)))


static func now(was: int) -> int:
	## The same, by the key it started on.
	for s in SLOTS:
		if s[1] == was:
			return code(s[0])
	return was


static func printed(key: int) -> String:
	## What it says on it, on the keyboard that's there.
	var label := key
	if DisplayServer.get_name() != "headless":
		var there := DisplayServer.keyboard_get_label_from_physical(key as Key)
		if there != 0:
			label = there
	var n := OS.get_keycode_string(label as Key)
	if n.begins_with("Kp "):
		return "Num " + n.substr(3)
	return PRINTED.get(n, n)


static func mine(key: String) -> String:
	if home(key) != 0:
		return printed(code(key))
	match key:
		"WASD":
			var each := ["W", "A", "S", "D"].map(func(k): return printed(code(k)))
			return ("" if each.all(func(k): return k.length() == 1) else " ").join(each)
		"W/S", "A/D":
			return printed(code(key[0])) + "/" + printed(code(key[2]))
	return key


static func move(label: String, key: int) -> String:
	## Puts it on another key. If something was on that one, they change places. Returns what's wrong, or nothing.
	if key in TAKEN or OS.get_keycode_string(key as Key) == "":
		return "That one's spoken for."
	var from := code(label)
	for s in SLOTS:
		if s[0] != label and code(s[0]) == key:
			_put(s[0], from)
			break
	_put(label, key)
	fit()
	return ""


static func _put(label: String, key: int) -> void:
	if key == home(label):
		own.erase(label)
	else:
		own[label] = key


static func put_back() -> void:
	own.clear()
	fit()


static func pack() -> Dictionary:
	return own.duplicate()


static func unpack(d: Variant) -> void:
	own.clear()
	if typeof(d) != TYPE_DICTIONARY:
		return
	var used := {}
	for label in d:
		if home(str(label)) != 0 and typeof(d[label]) in [TYPE_FLOAT, TYPE_INT] and not int(d[label]) in TAKEN:
			own[str(label)] = int(d[label])
	# Two things on the one key can't have come from here. Start again.
	for s in SLOTS:
		if used.has(code(s[0])):
			own.clear()
			return
		used[code(s[0])] = true


static func fit() -> void:
	## Has the game listen to the keys they're on now.
	for a in InputMap.get_actions():
		for ev in InputMap.action_get_events(a):
			if ev is InputEventKey and ev.has_meta("slot"):
				ev.physical_keycode = now(ev.get_meta("slot"))
	same = SLOTS.all(func(s): return printed(code(s[0])) == s[0])


static func _moved(s: String) -> String:
	## A sentence, for a keyboard that's been moved about.
	if _where.is_empty():
		var k := "(E|F|Q|G|Z|R|T|H|B|M|X|C|J|Y|W|A|S|D|K|P|V|Space|Shift)"
		for p in ["\\b(?:[Pp]ress|[Hh]old|[Tt]ap|[Hh]ammer) %s\\b(?!')" % k, "\\b(?:with|that's) (E|R|W|F|X|Space|Shift)\\b", "\\(%s(?:\\)|, and| to )" % k,
				"\\b%s(?= (?:raises|lowers|drops|again|throws|shoves|runs|climbs|lets some|lets go|ties)\\b)" % k, "^(T):", "\\b(Z), or d-pad", "[Cc]lick, or (E)\\b",
				"\\b(A)/(D)\\b", "\\b(W)/(S)\\b", "\\b(A) and (D)\\b"]:
			var r := RegEx.new()
			r.compile(p)
			_where.append(r)
	var spots := {}
	for r in _where:
		for m in r.search_all(s):
			for g in range(1, m.get_group_count() + 1):
				if m.get_start(g) >= 0:
					spots[m.get_start(g)] = m.get_string(g)
	var at := spots.keys()
	at.sort()
	at.reverse()
	for i in at:
		s = s.substr(0, i) + mine(spots[i]) + s.substr(i + (spots[i] as String).length())
	return s


static func note(event: InputEvent) -> bool:
	## Remembers which device spoke last. True when that has just changed.
	var was := pad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton or (event is InputEventMouseMotion and event.relative.length() > 6.0):
		pad = false
	return was != pad


static func pad_button(action: String) -> String:
	if not InputMap.has_action(action):
		return ""
	for ev in InputMap.action_get_events(action):
		if ev is InputEventJoypadButton and PAD.has(ev.button_index):
			return PAD[ev.button_index]
		if ev is InputEventJoypadMotion and AXIS.has(ev.axis):
			return AXIS[ev.axis]
	return ""


static func one(key: String, aboard := false) -> String:
	## The name of one key, for a key cap.
	if not pad:
		return key if same else mine(key)
	var action: String = ACTION.get(key, "")
	if key == "G" and aboard:
		action = "harpoon"
	elif key == "R" and not aboard and InputMap.has_action("swap_arm"):
		action = "swap_arm"
	elif key == "Q" and aboard and InputMap.has_action("broadside"):
		action = "broadside"
	elif key.length() == 1 and key.is_valid_int():
		action = "weapon_next"
	if key in ["W", "S", "A", "D", "WASD", "W/S", "A/D"]:
		return "Left stick"
	if key == "Mouse":
		return "Right stick"
	var name := pad_button(action) if action != "" else ""
	return name if name != "" else key


static func line(s: String, aboard := false) -> String:
	## A sentence. Only words that plainly name a key are touched.
	if s == "" or (not pad and same):
		return s
	if not pad:
		return _moved(s)
	if _press == null:
		_press = RegEx.new()
		_press.compile("\\b([Pp]ress|[Hh]old|[Tt]ap|in with|[Bb]oard with|shield \\(hold|bucket \\() (E|F|Q|G|Z|R|T|H|B|M|X|C|J|Y|[1-7])\\b")
		for p in [["hold W to sail, A and D to steer", "push the left stick up to sail, left and right to steer"], ["Raise the sail with W", "Raise the sail with the left stick"],
				["W raises the sail a notch, S lowers it, A/D turn the wheel", "The left stick raises and lowers the sail and turns the wheel"],
				["W raises the sail", "The left stick raises the sail"], ["(S lowers the sail)", "(pull the stick back to lower the sail)"],
				[" (or right-click)", ""], [" (or d-pad down)", ""], [" (or d-pad left)", ""], ["1-7 to switch guns", "{weapon_next} to switch guns"],
				["R drops anchor", "{anchor} drops anchor"], ["back with R", "back with {anchor}"], ["(M)", "({map})"], ["(R)", "({anchor})"], ["(B to switch)", "({ammo} to switch)"],
				["ight click", "\u0001"], ["eft click", "\u0002"], ["(click)", "({attack})"], ["click three times", "press {attack} three times"], ["with Space", "with {jump}"], ["Hold JUMP", "Hold {jump}"], ["hold JUMP", "hold {jump}"],
				["Click ", "{attack} "], ["R\u0001", "{aim}"], ["r\u0001", "{aim}"], ["L\u0002", "{attack}"], ["l\u0002", "{attack}"]]:
			_phrases.append(p)
	for p in _phrases:
		if s.contains(p[0]):
			var to: String = p[1]
			while to.contains("{"):
				var a := to.get_slice("{", 1).get_slice("}", 0)
				to = to.replace("{" + a + "}", pad_button(a))
			s = s.replace(p[0], to)
	var from := 0
	while true:
		var m := _press.search(s, from)
		if m == null:
			break
		var name := one(m.get_string(2), aboard)
		s = s.substr(0, m.get_start(2)) + name + s.substr(m.get_end(2))
		from = m.get_start(2) + name.length()
	return s


static func split_prompt(s: String) -> Array:
	## "E  Board boat      R  Weigh anchor" -> [[["E"], "Board boat"], [["R"], "Weigh anchor"]]
	var out: Array = []
	for part in s.replace("!!", "").split("    ", false):
		var bit := part.strip_edges()
		if bit == "":
			continue
		var cut := bit.find("  ")
		var head := bit.substr(0, cut) if cut > 0 else ""
		if head != "" and head.length() <= 12:
			out.append([Array(head.split(" / ")), bit.substr(cut).strip_edges()])
		else:
			out.append([[], bit])
	return out
