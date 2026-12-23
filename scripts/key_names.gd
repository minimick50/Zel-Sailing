extends RefCounted
## Names the buttons on whichever device was touched last. The game's text is
## written for the keyboard; with a gamepad in hand it is turned into pad names
## read from the input map, so it stays right if the bindings change.

const PAD := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start",
	JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down", JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right"}
const AXIS := {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT", JOY_AXIS_LEFT_X: "Left stick", JOY_AXIS_LEFT_Y: "Left stick", JOY_AXIS_RIGHT_X: "Right stick", JOY_AXIS_RIGHT_Y: "Right stick"}
const ACTION := {"E": "interact", "Space": "jump", "Shift": "roll", "F": "shield", "C": "lock", "J": "attack", "Click": "attack", "Left click": "attack", "Right click": "aim", "V": "aim",
	"Q": "boomerang", "G": "bomb", "Z": "spyglass", "R": "anchor", "T": "warp", "H": "repair", "B": "ammo", "M": "map", "Esc": "pause", "Tab": "map", "K": "papers", "Y": "whistle"}

static var pad := false
static var _press: RegEx
static var _phrases: Array = []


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
		return key
	var action: String = ACTION.get(key, "")
	if key == "X":
		action = "harpoon" if aboard and InputMap.has_action("harpoon") else "grapple"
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
	if not pad or s == "":
		return s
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
