extends Node3D
## What it sounds like to be where you are: the ground under your boots, whatever's calling, and the
## place itself, going round and round underneath. The sounds are made by tools/make_ambience.py.

const Land = preload("res://scripts/land.gd")
const VOICES := 14
const SNOWY := ["Rimehold", "Wolf Skerry", "The Calving"]
const BARE := ["Rimehold", "Wolf Skerry", "The Calving", "Emberwick Isle", "Lanternmire", "Storm Isle", "Driftmarket", "The Lodger"]
# how loud each place's own noise is, in dB, when you're right in it
const BEDS := {"bed_leaves": -9.0, "bed_shore": -5.0, "bed_night": -10.0, "bed_high": -7.0, "bed_ember": -6.0, "bed_snow": -6.0, "bed_bog": -7.0,
	"bed_cave": -9.0, "bed_forge": -8.0, "bed_rain": -4.0, "bed_town": -7.0, "bed_under": -8.0, "bed_hull": -6.0,
	"bed_fire": -9.0, "bed_roof": -7.0, "bed_mill": -9.0, "bed_pub": -11.0}
# Who you can hear and never see: by day, by night, and how many seconds between.
const WOODS := {"day": ["song1", "song1", "song2", "song3", "song4", "song4", "song5", "cuckoo", "woodpecker"], "night": ["owl"], "every": 6.5}
const CALLS := {
	"Gull Rock": {"day": ["gull", "gull", "gull", "song5"], "night": ["owl", "gull"], "every": 5.0},
	"Windspire Islet": {"day": ["gull", "song2", "song5"], "night": ["owl"], "every": 8.0},
	"Hookspire": {"day": ["gull", "gull", "crow", "song5"], "night": ["owl"], "every": 7.0},
	"Redsail Fort": {"day": ["crow", "crow", "gull", "fanfare"], "night": ["crow", "owl"], "every": 9.0},
	"Wreckers' Reach": {"day": ["gull", "crow", "creak2", "buoy"], "night": ["owl", "creak2", "buoy"], "every": 7.0},
	"Driftmarket": {"day": ["gull", "creak0", "buoy", "clink"], "night": ["creak1", "buoy"], "every": 6.0},
	"Emberwick Isle": {"day": ["steam", "steam", "crow"], "night": ["steam"], "every": 8.0},
	"Lanternmire": {"day": ["gurgle", "gurgle", "ribbit", "kraak"], "night": ["gurgle", "owl", "ribbit"], "every": 6.0},
	"Rimehold": {"day": ["icegroan"], "night": ["icegroan"], "every": 15.0},
	"Wolf Skerry": {"day": ["icegroan"], "night": ["icegroan"], "every": 17.0},
	"The Calving": {"day": ["icegroan", "icegroan", "chime_ice"], "night": ["icegroan"], "every": 10.0},
	"Clinker's Rock": {"day": ["clink", "song3", "gull"], "night": ["owl"], "every": 8.0},
}
const AFLOAT := {"day": ["gull", "gull", "buoy"], "night": ["buoy"], "every": 15.0}
const UNDER := {"day": ["drip0", "drip1"], "night": ["drip0", "drip1"], "every": 5.0}

static var _all := {}

var main: Node
var voices: Array = []
var turn := 0
var beds := {}
var want := {}
var echo: AudioEffectReverb
var echo_at := -1
var look_t := 0.0
var call_t := 3.0
var isle := ""                 # what you're on or off
var isl: Dictionary = {}
var coast := -999.0            # how far inland you are; less than nothing is out to sea
var sea_shift := 0.0           # how much quieter the open sea is from here
var gone := 0.0                # how far since the last footfall
var foot := 0
var air := 0.0
var fell := 0.0
var under := ""                # what you're walking on
var creak_t := 4.0
var was_heading := 0.0
var mouth: AudioStreamPlayer
var words := 0                 # how much is left to say
var word_t := 0.0
var pitch := 1.0
var pace := 0.12


static func _open() -> void:
	if not _all.is_empty():
		return
	var raw := FileAccess.get_file_as_bytes("res://audio/ambience.dat")
	var n := raw.decode_u32(4)
	var book: Dictionary = JSON.parse_string(raw.slice(8, 8 + n).get_string_from_utf8())
	for k in book:
		var q: Array = book[k]
		var s := AudioStreamWAV.new()
		s.format = AudioStreamWAV.FORMAT_IMA_ADPCM
		s.mix_rate = raw.decode_u32(0)
		s.data = raw.slice(8 + n + int(q[0]), 8 + n + int(q[0]) + int(q[1]))
		if int(q[2]) == 1:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = (int(q[1]) - 4) * 2
		_all[k] = s


func _ready() -> void:
	_open()
	for i in VOICES:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.unit_size = 7.0
		p.max_distance = 70.0
		p.attenuation_filter_cutoff_hz = 9000.0
		p.panning_strength = 0.8
		add_child(p)
		voices.append(p)
	for b in BEDS:
		var p := AudioStreamPlayer.new()
		p.stream = _all[b]
		p.bus = "SFX"
		p.volume_db = -80.0
		add_child(p)
		beds[b] = p
		want[b] = 0.0
	mouth = AudioStreamPlayer.new()
	mouth.bus = "SFX"
	mouth.volume_db = -9.0
	add_child(mouth)
	echo = AudioEffectReverb.new()
	echo.room_size = 0.7
	echo.damping = 0.45
	echo.wet = 0.16
	echo.dry = 1.0
	echo.hipass = 0.12


func has(n: String) -> bool:
	return _all.has(n)


func note(n: String, pos: Vector3, high: float, louder := 0.0) -> void:
	## The same, but in tune.
	at(n, pos, louder)
	voices[(turn + VOICES - 1) % VOICES].pitch_scale = high


func at(n: String, pos: Vector3, louder := 0.0, reach := 70.0) -> void:
	## Somebody, over there.
	var s: AudioStream = _all.get(n, main.sfx.get(n))
	if s == null or main.cam_rig == null or main.cam_rig.global_position.distance_to(pos) > reach:
		return
	var p: AudioStreamPlayer3D = voices[turn]
	for i in VOICES:
		# Anybody who isn't already busy.
		if not voices[(turn + i) % VOICES].playing:
			p = voices[(turn + i) % VOICES]
			break
	turn = (turn + 1) % VOICES
	p.stream = s
	p.global_position = pos
	p.volume_db = louder
	p.max_distance = reach
	p.pitch_scale = randf_range(0.93, 1.07)
	p.play()


const HIGH := ["Nettie", "Wren", "Ishbel", "Tamsin", "Halla", "Mags", "Zuzu", "Nyx", "Clinker", "Crake", "Tess", "Vesper"]
const LOW := ["Brine", "Marlo", "Redmane", "Toby", "Laird", "Bo", "Muckle"]


func speak(who: String, said: String) -> void:
	## Nobody on the Isles moves their mouth and nothing comes out. It isn't words. It's near enough.
	if float(main.settings.get("voices", 1.0)) < 0.5 or who == "" or said == "" or said.begins_with("(") or who.begins_with("~") or ["Board", "Poster", "Notice", "Sign", "Down There", "Log", "Plaque"].any(func(w): return who.contains(w)):
		words = 0
		return
	var h := absi(who.hash())
	pitch = 0.92 + 0.36 * float(h % 23) / 22.0
	if HIGH.any(func(n): return who.contains(n)):
		pitch = 1.45 + 0.25 * float(h % 11) / 10.0
	elif LOW.any(func(n): return who.contains(n)):
		pitch = 0.74 + 0.10 * float(h % 11) / 10.0
	if who.contains("Nettie"):
		pitch = 2.0
	pace = 0.105 + 0.045 * float((h / 7) % 9) / 8.0
	words = clampi(said.length() / 11, 2, 11)
	word_t = 0.0


func here(n: String, louder := 0.0) -> void:
	at(n, main.cam_rig.global_position + Vector3(0, -0.5, 0), louder)


func _process(delta: float) -> void:
	if main.player == null or main.cam_rig == null:
		return
	look_t -= delta
	if look_t <= 0.0:
		look_t = 0.25
		_where_are_we()
		_mix()
	for b in beds:
		var p: AudioStreamPlayer = beds[b]
		var w: float = want[b]
		if w > 0.01 and not p.playing:
			p.play(randf() * 9.0)
		var to: float = BEDS[b] + linear_to_db(maxf(w, 0.0001))
		p.volume_db = lerpf(p.volume_db, maxf(to, -80.0), clampf(delta * 1.8, 0.0, 1.0))
		if w <= 0.01 and p.playing and p.volume_db < -58.0:
			p.stop()
	if main.state == "title" or get_tree().paused:
		return
	if words > 0:
		word_t -= delta
		if word_t <= 0.0:
			words -= 1
			word_t = pace * randf_range(0.85, 1.5) + (0.14 if randf() < 0.14 else 0.0)
			mouth.stream = _all["syl%d" % (randi() % 8)]
			mouth.pitch_scale = pitch * randf_range(0.90, 1.12) * (0.86 if words == 0 else 1.0)
			mouth.play()
	_walk(delta)
	_hull(delta)
	call_t -= delta
	if call_t <= 0.0:
		_somebody_calls()


func _where_are_we() -> void:
	var p: Vector3 = main.player.global_position
	isle = ""
	isl = {}
	coast = -999.0
	if main.in_cave:
		return
	for one in main.islands:
		if one.name == "":
			continue
		var c := Land.reach(one, p) - Vector2(p.x - one.pos.x, p.z - one.pos.z).length()
		if c > coast:
			coast = c
			if c > -34.0:
				isle = one.name
				isl = one


func _mix() -> void:
	for b in want:
		want[b] = 0.0
	var p: Node3D = main.player
	var y: float = p.global_position.y
	sea_shift = 0.0
	if main.state == "title":
		_indoors(false)
		return
	if main.indoors.inside != "":
		for b in main.indoors.beds:
			want[b] = main.indoors.beds[b]
		if not main.indoors.under_ground():
			want.bed_roof = main.rain
			want.bed_night = 0.12 * main.night
		_indoors(false)
		return
	if main.in_cave:
		var wet: bool = p.diving
		var forge: bool = main.underforge != null and main.underforge.global_position.distance_to(p.global_position) < 170.0
		if wet:
			want.bed_under = 1.0
		elif forge:
			want.bed_forge = 1.0
		else:
			want.bed_cave = 1.0
		_indoors(not wet)
		return
	_indoors(false)
	var night: float = main.night
	var high := smoothstep(16.0, 46.0, y)
	var low := 1.0 - high
	var ashore: float = clampf((coast + 6.0) / 12.0, 0.0, 1.0) * low
	want.bed_high = clampf(high + (0.45 if main.falls.wire or main.rope.swinging else 0.0), 0.0, 1.0)
	want.bed_rain = main.rain * lerpf(1.0, 0.3, high)
	want.bed_shore = clampf(1.0 - absf(coast - 1.0) / 17.0, 0.0, 1.0) * low if isle != "Driftmarket" else 0.0
	if isle != "":
		if isle in SNOWY:
			want.bed_snow = clampf((coast + 30.0) / 34.0, 0.0, 1.0) * low
		elif isle == "Emberwick Isle":
			want.bed_ember = clampf((coast + 34.0) / 44.0, 0.0, 1.0) * low
		elif isle == "Lanternmire":
			want.bed_bog = ashore
			want.bed_night = ashore * night * 0.7
		elif not isle in BARE:
			want.bed_leaves = ashore * lerpf(0.75, 0.45, night) * (1.0 - 0.5 * main.rain)
			want.bed_night = ashore * smoothstep(0.35, 0.8, night) * (1.0 - main.rain)
	want.bed_town = clampf(float(main.driftmarket.near) * 1.2, 0.0, 1.0) * low * lerpf(1.0, 0.4, night) if main.driftmarket != null else 0.0
	if p.in_boat:
		want.bed_hull = 0.35 + 0.65 * clampf(absf(main.boat.speed) / 12.0, 0.0, 1.0)
	# The sea's still there. It's only that there's an island in the way.
	sea_shift = -9.0 * clampf(coast / 22.0, 0.0, 1.0) - 14.0 * high


func _indoors(on: bool) -> void:
	var bus := AudioServer.get_bus_index("SFX")
	if on == (echo_at >= 0) or bus < 0:
		return
	if on:
		AudioServer.add_bus_effect(bus, echo)
		echo_at = 0
		return
	for i in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
		if AudioServer.get_bus_effect(bus, i) == echo:
			AudioServer.remove_bus_effect(bus, i)
	echo_at = -1


func _exit_tree() -> void:
	_indoors(false)


func _somebody_calls() -> void:
	var p: Vector3 = main.player.global_position
	var set_: Dictionary = {}
	if main.indoors.inside != "":
		# A house has a bit of a stretch now and then.
		call_t = randf_range(9.0, 22.0)
		at("creak%d" % (randi() % 3), p + Vector3(randf_range(-4, 4), 2.6, randf_range(-4, 4)), -12.0)
		return
	if main.in_cave:
		set_ = UNDER if not main.player.diving else {}
	elif p.y > 40.0:
		set_ = {}
	elif coast > -4.0 and isle != "":
		set_ = CALLS.get(isle, {} if isle in BARE else WOODS)
	else:
		set_ = AFLOAT
	call_t = randf_range(0.5, 1.5) * float(set_.get("every", 6.0))
	if set_.is_empty() or main.rain > 0.6:
		return
	var who: Array = set_.night if main.night > 0.55 else set_.day
	if main.night > 0.55:
		call_t *= 2.2
	var a := randf() * TAU
	var far := randf_range(9.0, 24.0) if set_ != AFLOAT else randf_range(22.0, 48.0)
	at(who[randi() % who.size()], p + Vector3(cos(a) * far, randf_range(2.0, 7.0), sin(a) * far), 3.0)


# ---------------------------------------------------------------- boots

func ground_under() -> String:
	var p: Node3D = main.player
	var y: float = p.global_position.y
	if main.in_cave:
		return main.indoors.floor_of if main.indoors.inside != "" else "stone"
	if y < main.wave_height(p.global_position.x, p.global_position.z) + 0.02:
		return "wet"
	if isl.is_empty() or not isl.has("land") or isl.land.is_empty():
		return "wood"
	var g: float = Land.ground(isl, p.global_position)
	# The middle of an isle sits a bit proud of what the chart thinks.
	if y > maxf(g, 1.9 if Vector2(p.global_position.x - isl.pos.x, p.global_position.z - isl.pos.z).length() < isl.r * 0.72 else -9.0) + 0.55:
		return "wood" if y < 12.0 else "stone"
	if isle in SNOWY:
		return "snow"
	if isle == "Emberwick Isle":
		return "ash"
	if isle == "Lanternmire":
		return "wet" if y < 1.2 else "grass"
	return "sand" if g < 1.55 else ("stone" if p.is_on_floor() and p.get_floor_normal().y < 0.80 else "grass")


func _walk(delta: float) -> void:
	var p: Node3D = main.player
	if p.in_boat or p.swimming or p.diving or p.cart != null or main.state != "play":
		air = 0.0
		return
	if not p.is_on_floor():
		air += delta
		fell = minf(fell, p.velocity.y)
		return
	if air > 0.30:
		under = ground_under()
		at(under + str(randi() % 3), p.global_position, -3.0)
		if fell < -9.0:
			at("land", p.global_position, -2.0)
		gone = 0.0
	air = 0.0
	fell = 0.0
	var v := Vector2(p.velocity.x, p.velocity.z).length()
	if v < 0.8 or p.roll_timer > 0.0:
		gone = 0.9
		return
	gone += v * delta
	# Longer strides the faster you go.
	if gone < (0.85 + 0.13 * v) * (1.35 if p.riding else 1.0):
		return
	gone = 0.0
	foot = (foot + 1 + randi() % 2) % 3
	under = ground_under()
	at("%s%d" % [under, foot], p.global_position, -11.0 + minf(v, 8.0) * 0.6 + (5.0 if p.riding else 0.0))


func _hull(delta: float) -> void:
	## A boat's never quiet. It's always telling somebody something.
	if not main.player.in_boat:
		return
	var b: Node3D = main.boat
	creak_t -= delta * (0.6 + absf(b.speed) * 0.10 + main.rain)
	var turned := absf(wrapf(b.heading - was_heading, -PI, PI)) / maxf(delta, 0.001)
	was_heading = b.heading
	if turned > 0.5:
		creak_t -= delta * 2.0
	if creak_t <= 0.0:
		creak_t = randf_range(4.0, 9.0)
		if randf() < 0.3 and absf(b.speed) > 3.0:
			at("flap%d" % (randi() % 2), b.global_position + Vector3.UP * 4.0, -3.0)
		else:
			at("creak%d" % (randi() % 3), b.global_position + Vector3.UP * 1.5, -5.0)
