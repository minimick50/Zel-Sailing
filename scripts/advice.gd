extends RefCounted
## One line of advice for whatever knocked you out, by the name of its script.

const FOR := {
	"enemy": "Bogtoads pause before they hop. Hit them then.",
	"queen": "Put a shield in the way of that tongue and she's stuck to it. When she leaps, get out from under the shadow, then hit her while she's winded.",
	"crab": "Crabs spit from a distance. Swing at the foam to bat it back, or raise your shield.",
	"divebird": "Divebirds swoop in a straight line. Step aside, or swing just as they arrive.",
	"shellback": "Block a Shellback's charge with your shield (hold F), then strike while it's dizzy.",
	"mossguard": "A Mossguard's shield only covers the front. Get round behind it while it turns.",
	"pirate": "Block a pirate's slash with your shield (hold F) and he'll stagger, wide open.",
	"captain": "Redmane parries plain swings. Block a slash, or shove him on the windup, then lay in. When the pistol comes up, step aside at the last.",
	"musketeer": "See a thin red line? Roll. Then rush in while the musket reloads.",
	"rimewolf": "Wolves crouch before they leap. Roll sideways, not back.",
	"sporeling": "Pop Sporelings before they reach you. One hit does it.",
	"barnacle": "Pull a plate off the Barnacle King with a rope, then hit the soft bit while it reels. When both claws go up, get ready to jump.",
	"jarl": "Step aside when the Jarl brings the axe down, then strike while it's stuck.",
	"gulper": "Keep back when Old Gulper breathes in. Strike while he's flat on his belly.",
	"thunderhawk": "Block the Thunderhawk's dive, or its rake along the ground, with your shield. It'll crash, and then it's your turn. Lightning? Keep walking.",
	"boss": "When the Squall King leaps, jump over his shockwave. Strike where he lands.",
	"spinejack": "Don't punch a Spinejack while it's bristling. Shoot it, or let it roll past and hit it when it goes soft.",
	"burrowmaw": "When the hump in the ground stops moving, you should start. Hit it while it's up looking round.",
	"hushlight": "Bat a Hushlight's light back at it, or wait: after three it has to rest.",
	"powdermonkey": "Bat a Powder Monkey's bomb back while it's in the air, or shoot it from where you are.",
	"ironshell": "When the Ironshell spins, stand your ground with your shield up. It'll be giddy after.",
	"crake": "Don't swing at the Admiral's guard. Wait for her thrust, turn it aside, then strike.",
	"undermanager": "Whatever the Undermanager sticks in the rails stays stuck for a bit. That's when to shoot him. And if he hands you something fizzing, hand it back.",
	"loft": "Loft can't stand an edge. Knock him to the rail, or rope him, or let the ship do it when she goes over, and he'll be no use to anybody.",
	"airship": "The Overhang's guns are set for the height you're at. Go up or down the moment you see the red, and shoot them, or drop something on them.",
	"mothilda": "Mothilda can't leave a lit lamp alone. Light one, stand back, and go for her while she's bumping her head on it. Then stand back again.",
	"mothlet": "Small moths have to come down to nibble. That's your chance.",
	"adjudicator": "The Adjudicator only sets you things you've done before. Jump the ring, stand still when it says so, and when the jury hums, play it back to them.",
	"laird": "The Laird can't stop once he's going. Stand in front of a stone, and then don't.",
	"foreman": "Get the Foreman under a quench tank and turn the wheel. Cold water stops him dead.",
	"apprentice": "An Apprentice's hammer sticks where it lands. That's your moment.",
	"sexton": "Nothing gets through the Sexton's shell until you ring a bell right beside it.",
	"committee": "Wasps can't find you after a roll, and they won't swim. Shoot the nest, or walk up and hit it while they're wondering where you went.",
	"bees": "Wasps can't find you after a roll, and they won't swim. Shoot the nest, or walk up and hit it while they're wondering where you went.",
	"jackdaw": "Jackdaws only want your money. Put a shield in the way, or shoot it down and have it all back.",
	"lateshift": "Knock a Late Shift man down and he'll get up again. Hit him once more while he's in bits.",
	"snowman": "Snowmen don't move while you're looking at them. Keep them all in front of you, and hit one while it's only snow.",
	"drummer": "While the drum's going they don't stop for breath. Get the drummer first.",
	"sea": "Snapfins love a swimmer. Stay in the boat where the water's deep.",
}
const PLAIN := "Hold F to raise your shield, and roll with Shift when it won't do."


static func about(foe: String) -> String:
	return FOR.get(foe, PLAIN)


static func who_hit(player: Node3D, push: Vector3) -> String:
	## The foe nearest to where the blow came from.
	var from := -Vector3(push.x, 0, push.z).normalized() if Vector2(push.x, push.z).length() > 0.01 else Vector3.ZERO
	if player.swimming:
		return "sea"
	var best := ""
	var best_d := 16.0
	for e in player.get_tree().get_nodes_in_group("enemies"):
		var d: Vector3 = e.global_position - player.global_position
		d.y *= 0.5
		var far := d.length()
		if far > 0.5 and from != Vector3.ZERO:
			far *= 1.6 - 0.6 * from.dot(d / far)
		if far < best_d:
			best_d = far
			best = e.get_script().resource_path.get_file().get_basename()
	return best
