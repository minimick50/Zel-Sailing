extends "res://scripts/work.gd"
## The Bakehouse. Four sorts of loaf of a morning, out of six, and each one's good for something till
## the next.

const LOAVES := {
	"cob": ["The Cob", 12, "It sits in you like a stone. Three points tougher till morning."],
	"long": ["The Long One", 14, "It hangs out of the bag at the back. Whatever you swing lands harder till morning."],
	"runner": ["The Seeded Runner", 12, "It's got a lot of seeds in it, and so do birds, and look at birds. Quicker on your feet till morning."],
	"bun": ["The Sticky Bun", 10, "It's on your hands now. You'll climb a rope like it owes you money, till morning."],
	"lucky": ["The Lucky Dip", 16, "There's a doubloon in one of the slices. There's generally one in whoever you hit, as well. More money off everybody till morning."],
	"burnt": ["The Burnt One", 0, "Nobody wants it. It's free. It tastes of Wednesday. (It does nothing at all.)"],
}
const TALK := ["\"Morning. It's hot. Everything's hot. Don't lean on that.\"", "\"The hens get the crusts. The hens get a SAY.\"", "\"There's a knack to it. The knack's getting up at three.\"", "\"If you hear a bang, that's the rye.\""]

var fire: OmniLight3D


func build() -> void:
	piece("wk_oven", Vector3.ZERO, 0.0, 1.0, {14: Color(0.78, 0.42, 0.30), 5: Color(1.0, 0.62, 0.26, 2.2), 13: Color(0.80, 0.56, 0.28)})
	round_(1.30, 2.0, Vector3(0, 1.0, 0.72))
	solid(Vector3(3.6, 0.96, 0.62), Vector3(0, 0.48, -1.22))
	for s in [-1.0, 1.0]:
		round_(0.08, 2.3, Vector3(1.72 * s, 1.15, -1.55))
	who("mags", "stir", Vector3(0.75, 0, -0.42), 0.0, {2: Color(0.93, 0.92, 0.88)})
	smoke(Vector3(0, 3.6, 1.05), Color(0.92, 0.90, 0.86, 0.45), 10, 1.0)
	fire = glow(Vector3(0, 1.0, -0.4), Color(1.0, 0.60, 0.28), 6.0, 1.2)
	label("BREAD", Vector3(0, 2.52, -1.70), 0.0070)
	spot(Vector3(0, 0.6, -2.2), 2.1, "E  See what's come out", _counter)


func idle(_delta: float) -> void:
	fire.light_energy = 1.1 + 0.25 * sin(main.time * 9.0) + 0.15 * sin(main.time * 23.0)


func on_sale() -> Array:
	var g := RandomNumberGenerator.new()
	g.seed = 71 + main.day_count * 7919
	var all: Array = ["cob", "long", "runner", "bun", "lucky"]
	all.remove_at(g.randi() % all.size())
	all.remove_at(g.randi() % all.size())
	return all + ["burnt"]


func _counter() -> void:
	var had: String = works.loaf()
	if had != "":
		main.open_dialog("Mags", ["\"You've HAD yours. %s. One each, till tomorrow, or there's a queue, and then there's a fight, and it's bread.\"" % LOAVES[had][0]])
		return
	var sale := on_sale()
	var rows: Array = []
	for k in sale:
		var q: Array = LOAVES[k]
		rows.append({"text": q[0], "price": q[1], "note": q[2], "can": main.glass >= q[1]})
	rows.append("Just smelling")
	main.open_dialog("Mags", [TALK[main.day_count % TALK.size()]], rows, func(c: int):
		if c < sale.size():
			eat(sale[c]))


func eat(k: String) -> void:
	var q: Array = LOAVES[k]
	if main.glass < q[1]:
		return
	main.glass -= q[1]
	works.today["loaf"] = k
	main.crew.refresh()
	main.play_sfx("heart")
	main.hud.show_message("%s. %s" % [q[0], q[2]], 4.5)
	main.save_game()
