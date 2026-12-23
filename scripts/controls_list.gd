extends RefCounted
## Every control, and which of them matter right now.

const Keys = preload("res://scripts/key_names.gd")


static func rows(main: Node, aboard: bool, everything := false) -> Array:
	## [[keys], what it does]. Without `everything`, only what you can use today.
	var out: Array = []
	if aboard:
		out = [[["W", "S"], "Raise, lower the sail"], [["A", "D"], "Turn the wheel"], [["R"], "Anchor"], [["Click"], "Fire the swivel gun"], [["H"], "Patch a hole (hold)"], [["E"], "Leave the boat"]]
		if everything or main.chain_shot > 0 or main.fire_shot > 0:
			out.append([["B"], "Change shot"])
		if everything or main.has_harpoon:
			out.append([["X"], "Harpoon (hold to reel)"])
		if everything or main.has_broadside:
			out.append([["Q"], "Broadside"])
		if everything or (main.shanty and main.shanty.can_sing()):
			out.append([["Space"], "Sing with the crew"])
		if everything or main.has_conch:
			out.append([["T"], "Tide Conch"])
	else:
		out = [[["WASD"], "Move"], [["Mouse"], "Look"], [["Space"], "Jump"], [["Click"], "Sword (hold to spin)"], [["Shift"], "Roll"], [["F"], "Shield (hold)"], [["C"], "Lock on"], [["E"], "Talk, read, board"]]
		if everything or main.weapons.has_any():
			out.append([["Right click"], "Aim, then click to fire"])
		if everything or main.weapons.owned.size() > 1:
			out.append([["1-7"], "Switch guns"])
		if everything or main.has_boomerang:
			out.append([["Q"], "Boomerang"])
		if everything or main.has_bombs:
			out.append([["G"], "Bomb"])
		if everything or main.has_grapple:
			out.append([["X"], "Grapple Hook"])
	if not aboard and (everything or main.might.arms.size() > 1):
		out.append([["R"], "Change blade"])
	if not aboard and (everything or not main.galley.bag.is_empty()):
		out.append([["T"], "Eat a packed meal"])
	if not aboard and not everything and main.has_glider:
		out.append([["Space"], "Hold in the air to glide" + (", tap for Second Wind" if main.falls.second_wind else "")])
	if not aboard and (everything or main.laird_beaten):
		out.append([["Y"], "Whistle for the Laird"])
	if everything or main.fort_freed:
		out.append([["Z"], "Spyglass"])
	if everything:
		out.append([["P"], "Take a picture"])
	else:
		out.append([["M"], "Sea chart"])
	return out


static func caps(keys: Array, aboard: bool) -> Array:
	## The same keys as they should read on the device in use, with no repeats.
	var out: Array = []
	for k in keys:
		var n := "D-pad right" if k == "1-7" and Keys.pad else Keys.one(k, aboard)
		if not out.has(n):
			out.append(n)
	return out
