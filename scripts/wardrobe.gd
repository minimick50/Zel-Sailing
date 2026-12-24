extends RefCounted
## What's hanging up in the cottage. Colours only: how well a coat turns a blow is still
## down to Ma Clinker.

# id, name, what you'd have to have done, what to say about it, and the colours: 2 coat, 3 trim, 4 shirt, 5 trousers, 9 scarf
const COATS := [
	{"id": "", "name": "As Ma Clinker made it", "say": "Whatever she sewed last."},
	{"id": "harbour", "name": "Harbour Blue", "say": "Goes with the sea. Goes missing in it, too.", "colors": {2: Color(0.15, 0.29, 0.54), 3: Color(0.94, 0.89, 0.76), 5: Color(0.86, 0.80, 0.68), 9: Color(0.95, 0.74, 0.28)}},
	{"id": "brick", "name": "Brick Red", "say": "You'll be easy to find. That cuts both ways.", "colors": {2: Color(0.62, 0.22, 0.16), 3: Color(0.93, 0.82, 0.60), 5: Color(0.27, 0.22, 0.22), 9: Color(0.93, 0.90, 0.82)}},
	{"id": "bottle", "name": "Bottle Green", "say": "Respectable. People will ask you about gardens.", "colors": {2: Color(0.11, 0.32, 0.22), 3: Color(0.80, 0.66, 0.36), 5: Color(0.44, 0.34, 0.24), 9: Color(0.84, 0.44, 0.20)}},
	{"id": "mustard", "name": "Mustard", "say": "Bold. Somebody has to be.", "colors": {2: Color(0.80, 0.58, 0.16), 3: Color(0.30, 0.20, 0.14), 5: Color(0.28, 0.32, 0.40), 9: Color(0.22, 0.44, 0.50)}},
	{"id": "plum", "name": "Plum", "say": "For evenings.", "colors": {2: Color(0.40, 0.17, 0.38), 3: Color(0.93, 0.80, 0.70), 5: Color(0.24, 0.20, 0.28), 9: Color(0.94, 0.66, 0.42)}},
	{"id": "toad", "name": "Toadskin", "needs": "cave_cleared", "how": "Beat the Bogtoad Mother", "say": "It's not real toad. She checked.", "colors": {2: Color(0.34, 0.50, 0.20), 3: Color(0.90, 0.84, 0.52), 5: Color(0.40, 0.32, 0.20), 9: Color(0.95, 0.72, 0.30)}},
	{"id": "widow", "name": "Widow's Weeds", "needs": "race", "how": "Come first in the Regatta, once", "say": "Tansy says keep it. She has nine.", "colors": {2: Color(0.13, 0.11, 0.15), 3: Color(0.52, 0.44, 0.62), 4: Color(0.86, 0.84, 0.86), 5: Color(0.15, 0.13, 0.17), 9: Color(0.44, 0.32, 0.56)}},
	{"id": "redsail", "name": "Turncoat", "needs": "flagship_beaten", "how": "Beat Captain Redmane", "say": "It was his. Mind the cuffs, they've got powder in.", "colors": {2: Color(0.72, 0.10, 0.12), 3: Color(0.97, 0.80, 0.34), 4: Color(0.96, 0.94, 0.90), 5: Color(0.12, 0.11, 0.14), 9: Color(0.12, 0.11, 0.14)}},
	{"id": "rime", "name": "Hoarfrost", "needs": "jarl_beaten", "how": "Beat the Rime Jarl", "say": "Cold to the touch, for ever.", "colors": {2: Color(0.70, 0.84, 0.92), 3: Color(0.55, 0.95, 1.0, 1.5), 4: Color(0.94, 0.97, 1.0), 5: Color(0.36, 0.46, 0.58), 9: Color(0.30, 0.56, 0.74)}},
	{"id": "brass", "name": "Shift Work", "needs": "forge_beaten", "how": "Beat the Foreman", "say": "There's a pocket for a whistle. There's a whistle in it.", "colors": {2: Color(0.30, 0.24, 0.24), 3: Color(1.0, 0.70, 0.26, 1.3), 4: Color(0.78, 0.62, 0.40), 5: Color(0.24, 0.20, 0.20), 9: Color(1.0, 0.46, 0.16, 1.2)}},
	{"id": "many", "name": "The Long Dark", "needs": "many_beaten", "how": "Beat Old Many", "say": "It still smells of it. Eight sleeves, originally.", "colors": {2: Color(0.25, 0.09, 0.22), 3: Color(0.95, 0.58, 0.54), 4: Color(0.86, 0.70, 0.70), 5: Color(0.17, 0.10, 0.18), 9: Color(0.97, 0.62, 0.50)}},
	{"id": "squall", "name": "After the Storm", "needs": "boss_defeated", "how": "Beat the Squall King", "say": "It crackles when you take it off.", "colors": {2: Color(0.18, 0.18, 0.42), 3: Color(0.50, 1.0, 0.94, 1.8), 4: Color(0.80, 0.88, 0.96), 5: Color(0.14, 0.14, 0.26), 9: Color(0.56, 1.0, 0.95, 1.3)}},
]
const HATS := ["Straw Hat", "Sailor Cap", "Ember Circlet", "Tricorn", "Horned Helm", "Wolf Hood", "Bo's Bowler", "Diver's Helm", "Admiral's Bicorne", "Loft's Flying Cap", "Woolly Hat", "Party Hat", "Judge's Wig", "Paper Crown", "Gale Crown"]


static func coat(id: String) -> Dictionary:
	for c in COATS:
		if c.id == id:
			return c
	return COATS[0]


static func yours(main: Node, c: Dictionary) -> bool:
	match str(c.get("needs", "")):
		"": return true
		"race": return main.regatta.wins() > 0
		_: return bool(main.get(c.needs))


static func open(main: Node, on_row := 0) -> void:
	var rows: Array = []
	for c in COATS:
		var mine := yours(main, c)
		rows.append({"text": c.name, "extra": "wearing it" if main.outfit == c.id else ("" if mine else c.how), "price": 0, "note": c.say, "can": mine})
	var hats: Array = HATS.filter(func(h): return main.hat_unlocked(h))
	for h in hats:
		rows.append({"text": h, "extra": "wearing it" if main.hat == h else "hat", "price": 0, "note": "A hat. You know how they work.", "can": true})
	if main.hat != "":
		rows.append({"text": "No hat", "extra": "", "price": 0, "note": "Let it blow about.", "can": true})
	rows.append("Shut the door")
	main.open_dialog("The Wardrobe", ["Coats on the left, hats on the right, moths in the middle."], rows, func(k: int):
		if k < COATS.size():
			if yours(main, COATS[k]):
				main.outfit = COATS[k].id
				main.player.set_coat(main.player.coat_level)
		elif k < COATS.size() + hats.size():
			main.hat = hats[k - COATS.size()]
			main.apply_hat()
		elif main.hat != "" and k == COATS.size() + hats.size():
			main.hat = ""
			main.apply_hat()
		else:
			main.save_game()
			return
		main.play_sfx("chime")
		main.save_game()
		open.call_deferred(main, k))
	main.hud.dialog_choice = clampi(on_row, 0, rows.size() - 1)
