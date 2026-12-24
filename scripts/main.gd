extends Node3D
## Builds the world (sea, islands, sky), spawns everything and runs the game rules.

const FX = preload("res://scripts/fx.gd")
const Toon = preload("res://scripts/toon.gd")
const Join = preload("res://scripts/join.gd")
const Landform = preload("res://scripts/landform.gd")
const Beasts = preload("res://scripts/beasts.gd")
const PlayerScript = preload("res://scripts/player.gd")
const BoatScript = preload("res://scripts/boat.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const PickupScript = preload("res://scripts/pickup.gd")
const CameraRigScript = preload("res://scripts/camera_rig.gd")
const HudScript = preload("res://scripts/hud.gd")
const NpcScript = preload("res://scripts/npc.gd")
const ChestScript = preload("res://scripts/chest.gd")
const BarrelScript = preload("res://scripts/barrel.gd")
const BossScript = preload("res://scripts/boss.gd")
const CannonballScript = preload("res://scripts/cannonball.gd")
const SnapfinScript = preload("res://scripts/snapfin.gd")
const CrabScript = preload("res://scripts/crab.gd")
const UpdraftScript = preload("res://scripts/updraft.gd")
const PuzzleScript = preload("res://scripts/crystal_puzzle.gd")
const SalvageScript = preload("res://scripts/salvage.gd")
const TuftScript = preload("res://scripts/tuft.gd")
const DummyScript = preload("res://scripts/dummy.gd")
const FishingScript = preload("res://scripts/fishing.gd")
const BoomerangScript = preload("res://scripts/boomerang.gd")
const TargetScript = preload("res://scripts/target.gd")
const DivebirdScript = preload("res://scripts/divebird.gd")
const ShellbackScript = preload("res://scripts/shellback.gd")
const GhostshipScript = preload("res://scripts/ghostship.gd")
const TidecoilScript = preload("res://scripts/tidecoil.gd")
const KrakenScript = preload("res://scripts/kraken.gd")
const VaultScript = preload("res://scripts/vault.gd")
const PirateScript = preload("res://scripts/pirate.gd")
const FortTowerScript = preload("res://scripts/forttower.gd")
const GalleryScript = preload("res://scripts/gallery.gd")
const SloopScript = preload("res://scripts/sloop.gd")
const MossguardScript = preload("res://scripts/mossguard.gd")
const MerchantShipScript = preload("res://scripts/merchantship.gd")
const FlagshipScript = preload("res://scripts/flagship.gd")
const BrazierScript = preload("res://scripts/brazier.gd")
const BrambleScript = preload("res://scripts/bramble.gd")
const WeaponsScript = preload("res://scripts/weapons.gd")
const EMBER_POS := Vector3(-205, 0, 35)
const REACH_POS := Vector3(90, 0, -255)
const MusketeerScript = preload("res://scripts/musketeer.gd")
const FLAGSHIP_POS := Vector3(240, 0, -115)
const GrappleScript = preload("res://scripts/grapple.gd")
const HoldScript = preload("res://scripts/hold.gd")
const HOOK_C := Vector3(225, 0, 45)
const HOOK_PILLARS := [[Vector3(20, 0, -14), 7.0, 2.6], [Vector3(33, 0, -30), 12.0, 2.4], [Vector3(22, 0, -46), 17.0, 2.4], [Vector3(4, 0, -53), 23.0, 3.6]]
const FORT_C := Vector3(165, 0, -150)
const TOWER_SPOTS := [Vector3(-30, 0, 6), Vector3(-16, 0, 26), Vector3(8, 0, 29)]
const V_TRIM_COLOR := Color(0.95, 0.6, 0.45)
const VAULT_HATCH := Vector3(13.0, 1.85, 135.0)
const DungeonScript = preload("res://scripts/dungeon.gd")
const WhirlpoolScript = preload("res://scripts/whirlpool.gd")
const DolphinsScript = preload("res://scripts/dolphins.gd")
const WhaleScript = preload("res://scripts/whale.gd")
const WaterspoutScript = preload("res://scripts/waterspout.gd")
const SeaStackScript = preload("res://scripts/seastack.gd")
const BombScript = preload("res://scripts/bomb.gd")
const CrackRockScript = preload("res://scripts/crackrock.gd")
const ArenaScript = preload("res://scripts/arena.gd")
const SkyTempleScript = preload("res://scripts/skytemple.gd")
const StormIsleScript = preload("res://scripts/stormisle.gd")
const CargoScript = preload("res://scripts/cargo.gd")
const CachesScript = preload("res://scripts/caches.gd")
const SquallScript = preload("res://scripts/squall.gd")
const CaptainShipScript = preload("res://scripts/captain_ship.gd")
const RimeholdScript = preload("res://scripts/rimehold.gd")
const LanternmireScript = preload("res://scripts/lanternmire.gd")
const DriftmarketScript = preload("res://scripts/driftmarket.gd")
const IsleLore = preload("res://scripts/isle_lore.gd")
const DressScript = preload("res://scripts/dress.gd")
const DeepScript = preload("res://scripts/deep.gd")
const HarpoonScript = preload("res://scripts/harpoon.gd")
const LessonScript = preload("res://scripts/lesson.gd")
const GunsightScript = preload("res://scripts/gunsight.gd")
const HitmarksScript = preload("res://scripts/hitmarks.gd")
const Advice = preload("res://scripts/advice.gd")
const BigGameScript = preload("res://scripts/biggame.gd")
const CastawaysScript = preload("res://scripts/castaways.gd")
const CrewScript = preload("res://scripts/crew.gd")
const PrizeScript = preload("res://scripts/prize.gd")
const TideScript = preload("res://scripts/tide.gd")
const ShantyScript = preload("res://scripts/shanty.gd")
const ConsortScript = preload("res://scripts/consort.gd")
const RenownScript = preload("res://scripts/renown.gd")
const QuietScript = preload("res://scripts/quiet.gd")
const StairScript = preload("res://scripts/stair.gd")
const MightScript = preload("res://scripts/might.gd")
const SmithyScript = preload("res://scripts/smithy.gd")
const LenswickScript = preload("res://scripts/lenswick.gd")
const HuntsScript = preload("res://scripts/hunts.gd")
const UnderforgeScript = preload("res://scripts/underforge.gd")
const MuckleScript = preload("res://scripts/muckle.gd")
const GalleyScript = preload("res://scripts/galley.gd")
const FavoursScript = preload("res://scripts/favours.gd")
const DaybookScript = preload("res://scripts/daybook.gd")
const HomesteadScript = preload("res://scripts/homestead.gd")
const RegattaScript = preload("res://scripts/regatta.gd")
const PhotoScript = preload("res://scripts/photo.gd")
const LodgerScript = preload("res://scripts/lodger.gd")
const RaiderScript = preload("res://scripts/raider.gd")
const EntranceScript = preload("res://scripts/entrance.gd")
const BellScript = preload("res://scripts/bell.gd")
const Land = preload("res://scripts/land.gd")
const PlacesScript = preload("res://scripts/places.gd")
const MainlandScript = preload("res://scripts/mainland.gd")
const FallsScript = preload("res://scripts/falls.gd")
const TrialsScript = preload("res://scripts/trials.gd")
const TrimmingsScript = preload("res://scripts/trimmings.gd")
const CampsScript = preload("res://scripts/camps.gd")
const TheatreScript = preload("res://scripts/theatre.gd")
const MeadowScript = preload("res://scripts/meadow.gd")
const UndergrowthScript = preload("res://scripts/undergrowth.gd")
const CrumbScript = preload("res://scripts/crumb.gd")
const BalloonScript = preload("res://scripts/balloon.gd")
const AirshipScript = preload("res://scripts/airship.gd")
const AtticScript = preload("res://scripts/attic.gd")
const ReefScript = preload("res://scripts/reef.gd")
const FaunaScript = preload("res://scripts/fauna.gd")
const ScenesScript = preload("res://scripts/scenes.gd")
const SendoffScript = preload("res://scripts/sendoff.gd")
const BenchesScript = preload("res://scripts/benches.gd")
const IndoorsScript = preload("res://scripts/indoors.gd")
const SoundscapeScript = preload("res://scripts/soundscape.gd")
const OpeningScript = preload("res://scripts/opening.gd")
const WildlifeScript = preload("res://scripts/wildlife.gd")
const HeightsScript = preload("res://scripts/heights.gd")
const Wardrobe = preload("res://scripts/wardrobe.gd")
const STRAY_SCRIPTS := {"spine": preload("res://scripts/spinejack.gd"), "maw": preload("res://scripts/burrowmaw.gd"), "hush": preload("res://scripts/hushlight.gd"), "monkey": preload("res://scripts/powdermonkey.gd"),
	"daw": preload("res://scripts/jackdaw.gd"), "wasps": preload("res://scripts/committee.gd"), "late": preload("res://scripts/lateshift.gd"), "snow": preload("res://scripts/snowman.gd"), "drum": preload("res://scripts/drummer.gd")}
# kind, isle, where on it, how far it wanders, what sort, and what has to be true for it to be there.
const STRAYS := [
	["spine", "Gull Rock", Vector3(6, 3, 5), 5.0, "", ""], ["spine", "Gull Rock", Vector3(-6, 3, 4), 5.0, "", ""],
	["maw", "Ruin Isle", Vector3(12, 3, 3), 6.0, "sand", ""], ["spine", "Ruin Isle", Vector3(-11, 3, -4), 5.0, "", ""],
	["spine", "Windspire Islet", Vector3(6, 3, 6), 5.0, "", ""], ["spine", "Windspire Islet", Vector3(-7, 3, 3), 5.0, "", ""],
	["maw", "Emberwick Isle", Vector3(8, 3, 8), 6.0, "ash", ""], ["maw", "Emberwick Isle", Vector3(-6, 3, -12), 5.0, "ash", ""],
	["monkey", "Hookspire", Vector3(7, 3, -3), 7.0, "", "!has_grapple"], ["spine", "Hookspire", Vector3(-7, 3, 7), 5.0, "", ""],
	["monkey", "Redsail Fort", Vector3(6, 3, 4), 5.0, "", "!fort_freed"], ["monkey", "Redsail Fort", Vector3(-6, 3, -3), 5.0, "", "!fort_freed"],
	["monkey", "Wreckers' Reach", Vector3(-7, 3, 7), 6.0, "", "!reach_cleared"], ["maw", "Wreckers' Reach", Vector3(9, 3, 7), 6.0, "sand", ""],
	["hush", "Lenswick", Vector3(-6.5, 3, -5), 6.5, "", ""], ["spine", "Lenswick", Vector3(6, 3, 8), 5.0, "", ""],
	["hush", "Lanternmire", Vector3(-10, 3, -6), 6.0, "", ""], ["hush", "Lanternmire", Vector3(10.5, 3, 4), 6.0, "", ""],
	["maw", "Rimehold", Vector3(12, 3, 1.5), 4.5, "snow", ""], ["maw", "Rimehold", Vector3(-6, 3, 8.5), 5.0, "snow", ""], ["hush", "Rimehold", Vector3(8, 3, 12), 5.5, "cold", ""],
	["maw", "Breezy Isle", Vector3(-19, 0, 6), 4.0, "sand", ""], ["spine", "Breezy Isle", Vector3(2, 0, -22), 5.0, "", ""],
	["spine", "Stone Isle", Vector3(20, 0, -5), 4.0, "", ""], ["spine", "Stone Isle", Vector3(-8, 0, 23), 4.5, "", ""],
	["spine", "Ruin Isle", Vector3(-6, 0, -30), 5.0, "", ""], ["maw", "Ruin Isle", Vector3(30, 0, 6), 3.6, "sand", ""],
	["spine", "Gull Rock", Vector3(-27, 0, -10), 6.0, "", ""], ["spine", "Gull Rock", Vector3(10, 0, -24), 4.0, "", ""],
	["spine", "The Plot", Vector3(22, 0, -14), 5.0, "", ""], ["hush", "Lenswick", Vector3(32, 0, 7), 5.0, "", ""], ["maw", "Lenswick", Vector3(20, 0, 40), 4.5, "sand", ""],
	["monkey", "Hookspire", Vector3(26, 0, 4), 6.0, "", ""], ["spine", "Hookspire", Vector3(9, 0, 25), 4.5, "", ""],
	["monkey", "Redsail Fort", Vector3(27, 0, -19), 5.5, "", "!fort_freed"], ["spine", "Redsail Fort", Vector3(-11, 0, -21), 4.0, "", ""],
	["maw", "Wreckers' Reach", Vector3(40, 0, 3), 4.0, "sand", ""], ["monkey", "Wreckers' Reach", Vector3(55, 0, 0), 3.6, "", ""], ["spine", "Wreckers' Reach", Vector3(-24, 0, 7), 4.0, "", ""],
	["maw", "Emberwick Isle", Vector3(-26, 0, -6), 4.5, "ash", ""], ["spine", "Emberwick Isle", Vector3(-18, 0, -25), 5.0, "", ""], ["maw", "Emberwick Isle", Vector3(-20, 0, 15), 4.5, "ash", ""],
	["hush", "Lanternmire", Vector3(-38, 0, -13), 4.5, "", ""], ["hush", "Lanternmire", Vector3(-20, 0, 20), 5.0, "", ""], ["hush", "Lanternmire", Vector3(0, 0, -26), 5.0, "", ""],
	["spine", "Clinker's Rock", Vector3(-8, 0, 18), 4.0, "", ""],
	["maw", "Rimehold", Vector3(-6, 0, -26), 5.0, "snow", ""], ["hush", "Rimehold", Vector3(-30, 0, -30), 5.0, "cold", ""], ["hush", "Rimehold", Vector3(-15, 0, -40), 3.6, "cold", ""],
	["maw", "Wolf Skerry", Vector3(22, 0, -13), 3.6, "snow", ""], ["hush", "The Calving", Vector3(-16, 0, -12), 5.0, "cold", ""],
	["daw", "Breezy Isle", Vector3(-12, 0, 9), 9.0, "", ""], ["daw", "Stone Isle", Vector3(12, 0, 4), 9.0, "", ""], ["daw", "Ruin Isle", Vector3(10, 0, -13), 9.0, "", ""], ["daw", "Gull Rock", Vector3(-13, 0, 12), 9.0, "", ""],
	["daw", "Lenswick", Vector3(-9, 0, 14), 9.0, "", ""], ["daw", "The Mainland", Vector3(14, 0, 22), 10.0, "", ""], ["daw", "The Mainland", Vector3(-18, 0, -33), 10.0, "", ""],
	["wasps", "Breezy Isle", Vector3(14, 0, 0), 8.0, "", ""], ["wasps", "Stone Isle", Vector3(-8, 0, 8), 8.0, "", ""], ["wasps", "Ruin Isle", Vector3(-13, 0, 9), 8.0, "", ""], ["wasps", "Lenswick", Vector3(11, 0, -9), 8.0, "", ""],
	["wasps", "The Mainland", Vector3(12, 0, -12), 9.0, "", ""], ["wasps", "The Mainland", Vector3(-16, 0, 30), 9.0, "", ""],
	["drum", "Redsail Fort", Vector3(9, 0, -8), 9.0, "", "!fort_freed"], ["drum", "Hookspire", Vector3(9, 0, 4), 8.0, "", "!has_grapple"], ["drum", "Wreckers' Reach", Vector3(4, 0, 8), 9.0, "", "!reach_cleared"],
	["snow", "Rimehold", Vector3(18, 0, -12), 15.0, "", ""], ["snow", "Rimehold", Vector3(14, 0, -7), 15.0, "", ""], ["snow", "Rimehold", Vector3(20, 0, -6), 15.0, "", ""], ["snow", "Rimehold", Vector3(-17, 0, 6), 13.0, "", ""], ["snow", "Rimehold", Vector3(-20, 0, 0), 13.0, "", ""],
	["snow", "Wolf Skerry", Vector3(5, 0, 3), 11.0, "", ""], ["snow", "Wolf Skerry", Vector3(-2, 0, 6), 11.0, "", ""], ["snow", "The Calving", Vector3(2, 0, -4), 11.0, "", ""], ["snow", "The Calving", Vector3(-5, 0, -3), 11.0, "", ""],
	["maw", "Wolf Skerry", Vector3(3.6, 3, -0.4), 6.0, "snow", ""], ["hush", "The Calving", Vector3(5, 3, 5), 6.0, "cold", ""], ["hush", "The Calving", Vector3(-5, 3, 3), 6.0, "cold", ""],
]
const KeyNames = preload("res://scripts/key_names.gd")
const WarmupScript = preload("res://scripts/warmup.gd")
const DEEP_DYE := [Color(0.13, 0.20, 0.30), Color(0.52, 0.86, 1.0)]
const ENSIGN_DYE := [Color(0.97, 0.96, 0.93), Color(0.72, 0.12, 0.14)]
const SAVE_PATH := "user://seaward_trials_save.json"
const STORM_CENTER := Vector3(0, 0, -215)
const OCEAN_SHADER = preload("res://shaders/ocean.gdshader")
const CLOUD_SHADER = preload("res://shaders/cloud.gdshader")
const SEA_NOISE = preload("res://shaders/sea_noise.png")

const PEARLS_TOTAL := 3
const HOME_SPAWN := Vector3(0, 2.5, 6)
const BOAT_DOCK := Vector3(28, 0, 2.6)

const SAND := Color(0.76, 0.69, 0.55)
const GRASS := Color(0.42, 0.58, 0.3)
const GRASS_DARK := Color(0.34, 0.5, 0.26)
const ROCK := Color(0.45, 0.43, 0.41)
const EARTH := Color(0.46, 0.4, 0.32)
const TRUNK := Color(0.48, 0.36, 0.26)
const LEAF := Color(0.3, 0.5, 0.24)
const WOOD := Color(0.5, 0.34, 0.2)

var state := "title"
var time := 0.0
var wind_dir := Vector3(1, 0, -0.4).normalized()
var glass := 0
var pearls := 0
var won := false

var player: CharacterBody3D
var boat: CharacterBody3D
var cam_rig: Node3D
var hud: CanvasLayer
var title_target: Node3D

var ocean: MeshInstance3D
var ocean_mat: ShaderMaterial
var foam_mats: Array = []
var wind_fx: CPUParticles3D
var clouds: Array[Node3D] = []
var birds: Array = []
var sfx := {}
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_index := 0
var wind_cooldown := 0.0
var wind_angle := 1.95
var wind_target := 1.95
var wind_timer := 90.0
var wind_strength := 1.0
var wind_told := false
var died_timer := -1.0
var hurt_by := ""
var last_shore := {}
var wake_shore := {}
var rng := RandomNumberGenerator.new()

var interactables: Array = []
var fishing: Node3D
var fish_log := {}
var fish_reward := false
var has_boomerang := false
var boomerang_node: Node3D
var phantom: Node3D
var phantom_tonight := false
var phantom_sunk := false
var tide_slain := false
var quiet_beaten := false
var quiet_pearls: Array = []
var has_fins := false
var quiet: Node3D
var stair: Node3D
var might: Node
var smithy: Node3D
var lenswick: Node3D
var mainland: Node3D
var falls: Node3D
var trials: Node3D
var trimmings: Node3D
var camps: Node3D
var theatre: Node3D
var meadow: Node3D
var undergrowth: Node3D
var places: Node3D
var wildlife: Node3D
var crumb: Node3D
var balloon: Node3D
var airship: Node3D
var loft_beaten := false
var attic: Node3D
var moth_beaten := false
var reef: Node3D
var fauna: Node3D
var sounds: Node3D
var scenes: CanvasLayer
var sendoff: CanvasLayer
var benches: CanvasLayer
var indoors: Node3D            # everybody's front door
var haste := 1.0               # how quickly the day goes by
var has_silk := false          # sewn into the cape
var laird_beaten := false
var judge_beaten := false
var lens_lit: Array = []
var hunts: Node
var galley: Node
var favours: Node
var daybook: Node
var homestead: Node3D
var regatta: Node3D
var bell: Node3D
var heights: Node3D
var dressing: Node3D
var photo: CanvasLayer
var entrance: CanvasLayer
var lodger: Node3D
var has_pane := false
var outfit := ""               # which coat from the wardrobe, if not Ma Clinker's
var plot_owned: bool:
	get:
		return homestead.owned
var day_count := 1             # mornings seen
var pages: Array = []          # which of the Windsmiths' pages you've found
var has_boots := false
var underforge: Node3D
var mine: Node3D
var mine_beaten := false
var mine_engine := false
var mine_kegs := 0
var has_rifling := false
var forge_beaten := false
var many_beaten := false
var kraken: Node3D
var forge_bridge := false
var has_regulator := false
var warmup: Node
var warming := true
var stair_best := 0
var renown: Node
var vault: Node3D
var vault_open := false
var vault_wall_open := false
var vault_bridge := false
var vault_key := false
var vault_door_open := false
var vault_cleared := false
var big_bag := false
var fort_towers: Array = []
var fort_freed := false
var fort_gate: Node3D
var tess_cage: Node3D
var gallery: Node3D
var gallery_best := 0
var gallery_won := false
var has_grapple := false
var grapple: Node3D
var grapple_spots: Array = []
var hold: Node3D
var hold_key := false
var hold_door_open := false
var hold_cleared := false
var hold_lid: Node3D
var moon_charm := false
var treasure_chart := false
var nyx_heart := false
var nyx: Node3D
var nyx_skiff: Node3D
var raid_state := ""
var raid_nodes: Array = []
var raid_done := false
var raid_tick := 0.0
var tidecoil: Node3D
var dungeon: Node3D
var in_cave := false
var has_small_key := false
var cave_door_open := false
var cave_cleared := false
var feathers: Array = []
var feathers_known := false
var wren_paid := 0
var has_glider := false
var stacks_broken: Array = []
var has_bombs := false
var bombs := 0
var rocks_broken: Array = []
var arena_won := false
var grudge_wins := {}
var sword_level := 0
var arena: Node3D
var lock_target: Node3D = null
var sky_cleared := false
var golden := false
var sail_dyes: Array = []
var sail_dye := "Classic"
const DYE_PRICE := 40
const SAIL_DYES := {
	"Classic": [Color(0.98, 0.97, 0.92), Color(0.2, 0.45, 0.9)],
	"Crimson": [Color(0.85, 0.2, 0.22), Color(0.98, 0.92, 0.8)],
	"Seafoam": [Color(0.55, 0.9, 0.8), Color(0.12, 0.45, 0.5)],
	"Royal": [Color(0.42, 0.26, 0.72), Color(1.0, 0.8, 0.3)],
	"Midnight": [Color(0.16, 0.18, 0.27), Color(0.85, 0.87, 0.97)],
	"Sunset": [Color(1.0, 0.62, 0.3), Color(0.9, 0.25, 0.45)],
}
var has_conch := false
var visited: Array = []
var rumours: Array = []
var visit_tick := 0.0
var quill_paid := false
const CHART_ISLES := ["Home Isle", "Breezy Isle", "Stone Isle", "Ruin Isle", "Gull Rock", "Brawler's Ring", "Windspire Islet", "Redsail Fort", "Hookspire", "Storm Isle", "Emberwick Isle", "Wreckers' Reach", "Rimehold", "Lanternmire", "Driftmarket", "Clinker's Rock", "Lenswick", "The Mainland"]
var spawn_records: Array = []
var recording_spawns := false
var respawn_tick := 0.0
const RESPAWN_TIME := 180.0
const SPECK := 120.0
var sky: Node3D
const ROCK_SPOTS := [
	{"id": "home", "pos": Vector3(0, 1.85, -10.5), "contents": "glass", "amount": 50},
	{"id": "breezy", "pos": Vector3(102, 1.85, -59), "contents": "glass", "amount": 100},
	{"id": "ruin", "pos": Vector3(23, 1.85, 128), "contents": "heart_container", "amount": 0},
]
const STACK_SPOTS := [Vector3(-80, 0, 95), Vector3(155, 0, -70), Vector3(-184, 0, -52), Vector3(70, 0, -160)]
const FEATHER_SPOTS := [Vector3(-6, 11.0, -6), Vector3(6, 7.2, -6), Vector3(104.5, 14.2, -47), Vector3(96, 10.4, -54),
	Vector3(-101, 4.6, -32), Vector3(-108.5, 5.2, -28), Vector3(15, 6.0, 134), Vector3(-150, 5.4, 107),
	Vector3(-45, 7.0, 65), Vector3(145, 7.0, 50), Vector3(40, 7.0, -110), Vector3(674.5, 306.5, 674.5)]
const CAVE_MOUTH := Vector3(-108.5, 1.85, -29.4)
var collected_pearls: Array = []
var opened_chests: Array = []
var heart_upgrades := 0
var shop_hearts := 0
var bottles: Array = []
var bottle_reward := false
var letters_known := false
var salvaged: Array = []
var playtime := 0.0
var credits_shown := false
var dialog_closed_frame := -1

# Weather
var rain := 0.0
var rain_target := 0.0
var weather_timer := 150.0
var rain_fx: CPUParticles3D
var rain_splash: CPUParticles3D
var rain_sheets: Array[MeshInstance3D] = []
var rain_mats: Array[ShaderMaterial] = []
var rainbow: MeshInstance3D
var rainbow_mat: ShaderMaterial
var rainbow_time := 0.0
var spout: Node3D
var spout_timer := 8.0
var sloop_timer := 45.0
var sloops_sunk := 0
var bounty_claimed := false
var merchant_rescues := 0
var boom_fire := 0.0
var ember_solved := false
var reach_cleared := false
var rimehold: Node3D
var rime_seals: Array = []
var jarl_beaten := false
var gauntlet_won := false
var lanternmire: Node3D
var mire_lamps: Array = []
var gulper_beaten := false
var has_ram := false
var driftmarket: Node3D
var deep: Node3D
var harpoon: Node3D
var has_harpoon := false
var game_catch: Array = []
var game_best := {}
var game_sold := 0
var angler_paid := false
var star_iron := 0
var stars_total := 0
var figures: Array = []
var figure := "Seabird"
var shipback_beaten := false
var has_broadside := false
var broadside_cool := 0.0
var dice_wins := 0
const BROADSIDE_TIME := 6.0
var ram_cool := 0.0
var castaways: Node3D
var castaways_saved := 0
var cargo: Node3D
var squall: Node3D
var squall_vec := Vector4(0, 0, 1, 0)
var squall_sent := false
var squall_timer := 150.0
var squall_hint := false
var whirls: Array[Vector4] = []
var voyages_done := 0
var cargo_rolls := 0
var cargo_saved: Dictionary = {}
var boat_saved: Array = []
var resume_aboard := false
var caches: Node
var caches_dug := 0
var cache_saved: Dictionary = {}
const VOYAGE_GOAL := 5
const TRADER_DYE := [Color(0.2, 0.33, 0.5), Color(0.95, 0.78, 0.35)]
const HUNTER_DYE := [Color(0.1, 0.1, 0.12), Color(0.85, 0.65, 0.2)]
const LIFELINE_DYE := [Color(0.95, 0.93, 0.88), Color(0.93, 0.42, 0.16)]
const CASTAWAY_DYE := [Color(0.82, 0.74, 0.58), Color(0.55, 0.22, 0.16)]
const WANTED := [
	{"id": "maddox", "captain": "Grimtooth Maddox", "ship": "The Rusted Gull", "lair": Vector3(-60, 0, -120), "hp": 15, "volley": 2, "escorts": 0, "pay": 150,
		"sail": Color(0.6, 0.32, 0.16), "where": "north-west of Home Isle, between Stone Isle and Storm Isle", "note": "Rams merchants for sport. Fires two-gun volleys."},
	{"id": "vey", "captain": "Sable Vey", "ship": "The Black Wake", "lair": Vector3(100, 0, 160), "hp": 18, "volley": 2, "escorts": 1, "pay": 200,
		"sail": Color(0.13, 0.13, 0.16), "where": "far to the south-east, between Ruin Isle and the Brawler's Ring", "note": "Never sails without an escort sloop."},
	{"id": "rook", "captain": "Old Barnaby Rook", "ship": "The Iron Hen", "lair": Vector3(230, 0, -40), "hp": 24, "volley": 3, "escorts": 2, "pay": 300,
		"sail": Color(0.42, 0.44, 0.47), "where": "the far east, between Hookspire and Redsail Fort", "note": "A plated hull and three-gun volleys. Two sloops ride with her."},
]
var wanted_done: Array = []
var wanted_active := ""
var wanted_ship: Node3D
var wreckers_left := 0
var brambles_burnt: Array = []
var weapons: Node
var hitting_shot: Object = null      # the shot (or the regulator's fire) landing a blow right now, so its target can ask about it
var flagship_beaten := false
var hats_owned: Array = []
var tonics := 0
var planks := 8
var ironbound := false
var has_jib := false
var has_pump := false
var deep_hold := false
var has_deckhand := false
var crew: Node3D
var tide: Node3D
var shanty: Node3D
var consort: Node3D
var fleet_saved := {}
var boardings := 0
var prizes := 0
var spared := 0
var music_fight: AudioStreamPlayer
const DECKHAND_PATCH := 6.0
const DECKHAND_PRICE := 175
var deckhand_timer := 0.0
var bail_hint := false
const PLANK_CAP := 15
const DAWN := 0.27
var patch_timer := -1.0
var holed_hint := false
const TONIC_MAX := 2
var hat := ""
const HAT_PRICES := {"Straw Hat": 80, "Sailor Cap": 120}
var flagship: Node3D
const BOUNTY_GOAL := 5
const CHEST_TOTAL := 71
const CHARMS_TOTAL := 23
# Grapple perches off the old islands: [island centre, outward angle (deg), top height, chest id, contents, amount]
const PERCHES := [
	[Vector3(-110, 0, -40), 200.0, 11.0, "perch_stone", "heart_container", 0],
	[Vector3(105, 0, -50), 20.0, 10.0, "perch_breezy", "glass", 60],
	[Vector3(25, 0, 140), 120.0, 11.0, "perch_ruin", "glass", 80],
]
const PRIZE_DYE := [Color(0.72, 0.1, 0.12), Color(0.1, 0.08, 0.1)]
var vr_zoomed := false
var sea_ambience: AudioStreamPlayer
const BOTTLES_TOTAL := 5
var swift_sail := false
var boss_defeated := false
var storm_spawned := false
var has_save := false
var settings := {"sens": 1.0, "Music": 0.8, "SFX": 0.8, "invert_y": 0.0, "gfx": 1.0, "numbers": 1.0, "toughness": 1.0}
var storm_clouds: Array[Node3D] = []
var lightning_timer := 4.0
var autosave_timer := 30.0

# Atmosphere / day-night
const DAY_LENGTH := 480.0
const SEA_SNAP := 16.0
var tod := 0.32
var env: Environment
var sky_mat: ShaderMaterial
var sun: DirectionalLight3D
var cloud_mat: ShaderMaterial
var cloud_top: StandardMaterial3D
var cloud_base: StandardMaterial3D
var stars: MultiMeshInstance3D
var star_mat: ShaderMaterial
var moon_day := 2
var last_tod := 0.32
var sun_v := Vector3.UP
var moon_v := Vector3.DOWN
var pal_now: Dictionary = {}
var haze_now := Color.WHITE
var pal_tick := 0.0
var pal_key := Vector4.ZERO
var pal_tod := -1.0
var overcast := 0.0
var gloom := 0.0
var sky_flash := 0.0
var sky_drift := Vector2.ZERO
var wind_off := Vector2.ZERO
var wind_was := Vector2(1, 0)
var isles_sent := 0
var sea_lamps: Array[OmniLight3D] = []
var lit_lamps: Array[OmniLight3D] = []
var lamps_sent := 0
var lamp_spots := PackedVector4Array()
var lamp_tints := PackedVector3Array()
var lighthouse_flare: ShaderMaterial
var cloud_heights: Array[float] = []
var lighthouse_light: OmniLight3D
var lighthouse_beam: Node3D
var beam_mat: ShaderMaterial
var night := 0.0
var fireflies: Array = []
var window_mat: StandardMaterial3D
var boss_intro_done := false
var cannon_cooldown := 0.0
var gun_buf := 0.0
var gunsight: Node3D
var hitmarks: Control
var arc_hint := false
var lesson: Node
var sail_lesson := 0
var brine_heard := -1   # how far his story you've been told; -1 is not at all
var tips_told: Array = []
var goal_stone := ""
var ammo := "round"
var chain_shot := 0
var fire_shot := 0
const AMMO_CAP := 10
var islands: Array = []
var music_sea: AudioStreamPlayer
var music_boss: AudioStreamPlayer
var music_cave: AudioStreamPlayer
var music_sky: AudioStreamPlayer
var music_frost: AudioStreamPlayer
var music_mire: AudioStreamPlayer
var music_market: AudioStreamPlayer
var tunes := {}                # the rest, by name
const PALETTES := {
	"day": {"top": Color(0.09, 0.34, 0.80), "mid": Color(0.30, 0.62, 0.95), "hor": Color(0.74, 0.88, 0.96), "glow": Color(1.0, 0.97, 0.86, 0.35), "light": Color(1.0, 0.95, 0.82), "energy": 0.95,
		"amb": Color(0.58, 0.68, 0.9), "amb_e": 0.3, "deep": Color(0.02, 0.21, 0.45), "crest": Color(0.05, 0.50, 0.68), "foam": Color(0.95, 0.98, 1.0), "shallow": Color(0.20, 0.78, 0.76),
		"cloud": Color(1.0, 0.99, 0.96), "belly": Color(0.62, 0.74, 0.93)},
	"dusk": {"top": Color(0.15, 0.17, 0.44), "mid": Color(0.62, 0.36, 0.55), "hor": Color(0.98, 0.60, 0.40), "glow": Color(1.0, 0.76, 0.38, 0.95), "light": Color(1.0, 0.70, 0.52), "energy": 0.78,
		"amb": Color(0.56, 0.50, 0.80), "amb_e": 0.36, "deep": Color(0.10, 0.13, 0.32), "crest": Color(0.50, 0.33, 0.47), "foam": Color(1.0, 0.86, 0.76), "shallow": Color(0.34, 0.54, 0.60),
		"cloud": Color(1.0, 0.76, 0.62), "belly": Color(0.52, 0.36, 0.60)},
	"dawn": {"top": Color(0.20, 0.34, 0.66), "mid": Color(0.66, 0.60, 0.80), "hor": Color(1.0, 0.77, 0.64), "glow": Color(1.0, 0.88, 0.60, 0.9), "light": Color(1.0, 0.80, 0.64), "energy": 0.74,
		"amb": Color(0.56, 0.56, 0.84), "amb_e": 0.36, "deep": Color(0.08, 0.17, 0.36), "crest": Color(0.40, 0.42, 0.56), "foam": Color(1.0, 0.92, 0.88), "shallow": Color(0.34, 0.62, 0.66),
		"cloud": Color(1.0, 0.86, 0.80), "belly": Color(0.58, 0.52, 0.76)},
	"night": {"top": Color(0.035, 0.07, 0.22), "mid": Color(0.07, 0.15, 0.36), "hor": Color(0.17, 0.30, 0.50), "glow": Color(0.50, 0.64, 0.86, 0.45), "light": Color(0.56, 0.68, 1.0), "energy": 0.44,
		"amb": Color(0.36, 0.45, 0.76), "amb_e": 0.44, "deep": Color(0.02, 0.09, 0.22), "crest": Color(0.06, 0.24, 0.42), "foam": Color(0.60, 0.74, 0.95), "shallow": Color(0.07, 0.33, 0.44),
		"cloud": Color(0.44, 0.54, 0.80), "belly": Color(0.11, 0.17, 0.36)},
	"frost": {"top": Color(0.24, 0.46, 0.74), "mid": Color(0.56, 0.74, 0.90), "hor": Color(0.86, 0.92, 0.97), "glow": Color(1.0, 0.98, 0.94, 0.4), "light": Color(0.90, 0.95, 1.0), "energy": 0.80,
		"amb": Color(0.62, 0.72, 0.94), "amb_e": 0.36, "deep": Color(0.03, 0.20, 0.35), "crest": Color(0.12, 0.44, 0.56), "foam": Color(0.94, 0.98, 1.0), "shallow": Color(0.36, 0.72, 0.78),
		"cloud": Color(0.98, 0.99, 1.0), "belly": Color(0.66, 0.76, 0.90)},
	"mire": {"top": Color(0.14, 0.20, 0.38), "mid": Color(0.28, 0.38, 0.50), "hor": Color(0.46, 0.57, 0.58), "glow": Color(0.86, 0.90, 0.70, 0.5), "light": Color(0.70, 0.78, 0.74), "energy": 0.46,
		"amb": Color(0.42, 0.52, 0.62), "amb_e": 0.40, "deep": Color(0.03, 0.13, 0.19), "crest": Color(0.10, 0.32, 0.36), "foam": Color(0.72, 0.88, 0.84), "shallow": Color(0.16, 0.42, 0.38),
		"cloud": Color(0.66, 0.76, 0.76), "belly": Color(0.34, 0.42, 0.54)},
	"storm": {"top": Color(0.15, 0.18, 0.25), "mid": Color(0.26, 0.30, 0.37), "hor": Color(0.44, 0.49, 0.54), "glow": Color(0.62, 0.66, 0.66, 0.35), "light": Color(0.72, 0.76, 0.82), "energy": 0.42,
		"amb": Color(0.46, 0.5, 0.56), "amb_e": 0.38, "deep": Color(0.03, 0.10, 0.17), "crest": Color(0.12, 0.26, 0.32), "foam": Color(0.78, 0.84, 0.86), "shallow": Color(0.16, 0.36, 0.40),
		"cloud": Color(0.44, 0.48, 0.55), "belly": Color(0.20, 0.23, 0.30)},
}

func _ready() -> void:
	renown = RenownScript.new()
	renown.main = self
	add_child(renown)
	weapons = WeaponsScript.new()
	weapons.main = self
	add_child(weapons)
	might = MightScript.new()
	might.main = self
	add_child(might)
	galley = GalleyScript.new()
	galley.main = self
	add_child(galley)
	homestead = HomesteadScript.new()
	homestead.main = self
	add_child(homestead)
	lodger = LodgerScript.new()
	lodger.main = self
	add_child(lodger)
	entrance = EntranceScript.new()
	entrance.main = self
	add_child(entrance)
	scenes = ScenesScript.new()
	scenes.main = self
	add_child(scenes)
	sendoff = SendoffScript.new()
	sendoff.main = self
	add_child(sendoff)
	photo = PhotoScript.new()
	photo.main = self
	add_child(photo)
	regatta = RegattaScript.new()
	regatta.main = self
	add_child(regatta)
	heights = HeightsScript.new()
	heights.main = self
	add_child(heights)
	bell = BellScript.new()
	bell.main = self
	add_child(bell)
	mainland = MainlandScript.new()
	mainland.main = self
	add_child(mainland)
	crumb = CrumbScript.new()
	crumb.main = self
	crumb.den = mainland
	add_child(crumb)
	falls = FallsScript.new()
	falls.main = self
	add_child(falls)
	trials = TrialsScript.new()
	trials.main = self
	add_child(trials)
	trimmings = TrimmingsScript.new()
	trimmings.main = self
	add_child(trimmings)
	theatre = TheatreScript.new()
	theatre.main = self
	balloon = BalloonScript.new()
	balloon.main = self
	airship = AirshipScript.new()
	airship.main = self
	add_child(airship)
	attic = AtticScript.new()
	attic.main = self
	add_child(attic)
	reef = ReefScript.new()
	reef.main = self
	add_child(reef)
	fauna = FaunaScript.new()
	fauna.main = self
	add_child(fauna)
	benches = BenchesScript.new()
	benches.main = self
	add_child(benches)
	indoors = IndoorsScript.new()
	indoors.main = self
	add_child(indoors)
	camps = CampsScript.new()
	camps.main = self
	add_child(camps)
	favours = FavoursScript.new()
	favours.main = self
	add_child(favours)
	hunts = HuntsScript.new()
	hunts.main = self
	add_child(hunts)
	rng.seed = 20261221
	_load_game()
	_setup_input()
	recording_spawns = true
	_build_environment()
	_build_ocean()
	_build_islands()
	_build_gull_rock()
	arena = ArenaScript.new()
	arena.main = self
	add_child(arena)
	arena.build()
	arena.unpack(grudge_wins)
	_build_sky_props()
	sky = SkyTempleScript.new()
	sky.main = self
	add_child(sky)
	sky.build()
	_build_sea()
	_spawn_actors()
	dungeon = DungeonScript.new()
	dungeon.main = self
	add_child(dungeon)
	vault = VaultScript.new()
	vault.main = self
	add_child(vault)
	recording_spawns = false
	_send_isles_to_ocean()
	_maybe_spawn_flagship()
	for wp_pos in [Vector3(0, 0, -165), Vector3(-115, 0, 150), Vector3(142, 0, 190)]:
		var wp := WhirlpoolScript.new()
		wp.main = self
		wp.position = wp_pos
		add_child(wp)
	_build_coilwater()
	_build_long_dark()
	_build_fort()
	_build_hookspire()
	_build_perches()
	_build_emberwick()
	_build_reach()
	rimehold = RimeholdScript.new()
	rimehold.main = self
	add_child(rimehold)
	var dice := rng.state
	rimehold.build()
	lanternmire = LanternmireScript.new()
	lanternmire.main = self
	add_child(lanternmire)
	lanternmire.build()
	driftmarket = DriftmarketScript.new()
	driftmarket.main = self
	add_child(driftmarket)
	driftmarket.build()
	attic.build()
	smithy = SmithyScript.new()
	smithy.main = self
	add_child(smithy)
	smithy.build()
	lenswick = LenswickScript.new()
	lenswick.main = self
	add_child(lenswick)
	lenswick.build()
	homestead.build()
	regatta.build()
	bell.build()
	mainland.build()
	var dress := DressScript.new()
	dress.main = self
	add_child(dress)
	dressing = dress
	dress.build()
	mainland.furnish()
	heights.build()
	falls.build()
	camps.build()
	rng.state = dice
	daybook = DaybookScript.new()
	daybook.main = self
	add_child(daybook)
	recording_spawns = true
	_place_strays()
	recording_spawns = false
	_send_isles_to_ocean()
	lodger.build()
	harpoon = HarpoonScript.new()
	harpoon.main = self
	add_child(harpoon)
	lesson = LessonScript.new()
	lesson.main = self
	add_child(lesson)
	gunsight = GunsightScript.new()
	gunsight.main = self
	add_child(gunsight)
	deep = DeepScript.new()
	deep.main = self
	add_child(deep)
	castaways = CastawaysScript.new()
	castaways.main = self
	add_child(castaways)
	hold = HoldScript.new()
	hold.main = self
	add_child(hold)
	underforge = UnderforgeScript.new()
	underforge.main = self
	add_child(underforge)
	mine = MuckleScript.new()
	mine.main = self
	add_child(mine)
	meadow = MeadowScript.new()
	meadow.main = self
	add_child(meadow)
	places = PlacesScript.new()
	places.main = self
	add_child(places)
	undergrowth = UndergrowthScript.new()
	undergrowth.main = self
	add_child(undergrowth)
	places.build()
	trials.build()
	trimmings.build()
	undergrowth.build()
	wildlife = WildlifeScript.new()
	wildlife.main = self
	add_child(wildlife)
	cargo = CargoScript.new()
	cargo.main = self
	add_child(cargo)
	cargo.load_job(cargo_saved)
	if cargo.active() and not boat_saved.is_empty():
		resume_aboard = true
		boat.global_position = Vector3(float(boat_saved[0]), 0, float(boat_saved[1]))
		boat.heading = float(boat_saved[2])
	caches = CachesScript.new()
	caches.main = self
	add_child(caches)
	if not cache_saved.is_empty():
		caches.start_dig(str(cache_saved.get("isle", "")), Vector3(float(cache_saved.x), float(cache_saved.y), float(cache_saved.z)))
	for i in STACK_SPOTS.size():
		var sid := "stack_%d" % i
		var st := SeaStackScript.new()
		st.main = self
		st.broken = stacks_broken.has(sid)
		st.stack_id = sid
		st.position = STACK_SPOTS[i]
		add_child(st)
	for spot in ROCK_SPOTS:
		if rocks_broken.has(spot.id):
			_chest(spot.pos, "rock_" + spot.id, spot.contents, spot.amount)
		else:
			var cr := CrackRockScript.new()
			cr.main = self
			cr.rock_id = spot.id
			cr.position = spot.pos
			add_child(cr)
	var pod := DolphinsScript.new()
	pod.main = self
	add_child(pod)
	var whale := WhaleScript.new()
	whale.main = self
	add_child(whale)
	for i in FEATHER_SPOTS.size():
		var fid := "feather_%d" % i
		if not feathers.has(fid):
			var f := spawn_pickup("feather", 1, FEATHER_SPOTS[i])
			f.pearl_id = fid
	_build_wind_fx()
	_build_weather()
	_build_audio()
	hud = HudScript.new()
	hud.main = self
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud.build_title_menu(has_save)
	hitmarks = HitmarksScript.new()
	hitmarks.main = self
	hud.root.add_child(hitmarks)
	hud.root.move_child(hitmarks, 0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.max_health = 6 + heart_upgrades * 2
	player.health = player.max_health
	might.dress()
	if has_pane:
		player.set_shield("pane")
	boat.speed_mult = 1.35 if swift_sail else 1.0
	boat.set_jib(has_jib)
	boat.set_deckhand(has_deckhand)
	boat.set_ram(has_ram)
	boat.set_harpoon(has_harpoon)
	boat.set_figure(figure)
	boat.set_broadside(has_broadside)
	boat.show_catch(game_catch)
	apply_sail()
	apply_hat()
	player.show_gun(weapons.current)
	for k in settings:
		set_setting(k, settings[k])
	if might.storm_open():
		_spawn_storm_isle()
	stair = StairScript.new()
	stair.main = self
	stair.best = stair_best
	add_child(stair)
	if warming:
		warmup = WarmupScript.new()
		warmup.main = self
		add_child(warmup)
	quiet = QuietScript.new()
	quiet.main = self
	add_child(quiet)
	reef.build()
	fauna.build()
	indoors.houses.hang_doors()
	benches.build()
	_build_fleet()
	_join_places()
	_skip_specks()
	renown.start()


func _build_fleet() -> void:
	## Your crew, the Redsail Tide, the songs and the consort.
	crew = CrewScript.new()
	crew.main = self
	crew.unpack(fleet_saved.get("crew", {}))
	add_child(crew)
	crew.build()
	player.health = player.max_health
	tide = TideScript.new()
	tide.main = self
	tide.unpack(fleet_saved.get("tide", {}))
	add_child(tide)
	tide.build()
	if boss_defeated:
		tide.begin()
	shanty = ShantyScript.new()
	shanty.main = self
	add_child(shanty)
	_check_consort()


func _check_consort() -> void:
	if prizes >= 3 and consort == null:
		consort = ConsortScript.new()
		consort.main = self
		consort.visible = false
		add_child(consort)


func spawn_prize() -> Node3D:
	var p = _open_sea_spot(66.0, 78.0, 1.4, 18.0)
	if p == null:
		return null
	var s: Node3D = PrizeScript.new()
	s.main = self
	s.position = p
	s.heading = atan2(p.x - boat.global_position.x, p.z - boat.global_position.z)
	add_child(s)
	return s


func on_prize_taken(_ship: Node3D, _choice: int) -> void:
	_check_consort()


func boardable() -> Node3D:
	## The ship you're close enough to climb aboard, if any.
	if tide.meridian != null and is_instance_valid(tide.meridian) and tide.meridian.can_board():
		var d: Vector3 = tide.meridian.global_position - boat.global_position
		if absf(d.x) < 18.0 and absf(d.z) < 28.0:
			return tide.meridian
	for s in get_tree().get_nodes_in_group("prizes"):
		if s.can_board():
			return s
	return null


func sea_fight() -> bool:
	if not get_tree().get_nodes_in_group("boarders").is_empty():
		return true
	for s in get_tree().get_nodes_in_group("sloops"):
		if s.engaged and not s.dead:
			return true
	return tide != null and is_instance_valid(tide.meridian) and tide.meridian.announced


func _join_places() -> void:
	## The scenery is up, so what never moves can be joined together.
	for isl in islands:
		if isl.has("body"):
			Join.run(isl.body)
	Join.forget()


func _skip_specks() -> void:
	## Stops drawing things once they are only a few pixels tall. The spyglass
	## stretches these distances (see the "vr" group).
	var keep := [player, boat, hud, cam_rig, ocean, sky]
	var stack: Array = get_children().filter(func(n): return not n in keep)
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and n.mesh != null and n.visibility_range_end == 0.0 and not n.top_level:
			var box: AABB = n.get_aabb()
			var s: float = box.get_longest_axis_size() * n.global_transform.basis.get_scale().length() / sqrt(3.0)
			if s < 1.1 and not n.is_in_group("cast"):
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if s < 3.2:
				n.visibility_range_end = maxf(s * SPECK, 55.0)
				n.set_meta("vr", n.visibility_range_end)
				n.add_to_group("vr")
		elif n is OmniLight3D and not n.distance_fade_enabled:
			n.distance_fade_enabled = true
			n.distance_fade_begin = maxf(n.omni_range * 5.0, 38.0)
			n.distance_fade_length = 12.0
			n.light_specular = 0.0
		stack.append_array(n.get_children())


# ---------------------------------------------------------------- input

const SLEEP_AT := 80.0
const WAKE_AT := 68.0
const BOB_AT := 140.0
# Boss fights look after themselves.
const NO_NAP := ["adjudicator", "barnacle", "captain", "crake", "gulper", "jarl", "laird", "loft", "mothilda", "shipback", "thunderhawk", "undermanager", "boss"]
var nap_t := 0.0


func update_sleepers() -> void:
	## Foes far from the player stand still and cost nothing until you come near.
	var at: Vector3 = player.global_position
	for e in get_tree().get_nodes_in_group("enemies"):
		var d: Vector3 = e.global_position - at
		var far: float = maxf(Vector2(d.x, d.z).length(), absf(d.y))
		var napping: bool = e.process_mode == PROCESS_MODE_DISABLED
		if napping and far < WAKE_AT:
			e.process_mode = PROCESS_MODE_INHERIT
		elif not napping and far > SLEEP_AT and not e.is_in_group("always_awake") and not e.is_in_group("boarders") \
				and not e.get_script().resource_path.get_file().get_basename() in NO_NAP:
			e.process_mode = PROCESS_MODE_DISABLED
	# Nobody can see a coin turn or a barrel bob from this far off.
	for p in get_tree().get_nodes_in_group("bobbing"):
		p.set_process(p.global_position.distance_squared_to(at) < BOB_AT * BOB_AT)


func _setup_input() -> void:
	var keys := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE], "attack": [KEY_J], "roll": [KEY_SHIFT],
		"interact": [KEY_E], "anchor": [KEY_R], "map": [KEY_M, KEY_TAB], "boomerang": [KEY_Q], "bomb": [KEY_G], "lock": [KEY_C], "warp": [KEY_T], "shield": [KEY_F], "spyglass": [KEY_Z], "grapple": [KEY_X], "harpoon": [KEY_X], "pause": [KEY_ESCAPE], "papers": [KEY_K], "swap_arm": [KEY_R], "whistle": [KEY_Y],
		"repair": [KEY_H], "ammo": [KEY_B], "aim": [KEY_V], "weapon_1": [KEY_1], "weapon_2": [KEY_2], "weapon_3": [KEY_3], "weapon_4": [KEY_4], "weapon_5": [KEY_5], "weapon_6": [KEY_6], "weapon_7": [KEY_7], "weapon_next": [],
		"look_left": [], "look_right": [], "look_up": [], "look_down": [],
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", mb)
	var mbm := InputEventMouseButton.new()
	mbm.button_index = MOUSE_BUTTON_MIDDLE
	InputMap.action_add_event("lock", mbm)
	var jls := InputEventJoypadButton.new()
	jls.button_index = JOY_BUTTON_RIGHT_STICK
	InputMap.action_add_event("lock", jls)
	var mbr := InputEventMouseButton.new()
	mbr.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("aim", mbr)
	var buttons := {"jump": JOY_BUTTON_A, "attack": JOY_BUTTON_X, "roll": JOY_BUTTON_B,
		"interact": JOY_BUTTON_Y, "anchor": JOY_BUTTON_RIGHT_SHOULDER, "map": JOY_BUTTON_BACK,
		"boomerang": JOY_BUTTON_LEFT_SHOULDER, "warp": JOY_BUTTON_DPAD_UP, "spyglass": JOY_BUTTON_DPAD_DOWN, "grapple": JOY_BUTTON_DPAD_LEFT, "weapon_next": JOY_BUTTON_DPAD_RIGHT, "shield": JOY_BUTTON_RIGHT_SHOULDER, "repair": JOY_BUTTON_LEFT_STICK, "swap_arm": JOY_BUTTON_LEFT_STICK, "harpoon": JOY_BUTTON_DPAD_LEFT, "pause": JOY_BUTTON_START}
	for action in buttons:
		var jb := InputEventJoypadButton.new()
		jb.button_index = buttons[action]
		InputMap.action_add_event(action, jb)
	var jammo := InputEventJoypadButton.new()
	jammo.button_index = JOY_BUTTON_DPAD_RIGHT
	InputMap.action_add_event("ammo", jammo)
	var axes := {
		"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0],
		"move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0],
		"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
		"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
		"aim": [JOY_AXIS_TRIGGER_LEFT, 1.0], "bomb": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "harpoon": [JOY_AXIS_TRIGGER_RIGHT, 1.0],
	}
	for action in axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = axes[action][0]
		jm.axis_value = axes[action][1]
		InputMap.action_add_event(action, jm)


func new_game() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	get_tree().reload_current_scene()


func start_game() -> void:
	if state != "title":
		return
	state = "play"
	hud.hide_title()
	cam_rig.orbit_mode = false
	cam_rig.target = player
	cam_rig.distance = 9.0
	cam_rig.height = 1.6
	# A new game opens looking past Captain Brine to the first beam of light.
	cam_rig.yaw = 0.0 if has_save else -1.0
	cam_rig.pitch = -0.35
	player.controls_enabled = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if not has_save and get_parent() != get_tree().root:
		hud.show_message("Welcome to Seaward Trials!\nTalk to Captain Brine by the dock (walk up and press E).", 6.0)
	elif not has_save:
		var opening := OpeningScript.new()
		opening.main = self
		add_child(opening)
		opening.begin()
	else:
		hud.show_message("Welcome back, sailor!" + ("\nStill in the hold: %s for %s." % [cargo.job.goods, cargo.job.to] if resume_aboard else ""), 3.0)
	if resume_aboard:
		_board_boat()
		cam_rig.yaw = boat.heading
		cam_rig.snap()


# ---------------------------------------------------------------- world

func _build_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = preload("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("noise_tex", SEA_NOISE)
	sky.sky_material = sky_mat
	# Nothing here reflects the sky, so its reflection map can be tiny.
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.7, 0.88)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.87, 1.0)
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var vig_layer := CanvasLayer.new()
	vig_layer.layer = -1
	add_child(vig_layer)
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = preload("res://shaders/vignette.gdshader")
	vig.material = vm
	vig_layer.add_child(vig)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.light_energy = 0.78
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 80.0
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	_build_stars()


func _build_stars() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	star_mat = ShaderMaterial.new()
	star_mat.shader = preload("res://shaders/star.gdshader")
	q.material = star_mat
	mm.mesh = q
	mm.instance_count = 900
	var r := RandomNumberGenerator.new()
	r.seed = 99
	var river := Vector3(0.55, 0.42, -0.72).normalized()
	for i in mm.instance_count:
		var dir := Vector3(r.randfn(), r.randf_range(0.03, 1.6), r.randfn()).normalized()
		if i > 520:
			# The rest thicken the river of stars the sky shader paints.
			dir = dir.slide(river) + river * r.randfn(0.0, 0.16)
			dir.y = absf(dir.y)
			dir = dir.normalized()
		var big := i < 34
		var sc := r.randf_range(11.0, 19.0) if big else (r.randf_range(3.0, 4.4) if i < 170 else r.randf_range(1.7, 2.7))
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * sc), dir * 600.0))
		mm.set_instance_custom_data(i, Color(r.randf(), 1.0 if big else 0.0, r.randf(), 0.0))
	stars = MultiMeshInstance3D.new()
	stars.multimesh = mm
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stars.custom_aabb = AABB(Vector3.ONE * -620.0, Vector3.ONE * 1240.0)
	add_child(stars)


func _mix_pal(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	var out := {}
	for k in a:
		if a[k] is Color:
			out[k] = (a[k] as Color).lerp(b[k], w)
		else:
			out[k] = lerpf(a[k], b[k], w)
	return out


func sleep_until(hour: float) -> void:
	## Straight to that hour, counting any noon and any dawn slept through on the way.
	var span := fposmod(hour - tod, 1.0)
	if span < 0.002:
		span = 1.0
	if fposmod(0.5 - tod, 1.0) <= span:
		moon_day += 1
	if fposmod(DAWN - tod, 1.0) <= span + 0.0001:
		day_count += 1
	tod = hour
	last_tod = hour


func _update_atmosphere(delta: float) -> void:
	tod = fmod(tod + delta * haste / DAY_LENGTH, 1.0)
	if last_tod < 0.5 and tod >= 0.5:
		moon_day += 1
	if last_tod < DAWN and tod >= DAWN:
		day_count += 1
	last_tod = tod
	night = clampf(inverse_lerp(0.28, 0.36, absf(tod - 0.5)), 0.0, 1.0)
	# Storm gloom near Storm Isle while the Squall King lives, and over the Long Dark while anything does.
	gloom = 0.0
	if kraken != null and is_instance_valid(kraken) and not kraken.dead and player:
		var kd := Vector2(player.global_position.x - KrakenScript.LAIR.x, player.global_position.z - KrakenScript.LAIR.z).length()
		gloom = 0.85 * clampf(1.0 - (kd - 44.0) / 45.0, 0.0, 1.0)
	if storm_clouds.size() > 0 and player:
		var d := Vector2(player.global_position.x - STORM_CENTER.x, player.global_position.z - STORM_CENTER.z).length()
		gloom = maxf(gloom, clampf(1.0 - (d - 50.0) / 110.0, 0.0, 1.0))
	overcast = 0.0 if in_cave and indoors.inside == "" else maxf(smoothstep(0.0, 1.0, rain), gloom)
	# The colours take minutes to turn, so mix them only a few times a second
	# unless the weather or the place is changing them faster.
	pal_tick -= delta
	var key := Vector4(rain, gloom, rimehold.near if rimehold else 0.0, (lanternmire.near if lanternmire else 0.0) + (2.0 if in_cave and indoors.inside == "" else 0.0))
	if pal_tick <= 0.0 or absf(tod - pal_tod) > 0.002 or key.distance_squared_to(pal_key) > 0.00001:
		pal_tick = 0.2
		pal_tod = tod
		pal_key = key
		_mix_palette()
		_pick_lamps()
		if islands.size() != isles_sent:
			_send_isles_to_ocean()
	_move_sun_and_moon()
	if sky_flash > 0.0:
		sky_flash = maxf(sky_flash - delta * 4.5, 0.0)
		sky_mat.set_shader_parameter("flash", sky_flash * (0.6 + 0.4 * sin(time * 60.0)))
	star_mat.set_shader_parameter("strength", night * (1.0 - overcast))
	stars.visible = night > 0.01 and overcast < 0.99
	stars.global_position = cam_rig.global_position if cam_rig else Vector3.ZERO
	lighthouse_light.light_energy = night * 0.9
	lighthouse_beam.visible = night > 0.02
	if lighthouse_beam.visible:
		_turn_beam(delta)
	if nyx:
		var nyx_on := night > 0.5
		if nyx_on != nyx.visible:
			nyx.visible = nyx_on
			nyx_skiff.visible = nyx_on
	_send_lamps()


func _mix_palette() -> void:
	# Keyframes: night until 0.17, dawn 0.24, day 0.31-0.69, dusk 0.76, night from 0.83.
	var pal: Dictionary
	var keys := [[0.0, "night"], [0.17, "night"], [0.245, "dawn"], [0.31, "day"], [0.68, "day"], [0.75, "dusk"], [0.83, "night"], [1.0, "night"]]
	for i in keys.size() - 1:
		if tod >= keys[i][0] and tod <= keys[i + 1][0]:
			var w: float = (tod - keys[i][0]) / maxf(keys[i + 1][0] - keys[i][0], 0.0001)
			pal = _mix_pal(PALETTES[keys[i][1]], PALETTES[keys[i + 1][1]], smoothstep(0.0, 1.0, w))
			break
	var bugs_on := night > 0.55 and not in_cave
	for ff in fireflies:
		if ff.emitting != bugs_on:
			ff.emitting = bugs_on
			if bugs_on:
				ff.visible = true
	if window_mat:
		window_mat.albedo_color = Color(0.16, 0.18, 0.22).lerp(Color(1.0, 0.85, 0.45), night)
	if rimehold and rimehold.near > 0.0:
		pal = _mix_pal(pal, PALETTES["frost"], rimehold.near * 0.75 * (1.0 - night) * clampf(1.2 - absf(tod - 0.5) * 2.4, 0.0, 1.0))
	if lanternmire and lanternmire.near > 0.0:
		pal = _mix_pal(pal, PALETTES["mire"], lanternmire.near * (0.55 if mire_lamps.size() >= 4 else 0.85) * (1.0 - night * 0.8))
	if rain > 0.0:
		pal = _mix_pal(pal, PALETTES["storm"], rain * 0.8 * (1.0 - night * 0.72))
	if gloom > 0.0:
		pal = _mix_pal(pal, PALETTES["storm"], gloom * (1.0 - night * 0.6))
	if in_cave and indoors.inside == "":
		pal = pal.duplicate()
		pal.amb = Color(0.55, 0.62, 0.85)
		pal.amb_e = 0.42
		pal.energy = 0.0
		pal.hor = Color(0.05, 0.05, 0.08)
		pal.mid = pal.hor
	pal_now = pal
	var haze: Color = (pal.hor as Color).lerp(pal.mid, 0.3)
	# Land a long way off goes blue, not white: a good deal deeper than the sky behind it.
	haze_now = haze.lerp(pal.mid, 0.8).darkened(0.18)
	env.fog_light_color = haze_now
	env.fog_density = 0.0045 + 0.0022 * overcast
	env.adjustment_saturation = lerpf(1.06, 1.04, night)
	env.ambient_light_color = pal.amb
	sky_mat.set_shader_parameter("top", pal.top)
	sky_mat.set_shader_parameter("mid", pal.mid)
	sky_mat.set_shader_parameter("hor", pal.hor)
	sky_mat.set_shader_parameter("night", night)
	sky_mat.set_shader_parameter("cover", overcast)
	sky_mat.set_shader_parameter("cover_col", (pal.belly as Color).lerp(pal.cloud, 0.35))
	sky_mat.set_shader_parameter("wisp_col", (pal.cloud as Color).lerp(pal.hor, 0.15))
	sky_mat.set_shader_parameter("wisp_a", lerpf(0.55, 0.26, night))
	sky_mat.set_shader_parameter("phase", fposmod(moon_day * 0.09, 0.72) + 0.14)
	ocean_mat.set_shader_parameter("deep", pal.deep)
	ocean_mat.set_shader_parameter("crest", pal.crest)
	ocean_mat.set_shader_parameter("foam", pal.foam)
	ocean_mat.set_shader_parameter("shallow", pal.shallow)
	ocean_mat.set_shader_parameter("sky", pal.hor)
	ocean_mat.set_shader_parameter("sky_top", pal.mid)
	ocean_mat.set_shader_parameter("haze_d", env.fog_density)
	ocean_mat.set_shader_parameter("rain", 0.0 if in_cave else smoothstep(0.25, 0.9, rain))
	cloud_mat.set_shader_parameter("lit", pal.cloud)
	cloud_mat.set_shader_parameter("shade", pal.belly)
	cloud_mat.set_shader_parameter("haze_d", 0.0030)
	for m in [sky_mat, ocean_mat, cloud_mat]:
		m.set_shader_parameter("haze", haze)
		m.set_shader_parameter("away", pal.mid)
	var fl: Color = (pal.foam as Color).srgb_to_linear()
	RenderingServer.global_shader_parameter_set("sea_foam", Vector4(fl.r, fl.g, fl.b, night))
	if cloud_top:
		cloud_top.albedo_color = Color(pal.cloud.r, pal.cloud.g, pal.cloud.b, 0.75)
		var cb: Color = (pal.cloud as Color).lerp(pal.belly, 0.6)
		cloud_base.albedo_color = Color(cb.r, cb.g, cb.b, 0.7)


func _move_sun_and_moon() -> void:
	var a := (tod - 0.25) * TAU
	sun_v = Vector3(cos(a), sin(a), 0.45).normalized()
	moon_v = Vector3(-cos(a), -sin(a) * 0.46, -0.62).normalized()
	# One light serves both. It fades right out before changing sides, so no shadow jumps.
	var by_sun := tod > 0.243 and tod < 0.757
	var k: float
	if by_sun:
		k = smoothstep(0.243, 0.266, tod) * (1.0 - smoothstep(0.736, 0.757, tod))
	else:
		k = smoothstep(0.757, 0.80, tod) if tod > 0.5 else 1.0 - smoothstep(0.20, 0.243, tod)
	var body: Vector3 = sun_v if by_sun else moon_v
	var col: Color = pal_now.light if by_sun else PALETTES.night.light
	var energy: float = pal_now.energy * k
	sun.light_color = col
	sun.light_energy = energy
	env.ambient_light_energy = pal_now.amb_e + (0.0 if in_cave else (1.0 - k) * 0.26)
	# Keep the light itself above the horizon so shadows stay sane; the disc may sink.
	var v := Vector3(body.x, maxf(body.y, 0.27), body.z).normalized()
	sun.look_at_from_position(Vector3.ZERO, -v, Vector3.UP if absf(v.y) < 0.99 else Vector3.FORWARD)
	var shown := Vector3(body.x, maxf(body.y, 0.035), body.z).normalized()
	ocean_mat.set_shader_parameter("sun_dir", shown)
	ocean_mat.set_shader_parameter("sun_col", col * (energy * lerpf(1.25, 1.7, night) * (1.0 - overcast * 0.75)))
	# The afterglow belongs to the sun until it has gone, then the moon takes over.
	var west := tod > 0.20 and tod < 0.81
	var g: Vector3 = sun_v if west else moon_v
	var glow: Color = pal_now.glow
	glow.a *= clampf(absf(tod - (0.81 if tod > 0.5 else 0.20)) / 0.03, 0.0, 1.0) * (1.0 - overcast * 0.7) * (0.0 if in_cave else 1.0)
	var gd := Vector3(g.x, 0.0, g.z).normalized()
	for m in [sky_mat, ocean_mat, cloud_mat]:
		m.set_shader_parameter("glow_dir", gd)
		m.set_shader_parameter("glow", glow)
	# The engine's own fog has one colour, so give it the horizon's where you're looking.
	if cam_rig and not in_cave:
		var ahead := -cam_rig.global_transform.basis.z
		var d := Vector3(ahead.x, 0.0, ahead.z).normalized().dot(gd)
		var k4 := pow(maxf(d, 0.0), 4.0)
		var back := 0.5 - 0.5 * d
		env.fog_light_color = haze_now.lerp(pal_now.mid, back * back * glow.a * 0.6).lerp(Color(glow.r, glow.g, glow.b), glow.a * (k4 * 0.45 + k4 * k4 * k4 * 0.55) * 0.8)
	sky_mat.set_shader_parameter("sun_v", sun_v)
	sky_mat.set_shader_parameter("moon_v", moon_v)
	sky_mat.set_shader_parameter("low_sun", 1.0 - smoothstep(0.04, 0.40, sun_v.y))
	sky_mat.set_shader_parameter("sun_tint", (pal_now.light as Color).lerp(Color(1.0, 0.86, 0.52), 0.35))
	sky_mat.set_shader_parameter("turn", time * 0.02)
	sky_mat.set_shader_parameter("drift", sky_drift)
	cloud_mat.set_shader_parameter("light_dir", shown)
	cloud_mat.set_shader_parameter("rim_col", col * (0.35 + 0.65 * k))
	star_mat.set_shader_parameter("moon_v", moon_v)


func _turn_beam(delta: float) -> void:
	lighthouse_beam.rotation.y += delta * 0.8
	beam_mat.set_shader_parameter("strength", night * (1.0 + overcast * 0.5))
	# The lamp flares as a beam sweeps across the camera.
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return
	var to := cam.global_position - lighthouse_beam.global_position
	to.y = 0.0
	var face := absf(to.normalized().dot(lighthouse_beam.global_transform.basis.x))
	lighthouse_flare.set_shader_parameter("strength", night * (0.35 + 0.9 * pow(face, 60.0)))


func _note_lamp(n: Node) -> void:
	if n is OmniLight3D:
		sea_lamps.append(n)


func _pick_lamps() -> void:
	## The eight lamps that would show best on the water from here.
	lit_lamps.clear()
	sea_lamps = sea_lamps.filter(func(l): return is_instance_valid(l))
	if night < 0.05 or in_cave or cam_rig == null:
		return
	var eye: Vector3 = cam_rig.global_position
	var best: Array = []
	for l in sea_lamps:
		if not l.is_inside_tree() or l.light_energy <= 0.02:
			continue
		var at := l.global_position
		if at.y < 0.2 or at.y > 22.0:
			continue
		var d := at.distance_to(eye)
		if d < 150.0 and l.is_visible_in_tree():
			best.append([d / (0.3 + l.light_energy * l.omni_range), l])
	best.sort_custom(func(a, b): return a[0] < b[0])
	for i in mini(best.size(), 8):
		lit_lamps.append(best[i][1])


func _send_lamps() -> void:
	if lit_lamps.is_empty():
		if lamps_sent > 0:
			lamps_sent = 0
			ocean_mat.set_shader_parameter("lamp_count", 0)
		return
	var eye: Vector3 = cam_rig.global_position
	var n := 0
	for l in lit_lamps:
		if not is_instance_valid(l) or not l.is_inside_tree():
			continue
		var at := l.global_position
		var c := l.light_color.srgb_to_linear()
		lamp_spots[n] = Vector4(at.x, at.y, at.z, night * minf(l.light_energy, 1.4) * clampf(l.omni_range / 9.0, 0.35, 1.2) * smoothstep(150.0, 110.0, at.distance_to(eye)))
		lamp_tints[n] = Vector3(c.r, c.g, c.b)
		n += 1
	lamps_sent = n
	ocean_mat.set_shader_parameter("lamps", lamp_spots)
	ocean_mat.set_shader_parameter("lamp_cols", lamp_tints)
	ocean_mat.set_shader_parameter("lamp_count", n)


func _build_ocean() -> void:
	lamp_spots.resize(8)
	lamp_tints.resize(8)
	get_tree().node_added.connect(_note_lamp)
	ocean_mat = ShaderMaterial.new()
	ocean_mat.shader = OCEAN_SHADER
	ocean_mat.set_shader_parameter("noise_tex", SEA_NOISE)
	ocean = MeshInstance3D.new()
	ocean.mesh = _sea_mesh()
	ocean.material_override = ocean_mat
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ocean.extra_cull_margin = 6.0
	add_child(ocean)


func _sea_mesh() -> ArrayMesh:
	## One sheet out to the horizon: 2 m squares under the boat, widening with
	## distance. Every step divides SEA_SNAP, so vertices keep their places as
	## the sheet follows the camera.
	var line: Array[float] = [0.0]
	for run in [[2.0, 64.0], [4.0, 160.0], [8.0, 288.0], [16.0, 464.0], [336.0, 800.0], [800.0, 1600.0], [1600.0, 3200.0]]:
		while line[-1] < run[1] - 0.01:
			line.append(line[-1] + run[0])
	var axis: Array[float] = []
	for i in range(line.size() - 1, 0, -1):
		axis.append(-line[i])
	axis.append_array(line)
	var n := axis.size()
	var verts := PackedVector3Array()
	verts.resize(n * n)
	var idx := PackedInt32Array()
	idx.resize((n - 1) * (n - 1) * 6)
	var k := 0
	for j in n:
		for i in n:
			verts[j * n + i] = Vector3(axis[i], 0.0, axis[j])
			if i < n - 1 and j < n - 1:
				var a := j * n + i
				for o in [0, 1, n + 1, 0, n + 1, n]:
					idx[k] = a + o
					k += 1
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func _send_isles_to_ocean() -> void:
	## Paints how shallow the sea is, and how near a beach, into one small map.
	isles_sent = islands.size()
	var known := Land.sea()
	var data: PackedByteArray = known.data
	var px: int = known.px
	var cell: float = known.box / px
	for isl in islands:
		# Most of it's worked out beforehand (tools/make_land_data.py). These are the ones that aren't land.
		var land: Dictionary = isl.get("land", {})
		if not land.is_empty():
			if land.get("late", false):
				_shoal(isl, data, px, cell)
			continue
		var r: float = isl.r * 1.06
		var fade := 6.0 + r * 0.55
		var surf: float = 15.0 if isl.has("body") else 0.0
		var reach := r + maxf(fade, surf)
		var c := Vector2(isl.pos.x, isl.pos.z) / cell + Vector2.ONE * px * 0.5
		var span := int(reach / cell) + 1
		for y in range(maxi(int(c.y) - span, 0), mini(int(c.y) + span + 1, px)):
			for x in range(maxi(int(c.x) - span, 0), mini(int(c.x) + span + 1, px)):
				var d := (Vector2(x + 0.5, y + 0.5) - c).length() * cell - r
				if d > reach - r:
					continue
				var at := (y * px + x) * 2
				data[at] = maxi(data[at], int(255.0 * (1.0 - smoothstep(0.0, fade, d))))
				if surf > 0.0:
					data[at + 1] = maxi(data[at + 1], int(255.0 * clampf(1.0 - (d + 3.0) / 18.0, 0.0, 1.0)))
	var img := Image.create_from_data(px, px, false, Image.FORMAT_RG8, data)
	ocean_mat.set_shader_parameter("shore_tex", ImageTexture.create_from_image(img))
	ocean_mat.set_shader_parameter("shore_box", known.box)


func _shoal(isl: Dictionary, data: PackedByteArray, px: int, cell: float) -> void:
	## An isle that wasn't there when the map of the sea was drawn.
	var c := Vector2(isl.pos.x, isl.pos.z) / cell + Vector2.ONE * px * 0.5
	var span := int(62.0 / cell)
	for y in range(maxi(int(c.y) - span, 0), mini(int(c.y) + span + 1, px)):
		for x in range(maxi(int(c.x) - span, 0), mini(int(c.x) + span + 1, px)):
			var off := (Vector2(x + 0.5, y + 0.5) - c) * cell
			var d: float = off.length() - Land.reach(isl, isl.pos + Vector3(off.x, 0, off.y)) * 1.06
			if d > 15.0:
				continue
			var at := (y * px + x) * 2
			data[at] = maxi(data[at], int(255.0 * (1.0 - smoothstep(0.0, 13.0, d))))
			data[at + 1] = maxi(data[at + 1], int(255.0 * clampf(1.0 - (d + 3.0) / 18.0, 0.0, 1.0)))


func wave_height(x: float, z: float) -> float:
	# Must match shaders/wave.gdshaderinc.
	var t := time
	var base := sin(x * 0.09 + t * 0.7) * 0.3 + sin(z * 0.12 + t * 0.55) * 0.24 + sin((x + z) * 0.07 + t * 0.9) * 0.16 + sin((x - z) * 0.21 + t * 1.6) * 0.07
	if squall_vec.w > 0.0:
		var f := squall_at(Vector3(x, 0, z))
		base = base * (1.0 + f * 1.3) + f * sin(x * 0.045 + z * 0.03 + t * 1.05) * 0.7
	for w in whirls:
		var dx := x - w.x
		var dz := z - w.y
		var d2 := dx * dx + dz * dz
		if d2 < w.z * w.z:
			var k := 1.0 - sqrt(d2) / w.z
			return base * (1.0 - smoothstep(0.0, 0.6, k)) - w.w * pow(k, 2.2)
	return base


func add_whirl(centre: Vector3, r: float, depth: float) -> void:
	## Sinks a hole in the sea. The shader side is shaders/whirl.gdshaderinc, which holds three.
	whirls.append(Vector4(centre.x, centre.z, r, depth))
	for i in 3:
		RenderingServer.global_shader_parameter_set("whirl_" + "abc"[i], whirls[i] if i < whirls.size() else Vector4.ZERO)


func squall_at(p: Vector3) -> float:
	var d := Vector2(p.x - squall_vec.x, p.z - squall_vec.y).length()
	return squall_vec.w * (1.0 - smoothstep(squall_vec.z * 0.4, squall_vec.z, d))


func _firefly_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0.0, 0.0))
	c.add_point(Vector2(0.2, 1.0))
	c.add_point(Vector2(0.5, 0.4))
	c.add_point(Vector2(0.75, 1.0))
	c.add_point(Vector2(1.0, 0.0))
	return c


func _hill(body: StaticBody3D, r: float, paint: Dictionary, temple: bool, turn: float) -> void:
	## The rise in the middle. Steps all the way round if it was built; ledges and grass if it wasn't.
	if temple:
		_terrain_shape(body, Toon.cyl(r * 0.33, r * 0.5, 2.0, 24), Vector3(0, 2.8, 0))
		var stone: Color = paint.rock.lerp(Color(0.70, 0.67, 0.60), 0.45)
		Beasts._scenery(body, "isle", DressScript.BASE, "kn_temple", Vector3(0, 1.80, 0), 0.0, r / 18.0, {0: stone, 1: paint.rock.darkened(0.25), 2: Color(0.38, 0.52, 0.26).lerp(paint.grass, 0.6)})
		return
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.model("kn_knoll")
	mi.position = Vector3(0, 1.80, 0)
	mi.scale = Vector3(r / 15.0, 1.0, r / 15.0)
	mi.material_override = Land.paint_(paint)
	mi.set_meta("loose", true)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = Land.shape_("kn_knoll")
	cs.position = mi.position
	cs.scale = mi.scale
	body.add_child(cs)


func _island(center: Vector3, r: float, hill := false, island_name := "", look := {}) -> StaticBody3D:
	# look overrides the colours; such places dress themselves, so no grass or flowers.
	# The rest take their ground from the table in dress.gd and keep their meadows.
	var ground: Dictionary = look if not look.is_empty() else DressScript.GROUND.get(island_name, {})
	var c_sand: Color = ground.get("sand", SAND)
	var c_earth: Color = ground.get("earth", EARTH)
	var c_grass: Color = ground.get("grass", GRASS)
	var c_rock: Color = ground.get("rock", ROCK)
	var body := StaticBody3D.new()
	var land := Land.at(center)
	islands.append({"pos": center, "r": r, "name": island_name, "body": body, "tint": c_grass, "shore": c_sand, "land": land, "mound": r * 0.31 if hill else 0.0})
	body.set_meta("ground", ground)
	body.set_meta("land", land)
	body.position = center
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	# Collision keeps the simple tiers; what you see is a ragged shore and an earthy bank.
	var iseed := rng.randf() * 100.0
	_terrain_shape(body, Toon.cyl(r, r * 1.45, 5.0, 28), Vector3(0, 0.7 - 2.5, 0))
	_terrain_shape(body, Toon.cyl(r * 0.72, r * 0.86, 1.2, 28), Vector3(0, 1.25, 0))
	_terrain_look(body, Landform.bank(r, r * 1.45, 5.0, 44, minf(r * 0.06, 1.1), iseed), c_sand, Vector3(0, 0.7 - 2.5, 0), Color(0, 0, 0, 0), 0.0, int(ground.get("sand_s", 2)) if ground != look else 0)
	_terrain_look(body, Landform.bank(r * 0.73, r * 0.92, 1.2, 40, 0.32, iseed + 5.0), c_earth, Vector3(0, 1.24, 0), c_grass, center.y + 1.42)
	# Rocks breaking up the bank.
	for i in int(r * 0.7):
		var ba := rng.randf() * TAU
		var bs := rng.randf_range(0.5, 1.0)
		var bk := MeshInstance3D.new()
		bk.mesh = Landform.rock_mesh(rng.randf() * 50.0)
		bk.scale = Vector3(bs, bs * rng.randf_range(0.8, 1.1), bs)
		bk.material_override = Toon.mat(c_rock.lerp(c_earth, rng.randf() * 0.5).darkened(rng.randf_range(0.0, 0.15)))
		bk.position = Vector3(cos(ba), 0, sin(ba)) * r * rng.randf_range(0.8, 0.88) + Vector3(0, rng.randf_range(0.7, 1.1), 0)
		bk.rotation.y = rng.randf() * TAU
		body.add_child(bk)
	_terrain_look(body, Landform.bank(r * 0.715, r * 0.735, 0.1, 40, 0.3, iseed + 5.0), c_grass, Vector3(0, 1.82, 0), Color(0, 0, 0, 0), 0.0, 1 if ground != look else 0)
	if hill:
		_hill(body, r, {"sand": c_sand, "earth": c_earth, "grass": c_grass, "rock": c_rock}, island_name == "Ruin Isle", iseed)
	# Boulders along the waterline.
	for i in int(r * 0.9):
		var ra := rng.randf() * TAU
		if center == Vector3.ZERO and absf(wrapf(ra, -PI, PI)) < 0.4:
			continue
		var rd := r * rng.randf_range(0.97, 1.2)
		var ry := 0.7 - (rd - r) / (r * 0.45) * 5.0
		var rs := rng.randf_range(0.45, 1.3)
		var rock := MeshInstance3D.new()
		rock.mesh = Landform.rock_mesh(rng.randf() * 50.0)
		rock.scale = Vector3(rs, rs * rng.randf_range(0.85, 1.15), rs)
		rock.material_override = Toon.mat(c_rock.darkened(rng.randf_range(0.0, 0.2)))
		rock.position = Vector3(cos(ra) * rd, ry - rs * 0.1, sin(ra) * rd)
		rock.rotation.y = rng.randf() * TAU
		body.add_child(rock)
	# Invisible wall that only the boat bumps into, so it can't beach itself.
	var barrier := StaticBody3D.new()
	barrier.collision_layer = 2
	barrier.collision_mask = 0
	body.add_child(barrier)
	var bcs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = r * 1.16
	cyl.height = 6.0
	bcs.shape = cyl
	barrier.add_child(bcs)
	if not land.is_empty():
		var paint := {"sand": c_sand, "earth": c_earth, "grass": c_grass, "rock": c_rock}
		Land.raise_(self, body, land, paint, look.get("snow", false))
		Land.plant(self, body, land, ground, paint, not look.is_empty())
	if look.has("snow"):
		for n in body.get_children():
			if not n is MeshInstance3D or not n.material_override is ShaderMaterial:
				continue
			var m: ShaderMaterial = n.material_override
			if m.get_shader_parameter("albedo") == c_grass:
				m.set_shader_parameter("surface", 1)
			if m.get_shader_parameter("surface") in [1, 6, 7]:
				m.set_shader_parameter("snowy", true)
	if r >= 8.0 and not look.has("snow"):
		var ff := CPUParticles3D.new()
		ff.amount = int(r * 1.6)
		ff.lifetime = 5.0
		ff.preprocess = 5.0
		var fm := SphereMesh.new()
		fm.radius = 0.085
		fm.height = 0.17
		fm.radial_segments = 6
		fm.rings = 3
		fm.material = Toon.unshaded(Color(0.85, 1.0, 0.45))
		ff.mesh = fm
		ff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		ff.emission_box_extents = Vector3(r * 0.55, 1.0, r * 0.55)
		ff.position = Vector3(0, 3.0, 0)
		ff.gravity = Vector3.ZERO
		ff.direction = Vector3.UP
		ff.spread = 180.0
		ff.initial_velocity_min = 0.1
		ff.initial_velocity_max = 0.45
		ff.scale_amount_curve = _firefly_curve()
		ff.emitting = false
		ff.visible = false
		body.add_child(ff)
		fireflies.append(ff)
	if not look.is_empty():
		return body
	# Grass tufts and flowers.
	for i in int(r * 2.5):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r * 0.68
		var p := Vector3(cos(a) * d, 1.85, sin(a) * d)
		if hill and d < r * 0.5:
			continue
		if rng.randf() < 0.25:
			# Heather and sea-thrift clumps.
			var fc: Color = [Color(0.66, 0.42, 0.82), Color(0.95, 0.5, 0.6), Color(0.97, 0.95, 0.88), Color(0.98, 0.72, 0.28)][rng.randi() % 4]
			var fturn := rng.randf() * 360.0
			for bit in [["flower_leaves", Color(0.3, 0.5, 0.24)], ["flower_petals", fc], ["flower_hearts", Color(0.98, 0.78, 0.3)]]:
				var fm := Toon.add(body, Toon.model(bit[0]), bit[1], p - Vector3(0, 0.02, 0), Vector3(0, fturn, 0), Vector3.ONE * 1.25)
				fm.material_override = Toon.mat_double_sway(bit[1], 0.12, 0.0)
				fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				fm.visibility_range_end = 80.0
				fm.add_to_group("flowers")
		else:
			var tuft := TuftScript.new()
			tuft.main = self
			tuft.position = body.to_global(p) if body.is_inside_tree() else center + p
			tuft.rotation.y = rng.randf() * TAU
			if ground.has("grass"):
				tuft.color = ground.get("tuft", c_grass.lightened(0.06))
			add_child(tuft)
	return body


func _terrain_shape(body: StaticBody3D, mesh: Mesh, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_convex_shape()
	cs.position = pos
	body.add_child(cs)


func _terrain_look(body: StaticBody3D, mesh: Mesh, color: Color, pos: Vector3, grass := Color(0, 0, 0, 0), line_y := 0.0, surface := 0) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if grass.a > 0.0:
		mi.material_override = Toon.mat_bank(color, grass, line_y)
	else:
		mi.material_override = Toon.mat_surface(color, surface) if surface > 0 else Toon.mat(color)
	mi.position = pos
	body.add_child(mi)


func _terrain(body: StaticBody3D, mesh: Mesh, color: Color, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mesh is CylinderMesh and mesh.height > 0.3:
		# Same collision, but the visible stone is faceted and uneven.
		var cm: CylinderMesh = mesh
		var lseed := rng.randf() * 60.0
		if cm.height > 2.0 and cm.top_radius > 0.4:
			mi.mesh = Landform.strata(cm.top_radius, cm.bottom_radius, cm.height, 32, lseed)
		elif color == GRASS_DARK or color == GRASS:
			mi.mesh = Landform.turf(maxf(cm.top_radius, cm.bottom_radius), cm.height, lseed)
		else:
			var jit := maxf(cm.top_radius, cm.bottom_radius) * 0.07
			mi.mesh = Landform.bank(cm.top_radius, cm.bottom_radius, cm.height, clampi(cm.radial_segments, 7, 24), jit, lseed)
	mi.material_override = Toon.mat(color)
	mi.position = pos
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_convex_shape()
	cs.position = pos
	body.add_child(cs)


func _collider(body: StaticBody3D, pos: Vector3, shape: Shape3D, rot := Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = pos
	cs.rotation_degrees = rot
	body.add_child(cs)


func _cyl_shape(r: float, h: float) -> CylinderShape3D:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	return c


func _box_shape(size: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = size
	return b


func _palm(body: StaticBody3D, pos: Vector3, h := 5.5) -> void:
	# Windswept pines and gnarled broadleaf trees (the name stays for the callers).
	pos = Land.aside(body.get_meta("land", {}), pos)
	pos.y = maxf(pos.y, Land.y_at(body.get_meta("land", {}), pos.x, pos.z) - 0.1)
	var ground: Dictionary = body.get_meta("ground", {})
	var trees: Array = body.get_meta("trees", [])
	trees.append(pos)
	body.set_meta("trees", trees)
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rng.randf() * TAU
	body.add_child(root)
	root.set_meta("fixed", true)
	var pine := rng.randf() < 0.6
	var segs := 4
	var seg_len := h / segs
	var lean := rng.randf_range(0.03, 0.09)
	var node: Node3D = root
	var bark := TRUNK.darkened(0.15) if pine else Color(0.52, 0.43, 0.35)
	if not pine:
		var trunk := Toon.add(root, Toon.model("trunk_a" if rng.randf() < 0.5 else "trunk_b"), bark, Vector3.ZERO, Vector3(0, rng.randf() * 360.0, 0), Vector3.ONE * h / 5.5)
		trunk.material_override = Toon.mat_surface(bark, 4)
		segs = 0
		var top_l := Node3D.new()
		top_l.position.y = h
		root.add_child(top_l)
		top_l.set_meta("fixed", true)
		node = top_l
	for i in segs:
		var s := Node3D.new()
		s.position = Vector3(0, seg_len if i > 0 else 0.0, 0)
		s.rotation.x = lean
		s.rotation.z = rng.randf_range(-0.06, 0.06) if not pine else 0.0
		node.add_child(s)
		s.set_meta("fixed", true)
		Toon.add(s, Toon.cyl(0.17 - i * 0.03, 0.24 - i * 0.03, seg_len * 1.08, 7), bark, Vector3(0, seg_len * 0.5, 0))
		node = s
	var top := Node3D.new()
	top.position.y = seg_len if pine else 0.0
	node.add_child(top)
	top.set_meta("fixed", true)
	if pine:
		var needle := Color(0.18, 0.34, 0.24).lerp(Color(0.24, 0.38, 0.22), rng.randf())
		if ground.has("leaf"):
			needle = needle.lerp(ground.leaf, 0.62).darkened(0.12)
		for k in 5:
			var tr := (2.1 - k * 0.38) * h / 5.5
			var tier := Toon.add(top, Toon.model("pine_tier"), needle.lightened(k * 0.03), Vector3(0, -h * 0.62 + k * h * 0.2, 0), Vector3(0, k * 20, 0), Vector3(tr, 1.5 * h / 5.5, tr))
			tier.material_override = Toon.mat_sway(needle.lightened(k * 0.03), 0.02 + k * 0.006, -4.0, 8)
	else:
		var leaf := LEAF.lerp(Color(0.5, 0.55, 0.25), rng.randf() * 0.6)
		if ground.has("leaf"):
			leaf = leaf.lerp(ground.leaf, 0.8)
		for k in 6:
			var ka := k * TAU / 5.0 + rng.randf()
			var off := Vector3(cos(ka) * 1.1, rng.randf_range(-0.3, 0.6), sin(ka) * 1.1) if k > 0 else Vector3(0, 0.7, 0)
			var blob := MeshInstance3D.new()
			blob.mesh = Toon.model("canopy_a" if rng.randf() < 0.5 else "canopy_b")
			blob.scale = Vector3.ONE * rng.randf_range(0.9, 1.3) * h / 5.5
			blob.material_override = Toon.mat_sway(leaf.darkened(snappedf(rng.randf_range(0.0, 0.15), 0.05)), 0.02, -4.0, 8)
			blob.position = off * h / 5.5
			blob.rotation.y = rng.randf() * TAU
			top.add_child(blob)
	_collider(body, pos + Vector3(0, h * 0.5, 0), _cyl_shape(0.3, h))
	# Camera-only blocker so the camera doesn't end up inside the leaves.
	var cam_block := StaticBody3D.new()
	cam_block.collision_layer = 32
	cam_block.collision_mask = 0
	top.add_child(cam_block)
	var sph := SphereShape3D.new()
	sph.radius = 2.2
	var cs := CollisionShape3D.new()
	cs.shape = sph
	cam_block.add_child(cs)


var windmill_blades: Array[Node3D] = []


func _windmill(body: StaticBody3D, pos: Vector3) -> void:
	# Dressed-stone tower, shingled cap, lattice arms with canvas sails.
	Toon.part(body, "wm_core", Color(0.42, 0.4, 0.38), pos)
	Toon.part(body, "wm_stone", Color(0.88, 0.83, 0.72), pos)
	Toon.part(body, "wm_cap_a", Color(0.7, 0.32, 0.2), pos)
	Toon.part(body, "wm_cap_b", Color(0.78, 0.4, 0.25), pos)
	Toon.part(body, "wm_trim", Color(0.36, 0.25, 0.17), pos, 4)
	for piece in [["arch_door", Color(0.16, 0.42, 0.47)], ["arch_straps", Color(0.2, 0.2, 0.22)], ["arch_frame", Color(0.5, 0.48, 0.45)]]:
		Toon.add(body, Toon.model(piece[0]), piece[1], pos + Vector3(0, 0.0, -1.78), Vector3(-3.8, 180, 0), Vector3(0.95, 1.05, 1.0))
	for w in [[Vector3(0, 3.1, -1.51), 180.0], [Vector3(1.47, 3.6, 0), 90.0], [Vector3(-1.47, 2.4, 0), -90.0]]:
		Toon.add(body, Toon.model("arch_pane"), Color(0.14, 0.15, 0.2), pos + w[0], Vector3(0, w[1], 0), Vector3(0.42, 0.42, 1.0)).material_override = window_mat
		Toon.add(body, Toon.model("arch_frame"), Color(0.5, 0.48, 0.45), pos + w[0], Vector3(0, w[1], 0), Vector3(0.42, 0.42, 1.0))
	_collider(body, pos + Vector3(0, 3.0, 0), _cyl_shape(1.5, 6.0))
	var hub := Node3D.new()
	hub.position = pos + Vector3(0, 5.6, -1.75)
	body.add_child(hub)
	Toon.part(hub, "wm_hub", Color(0.86, 0.66, 0.3))
	for i in 4:
		var arm := Node3D.new()
		arm.rotation.z = i * PI / 2.0
		hub.add_child(arm)
		Toon.part(arm, "wm_arm", Color(0.42, 0.29, 0.19), Vector3.ZERO, 4)
		var sail := MeshInstance3D.new()
		var sq := QuadMesh.new()
		sq.size = Vector2(0.88, 2.9)
		sail.mesh = sq
		sail.material_override = Toon.mat_cloth(Color(0.95, 0.9, 0.78), Color(0.8, 0.28, 0.2), Color(0, 0, 0, 0), 2.0, -1, Color(0, 0, 0), true)
		sail.position = Vector3(0.53, 2.24, 0.06)
		arm.add_child(sail)
	windmill_blades.append(hub)


func _rock(body: StaticBody3D, pos: Vector3, s: float) -> void:
	pos = Land.aside(body.get_meta("land", {}), pos, 1.6 + s)
	pos.y = maxf(pos.y, Land.y_at(body.get_meta("land", {}), pos.x, pos.z) - 0.1)
	var rk := Toon.add(body, Landform.rock_mesh(rng.randf() * 50.0), ROCK, pos, Vector3(rng.randf_range(-20, 20), rng.randf() * 360, 0), Vector3(s, s * 0.85, s * rng.randf_range(0.8, 1.2)))
	var tint: Color = body.get_meta("ground", {}).get("rock", ROCK)
	rk.material_override = Toon.mat(tint.darkened(rng.randf_range(0.0, 0.12)))
	var sh := SphereShape3D.new()
	sh.radius = s * 0.8
	_collider(body, pos, sh)


func _tent(body: Node3D, kind: String, pos: Vector3, yaw: float, base: Color, stripe: Color) -> void:
	# kind "tent" is the ridge tent, "bell" the round pavilion. Both open toward their +z.
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = yaw
	body.add_child(n)
	n.set_meta("fixed", true)
	for piece in [["_a", base], ["_b", stripe], ["_v", stripe]]:
		if kind == "tent" and piece[0] == "_v":
			continue
		var mi := Toon.part(n, kind + piece[0], piece[1])
		mi.material_override = Toon.mat_double(piece[1])
	var dark := Toon.part(n, kind + "_dark", Color(0.12, 0.09, 0.1), Vector3.ZERO, -1, false)
	var dm := Toon.unshaded(Color(0.13, 0.1, 0.11))
	dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	dark.material_override = dm
	if kind == "tent":
		Toon.part(n, "tent_poles", Color(0.45, 0.31, 0.2), Vector3.ZERO, 4)
		Toon.part(n, "tent_ropes", Color(0.82, 0.72, 0.5), Vector3.ZERO, -1, false)
	else:
		Toon.part(n, "bell_pole", Color(0.86, 0.66, 0.3))
		Toon.flag(n, Vector2(1.0, 0.45), stripe, Vector3(0, 3.95, 0), 0.0, Color(0, 0, 0, 0), -1, Color(0, 0, 0), 0.7)


func _bank_y(body: StaticBody3D, pos: Vector3) -> float:
	## Near an island's edge, follow the bank down so nothing hangs over it. Unless the land goes on.
	var there: float = Land.y_at(body.get_meta("land", {}), pos.x, pos.z)
	if there > 0.9 and absf(pos.y - 1.85) < 0.7:
		return maxf(there - 0.02, pos.y) if Vector2(pos.x, pos.z).length() > 1.0 and there > pos.y else pos.y
	for isl in islands:
		if isl.get("body") == body and absf(pos.y - 1.85) < 0.7:
			var k := inverse_lerp(isl.r * 0.73, isl.r * 0.92, Vector2(pos.x, pos.z).length())
			return lerpf(1.84, 0.66, minf(k, 1.0)) - 0.12 if k > 0.0 else pos.y
	return pos.y


func _sign(body: StaticBody3D, pos: Vector3, text: String) -> void:
	pos.y = _bank_y(body, pos)
	var tilt := Vector3(0, rng.randf_range(-12, 12), rng.randf_range(-3, 3))
	Toon.add(body, Toon.model("sign_post"), WOOD.darkened(0.1), pos, tilt).material_override = Toon.mat_surface(WOOD.darkened(0.1), 4)
	for face in [0.0, 180.0]:
		var fr := tilt + Vector3(0, face, 0)
		Toon.add(body, Toon.model("sign_board"), Color(0.6, 0.45, 0.3), pos, fr).material_override = Toon.mat_surface(Color(0.6, 0.45, 0.3), 4)
		Toon.add(body, Toon.model("sign_nails"), Color(0.25, 0.25, 0.28), pos, fr)
		var face_node := Node3D.new()
		face_node.position = pos
		face_node.rotation_degrees = fr
		body.add_child(face_node)
		face_node.set_meta("fixed", true)
		for i in 3:
			Toon.add(face_node, Toon.box(Vector3(0.95 - i * 0.22, 0.05, 0.02)), Color(0.3, 0.19, 0.1), Vector3(-0.05 + i * 0.02, 1.76 - i * 0.28, 0.16))
	_collider(body, pos + Vector3(0, 0.7, 0), _box_shape(Vector3(0.3, 1.4, 0.3)))
	add_interactable(body.to_global(pos), 2.6, "E  Read", func(): open_dialog("Signpost", [text]))


func _pedestal(body: StaticBody3D, pos: Vector3, pearl_id: String) -> void:
	Toon.add(body, Toon.cyl(0.7, 0.95, 0.9, 6), Color(0.28, 0.29, 0.31), pos + Vector3(0, 0.45, 0))
	Toon.add(body, Toon.cyl(0.85, 0.85, 0.15, 6), Color(0.2, 0.2, 0.22), pos + Vector3(0, 0.95, 0))
	var rune := Toon.add(body, Toon.cyl(0.72, 0.8, 0.06, 6), Color(0.45, 1.0, 0.85), pos + Vector3(0, 0.6, 0))
	rune.material_override = Toon.unshaded(Color(0.45, 1.0, 0.85))
	_collider(body, pos + Vector3(0, 0.5, 0), _cyl_shape(0.85, 1.0))
	if not collected_pearls.has(pearl_id):
		var p := spawn_pickup("pearl", 1, body.to_global(pos + Vector3(0, 1.3, 0)))
		p.pearl_id = pearl_id


func _pillar(body: StaticBody3D, pos: Vector3, h: float, broken := false) -> void:
	var stone := Color(0.55, 0.56, 0.52).darkened(rng.randf_range(0.0, 0.1))
	var rot := Vector3(rng.randf_range(-8, 8), 0, rng.randf_range(-8, 8)) if broken else Vector3.ZERO
	Toon.add(body, Toon.model("column_base"), stone, pos, Vector3(0, rng.randf() * 90.0, 0), Vector3(1.0, 1.0, 1.0))
	if broken:
		Toon.add(body, Toon.model("column_broken"), stone, pos + Vector3(0, 0.34, 0), rot + Vector3(0, rng.randf() * 360.0, 0), Vector3(1.0, h * 0.95, 1.0))
	else:
		Toon.add(body, Toon.model("column_shaft"), stone, pos + Vector3(0, 0.34, 0), Vector3.ZERO, Vector3(1.0, h - 0.56, 1.0))
		Toon.add(body, Toon.model("column_cap"), stone, pos + Vector3(0, h - 0.24, 0), Vector3.ZERO, Vector3(1.0, 1.0, 1.0))
	Toon.add(body, Toon.cyl(0.62, 0.7, minf(h * 0.22, 1.2), 12), Color(0.42, 0.55, 0.3), pos + Vector3(0, 0.34 + minf(h * 0.11, 0.6), 0), rot, Vector3(1.0, 1.0, 1.0)).material_override = Toon.mat_sway(Color(0.42, 0.55, 0.3), 0.0, 0.0)
	_collider(body, pos + Vector3(0, h * 0.5, 0), _cyl_shape(0.6, h))


func _scatter_glass(center: Vector3, r: float, count: int, y := 2.3) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.2, 1.0) * r
		var v := 1 if rng.randf() < 0.75 else 5
		spawn_pickup("glass", v, center + Vector3(cos(a) * d, y, sin(a) * d))


func _gloops(center: Vector3, r: float, count: int, color: Color, size := 1.0) -> void:
	for i in count:
		var a := TAU * i / count + rng.randf_range(-0.3, 0.3)
		var d := rng.randf_range(0.3, 0.55) * r
		spawn_enemy(center + Vector3(cos(a) * d, 3.0, sin(a) * d), center, r * 0.68, color, size)


func _build_islands() -> void:
	# --- Home Isle: lighthouse, hut, dock and the boat.
	var home := _island(Vector3.ZERO, 16.0, false, "Home Isle")
	var lh := Vector3(-6, 1.85, -6)
	window_mat = StandardMaterial3D.new()
	window_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	window_mat.albedo_color = Color(0.16, 0.18, 0.22)
	# A dressed-stone tower with red bands, an iron gallery and a glazed lantern room.
	var lh_iron := Color(0.2, 0.22, 0.26)
	var lh_red := Color(0.74, 0.2, 0.16)
	Toon.part(home, "lh_core", Color(0.42, 0.4, 0.38), lh)
	Toon.part(home, "lh_stone", Color(0.9, 0.86, 0.76), lh)
	Toon.part(home, "lh_red", lh_red, lh)
	Toon.part(home, "lh_plinth", Color(0.5, 0.49, 0.47), lh, 3)
	var lh_door := Node3D.new()
	lh_door.position = lh + Vector3(0, 0.42, 1.66)
	lh_door.rotation_degrees.x = -3.8
	home.add_child(lh_door)
	lh_door.set_meta("fixed", true)
	Toon.add(lh_door, Toon.model("arch_door"), Color(0.4, 0.26, 0.16), Vector3.ZERO, Vector3.ZERO, Vector3(0.72, 0.8, 1.0))
	Toon.add(lh_door, Toon.model("arch_straps"), lh_iron, Vector3.ZERO, Vector3.ZERO, Vector3(0.72, 0.8, 1.0))
	Toon.add(lh_door, Toon.model("arch_frame"), lh_red, Vector3(0, 0, 0.02), Vector3.ZERO, Vector3(0.72, 0.8, 1.0))
	for wy in [3.2, 5.4]:
		var lw := Node3D.new()
		lw.position = lh + Vector3(0, wy, 1.62 - wy * 0.068 + 0.04)
		lw.rotation_degrees.x = -3.8
		home.add_child(lw)
		lw.set_meta("fixed", true)
		var pane := Toon.add(lw, Toon.model("arch_pane"), Color(0.14, 0.15, 0.2), Vector3.ZERO, Vector3.ZERO, Vector3(0.36, 0.42, 1.0))
		pane.material_override = window_mat
		Toon.add(lw, Toon.model("arch_bars"), lh_iron, Vector3(0, 0, 0.005), Vector3.ZERO, Vector3(0.36, 0.42, 1.0))
		Toon.add(lw, Toon.model("arch_frame"), Color(0.62, 0.6, 0.56), Vector3(0, 0, 0.01), Vector3.ZERO, Vector3(0.36, 0.42, 1.0))
	Toon.part(home, "lh_frame", lh_iron, lh)
	var glass := Toon.part(home, "lh_glass", Color(0.8, 0.9, 0.95), lh, -1, false)
	glass.material_override = Toon.soft(Color(0.85, 0.95, 1.0, 0.28))
	glass.material_override.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	glass.material_override.albedo_texture = null
	glass.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	Toon.part(home, "lh_cap", lh_red, lh)
	Toon.part(home, "lh_ball", Color(0.86, 0.66, 0.3), lh)
	var lamp := Toon.add(home, Toon.sphere(0.42), Color(1, 0.95, 0.6), lh + Vector3(0, 8.4, 0))
	lamp.material_override = Toon.mat(Color(1, 0.95, 0.6), Color(1, 0.85, 0.4, 0.8))
	lighthouse_light = OmniLight3D.new()
	lighthouse_light.position = lh + Vector3(0, 8.3, 0)
	lighthouse_light.omni_range = 16.0
	lighthouse_light.light_color = Color(1.0, 0.85, 0.5)
	home.add_child(lighthouse_light)
	lighthouse_beam = Node3D.new()
	lighthouse_beam.position = lh + Vector3(0, 8.3, 0)
	home.add_child(lighthouse_beam)
	beam_mat = ShaderMaterial.new()
	beam_mat.shader = preload("res://shaders/light_beam.gdshader")
	beam_mat.set_shader_parameter("noise_tex", SEA_NOISE)
	lighthouse_flare = ShaderMaterial.new()
	lighthouse_flare.shader = preload("res://shaders/flare.gdshader")
	var flare := MeshInstance3D.new()
	var fq := QuadMesh.new()
	fq.size = Vector2(9.0, 9.0)
	flare.mesh = fq
	flare.material_override = lighthouse_flare
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lighthouse_beam.add_child(flare)
	for side in [-1.0, 1.0]:
		var bm := MeshInstance3D.new()
		var cone := Toon.cyl(3.6, 0.32, 70.0, 28)
		cone.cap_top = false
		cone.cap_bottom = false
		bm.mesh = cone
		bm.material_override = beam_mat
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bm.rotation_degrees = Vector3(0, 0, 90 * side)
		bm.position = Vector3(-35.0 * side, 0, 0)
		lighthouse_beam.add_child(bm)
	_collider(home, lh + Vector3(0, 4.5, 0), _cyl_shape(1.55, 9.0))
	_lighthouse_balcony(home, lh)
	var hut := Vector3(6, 1.85, -6)
	var hut_frame := Node3D.new()
	hut_frame.position = hut
	hut_frame.rotation_degrees.y = -20.0
	home.add_child(hut_frame)
	hut_frame.set_meta("fixed", true)
	# A log cottage on a stone footing: slate roof, board gables, stone chimney.
	var cot_trim := Color(0.93, 0.86, 0.68)
	var cot_paint := Color(0.16, 0.42, 0.47)
	Toon.add(hut_frame, Toon.box(Vector3(5.5, 0.55, 4.4)), Color(0.55, 0.53, 0.5), Vector3(0, 0.26, 0)).material_override = Toon.mat_surface(Color(0.55, 0.53, 0.5), 3)
	Toon.add(hut_frame, Toon.box(Vector3(4.8, 2.9, 3.8)), Color(0.2, 0.14, 0.1), Vector3(0, 1.95, 0))
	Toon.part(hut_frame, "cot_logs", Color(0.5, 0.34, 0.22), Vector3.ZERO, 4)
	Toon.part(hut_frame, "cot_logends", Color(0.78, 0.6, 0.4))
	Toon.part(hut_frame, "cot_gable", Color(0.58, 0.42, 0.28), Vector3.ZERO, 4)
	Toon.part(hut_frame, "cot_roofdeck", Color(0.16, 0.14, 0.14))
	Toon.part(hut_frame, "cot_slate_a", Color(0.26, 0.36, 0.48))
	Toon.part(hut_frame, "cot_slate_b", Color(0.32, 0.43, 0.55))
	Toon.part(hut_frame, "cot_trim", cot_trim)
	Toon.part(hut_frame, "cot_chimney", Color(0.6, 0.57, 0.53), Vector3.ZERO, 3)
	var smoke := CPUParticles3D.new()
	smoke.position = Vector3(-1.6, 6.35, -0.9)
	smoke.amount = 14
	smoke.lifetime = 3.5
	smoke.direction = Vector3(0.3, 1, 0)
	smoke.spread = 12.0
	smoke.gravity = Vector3(0.4, 0.3, 0)
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 1.0
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 1.6
	var sq := QuadMesh.new()
	sq.size = Vector2(0.8, 0.8)
	sq.material = Toon.soft(Color(0.8, 0.8, 0.8, 0.35))
	smoke.mesh = sq
	hut_frame.add_child(smoke)
	Toon.add(hut_frame, Toon.model("arch_door"), cot_paint, Vector3(0.0, 0.52, 2.14), Vector3.ZERO, Vector3(1.05, 1.12, 1.0))
	Toon.add(hut_frame, Toon.model("arch_straps"), Color(0.2, 0.2, 0.22), Vector3(0.0, 0.52, 2.14), Vector3.ZERO, Vector3(1.05, 1.12, 1.0))
	Toon.add(hut_frame, Toon.model("arch_frame"), cot_trim, Vector3(0.0, 0.52, 2.16), Vector3.ZERO, Vector3(1.05, 1.12, 1.0))
	Toon.add(hut_frame, Toon.box(Vector3(1.8, 0.14, 0.9)), Color(0.55, 0.53, 0.5), Vector3(0.0, 0.5, 2.55)).material_override = Toon.mat_surface(Color(0.55, 0.53, 0.5), 3)
	# Fishing net drying on a pole by the wall.
	Toon.add(hut_frame, Toon.model("fish_net"), Color(0.86, 0.78, 0.58), Vector3(2.68, 1.75, 0.3), Vector3(0, 90, 0), Vector3(1.35, 1.1, 1.0))
	for fz in 5:
		var fu := fz / 4.0
		Toon.add(hut_frame, Toon.sphere(0.1, 10, 5), [Color(0.9, 0.42, 0.24), Color(0.35, 0.7, 0.72)][fz % 2], Vector3(2.78, 2.5 - 0.22 * sin(PI * fu), 1.45 - fu * 2.3))
	var flower_cols := [Color(0.95, 0.4, 0.45), Color(1.0, 0.85, 0.35), Color(0.95, 0.95, 0.9), Color(0.7, 0.5, 0.95)]
	for wx in [-1.5, 1.6]:
		var wmi := MeshInstance3D.new()
		wmi.mesh = Toon.box(Vector3(0.9, 0.8, 0.06))
		wmi.material_override = window_mat
		wmi.position = Vector3(wx, 1.85, 2.12)
		hut_frame.add_child(wmi)
		Toon.add(hut_frame, Toon.model("cot_winframe"), cot_trim, Vector3(wx, 1.85, 2.15))
		for s in [-1.0, 1.0]:
			Toon.add(hut_frame, Toon.model("cot_shutter"), cot_paint, Vector3(wx + s * 0.78, 1.43, 2.17), Vector3(0, s * 12.0, 0))
		Toon.add(hut_frame, Toon.model("cot_flowerbox"), Color(0.55, 0.38, 0.24), Vector3(wx, 1.1, 2.3))
		for f in 6:
			var fp := Vector3(wx - 0.42 + f * 0.17, 1.42 + rng.randf_range(0.0, 0.08), 2.3 + rng.randf_range(-0.06, 0.06))
			Toon.add(hut_frame, Toon.sphere(0.1, 8, 4), Color(0.3, 0.55, 0.26), fp - Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1.2, 0.8, 1.2))
			Toon.add(hut_frame, Toon.sphere(0.065, 8, 4), flower_cols[(f + int(wx)) % 4], fp + Vector3(0, 0.05, 0))
	_collider(home, hut + Vector3(0, 1.5, 0), _box_shape(Vector3(5, 3, 4)), Vector3(0, -20, 0))
	# Dock out to the east with the boat moored at the end.
	Toon.part(home, "dock_planks", WOOD, Vector3.ZERO, 4)
	Toon.part(home, "dock_beams", WOOD.darkened(0.3), Vector3.ZERO, 4)
	Toon.part(home, "dock_posts", Color(0.42, 0.3, 0.2), Vector3.ZERO, 4)
	Toon.part(home, "dock_rope", Color(0.82, 0.72, 0.5), Vector3.ZERO, -1, false)
	Toon.part(home, "dock_ladder", WOOD.darkened(0.15), Vector3.ZERO, 4)
	_collider(home, Vector3(21.2, 0.6, 0), _box_shape(Vector3(13.3, 0.3, 2.3)))
	_sign(home, Vector3(11, 1.85, 2.5),
		"\"Seaward Harbour\"\nBoard with E. W raises the sail a notch, S lowers it, A/D turn the wheel, R drops anchor.\nWind on the beam is fastest. Dead into the wind, you barely crawl.\nOr stand on the dock and press E to fish. Pell pays for a full fish log!")
	_sign(home, Vector3(-2, 1.85, 9),
		"\"Lodestones\"\nOne lies to the east, one to the west, one far to the south.\nBogtoads guard them. Use your sword: click three times for a spin slash!")
	for p in [Vector3(13, 0.7, -6), Vector3(-12, 0.7, 7), Vector3(-13.5, 0.7, -3), Vector3(4, 0.7, 13.5), Vector3(-4, 0.7, -13.5), Vector3(12.5, 0.7, 7.5)]:
		_palm(home, p, rng.randf_range(4.5, 6.5))
	_barrels(home, [Vector3(3.2, 1.85, -2.8), Vector3(2.4, 1.85, -3.6), Vector3(9.5, 1.85, -9.5), Vector3(-9, 1.85, -1)])
	_npc("captain", Vector3(11.2, 1.85, -2.2), "Captain Brine", _talk_captain)
	_npc("shopkeeper", Vector3(8.2, 1.85, -2.2), "Pell the Trader", _talk_shop)
	_build_hammock(home, Vector3(8.5, 1.85, 6.5))
	_build_nyx()
	_build_bounty_board(home, Vector3(-10.5, 1.85, -7.5))
	_wanted_board(home, Vector3(-7.4, 1.85, -8.4))
	_trade_board(home, Vector3(7.0, 1.85, 2.6), "Home Isle")
	fishing = FishingScript.new()
	fishing.main = self
	add_child(fishing)
	add_interactable(Vector3(23.5, 1.0, -0.6), 1.8, "E  Fish off the dock", func(): fishing.start(), func(): return not player.in_boat)
	_sign(home, Vector3(-10.5, 1.85, -9),
		"\"Gull Rock\"\nFar to the SOUTH-WEST stands Gull Rock, where the old windsmith hid his Gale Boomerang.")
	var dummy := DummyScript.new()
	dummy.main = self
	dummy.position = Vector3(-5, 1.85, 5)
	add_child(dummy)
	_rock(home, Vector3(-9, 1.85, 3), 1.0)
	_rock(home, Vector3(9, 1.85, -1), 0.7)
	_scatter_glass(Vector3.ZERO, 9.0, 6)

	# --- Breezy Isle (east): hill with a pearl on top.
	var east_c := Vector3(105, 0, -50)
	var east := _island(east_c, 15.0, true, "Breezy Isle")
	# The pearl sits atop a tall spire. Ride the updraft to reach it.
	var spire := Vector3(-2, 3.8, 2)
	_terrain(east, Toon.cyl(1.9, 2.4, 9.0, 10), ROCK, spire + Vector3(0, 4.5, 0))
	_terrain(east, Toon.cyl(2.7, 2.2, 0.6, 12), GRASS_DARK, spire + Vector3(0, 9.2, 0))
	_pedestal(east, spire + Vector3(0, 9.5, 0), "east")
	var vent := UpdraftScript.new()
	vent.main = self
	vent.height = 15.0
	vent.position = east_c + Vector3(1.3, 3.8, -0.7)
	add_child(vent)
	_windmill(east, Vector3(-9, 1.85, -4))
	_npc("wren", east_c + Vector3(-6.5, 1.85, 5.5), "Old Wren", _talk_wren)
	_sign(east, Vector3(4.5, 1.85, 9), "\"Breezy Spire\"\nThe lodestone rests high above. Step into the rising wind on the hilltop and let it carry you up!")
	_barrels(east, [Vector3(4, 1.85, 8), Vector3(5.2, 1.85, 7.4)])
	for a in 6:
		var ang := a * TAU / 6.0 + 0.3
		_palm(east, Vector3(cos(ang) * 12.5, 0.7, sin(ang) * 12.5), rng.randf_range(4.5, 6.0))
	_gloops(east_c, 15.0, 4, Color(0.62, 0.35, 0.9))
	spawn_crab(east_c + Vector3(8, 3, -4), east_c, 15.0 * 0.68)
	spawn_divebird(east_c, 15.0 * 0.68)
	_scatter_glass(east_c, 10.0, 5)

	# --- Stone Isle (west): ring of boulders.
	var west_c := Vector3(-110, 0, -40)
	var west := _island(west_c, 13.0, false, "Stone Isle")
	for a in 9:
		var ang := a * TAU / 9.0
		if a == 2:
			continue
		_rock(west, Vector3(cos(ang) * 6.5, 1.85, sin(ang) * 6.5), rng.randf_range(1.0, 1.6))
	_rock(west, Vector3(9, 0.7, 8), 2.2)
	_rock(west, Vector3(-10, 0.7, -6), 1.8)
	_pedestal(west, Vector3(0, 1.85, 0), "west")
	_barrels(west, [Vector3(-3, 1.85, -7.5), Vector3(-2, 1.85, -8.2), Vector3(-7, 1.85, 2)])
	_palm(west, Vector3(-9, 0.7, 7))
	_terrain_shape(west, Toon.sphere(3.2, 16, 8), Vector3(1.5, 1.4, 12.0))
	for rk in [["rock_a", Vector3(1.3, 1.9, 13.0), Vector3(5.0, 5.6, 3.9), 40.0], ["rock_c", Vector3(-1.9, 1.5, 11.6), Vector3(2.0, 2.1, 2.1), 100.0], ["rock_b", Vector3(4.7, 1.4, 11.7), Vector3(2.0, 2.3, 2.0), 10.0], ["rock_d", Vector3(3.9, 1.5, 9.4), Vector3(0.95, 1.1, 0.9), 70.0]]:
		Toon.add(west, Toon.model(rk[0]), ROCK.darkened(0.04), rk[1], Vector3(0, rk[3], 0), rk[2]).material_override = Toon.mat(ROCK.darkened(0.04))
	Toon.add(west, Toon.box(Vector3(2.7, 2.5, 0.9)), ROCK.darkened(0.12), Vector3(1.5, 2.9, 9.95))
	Toon.part(west, "cave_arch", Color(0.6, 0.58, 0.55), Vector3(1.5, 1.8, 9.4), 3)
	var gloom := Toon.add(west, Toon.model("arch_pane"), Color(0.05, 0.06, 0.1), Vector3(1.5, 1.8, 9.46), Vector3(0, 180, 0), Vector3(2.5, 1.62, 1.0))
	gloom.material_override = Toon.unshaded(Color(0.05, 0.07, 0.12))
	for sx in [-1.0, 1.0]:
		var lamp_p := Vector3(1.5 + sx * 2.05, 3.55, 8.85)
		Toon.add(west, Toon.model("lantern_frame"), Color(0.2, 0.2, 0.22), lamp_p, Vector3.ZERO, Vector3.ONE * 1.5)
		Toon.add(west, Toon.model("lantern_glass"), Color(0.5, 1.0, 0.9), lamp_p, Vector3.ZERO, Vector3.ONE * 1.5).material_override = Toon.unshaded(Color(0.55, 1.0, 0.9))
		Toon.add(west, Toon.box(Vector3(0.07, 0.07, 0.6)), Color(0.2, 0.2, 0.22), lamp_p + Vector3(0, 0.36, 0.25))
	add_interactable(west_c + Vector3(1.5, 1.85, 10.6) - Vector3(0, 0, 2.0), 2.2, "E  Enter Gale Cave", enter_cave)
	_gloops(west_c, 13.0, 4, Color(0.95, 0.45, 0.25))
	spawn_divebird(west_c, 13.0 * 0.68)
	spawn_crab(west_c + Vector3(-6, 3, 5), west_c, 13.0 * 0.68)
	spawn_shellback(west_c + Vector3(6, 2.5, -5), west_c, 13.0 * 0.68)
	spawn_enemy(west_c + Vector3(2.5, 3, 2.5), west_c, 13.0 * 0.68, Color(0.9, 0.3, 0.2), 1.5)
	_scatter_glass(west_c, 8.0, 5)

	# --- Ruin Isle (south): old pillars and a big guardian.
	var south_c := Vector3(25, 0, 140)
	var south := _island(south_c, 18.0, true, "Ruin Isle")
	for a in 8:
		var ang := a * TAU / 8.0
		_pillar(south, Vector3(cos(ang) * 10.5, 1.85, sin(ang) * 10.5), rng.randf_range(2.0, 3.0) if a % 3 == 0 else 4.5, a % 3 == 0)
	_pedestal(south, Vector3(0, 3.8, 0), "south")
	if not collected_pearls.has("south"):
		var puzzle := PuzzleScript.new()
		puzzle.main = self
		puzzle.position = south_c + Vector3(0, 3.8, 0)
		add_child(puzzle)
		var cpos: Array = []
		for k in 4:
			var ang := PI / 8.0 + k * PI / 2.0
			cpos.append(south_c + Vector3(cos(ang) * 9.8, 1.85, sin(ang) * 9.8))
		puzzle.setup(cpos)
		_sign(south, Vector3(3, 1.85, 13.5), "\"Ruins of the Four Winds\"\nStrike the four wind crystals. Only when all shine together will the barrier fall.\nBe quick, their light fades!")
	_npc("scholar", south_c + Vector3(5, 1.85, 10), "Professor Quill", _talk_quill)
	_build_vault_hatch(south)
	_barrels(south, [Vector3(7, 1.85, 4), Vector3(-6, 1.85, 7), Vector3(-5.2, 1.85, 7.8)])
	for p in [Vector3(15, 0.7, 5), Vector3(-14, 0.7, 9), Vector3(5, 0.7, -16)]:
		_palm(south, p)
	_gloops(south_c, 18.0, 4, Color(0.2, 0.75, 0.7))
	spawn_crab(south_c + Vector3(9, 3, 9), south_c, 18.0 * 0.68)
	spawn_shellback(south_c + Vector3(-9, 2.5, 9), south_c, 18.0 * 0.68)
	spawn_enemy(south_c + Vector3(-6, 3, -6), south_c, 18.0 * 0.68, Color(0.75, 0.15, 0.3), 2.2)
	spawn_mossguard(south_c + Vector3(7, 3, -7), south_c, 18.0 * 0.68)
	_scatter_glass(south_c, 12.0, 6)

	# --- Little islets dotted around the sea.
	var islets := [Vector3(-45, 0, 65), Vector3(60, 0, 45), Vector3(-55, 0, -115), Vector3(145, 0, 50), Vector3(40, 0, -110)]
	for idx in islets.size():
		var c: Vector3 = islets[idx]
		var islet := _island(c, rng.randf_range(4.5, 6.0))
		_palm(islet, Vector3(rng.randf_range(-1.5, 1.5), 1.85, rng.randf_range(-1.5, 1.5)))
		_chest(c + Vector3(-0.5, 1.85, -2.0), "islet_%d" % idx, "heart_container" if idx == 2 else "glass", [40, 30, 0, 60, 50][idx])
		spawn_pickup("glass", 20 if rng.randf() < 0.4 else 5, c + Vector3(2, 2.4, 0))
		spawn_pickup("glass", 1, c + Vector3(-2, 2.4, 1))


func _build_gull_rock() -> void:
	var c := Vector3(-150, 0, 110)
	var gull := _island(c, 15.0, true, "Gull Rock")
	for a in 7:
		var ang := a * TAU / 7.0 + 0.3
		_rock(gull, Vector3(cos(ang) * 8.5, 1.85, sin(ang) * 8.5), rng.randf_range(0.8, 1.4))
	for p in [Vector3(11, 0.7, -6), Vector3(-12, 0.7, -4), Vector3(-6, 0.7, 12)]:
		_palm(gull, p, rng.randf_range(4.5, 6.0))
	_chest(c + Vector3(0, 3.8, 0), "boomerang", "boomerang", 0)
	_sign(gull, Vector3(4, 1.85, 12.5), "\"Gull Rock\"\nThe old windsmith left his Gale Boomerang atop this rock.\nThe eyes on the poles watch over his last treasure. Only something thrown can reach them.")
	_gloops(c, 15.0, 4, Color(0.95, 0.55, 0.2))
	spawn_crab(c + Vector3(-7, 3, 6), c, 15.0 * 0.68)
	spawn_crab(c + Vector3(7, 3, 6), c, 15.0 * 0.68)
	spawn_mossguard(c + Vector3(-3, 3, 7), c, 15.0 * 0.68)
	spawn_divebird(c, 15.0 * 0.68)
	spawn_divebird(c, 15.0 * 0.68)
	if opened_chests.has("gull_cage"):
		_chest(c + Vector3(9, 1.85, -3), "gull_cage", "heart_container", 0)
		return
	var cage := StaticBody3D.new()
	cage.collision_layer = 1
	cage.position = c + Vector3(9, 1.85, -3)
	add_child(cage)
	var cs := CollisionShape3D.new()
	cs.shape = _box_shape(Vector3(3.4, 3.0, 3.4))
	cs.position.y = 1.5
	cage.add_child(cs)
	for i in 4:
		for k in 4:
			var side := Vector3([1, -1, 0, 0][i], 0, [0, 0, 1, -1][i])
			var along := Vector3(side.z, 0, side.x) * (-1.2 + k * 0.8)
			Toon.add(cage, Toon.cyl(0.07, 0.07, 3.0, 6), Color(0.4, 0.4, 0.45), side * 1.65 + along + Vector3(0, 1.5, 0))
	var wrought := Color(0.30, 0.31, 0.37)
	for y in [0.12, 1.55, 2.92]:
		for q in [[Vector3(0, y, 1.65), 0.0], [Vector3(0, y, -1.65), 0.0], [Vector3(1.65, y, 0), 90.0], [Vector3(-1.65, y, 0), 90.0]]:
			Toon.add(cage, Toon.box(Vector3(3.42, 0.14, 0.16)), wrought, q[0], Vector3(0, q[1], 0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Toon.add(cage, Toon.cyl(0.13, 0.15, 3.2, 8), wrought, Vector3(sx * 1.65, 1.6, sz * 1.65))
			Toon.add(cage, Toon.sphere(0.19, 10, 6), Color(0.86, 0.64, 0.28), Vector3(sx * 1.65, 3.3, sz * 1.65))
	Toon.add(cage, Toon.cyl(0.22, 2.36, 0.85, 4), wrought.lightened(0.06), Vector3(0, 3.4, 0), Vector3(0, 45, 0))
	Toon.add(cage, Toon.torus(0.20, 0.32), Color(0.86, 0.64, 0.28), Vector3(0, 4.05, 0), Vector3(90, 0, 0))
	Join.run(cage, [], 100.0)
	var lit := [0]
	var chest_locked := func(): return lit[0] < 2
	_chest(c + Vector3(9, 1.85, -3), "gull_cage", "heart_container", 0, chest_locked)
	for tp in [Vector3(-9, 1.85, -6), Vector3(2, 3.8, -9.5)]:
		var tg := TargetScript.new()
		tg.main = self
		tg.position = c + tp + Vector3.UP * 6.5
		tg.on_lit = func():
			lit[0] += 1
			if lit[0] >= 2:
				play_sfx("pearl")
				hud.show_message("The cage creaks open!", 3.0)
				shake_camera(0.3)
				var tw := cage.create_tween()
				tw.tween_property(cage, "position:y", cage.position.y + 8.0, 1.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
				tw.tween_callback(cage.queue_free)
			else:
				hud.show_message("One eye closes... one more to go!", 2.5)
		add_child(tg)


func _build_sea() -> void:
	# Snapfins patrol the open water between islands.
	for c in [Vector3(55, 0, -30), Vector3(-60, 0, -20), Vector3(70, 0, 95), Vector3(-30, 0, 120), Vector3(0, 0, -120), Vector3(-90, 0, 60), Vector3(120, 0, -110)]:
		var f := SnapfinScript.new()
		f.main = self
		f.center = c
		f.position = c + Vector3(18, 0, 0)
		add_child(f)
	# Five bottled letters drift in far-flung waters.
	var bottle_spots := [Vector3(-150, 0, 10), Vector3(170, 0, -10), Vector3(-20, 0, 190), Vector3(90, 0, 170), Vector3(-130, 0, -150)]
	for i in bottle_spots.size():
		var id := "bottle_%d" % i
		if bottles.has(id):
			continue
		var b := spawn_pickup("bottle", 1, bottle_spots[i], false, true)
		b.pearl_id = id
	# Sunken treasure: look for golden glints on the water.
	var spots := [Vector3(-75, 0, 25), Vector3(35, 0, -75), Vector3(120, 0, 15), Vector3(-25, 0, -170), Vector3(85, 0, 136), Vector3(-160, 0, -80)]
	for i in spots.size():
		var id := "salvage_%d" % i
		if salvaged.has(id):
			continue
		var sv := SalvageScript.new()
		sv.main = self
		sv.salvage_id = id
		sv.amount = [40, 50, 60, 80, 50, 100][i]
		sv.position = spots[i]
		add_child(sv)
	# Floating barrels full of doubloons. Shoot them with the cannon.
	for i in 14:
		var a := rng.randf() * TAU
		var d := rng.randf_range(45, 170)
		var pos := Vector3(cos(a) * d, 0, sin(a) * d)
		var b := BarrelScript.new()
		b.main = self
		b.floating = true
		b.position = Land.afloat(pos)
		add_child(b)


func sea_bite(dir: Vector3) -> void:
	if player.in_boat:
		if player.invuln > 0.0 or state == "dialog":
			return
		# Hits on the water hole the hull instead of hurting you.
		player.invuln = 1.0
		if figure == "Turtle" and randf() < 0.34:
			play_sfx("clang")
			spawn_burst(boat.global_position + Vector3.UP, Color(0.6, 0.9, 0.6), 14, 0.14)
			hud.show_message("The Turtle shrugs it off!", 1.4)
			return
		if bell.plated and randf() < 0.25:
			play_sfx("clang")
			bell.swing = 2.0
			spawn_burst(boat.global_position + Vector3.UP, Color(1.0, 0.80, 0.42), 14, 0.14)
			hud.show_message("It rings off the bronze!", 1.4)
			return
		boat.punch_hole(dir)
		cargo.on_hit()
		boat.speed *= 0.65
		boat.heading += randf_range(-0.3, 0.3)
		shake_camera(0.5)
		play_sfx("boom")
		spawn_burst(boat.global_position + Vector3.UP, Color(0.75, 0.6, 0.45), 20, 0.2)
		if not holed_hint:
			holed_hint = true
			hud.show_message("You're holed! Water's pouring in.\nHold H to nail a plank over it (%d planks)." % planks, 4.0)
	else:
		player.take_damage(1, dir)


func _update_hull(delta: float) -> void:
	boat.bailing = false
	if not player.in_boat or state != "play":
		patch_timer = -1.0
		return
	if patch_timer >= 0.0:
		if not Input.is_action_pressed("repair") or boat.holes.is_empty():
			patch_timer = -1.0
		else:
			patch_timer += delta
			if int(patch_timer * 6.0) != int((patch_timer - delta) * 6.0):
				play_sfx("clang")
			if patch_timer >= 1.1:
				patch_timer = -1.0
				boat.patch_hole()
				planks -= 1
				spawn_burst(boat.global_position + Vector3.UP * 1.2, Color(0.7, 0.55, 0.35), 12, 0.1)
				if boat.holes.is_empty():
					hud.show_message("Hull patched. The bilge pump will clear the water.", 2.5)
	elif Input.is_action_pressed("repair") and (not boat.holes.is_empty() or boat.water > 0.0):
		if planks > 0 and not boat.holes.is_empty():
			patch_timer = 0.0
		else:
			boat.bailing = true
			if not boat.holes.is_empty() and not bail_hint:
				bail_hint = true
				hud.show_message("No planks left! You bail with a bucket, but it won't keep up for long.\nPell, Tamsin and sunken sloops have planks.", 3.5)
	if has_deckhand:
		_update_deckhand(delta)
	if boat.water >= 1.0:
		_founder()


func _update_deckhand(delta: float) -> void:
	if boat.holes.is_empty():
		deckhand_timer = 0.0
		return
	if patch_timer >= 0.0:
		return
	if planks <= 0:
		boat.bailing = true
		boat.deckhand_work = 0.2
		return
	deckhand_timer += delta
	boat.deckhand_work = 0.2
	if int(deckhand_timer * 3.0) != int((deckhand_timer - delta) * 3.0):
		play_sfx("clang")
	if deckhand_timer >= DECKHAND_PATCH:
		deckhand_timer = 0.0
		boat.patch_hole()
		planks -= 1
		spawn_burst(boat.global_position + Vector3.UP * 1.2, Color(0.7, 0.55, 0.35), 12, 0.1)
		hud.show_message("Ollie nails a plank over a hole. (%d planks left)" % planks, 1.8)


func _founder() -> void:
	var lost := mini(glass, 25)
	var had_cargo: bool = cargo.active()
	var had_passenger: bool = castaways.active()
	glass -= lost
	boat.clear_damage()
	play_sfx("splash")
	hud.flash(Color(0.1, 0.25, 0.35, 1.0), 1.4)
	_respawn()
	hud.show_message("Your sloop was swamped! The harbour crew towed her home.%s%s%s" % ["" if lost == 0 else "\nThe salvage fee: %d doubloons." % lost, "\nThe cargo went down with her." if had_cargo else "", "\nYour passenger found another ride." if had_passenger else ""], 4.5)


func ammo_count(kind: String) -> int:
	if kind == "chain":
		return chain_shot
	if kind == "fire":
		return fire_shot
	return -1


func ammo_label() -> String:
	if ammo == "chain":
		return "CHAIN x%d" % chain_shot
	if ammo == "fire":
		return "FIRE x%d" % fire_shot
	return "ROUND"


func cycle_ammo() -> void:
	var order := ["round", "chain", "fire"]
	var i := order.find(ammo)
	for k in 3:
		i = (i + 1) % 3
		if order[i] == "round" or ammo_count(order[i]) > 0:
			break
	if order[i] == ammo:
		hud.show_message("Only round shot aboard. Pell sells chain shot; Tamsin at Wreckers' Reach sells fire shot.", 2.5)
		return
	ammo = order[i]
	play_sfx("clang")
	var names := {"round": "Round shot", "chain": "Chain shot: shreds sails, slows ships", "fire": "Fire shot: sets ships burning"}
	hud.show_message(names[ammo], 1.6)


func _fire_cannon() -> void:
	cannon_cooldown = (0.5 if tide_slain else 0.7) * (0.65 if figure == "Dragon" else 1.0) * crew.reload_mult() * (0.8 if renown.has("drill") else 1.0)
	if ammo != "round" and ammo_count(ammo) <= 0:
		ammo = "round"
	var kind := ammo
	if kind == "chain":
		chain_shot -= 1
	elif kind == "fire":
		fire_shot -= 1
	if kind != "round" and ammo_count(kind) <= 0:
		ammo = "round"
		hud.show_message("Out of %s shot! Back to round shot." % kind, 2.0)
	var aim: Dictionary = gunsight.solve()
	var dir: Vector3 = aim.dir
	var up: float = aim.up
	var spreads := [-0.045, 0.045] if tide_slain else [0.0]
	for sp in spreads:
		var d := dir.rotated(Vector3.UP, sp)
		var c := CannonballScript.new()
		c.main = self
		c.ammo = kind
		c.velocity = d * 36.0 + Vector3.UP * up + boat.velocity
		add_child(c)
		c.global_position = boat.cannon.global_position + Vector3.UP * 0.35 + d * 0.9 + Vector3(-d.z, 0, d.x) * sp * 12.0
	gunsight.fired()
	boat.recoil()
	FX.muzzle(self, boat.cannon.global_position + Vector3.UP * 0.35 + dir * 0.9, (dir + Vector3.UP * 0.1).normalized(), Color(1.0, 0.70, 0.30), 1.4, 9)
	play_sfx("boom")
	shake_camera(0.15)


func _try_cannon() -> void:
	gun_buf = 0.0
	if gunsight.out_of_arc():
		play_sfx("tick")
		if not arc_hint:
			arc_hint = true
			hud.show_message("The gun won't swing that far. Turn the boat!", 2.5)
		return
	_fire_cannon()


func _fire_broadside() -> void:
	broadside_cool = BROADSIDE_TIME * (0.8 if renown.has("drill") else 1.0)
	var f: Vector3 = boat.forward()
	for g in boat.side_guns:
		var side: float = g.get_meta("side")
		var out := Vector3(-f.z, 0, f.x) * side
		for sp in [-0.05, 0.05]:
			var d := out.rotated(Vector3.UP, sp + randf_range(-0.02, 0.02))
			var c := CannonballScript.new()
			c.main = self
			c.velocity = d * 33.0 + Vector3.UP * 3.6 + boat.velocity
			add_child(c)
			c.global_position = g.global_position + Vector3.UP * 0.25 + d * 1.0
		FX.muzzle(self, g.global_position + Vector3.UP * 0.25 + out * 1.0, (out + Vector3.UP * 0.1).normalized(), Color(1.0, 0.70, 0.30), 1.6, 9)
	play_sfx("boom")
	play_sfx("thunder")
	shake_camera(0.45)


func on_big_fish(kind: String, weight: int) -> void:
	crew.say.call_deferred("fish", true)
	var sp: Dictionary = BigGameScript.KINDS[kind]
	play_sfx("pearl")
	shake_camera(0.15)
	if game_catch.size() >= DeepScript.DECK_FISH:
		glass += 15
		hud.show_message("A %d lb %s! But the deck's full, so you trade it to a passing gull-boat.\n+15 doubloons. Sell your catch at Driftmarket." % [weight, sp.name], 4.0)
	else:
		game_catch.append([kind, weight])
		boat.show_catch(game_catch)
		var best := weight > int(game_best.get(kind, 0))
		hud.show_message("Landed a %d lb %s!%s\nGrett at Driftmarket buys big fish. (%d of %d aboard)" % [weight, sp.name, "  Your best yet!" if best and game_best.has(kind) else "", game_catch.size(), DeepScript.DECK_FISH], 4.0)
	save_game()


func on_flotsam(pos: Vector3) -> void:
	spawn_burst(pos + Vector3.UP, Color(0.68, 0.48, 0.30), 18, 0.16)
	play_sfx("hit")
	play_sfx("chime")
	var roll := randf()
	if roll < 0.24 and planks < plank_cap():
		planks = mini(planks + 3, plank_cap())
		hud.show_message("A drifting crate: 3 planks", 2.0)
	elif roll < 0.40 and chain_shot < AMMO_CAP:
		chain_shot = mini(chain_shot + 3, AMMO_CAP)
		hud.show_message("A drifting crate: 3 chain shot (B to switch)", 2.4)
	elif roll < 0.52 and fire_shot < AMMO_CAP:
		fire_shot = mini(fire_shot + 2, AMMO_CAP)
		hud.show_message("A drifting crate: 2 fire shot (B to switch)", 2.4)
	elif roll < 0.62 and has_bombs and bombs < bomb_cap():
		bombs = mini(bombs + 3, bomb_cap())
		hud.show_message("A drifting crate: 3 bombs", 2.0)
	else:
		var n := 10 + randi() % 4 * 5
		glass += n
		hud.show_message("A drifting crate: %d doubloons" % n, 2.0)


func on_star_caught(pos: Vector3) -> void:
	crew.say.call_deferred("star", true)
	star_iron += 1
	stars_total += 1
	spawn_burst(pos + Vector3.UP, Color(1.0, 0.88, 0.5), 30, 0.14)
	play_sfx("heart")
	hud.show_message("You caught a fallen star!  (%d)%s" % [star_iron, "\nFitch at Driftmarket carves figureheads with star-iron." if stars_total <= 3 else ""], 3.0)
	save_game()


func on_shipback_beaten(pos: Vector3) -> void:
	shipback_beaten = true
	has_broadside = true
	boat.set_broadside(true)
	glass += 300
	play_sfx("pearl")
	hud.flash(Color(1, 1, 1, 0.5), 0.8)
	for i in 8:
		spawn_pickup("glass", 10, pos + Vector3(randf_range(-6, 6), 0.5, randf_range(-6, 6)), false, true)
	open_dialog("", ["Old Shipback goes down with all lamps burning. 300 doubloons bob up out of the hold!",
		"Four good guns are still bolted to a floating length of deck. You haul them aboard and mount two on each side.",
		"You have a BROADSIDE! In the boat, press Q to fire both sides at once. Get alongside something that deserves it."])
	save_game()


func _cloud_material(col: Color) -> StandardMaterial3D:
	var m := Toon.soft(col)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.vertex_color_use_as_albedo = false
	m.disable_receive_shadows = true
	return m


func _build_sky_props() -> void:
	cloud_mat = ShaderMaterial.new()
	cloud_mat.shader = CLOUD_SHADER
	cloud_mat.set_shader_parameter("noise_tex", SEA_NOISE)
	cloud_top = _cloud_material(Color(1.0, 1.0, 1.0, 0.75))
	cloud_base = _cloud_material(Color(0.82, 0.85, 0.9, 0.7))
	for i in 18:
		var c := Node3D.new()
		var a := rng.randf() * TAU
		var d := rng.randf_range(60, 420)
		c.position = Vector3(cos(a) * d, rng.randf_range(55, 85), sin(a) * d)
		add_child(c)
		# Puffy cel-shaded cumulus: bright tops, lavender bellies, flat bases.
		var w := rng.randf_range(10, 18)
		for j in rng.randi_range(1, 3):
			var mi := MeshInstance3D.new()
			mi.mesh = Toon.model(["cloud_a", "cloud_b", "cloud_c"][rng.randi() % 3])
			mi.material_override = cloud_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var k := w * (1.0 if j == 0 else rng.randf_range(0.5, 0.75))
			mi.scale = Vector3(k, k * rng.randf_range(0.8, 1.05), k * 0.8)
			mi.rotation.y = rng.randf_range(-0.4, 0.4)
			mi.position = Vector3(rng.randf_range(-w, w) * (0.0 if j == 0 else 1.0), -k * 0.05, rng.randf_range(-w * 0.5, w * 0.5) * (0.0 if j == 0 else 1.0))
			c.add_child(mi)
		clouds.append(c)
		cloud_heights.append(c.position.y)
	for i in 6:
		var b := Node3D.new()
		add_child(b)
		var gull := Beasts.make(b, "divebird", {0: Color(0.93, 0.95, 0.97), 1: Color(0.97, 0.97, 0.96), 2: Color(0.62, 0.68, 0.76), 8: Color(1.0, 0.72, 0.22)})
		gull.scale = Vector3.ONE * 1.35
		var center: Vector3 = [Vector3.ZERO, Vector3(105, 0, -50), Vector3(25, 0, 140), Vector3(-110, 0, -40)][i % 4]
		birds.append({"node": b, "rig": gull, "center": center, "r": rng.randf_range(10, 25),
			"h": rng.randf_range(12, 20), "speed": rng.randf_range(0.25, 0.45) * (1 if i % 2 == 0 else -1), "phase": rng.randf() * TAU})


func _spawn_actors() -> void:
	cam_rig = CameraRigScript.new()
	add_child(cam_rig)

	player = PlayerScript.new()
	player.main = self
	player.cam_rig = cam_rig
	player.position = HOME_SPAWN
	add_child(player)

	boat = BoatScript.new()
	boat.main = self
	boat.ironbound = ironbound
	boat.pump = has_pump
	boat.position = BOAT_DOCK
	boat.heading = -PI / 2.0
	add_child(boat)

	title_target = Node3D.new()
	title_target.position = Vector3(8, 4, 0)
	add_child(title_target)
	cam_rig.target = title_target
	cam_rig.orbit_mode = true
	cam_rig.distance = 38.0
	cam_rig.yaw = 0.6
	cam_rig.snap()


func _build_weather() -> void:
	# Near drops, then two sheets of finer rain further out.
	rain_fx = CPUParticles3D.new()
	rain_fx.amount = 420
	rain_fx.lifetime = 0.55
	rain_fx.local_coords = false
	var m := BoxMesh.new()
	m.size = Vector3(0.011, 0.75, 0.011)
	m.material = Toon.unshaded(Color(0.80, 0.87, 0.96, 0.55), true)
	rain_fx.mesh = m
	rain_fx.particle_flag_align_y = true
	rain_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_fx.emission_box_extents = Vector3(13, 1, 13)
	rain_fx.direction = Vector3(0, -1, 0)
	rain_fx.spread = 2.0
	rain_fx.gravity = Vector3.ZERO
	rain_fx.initial_velocity_min = 26.0
	rain_fx.initial_velocity_max = 32.0
	rain_fx.emitting = false
	add_child(rain_fx)
	for ring in [[7.0, Vector2(7.0, 0.6), 1.5, 1.2], [19.0, Vector2(17.0, 0.8), 1.25, 5.0]]:
		var tube := Toon.cyl(ring[0], ring[0], ring[0] * 0.9 + 10.0, 32)
		tube.cap_top = false
		tube.cap_bottom = false
		var rm := ShaderMaterial.new()
		rm.shader = preload("res://shaders/rain_sheet.gdshader")
		rm.set_shader_parameter("noise_tex", SEA_NOISE)
		rm.set_shader_parameter("tiles", ring[1])
		rm.set_shader_parameter("fall", ring[2])
		rm.set_shader_parameter("near_fade", ring[3])
		var sheet := MeshInstance3D.new()
		sheet.mesh = tube
		sheet.material_override = rm
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.visible = false
		add_child(sheet)
		rain_sheets.append(sheet)
		rain_mats.append(rm)
	rain_splash = CPUParticles3D.new()
	rain_splash.amount = 70
	rain_splash.lifetime = 0.24
	rain_splash.local_coords = false
	rain_splash.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain_splash.emission_box_extents = Vector3(4.5, 0.02, 4.5)
	rain_splash.direction = Vector3.UP
	rain_splash.spread = 50.0
	rain_splash.initial_velocity_min = 0.8
	rain_splash.initial_velocity_max = 1.7
	rain_splash.scale_amount_min = 0.5
	var sq := QuadMesh.new()
	sq.size = Vector2(0.06, 0.06)
	sq.material = Toon.soft(Color(0.86, 0.93, 1.0, 0.8))
	rain_splash.mesh = sq
	rain_splash.emitting = false
	add_child(rain_splash)
	rainbow = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 230.0
	tm.outer_radius = 262.0
	tm.rings = 96
	tm.ring_segments = 12
	rainbow.mesh = tm
	rainbow_mat = ShaderMaterial.new()
	rainbow_mat.shader = load("res://shaders/rainbow.gdshader")
	rainbow.material_override = rainbow_mat
	rainbow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rainbow.visible = false
	add_child(rainbow)


func _update_weather(delta: float) -> void:
	weather_timer -= delta
	if weather_timer <= 0.0:
		if rain_target > 0.0:
			rain_target = 0.0
			weather_timer = rng.randf_range(180.0, 300.0)
			if night < 0.5:
				rainbow_time = 40.0
				var cam_pos: Vector3 = cam_rig.global_position
				var away := -Vector3(sun.global_transform.basis.z.x, 0, sun.global_transform.basis.z.z).normalized()
				if away.length() < 0.1:
					away = Vector3.FORWARD
				rainbow.global_position = cam_pos + away * 420.0 + Vector3.DOWN * 40.0
				rainbow.rotation = Vector3(PI / 2.0, atan2(-away.x, -away.z), 0)
		else:
			rain_target = 1.0
			weather_timer = rng.randf_range(45.0, 80.0)
			if state == "play":
				hud.show_message("Rain is coming...", 2.0)
	var storm_here := squall_at(cam_rig.global_position) if squall_vec.w > 0.0 else 0.0
	rain = move_toward(rain, maxf(rain_target, storm_here), delta * 0.12)
	_update_squall(delta)
	if rain > 0.7 and state == "play" and player.in_boat and not is_instance_valid(spout) and race_state == "" and hud.boss_name == "" \
			and not (is_instance_valid(gallery) and gallery.state != ""):
		spout_timer -= delta
		if spout_timer <= 0.0:
			spout_timer = rng.randf_range(25.0, 45.0)
			_spawn_waterspout()
	_update_rain()
	wind_fx.visible = false
	if sea_ambience:
		sea_ambience.volume_db = -80.0 if indoors.inside != "" else -30.0 if in_cave else lerpf(-10.0, -1.0, rain) + sounds.sea_shift
	rainbow_time = maxf(rainbow_time - delta, 0.0)
	var rb := clampf(rainbow_time / 6.0, 0.0, 1.0) * clampf((40.0 - rainbow_time) / 6.0, 0.0, 1.0)
	rainbow.visible = rb > 0.0
	rainbow_mat.set_shader_parameter("strength", rb)


func _update_rain() -> void:
	var wet := smoothstep(0.2, 0.9, rain) if not in_cave else 0.0
	rain_fx.emitting = wet > 0.05
	var cam: Camera3D = get_viewport().get_camera_3d()
	for s in rain_sheets:
		s.visible = wet > 0.0 and cam != null
	rain_splash.emitting = wet > 0.05 and state != "title"
	if wet <= 0.0 or cam == null or not pal_now.has("hor"):
		return
	var eye := cam.global_position
	var ahead := -cam.global_transform.basis.z
	ahead.y = 0.0
	rain_fx.direction = Vector3(wind_dir.x * 0.22, -1, wind_dir.z * 0.22)
	rain_fx.global_position = eye + ahead * 9.0 + Vector3.UP * 8.0 - wind_dir * 2.0
	for i in rain_sheets.size():
		rain_sheets[i].global_position = eye + Vector3.UP * 2.0
		rain_mats[i].set_shader_parameter("strength", wet * [0.24, 0.34][i])
		rain_mats[i].set_shader_parameter("blown", Vector2(wind_dir.x, wind_dir.z) * [2.6, 5.5][i])
		rain_mats[i].set_shader_parameter("tint", (pal_now.hor as Color).lerp(Color.WHITE, 0.35))
	rain_splash.global_position = player.global_position + Vector3(0, 0.05, 0)


func _update_squall(delta: float) -> void:
	if is_instance_valid(squall) or state != "play" or not player.in_boat or in_cave or pearls < 1 or race_state != "":
		return
	if is_instance_valid(gallery) and gallery.state != "":
		return
	squall_timer -= delta
	if squall_timer > 0.0:
		return
	squall_timer = rng.randf_range(160.0, 260.0)
	var fwd: Vector3 = boat.forward()
	for i in 30:
		var spread := 0.8 if i < 10 else PI
		var p: Vector3 = boat.global_position + fwd.rotated(Vector3.UP, rng.randf_range(-spread, spread)) * rng.randf_range(70.0, 140.0)
		p.y = 0.0
		var ok := absf(p.x) < 270.0 and absf(p.z) < 270.0
		for isl in islands:
			var d: Vector3 = p - isl.pos
			d.y = 0.0
			if d.length() < 45.0 + Land.reach(isl, p) + 10.0:
				ok = false
				break
		if not ok:
			continue
		squall = SquallScript.new()
		squall.main = self
		squall.position = p
		add_child(squall)
		if not squall_hint:
			squall_hint = true
			hud.show_message("A squall is building ahead! Big swells and a hard wind inside...\nand lightning. Watch for the glow on the water.", 4.5)
		else:
			hud.show_message("A squall is building on the horizon.", 2.5)
		return


func _spawn_waterspout() -> void:
	var fwd: Vector3 = boat.forward()
	for i in 8:
		var dir := fwd.rotated(Vector3.UP, rng.randf_range(-1.2, 1.2))
		var p: Vector3 = boat.global_position + dir * rng.randf_range(40.0, 55.0)
		var ok := true
		for isl in islands:
			var d: Vector3 = p - isl.pos
			d.y = 0.0
			if d.length() < Land.reach(isl, p) + 18.0:
				ok = false
				break
		if not ok:
			continue
		spout = WaterspoutScript.new()
		spout.main = self
		spout.position = Vector3(p.x, 0, p.z)
		add_child(spout)
		hud.show_message("A waterspout! Steer clear, or burst it with your cannon!", 3.0)
		return


func _update_ram(delta: float) -> void:
	## With the ice ram fitted, the bow is a weapon.
	ram_cool = maxf(ram_cool - delta, 0.0)
	if not has_ram or not player.in_boat or ram_cool > 0.0 or boat.speed < 5.5:
		return
	var bow: Vector3 = boat.global_position + boat.forward() * 3.8
	for s in get_tree().get_nodes_in_group("sloops"):
		var d: Vector3 = s.global_position - bow
		d.y = 0.0
		if d.length() > 1.6 + float(s.size) * 0.75:
			continue
		ram_cool = 1.6
		might.strike(s, boat.forward(), 5, "cannon")
		boat.speed *= -0.35
		shake_camera(0.6)
		play_sfx("boom")
		play_sfx("clang")
		spawn_burst(bow + Vector3.UP * 0.8, Color(0.78, 0.6, 0.42), 30, 0.28)
		hud.show_message("RAMMED!", 1.2)
		return


func _update_sloops(delta: float) -> void:
	if not player.in_boat or night > 0.3 or pearls < 1 or in_cave or race_state != "":
		return
	if is_instance_valid(gallery) and gallery.state != "":
		return
	if get_tree().get_nodes_in_group("sloops").size() > 0 or get_tree().get_nodes_in_group("merchants").size() > 0:
		return
	sloop_timer -= delta
	if sloop_timer > 0.0:
		return
	sloop_timer = rng.randf_range(60.0, 100.0)
	if sloops_sunk >= 3 and rng.randf() < (0.34 if boardings > 0 else 0.7):
		spawn_prize()
	elif sloops_sunk >= 2 and rng.randf() < 0.4:
		spawn_merchant_raid()
	else:
		_send_raiders()


func _send_raiders() -> void:
	## The better you do, the worse they send.
	var d: int = might.sea_danger()
	var could: Array = []
	if d >= 2:
		could.append("fire")
	if d >= 3:
		could.append_array(["mortar", "mines"])
	if could.is_empty() or rng.randf() < 0.42:
		spawn_sloop()
		if d >= 4 and rng.randf() < 0.45:
			spawn_sloop("fire")
		return
	var kind: String = could[rng.randi() % could.size()]
	spawn_sloop(kind)
	if d >= 4 and kind != "mines" and rng.randf() < 0.45:
		spawn_sloop()


func _open_sea_spot(min_d: float, max_d: float, spread: float, clearance: float) -> Variant:
	var fwd: Vector3 = boat.forward()
	for i in 16:
		var dir := fwd.rotated(Vector3.UP, rng.randf_range(-spread, spread))
		var p: Vector3 = boat.global_position + dir * rng.randf_range(min_d, max_d)
		var ok := true
		for isl in islands:
			var d: Vector3 = p - isl.pos
			d.y = 0.0
			if d.length() < Land.reach(isl, p) + clearance:
				ok = false
				break
		if Vector2(p.x - STORM_CENTER.x, p.z - STORM_CENTER.z).length() < 60.0:
			ok = false
		if Vector2(p.x + 150.0, p.z + 165.0).length() < 50.0:
			ok = false
		if ok:
			return Vector3(p.x, 0, p.z)
	return null


func spawn_merchant_raid() -> Node3D:
	var p = _open_sea_spot(70.0, 80.0, 0.8, 26.0)
	if p == null:
		return null
	var m := MerchantShipScript.new()
	m.main = self
	m.position = p
	m.heading = rng.randf() * TAU
	add_child(m)
	for k in 2:
		var a := k * PI + rng.randf_range(-0.4, 0.4)
		var s: Node3D = SloopScript.new()
		s.main = self
		s.guard = m
		s.position = p + Vector3(cos(a), 0, sin(a)) * 15.0
		s.heading = a + PI
		add_child(s)
		m.guards.append(s)
	return m


func _maybe_spawn_flagship() -> void:
	if not bounty_claimed or is_instance_valid(flagship):
		return
	if flagship_beaten and opened_chests.has("flagship"):
		return
	flagship = FlagshipScript.new()
	flagship.main = self
	flagship.position = FLAGSHIP_POS
	add_child(flagship)
	if flagship_beaten:
		flagship.set_beaten()
		_flagship_spoils(flagship)


func on_flagship_won(ship: Node3D) -> void:
	flagship_beaten = true
	glass += 250
	play_sfx("pearl")
	hat = "Tricorn"
	apply_hat()
	open_dialog("Captain Redmane", ["Gah! Beaten by a whelp with a bathtub boat...", "Keep the ship's strongbox, then. The Redsail are finished in these waters!", "(Redmane's Tricorn tumbles off his head. It fits you perfectly! Swap hats any time at Pell's shop.)"])
	hud.show_message("Captain Redmane is beaten! +250 doubloons", 3.5)
	_flagship_spoils(ship)
	save_game()


func _flagship_spoils(ship: Node3D) -> void:
	var deck: Vector3 = ship.global_position + Vector3(0, ship.DECK_Y, 0)
	_chest(deck + Vector3(0, 0, -3.0), "flagship", "heart_container", 0)
	for side in [-1.0, 1.0]:
		add_interactable(deck + Vector3(side * 2.2, 0.5, 2.0), 2.6, "E  Return to your boat", _flagship_return.bind(ship), _flagship_return_ok.bind(ship))


func _flagship_return(ship: Node3D) -> void:
	if is_instance_valid(ship):
		ship.return_to_boat()


func _flagship_return_ok(ship: Node3D) -> bool:
	return not player.in_boat and is_instance_valid(ship)


func on_merchant_rescued(ship: Node3D) -> void:
	merchant_rescues += 1
	boat.speed = 0.0
	if merchant_rescues == 1:
		heart_upgrades += 1
		player.max_health += 2
		player.health = player.max_health
		play_sfx("heart")
		open_dialog("Trader Juno", ["Thank the winds! Those Redsail brutes nearly had my whole cargo.", "Here, take this. I found it in a sunken chest off the Far Reefs. You've earned it more than I have.", "(You got a Vigor Charm! Your health grows.)"])
	else:
		glass += 80
		bombs = bomb_cap() if has_bombs else bombs
		play_sfx("pearl")
		open_dialog("Trader Juno", ["You again! Saved by the same sailor twice. Here's 80 doubloons for your trouble%s." % (", and a crate of bombs" if has_bombs else "")])
	ship.heading = atan2(ship.global_position.x - boat.global_position.x, ship.global_position.z - boat.global_position.z)
	save_game()


func spawn_sloop(kind := "") -> Node3D:
	var p = _open_sea_spot(60.0, 70.0, 1.6, 14.0)
	if p == null:
		return null
	var s: Node3D = SloopScript.new() if kind == "" else RaiderScript.new()
	if kind != "":
		s.kind = kind
	s.main = self
	s.position = p
	s.heading = atan2(p.x - boat.global_position.x, p.z - boat.global_position.z)
	add_child(s)
	return s


func on_sloop_sunk(pos: Vector3, called := "Sloop") -> void:
	play_sfx("pearl")
	for i in 3:
		spawn_pickup("glass", 5, pos + Vector3(randf_range(-3, 3), 0.5, randf_range(-3, 3)), false, true)
	spawn_pickup("plank", 2, pos + Vector3(randf_range(-3, 3), 0.5, randf_range(-3, 3)), false, true)
	sloops_sunk += 1
	crew.say.call_deferred("sunk", true)
	hud.show_message("%s sunk! Its loot bobs to the surface." % called, 2.5)
	save_game()


func on_waterspout_burst(pos: Vector3) -> void:
	play_sfx("chime")
	for i in 5:
		spawn_pickup("glass", 5, pos + Vector3(randf_range(-4, 4), 0.5, randf_range(-4, 4)), false, true)
	spawn_pickup("plank", 2, pos + Vector3(randf_range(-4, 4), 0.5, randf_range(-4, 4)), false, true)
	hud.show_message("The waterspout bursts! Doubloons rain down.", 2.5)


func _build_wind_fx() -> void:
	wind_fx = CPUParticles3D.new()
	wind_fx.amount = 36
	wind_fx.lifetime = 1.2
	wind_fx.local_coords = false
	var m := BoxMesh.new()
	m.size = Vector3(0.04, 2.6, 0.04)
	var mat := Toon.unshaded(Color(1, 1, 1, 0.55), true)
	m.material = mat
	wind_fx.mesh = m
	wind_fx.particle_flag_align_y = true
	wind_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wind_fx.emission_box_extents = Vector3(22, 5, 22)
	wind_fx.direction = wind_dir
	wind_fx.spread = 3.0
	wind_fx.gravity = Vector3.ZERO
	wind_fx.initial_velocity_min = 16.0
	wind_fx.initial_velocity_max = 22.0
	var c := Curve.new()
	c.add_point(Vector2(0, 0))
	c.add_point(Vector2(0.3, 1))
	c.add_point(Vector2(0.7, 1))
	c.add_point(Vector2(1, 0))
	wind_fx.scale_amount_curve = c
	add_child(wind_fx)


# ---------------------------------------------------------------- spawning & effects

func spawn_pickup(kind: String, value: int, pos: Vector3, pop := false, floating := false) -> Node3D:
	var p := PickupScript.new()
	p.floating = floating
	p.main = self
	p.kind = kind
	p.value = value
	p.position = pos
	add_child(p)
	if pop:
		p.pop_from(pos)
	return p


func spawn_enemy(pos: Vector3, home_pos: Vector3, home_r: float, color: Color, size := 1.0) -> Node3D:
	var e := EnemyScript.new()
	e.main = self
	e.player = player
	e.home = home_pos
	e.home_radius = home_r
	e.size = size
	e.color = color
	e.health = int(round(3 * size * size))
	e.damage = 2 if size >= 2.0 else 1
	e.position = pos
	add_child.call_deferred(e)
	_record_spawn(spawn_enemy.bind(pos, home_pos, home_r, color, size), e, pos)
	return e


func spawn_crab(pos: Vector3, home_pos: Vector3, home_r: float) -> Node3D:
	var c := CrabScript.new()
	c.main = self
	c.home = home_pos
	c.home_radius = home_r
	c.position = pos
	add_child.call_deferred(c)
	_record_spawn(spawn_crab.bind(pos, home_pos, home_r), c, pos)
	return c


func _build_vault_hatch(south: StaticBody3D) -> void:
	var local := VAULT_HATCH - Vector3(25, 0, 140)
	# Stone frame around a dark stairwell.
	var stone := Color(0.62, 0.6, 0.58)
	Toon.add(south, Toon.box(Vector3(4.2, 0.4, 4.2)), stone, local + Vector3(0, 0.15, 0))
	var hole := Toon.add(south, Toon.box(Vector3(3.0, 0.05, 3.0)), Color(0.05, 0.05, 0.08), local + Vector3(0, 0.38, 0))
	hole.material_override = Toon.unshaded(Color(0.04, 0.04, 0.07))
	for k in 3:
		Toon.add(south, Toon.box(Vector3(2.6, 0.06, 0.5)), stone.darkened(0.3 + k * 0.15), local + Vector3(0, 0.42, -0.9 + k * 0.6))
	for side in [-1.0, 1.0]:
		Toon.add(south, Toon.box(Vector3(0.5, 2.2, 0.5)), stone, local + Vector3(1.9 * side, 1.1, 1.9))
	Toon.add(south, Toon.box(Vector3(4.4, 0.5, 0.7)), V_TRIM_COLOR, local + Vector3(0, 2.4, 1.9))
	_sign(south, local + Vector3(3.2, 0, 2.6), "\"Tidewell Vault\"\nThe windsmiths sealed their powder store with cracked stone.\nOnly a blast will open it.")
	if not vault_open:
		var cr := CrackRockScript.new()
		cr.main = self
		cr.radius = 1.9
		cr.position = VAULT_HATCH + Vector3(0, -0.2, 0)
		cr.on_blast = func():
			vault_open = true
			hud.show_message("The seal shatters! Stairs lead down into the dark.", 3.0)
			save_game()
		add_child.call_deferred(cr)
	add_interactable(VAULT_HATCH + Vector3(0, 0, 0.2), 2.4, "E  Enter Tidewell Vault", enter_vault, func(): return vault_open)


func enter_vault() -> void:
	in_cave = true
	_teleport(vault.to_global(Vector3(0, 0.3, 2.5)), 0.0)
	hud.flash(Color(0, 0, 0, 1), 1.0)
	hud.show_message("Tidewell Vault", 2.0)
	if is_instance_valid(phantom):
		phantom.leaving = true


func exit_vault() -> void:
	in_cave = false
	_teleport(VAULT_HATCH + Vector3(0, 0.5, 3.4), 0.0)
	hud.flash(Color(0, 0, 0, 1), 1.0)


func enter_forge() -> void:
	in_cave = true
	_teleport(underforge.to_global(Vector3(0, 0.3, 2.5)), 0.0)
	hud.flash(Color(0, 0, 0, 1), 1.0)
	hud.show_card("The Underforge", "The shift never ended.", "Danger %d" % might.danger_here())
	if is_instance_valid(phantom):
		phantom.leaving = true


func exit_forge() -> void:
	in_cave = false
	_teleport(EMBER_POS + FORGE_DOOR + Vector3(FORGE_OUT.x, 0.0, FORGE_OUT.z) * 2.4 + Vector3(0, 0.6, 0), atan2(-FORGE_OUT.x, -FORGE_OUT.z))
	hud.flash(Color(0, 0, 0, 1), 1.0)


func enter_mine() -> void:
	in_cave = true
	_teleport(mine.to_global(Vector3(0, 0.3, 2.5)), 0.0)
	hud.flash(Color(0, 0, 0, 1), 1.0)
	hud.show_card("Muckle's Mine", "Under new management.", "Danger %d" % might.danger_here())
	if is_instance_valid(phantom):
		phantom.leaving = true


func exit_mine() -> void:
	in_cave = false
	_teleport(mainland.adit() + Vector3(0, 0.6, 1.8), PI)
	hud.flash(Color(0, 0, 0, 1), 1.0)


func try_mine() -> void:
	if not laird_beaten:
		open_dialog("", ["It's boarded up. There's a note. \"SHUT. By order. If you want it opened see whoever's in charge of this hill, and good LUCK.\""])
		return
	if might.grade("powder") < MuckleScript.POWDER:
		open_dialog("", ["The boards come off in your hand. A long way down, something says: \"HAVE YOU GOT A TICKET.\"", "Whatever that is, it's going to want shooting, a lot, from something that's moving.\n(You'd want %s for this, or better. Ma Clinker can help.)" % might.title("powder", MuckleScript.POWDER)])
		return
	enter_mine()


func _try_forge() -> void:
	if might.grade("coat") < UnderforgeScript.COAT_NEEDED:
		play_sfx("tick")
		hud.show_message("You get within a yard of it and your eyebrows start to curl.\nIt would take a %s, or better, to stand that heat. (Ma Clinker can help.)" % might.title("coat", UnderforgeScript.COAT_NEEDED), 4.5)
		return
	enter_forge()


func enter_cave() -> void:
	in_cave = true
	_teleport(dungeon.to_global(Vector3(0, 0.3, 2.5)), 0.0)
	hud.flash(Color(0, 0, 0, 1), 1.0)
	hud.show_message("Gale Cave", 2.0)
	if is_instance_valid(phantom):
		phantom.leaving = true


func exit_cave() -> void:
	in_cave = false
	_teleport(CAVE_MOUTH + Vector3(0, 0.5, -3.3), 0.0)
	hud.flash(Color(0, 0, 0, 1), 1.0)


func _teleport(pos: Vector3, yaw: float) -> void:
	if grapple:
		grapple.cancel()
	player.global_position = pos
	player.velocity = Vector3.ZERO
	player.input_lock = 0.3
	cam_rig.yaw = yaw
	cam_rig.snap()
	update_sleepers()
	dialog_closed_frame = Engine.get_process_frames()


func _update_phantom() -> void:
	if night < 0.3:
		phantom_tonight = false
	if state != "play" or phantom_tonight or is_instance_valid(phantom) or night < 0.7 or in_cave:
		return
	phantom_tonight = true
	var a := rng.randf() * TAU
	var pos := player.global_position + Vector3(cos(a), 0, sin(a)) * 90.0
	pos.x = clampf(pos.x, -220.0, 220.0)
	pos.z = clampf(pos.z, -250.0, 190.0)
	for isl in islands:
		var off: Vector3 = pos - isl.pos
		off.y = 0.0
		var clear: float = Land.reach(isl, pos) + 12.0
		if off.length() < clear:
			pos = isl.pos + off.normalized() * clear if off.length() > 0.1 else pos + Vector3(30, 0, 0)
	phantom = GhostshipScript.new()
	phantom.main = self
	phantom.position = pos
	add_child(phantom)
	hud.show_message("An eerie green light glows out at sea...", 3.5)
	play_sfx("eerie")


func on_stack_broken(st: Node3D) -> void:
	stacks_broken.append(st.stack_id)
	var pos := st.global_position
	for i in 3:
		spawn_pickup("glass", 20, pos + Vector3(randf_range(-3, 3), 0.5, randf_range(-3, 3)), false, true)
	if stacks_broken.size() >= STACK_SPOTS.size():
		hud.show_message("The last cracked sea stack crumbles!\nA heap of doubloons floats up!", 3.5)
	else:
		hud.show_message("The sea stack crumbles! Treasure floats up!  (%d / %d)" % [stacks_broken.size(), STACK_SPOTS.size()], 3.0)
	save_game()


func _warning_buoy(at: Vector3, says: String, paint: Color) -> void:
	var buoy := Node3D.new()
	buoy.position = at
	add_child(buoy)
	Toon.add(buoy, Toon.cyl(0.6, 0.9, 1.6, 10), paint, Vector3(0, 0.3, 0))
	Toon.add(buoy, Toon.cyl(0.08, 0.08, 2.4, 6), Color(0.3, 0.3, 0.32), Vector3(0, 2.0, 0))
	var bl := Toon.add(buoy, Toon.sphere(0.3, 10, 5), Color(1.0, 0.85, 0.4), Vector3(0, 3.3, 0))
	bl.material_override = Toon.unshaded(Color(1.0, 0.85, 0.4))
	var lbl := Label3D.new()
	lbl.visibility_range_end = 48.0
	lbl.text = says
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 64
	lbl.outline_size = 14
	lbl.pixel_size = 0.01
	lbl.position = Vector3(0, 4.6, 0)
	lbl.name = "label"
	buoy.add_child(lbl)


func _build_long_dark() -> void:
	## Open water with the wrong things sticking out of it: masts, mostly, leaning in.
	var lair: Vector3 = KrakenScript.LAIR
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 2
	body.collision_mask = 0
	body.position = lair
	add_child(body)
	var bones := {0: Color(0.40, 0.34, 0.32), 3: Color(0.36, 0.29, 0.27), 4: Color(0.24, 0.20, 0.21), 11: Color(0.22, 0.20, 0.22), 12: Color(0.56, 0.52, 0.48)}
	for i in 9:
		var a := TAU * i / 9.0 + 0.25 * sin(i * 2.3)
		var r: float = KrakenScript.LAIR_R + 1.0 + 3.0 * sin(i * 4.1)
		var p := Vector3(cos(a) * r, -0.6, sin(a) * r)
		var stump := Node3D.new()
		stump.position = p
		stump.rotation = Vector3(0.16 * sin(i * 1.7), -a + PI * 0.5 + 0.6 * sin(i * 3.0), 0.20 * cos(i * 2.9))
		stump.set_meta("fixed", true)
		body.add_child(stump)
		Beasts._scenery(stump, "wreck", DressScript.BASE, "wreck_mast", Vector3.ZERO, 0.0, 2.5 + 0.6 * sin(i * 5.3), bones)
		_collider(body, p + Vector3(0, 2.0, 0), _cyl_shape(0.9, 6.0))
	_warning_buoy(lair + Vector3(0.25, 0, -1).normalized() * (KrakenScript.LAIR_R + 11.0), "THE LONG DARK\nCounted out: 14.  Counted back: 1." if not many_beaten else "THE LONG DARK\nJust water now.", Color(0.32, 0.22, 0.40))
	if not many_beaten:
		kraken = KrakenScript.new()
		kraken.main = self
		add_child(kraken)


func _build_coilwater() -> void:
	var lair: Vector3 = TidecoilScript.LAIR
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 2
	body.collision_mask = 0
	body.position = lair
	add_child(body)
	var dark := Color(0.32, 0.36, 0.42)
	var n := 14
	for i in n:
		var a := TAU * i / n + rng.randf_range(-0.08, 0.08)
		# Gaps to the south-east and north-west so the boat can sail in.
		if i == 3 or i == 10:
			continue
		var r: float = TidecoilScript.LAIR_R + rng.randf_range(-1.5, 2.5)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var h := rng.randf_range(7.0, 13.0)
		var w := rng.randf_range(2.2, 3.2)
		Toon.add(body, Toon.cyl(w * 0.35, w, h, 7), dark, p + Vector3(0, h * 0.5 - 2.0, 0), Vector3(rng.randf_range(-8, 8), rng.randf() * 360, rng.randf_range(-8, 8)))
		Toon.add(body, Toon.cyl(0.0, w * 0.4, 2.5, 6), dark.darkened(0.15), p + Vector3(0, h - 2.0 + 1.2, 0), Vector3(0, rng.randf() * 360, 0))
		var sh := CylinderShape3D.new()
		sh.radius = w * 0.85
		sh.height = h + 4.0
		_collider(body, p + Vector3(0, h * 0.5 - 2.0, 0), sh)
	var a_in := TAU * 3.0 / n
	var sign_pos := Vector3(cos(a_in), 0, sin(a_in)) * (TidecoilScript.LAIR_R + 8.0)
	_warning_buoy(lair + sign_pos, "COILWATER\nTurn back, sailor!" if not tide_slain else "COILWATER\nNow peaceful", Color(0.85, 0.2, 0.2))
	if not tide_slain:
		tidecoil = TidecoilScript.new()
		tidecoil.main = self
		add_child(tidecoil)


func spawn_mossguard(pos: Vector3, home_pos: Vector3, home_r: float) -> Node3D:
	var b := MossguardScript.new()
	b.main = self
	b.home = home_pos
	b.home_radius = home_r
	add_child.call_deferred(b)
	b.position = pos
	_record_spawn(spawn_mossguard.bind(pos, home_pos, home_r), b, pos)
	return b


func spawn_pirate(pos: Vector3, home_pos: Vector3, home_r: float) -> Node3D:
	var b := PirateScript.new()
	b.main = self
	b.home = home_pos
	b.home_radius = home_r
	add_child.call_deferred(b)
	b.position = pos
	_record_spawn(spawn_pirate.bind(pos, home_pos, home_r), b, pos)
	return b


func _lighthouse_balcony(home: StaticBody3D, lh: Vector3) -> void:
	var deck_y := 7.45
	Toon.part(home, "lh_gallery", Color(0.3, 0.32, 0.36), lh)
	_collider(home, lh + Vector3(0, deck_y, 0), _cyl_shape(2.8, 0.25))
	Toon.part(home, "lh_rail", Color(0.2, 0.22, 0.26), lh, -1, false)
	var face := Vector3(-lh.x, 0, -lh.z + 10.0).normalized()
	var land: Vector3 = lh + face * 2.15 + Vector3(0, deck_y + 0.4, 0)
	var arm: Vector3 = lh + face * 2.75 + Vector3(0, deck_y + 2.6, 0)
	Toon.add(home, Toon.cyl(0.08, 0.08, 1.9, 6), WOOD.darkened(0.2), lh + face * 2.7 + Vector3(0, deck_y + 1.5, 0))
	var ring := Toon.add(home, Toon.torus(0.34, 0.52), Color(0.95, 0.75, 0.3), arm, Vector3(90, 0, 0))
	ring.rotation.y = atan2(face.x, face.z)
	grapple_spots.append([arm, land])
	var side := face.rotated(Vector3.UP, deg_to_rad(60.0))
	_chest(lh + side * 2.15 + Vector3(0, deck_y + 0.13, 0), "lighthouse", "glass", 80)


func _build_hold_hatch(isl: StaticBody3D) -> void:
	var local := Vector3(3, 1.85, 5)
	var wood := Color(0.5, 0.33, 0.18)
	Toon.add(isl, Toon.box(Vector3(3.6, 0.3, 3.6)), wood.darkened(0.1), local + Vector3(0, 0.1, 0))
	var hole := Toon.add(isl, Toon.box(Vector3(2.6, 0.05, 2.6)), Color(0.05, 0.05, 0.08), local + Vector3(0, 0.28, 0))
	hole.material_override = Toon.unshaded(Color(0.04, 0.04, 0.07))
	var lid := Node3D.new()
	lid.position = local + Vector3(0, 0.3, -1.3)
	isl.add_child(lid)
	for k in 4:
		Toon.add(lid, Toon.box(Vector3(0.62, 0.12, 2.6)), wood.lightened(0.1), Vector3(-0.96 + k * 0.64, 0.06, 1.3))
	var ring := Toon.add(lid, Toon.torus(0.15, 0.24), Color(0.95, 0.75, 0.3), Vector3(0, 0.15, 2.3), Vector3(0, 0, 0))
	ring.material_override = Toon.mat(Color(0.95, 0.75, 0.3))
	if has_grapple:
		lid.rotation_degrees.x = -110.0
	hold_lid = lid
	var hatch := HOOK_C + local
	add_interactable(hatch + Vector3(0, 0, 0.3), 2.4, "E  Enter Rigger's Hold", enter_hold, func(): return has_grapple)
	add_interactable(hatch + Vector3(0, 0, 0.3), 2.4, "A heavy trapdoor. The pirates bolted it shut.", func(): play_sfx("tick"), func(): return not has_grapple)


func enter_hold() -> void:
	in_cave = true
	_teleport(hold.to_global(Vector3(0, 0.3, 2.5)), 0.0)
	hud.flash(Color(0, 0, 0, 1), 1.0)
	hud.show_message("Rigger's Hold", 2.0)
	if is_instance_valid(phantom):
		phantom.leaving = true


func exit_hold() -> void:
	in_cave = false
	_teleport(HOOK_C + Vector3(3, 2.4, 8), 0.0)
	hud.flash(Color(0, 0, 0, 1), 1.0)


func _build_bounty_board(home: StaticBody3D, c: Vector3) -> void:
	for side in [-1.0, 1.0]:
		Toon.add(home, Toon.box(Vector3(0.16, 2.2, 0.16)), WOOD, c + Vector3(0.95 * side, 1.1, 0))
	Toon.add(home, Toon.box(Vector3(2.3, 1.3, 0.12)), Color(0.6, 0.42, 0.24), c + Vector3(0, 1.55, 0))
	Toon.add(home, Toon.box(Vector3(2.5, 0.14, 0.3)), Color(0.85, 0.2, 0.18), c + Vector3(0, 2.28, 0))
	var notes := [Vector3(-0.6, 1.65, 0.08), Vector3(0.05, 1.45, 0.08), Vector3(0.65, 1.7, 0.08)]
	for i in notes.size():
		var n: Vector3 = notes[i]
		Toon.add(home, Toon.box(Vector3(0.5, 0.62, 0.02)), Color(0.96, 0.92, 0.8), c + n, Vector3(0, 0, (i - 1) * 6.0))
		Toon.add(home, Toon.box(Vector3(0.22, 0.2, 0.02)), Color(0.85, 0.2, 0.18), c + n + Vector3(0, 0.08, 0.012), Vector3(0, 0, (i - 1) * 6.0))
		Toon.add(home, Toon.box(Vector3(0.3, 0.03, 0.02)), Color(0.3, 0.22, 0.15), c + n + Vector3(0, -0.16, 0.012))
	_collider(home, c + Vector3(0, 1.1, 0), _box_shape(Vector3(2.3, 2.2, 0.3)))
	add_interactable(home.to_global(c + Vector3(0, 0, 0.8)), 2.6, "E  Read bounty board", _read_bounty)


func _trade_board(body: StaticBody3D, c: Vector3, origin: String, valid := Callable()) -> void:
	for side in [-1.0, 1.0]:
		Toon.add(body, Toon.box(Vector3(0.16, 2.0, 0.16)), WOOD, c + Vector3(0.85 * side, 1.0, 0))
	Toon.add(body, Toon.box(Vector3(2.0, 1.1, 0.12)), Color(0.4, 0.32, 0.24), c + Vector3(0, 1.45, 0))
	Toon.add(body, Toon.box(Vector3(2.2, 0.14, 0.3)), Color(0.2, 0.33, 0.5), c + Vector3(0, 2.05, 0))
	var notes := [Vector3(-0.55, 1.55, 0.08), Vector3(0.0, 1.35, 0.08), Vector3(0.55, 1.6, 0.08)]
	for i in notes.size():
		var n: Vector3 = notes[i]
		Toon.add(body, Toon.box(Vector3(0.45, 0.55, 0.02)), Color(0.93, 0.89, 0.78), c + n, Vector3(0, 0, (i - 1) * -5.0))
		Toon.add(body, Toon.box(Vector3(0.3, 0.04, 0.02)), Color(0.2, 0.33, 0.5), c + n + Vector3(0, 0.14, 0.012))
		Toon.add(body, Toon.box(Vector3(0.24, 0.03, 0.02)), Color(0.3, 0.22, 0.15), c + n + Vector3(0, -0.05, 0.012))
	Toon.add(body, Toon.box(Vector3(0.5, 0.5, 0.5)), Color(0.55, 0.4, 0.25), c + Vector3(1.4, 0.25, 0.3), Vector3(0, 20, 0))
	Toon.add(body, Toon.box(Vector3(0.45, 0.45, 0.45)), Color(0.5, 0.36, 0.22), c + Vector3(1.35, 0.72, 0.25), Vector3(0, 50, 0))
	_collider(body, c + Vector3(0, 1.0, 0), _box_shape(Vector3(2.0, 2.0, 0.3)))
	add_interactable(body.to_global(c + Vector3(0, 0, 0.8)), 2.6, "E  Read trade board", func(): _read_trade_board(origin), valid)


func _read_trade_board(origin: String) -> void:
	if cargo.active():
		open_dialog("Trade Board", ["You're already carrying %s for %s. %s" % [cargo.job.goods, cargo.job.to, cargo.hud_text()]],
			["Keep going", "Give up the contract"], func(i: int):
				if i == 1:
					cargo_rolls += 1
					cargo.cancel("Contract dropped. The crates go back on the dock.")
					save_game())
		return
	var offers: Array = cargo.offers(origin)
	var options: Array = []
	for o in offers:
		options.append(cargo.offer_text(o))
	options.append("Not now")
	var intro := "CARGO WANTED. Carry it to the harbour ring at the far island and get paid. Deliver on time for half again as much."
	if voyages_done == 0:
		intro += "\nKeep the hull dry: water in the hold spoils cargo, and every shot that hits the boat smashes some. Fragile cargo pays more, and breaks easier."
	open_dialog("Trade Board", [intro], options, func(i: int):
		if i < 0 or i >= offers.size():
			return
		cargo.start(offers[i])
		play_sfx("chime")
		hud.show_message("Cargo loaded: %s for %s.\nFollow the gold beam. Sail into the harbour ring to deliver." % [offers[i].goods, offers[i].to], 4.0)
		save_game())


func on_cargo_delivered(amount: int, on_time: bool, cond: int, goods: String, to: String) -> void:
	glass += amount
	voyages_done += 1
	cargo_rolls += 1
	play_sfx("pearl")
	hud.flash(Color(1.0, 0.85, 0.45, 0.5), 0.5)
	var msg := "Delivered %s to %s!  +%d doubloons\n%s, cargo %d%%." % [goods, to, amount, "On time" if on_time else "Late", cond]
	if voyages_done == VOYAGE_GOAL:
		msg += "\nThe Traders' Guild names you a trusted hauler: contracts pay more, and you've earned the TRADER sail dye!"
		sail_dye = "Trader"
		apply_sail()
	hud.show_message(msg, 5.0)
	save_game()


func _wanted_board(body: StaticBody3D, c: Vector3) -> void:
	Toon.add(body, Toon.box(Vector3(0.16, 2.3, 0.16)), WOOD, c + Vector3(0, 1.15, 0))
	Toon.add(body, Toon.box(Vector3(1.3, 1.5, 0.1)), Color(0.35, 0.27, 0.2), c + Vector3(0, 1.6, 0.1))
	for k in 3:
		var pp := c + Vector3(-0.35 + (k % 2) * 0.7, 1.95 - (k / 2) * 0.72, 0.17)
		Toon.add(body, Toon.box(Vector3(0.52, 0.62, 0.02)), Color(0.88, 0.8, 0.62), pp, Vector3(0, 0, (k - 1) * 4.0))
		Toon.add(body, Toon.box(Vector3(0.36, 0.08, 0.02)), Color(0.15, 0.1, 0.08), pp + Vector3(0, 0.2, 0.012))
		Toon.add(body, Toon.sphere(0.1, 8, 4), Color(0.25, 0.18, 0.12), pp + Vector3(0, 0.0, 0.015), Vector3.ZERO, Vector3(1, 1, 0.3))
		Toon.add(body, Toon.box(Vector3(0.3, 0.04, 0.02)), Color(0.6, 0.12, 0.1), pp + Vector3(0, -0.2, 0.012))
	_collider(body, c + Vector3(0, 1.15, 0), _box_shape(Vector3(1.3, 2.3, 0.3)))
	add_interactable(body.to_global(c + Vector3(0, 0, 0.9)), 2.2, "E  Read wanted posters", _read_wanted)


func wanted_info(id: String) -> Dictionary:
	for w in WANTED:
		if w.id == id:
			return w
	return {}


func _read_wanted() -> void:
	if pearls < 1:
		open_dialog("Wanted Posters", ["The posters are blank for now. Find your first Lodestone, and the Redsail captains will start showing their faces."])
		return
	if wanted_active != "":
		var w := wanted_info(wanted_active)
		open_dialog("Wanted Posters", ["You're hunting %s of %s. Her waters: %s. %s" % [w.captain, w.ship, w.where, w.note],
			"It's marked on your sea chart with a black skull."], ["Keep hunting", "Tear the poster down"], func(i: int):
				if i == 1:
					wanted_active = ""
					if is_instance_valid(wanted_ship):
						wanted_ship.leaving = true
					save_game())
		return
	var options: Array = []
	var ids: Array = []
	for w in WANTED:
		if not wanted_done.has(w.id):
			options.append("%s, captain of %s  (%d doubloons)" % [w.captain, w.ship, w.pay])
			ids.append(w.id)
	if ids.is_empty():
		open_dialog("Wanted Posters", ["Every poster is stamped PAID. The Redsail captains whisper your name now."])
		return
	options.append("Not now")
	open_dialog("Wanted Posters", ["WANTED, sunk or surrendered: Redsail captains. Their ships are bigger than sloops and hit harder. Chain shot and fire shot help."], options, func(i: int):
		if i < 0 or i >= ids.size():
			return
		wanted_active = ids[i]
		var w := wanted_info(wanted_active)
		play_sfx("chime")
		hud.show_message("Hunting %s!\n%s prowls %s. Marked on your sea chart (M)." % [w.captain, w.ship, w.where], 5.0)
		save_game())


func _update_wanted() -> void:
	if wanted_active == "" or is_instance_valid(wanted_ship) or not player.in_boat or in_cave or night > 0.4 or state != "play" or race_state != "":
		return
	var w := wanted_info(wanted_active)
	if w.is_empty():
		wanted_active = ""
		return
	var lair: Vector3 = w.lair
	# Close enough that the escorts, up to 15 m further out, are still inside the range they give up at.
	var away := Vector2(boat.global_position.x - lair.x, boat.global_position.z - lair.z).length()
	if away > 100.0:
		return
	if away < 45.0:
		var p = _open_sea_spot(60.0, 80.0, PI, 14.0)
		if p == null:
			return
		lair = p
	var s: Node3D = CaptainShipScript.new()
	s.main = self
	s.wanted_id = w.id
	s.captain_name = w.captain
	s.ship_name = w.ship
	s.sail_color = w.sail
	s.hp_max = w.hp
	s.set_meta("danger", 2 + WANTED.find(w))
	s.volley = w.volley
	s.position = lair
	s.heading = atan2(lair.x - boat.global_position.x, lair.z - boat.global_position.z)
	add_child(s)
	wanted_ship = s
	for k in int(w.escorts):
		var e: Node3D = SloopScript.new()
		e.main = self
		e.position = lair + Vector3(12.0 if k == 0 else -12.0, 0, 9.0)
		e.heading = s.heading
		add_child(e)
	hud.show_message("Sails on the horizon: %s!\n%s is aboard." % [w.ship, w.captain], 3.5)
	play_sfx("boom")


func on_wanted_sunk(id: String, pos: Vector3) -> void:
	var w := wanted_info(id)
	if w.is_empty() or wanted_done.has(id):
		return
	wanted_done.append(id)
	if wanted_active == id:
		wanted_active = ""
	glass += int(w.pay)
	chain_shot = mini(chain_shot + 3, AMMO_CAP)
	fire_shot = mini(fire_shot + 2, AMMO_CAP)
	for k in 2:
		spawn_pickup("plank", 2, pos + Vector3(randf_range(-4, 4), 0.5, randf_range(-4, 4)), false, true)
	hud.flash(Color(1.0, 0.85, 0.45, 0.5), 0.6)
	var msg := "%s sinks, and %s with her!\nBounty paid: %d doubloons, plus 3 chain shot and 2 fire shot." % [w.ship, w.captain, w.pay]
	if wanted_done.size() == WANTED.size():
		msg += "\nEvery captain is sunk! You've earned the HUNTER sail dye."
		sail_dye = "Hunter"
		apply_sail()
	hud.show_message(msg, 5.5)
	save_game()


func _read_bounty() -> void:
	if pearls < 1 and sloops_sunk == 0:
		open_dialog("Bounty Board", ["WANTED: Redsail sloops. None have been sighted yet... but keep your cannon ready once you sail the open sea."])
	elif bounty_claimed and not flagship_beaten:
		open_dialog("Bounty Board", ["WANTED: Captain Redmane of the Redsail. His flagship, the Crimson Maw, lies anchored far east of Redsail Fort.", "Silence its guns with your cannon, then board her and bring him down!"])
	elif bounty_claimed:
		open_dialog("Bounty Board", ["Redsail sloops sunk: %d. Captain Redmane is beaten and the bounty is paid. The sea lanes are safe thanks to you!" % sloops_sunk])
	elif sloops_sunk >= BOUNTY_GOAL:
		bounty_claimed = true
		glass += 150
		sail_dye = "Corsair"
		apply_sail()
		play_sfx("pearl")
		open_dialog("Bounty Board", ["BOUNTY PAID: %d Redsail sloops sunk!" % sloops_sunk, "A purse of 150 doubloons is tucked behind the notice... and a captured Corsair sail, black and blood red. It's yours now!", "(Switch sails any time at Pell's shop.)", "A fresh notice is pinned below: \"WANTED: Captain Redmane. His flagship, the Crimson Maw, lies anchored far east of Redsail Fort.\""])
		_maybe_spawn_flagship()
		save_game()
	else:
		open_dialog("Bounty Board", ["WANTED: Redsail sloops, sunk by cannon.", "Sunk so far: %d of %d. Reward: 150 doubloons and a captured Corsair sail." % [sloops_sunk, BOUNTY_GOAL]])


func _build_hammock(home: StaticBody3D, c: Vector3) -> void:
	var wood := Color(0.55, 0.38, 0.22)
	for side in [-1.0, 1.0]:
		Toon.add(home, Toon.cyl(0.12, 0.15, 2.0, 6), wood, c + Vector3(1.6 * side, 1.0, 0))
		_collider(home, c + Vector3(1.6 * side, 1.0, 0), _cyl_shape(0.15, 2.0))
	var cloth := Toon.add(home, Toon.box(Vector3(2.6, 0.08, 0.9)), Color(0.64, 0.57, 0.44), c + Vector3(0, 0.75, 0))
	cloth.scale = Vector3(1, 1, 1)
	for k in 3:
		Toon.add(home, Toon.box(Vector3(2.62, 0.09, 0.12)), Color(0.42, 0.34, 0.25), c + Vector3(0, 0.76, -0.3 + k * 0.3))
	for side in [-1.0, 1.0]:
		Toon.add(home, Toon.box(Vector3(0.35, 0.05, 0.05)), Color(0.8, 0.7, 0.5), c + Vector3(1.42 * side, 0.95, 0), Vector3(0, 0, -30 * side))
	add_interactable(c, 2.4, "E  Rest in the hammock", _rest)


func _rest() -> void:
	open_dialog("", ["The hammock sways in the sea breeze. Your eyes grow heavy..."],
		["Rest until nightfall", "Rest until morning", "Stay up"], func(choice):
			if choice == 2:
				return
			hud.flash(Color(0, 0, 0, 1), 1.6)
			sleep_until(0.845 if choice == 0 else DAWN)
			player.health = player.max_health
			play_sfx("chime")
			hud.show_message("You wake rested as the stars come out." if choice == 0 else "You wake rested as the sun comes up.", 3.0)
			save_game())


func _build_nyx() -> void:
	var pos := Vector3(-13.2, 0.7, 2.5)
	nyx = NpcScript.new()
	nyx.main = self
	nyx.style = "merchant"
	nyx.position = pos
	add_child(nyx)
	add_interactable(pos, 2.8, "E  Talk to Nyx", _talk_nyx, func(): return nyx.visible)
	nyx_skiff = Node3D.new()
	nyx_skiff.position = Vector3(-17.5, 0.05, 4.0)
	nyx_skiff.rotation_degrees.y = 70
	add_child(nyx_skiff)
	Toon.ship_parts(nyx_skiff, 1.7, 0.85, 4.2, Vector3(0, 0.15, -0.2), Color(0.17, 0.15, 0.30), Color(0.40, 0.26, 0.50), Color(0.38, 0.32, 0.42))
	Toon.add(nyx_skiff, Toon.cyl(0.06, 0.09, 3.6, 8), Color(0.28, 0.20, 0.22), Vector3(0, 2.1, -0.3))
	var sail := MeshInstance3D.new()
	sail.mesh = Toon.sail_mesh()
	sail.scale = Vector3(1.9, 1.7, 1.5)
	sail.position = Vector3(0, 2.6, -0.28)
	sail.material_override = Toon.mat_cloth(Color(0.24, 0.24, 0.52), Color(0.98, 0.86, 0.48), Color(0, 0, 0, 0), 5.0, 4, Color(0.24, 0.24, 0.52), false)
	nyx_skiff.add_child(sail)
	Toon.add(nyx_skiff, Toon.cyl(0.04, 0.04, 2.1, 6), Color(0.28, 0.20, 0.22), Vector3(0, 3.45, -0.3), Vector3(0, 0, 90))
	for at in [Vector3(0, 1.15, 1.75), Vector3(0, 1.0, -2.1)]:
		Toon.add(nyx_skiff, Toon.model("lantern_frame"), Color(0.2, 0.18, 0.24), at, Vector3.ZERO, Vector3.ONE * 0.9)
		Toon.add(nyx_skiff, Toon.model("lantern_glass"), Color(1.0, 0.7, 0.3), at, Vector3.ZERO, Vector3.ONE * 0.9).material_override = Toon.unshaded(Color(1.0, 0.82, 0.45))
	Toon.add(nyx_skiff, Toon.model("crate_frame"), Color(0.36, 0.26, 0.30), Vector3(0.1, 0.80, 0.8), Vector3(0, 25, 0), Vector3.ONE * 0.6)
	nyx.visible = false
	nyx_skiff.visible = false


func _talk_nyx() -> void:
	var options: Array = []
	var actions: Array = []
	if not treasure_chart:
		options.append("Treasure Chart  (150 doubloons)")
		actions.append("chart")
	if not moon_charm:
		options.append("Moon Charm  (250 doubloons)")
		actions.append("charm")
	if not nyx_heart:
		options.append("Vigor Charm  (350 doubloons)")
		actions.append("heart")
	options.append("Just looking")
	actions.append("none")
	var intro := "Mmm, a night owl. I am Nyx. I sail only by moonlight, and I trade in things the daylight folk never find."
	if actions.size() == 1:
		open_dialog("Nyx", [intro, "Alas, you've bought all I carry tonight. May the moon light your way, little sailor."])
		return
	open_dialog("Nyx", [intro, "The Treasure Chart marks every unopened chest on your sea chart. The Moon Charm doubles the doubloons you gather. And a Vigor Charm is... always welcome."],
		options, func(choice): _nyx_pick(actions[choice]))


func _nyx_pick(act: String) -> void:
	if act == "chart":
		_nyx_buy(150, func():
			treasure_chart = true
			hud.show_message("Treasure Chart! Unopened chests now show on your sea chart (M).", 3.5))
	elif act == "charm":
		_nyx_buy(250, func():
			moon_charm = true
			hud.show_message("Moon Charm! Doubloons you pick up is worth double.", 3.5))
	elif act == "heart":
		_nyx_buy(350, func():
			nyx_heart = true
			heart_upgrades += 1
			player.max_health += 2
			player.health = player.max_health
			hud.show_message("You bought a Vigor Charm!\nYour health grows.", 3.5))


func _nyx_buy(cost: int, give: Callable) -> void:
	if glass < cost:
		open_dialog("Nyx", ["Hmm. Moonlight isn't free, little sailor. Come back with %d more doubloons." % (cost - glass)])
		return
	glass -= cost
	give.call()
	play_sfx("heart")
	save_game()


func _hook_pirates_left() -> int:
	var left := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get_script() == PirateScript:
			var d: Vector3 = e.global_position - HOOK_C
			if Vector2(d.x, d.z).length() < 16.0:
				left += 1
	return left


func _build_perches() -> void:
	var brass := Color(0.95, 0.75, 0.3)
	for info in PERCHES:
		var ic: Vector3 = info[0]
		var isl: Dictionary = islands.filter(func(i): return i.pos.distance_to(ic) < 1.0)[0]
		var out := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(info[1]))
		var pr := 2.3
		var pc: Vector3 = ic + out * (isl.r * 1.45 + pr + 1.0)
		var top: float = info[2]
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.position = pc
		add_child(body)
		var h := top + 6.0
		_terrain(body, Toon.cyl(pr, pr * 1.35, h, 12), ROCK.darkened(0.14), Vector3(0, top - h * 0.5, 0))
		_terrain(body, Toon.cyl(pr * 1.02, pr * 1.02, 0.35, 12), GRASS_DARK, Vector3(0, top + 0.05, 0))
		for k in 3:
			var a := k * TAU / 3.0 + 0.6
			Toon.add(body, Toon.box(Vector3(0.35, 2.2, 0.2)), Color(0.25, 0.5, 0.3), Vector3(cos(a) * pr * 1.25, 0.2, sin(a) * pr * 1.25), Vector3(0, -rad_to_deg(a), 8))
		var to_isl := -out
		var post := out * 0.9
		Toon.add(body, Toon.cyl(0.13, 0.16, 2.6, 6), WOOD, post + Vector3(0, top + 1.3, 0))
		_collider(body, post + Vector3(0, top + 1.2, 0), _cyl_shape(0.18, 2.4))
		var ring := Toon.add(body, Toon.torus(0.38, 0.58), brass, post + Vector3(0, top + 3.15, 0), Vector3(90, 0, 0))
		ring.material_override = Toon.mat(brass)
		ring.rotation.y = atan2(to_isl.x, to_isl.z)
		grapple.add_point(pc + post + Vector3(0, top + 3.15, 0), pc - out * 0.5 + Vector3(0, top + 0.25, 0))
		_chest(pc + Vector3(-out.z, 0, out.x) * 1.3 + out * 0.2 + Vector3(0, top + 0.2, 0), info[3], info[4], info[5])
		# A brass ring on a stake at the shore marks the spot.
		var stake: Vector3 = ic + out * (isl.r * 0.8) + Vector3(0, 1.85, 0)
		Toon.add(self, Toon.cyl(0.08, 0.1, 1.1, 6), WOOD, stake + Vector3(0, 0.55, 0))
		var mark := Toon.add(self, Toon.torus(0.14, 0.24), brass, stake + Vector3(0, 1.2, 0), Vector3(90, 0, 0))
		mark.rotation.y = atan2(out.x, out.z)


# Round the back, the only side of the volcano that no thrown fire has to cross.
const FORGE_DOOR := Vector3(0.0, 1.82, -12.3)
const FORGE_OUT := Vector3(0.0, 0.0, -1.0)


func _build_forge_door(isl: StaticBody3D, forged: Dictionary) -> void:
	## The way down into the Underforge: an iron door in the side of the volcano, hot to look at.
	var yaw := atan2(-FORGE_OUT.x, -FORGE_OUT.z)
	Beasts._scenery(isl, "ember", DressScript.BASE, "dg_portal", FORGE_DOOR + Vector3(0, -0.04, 0), yaw, 0.80, forged)
	var hot := {8: Color(0.60, 0.36, 0.20), 13: Color(0.62, 0.22, 0.10, 1.4), 14: Color(1.0, 0.44, 0.12, 2.2), 10: Color(0.10, 0.08, 0.09)}
	Beasts._scenery(isl, "ember", DressScript.BASE, "dg_door_v", FORGE_DOOR + Vector3(0, -0.04, 0) - FORGE_OUT * 0.15, yaw, 0.80, hot)
	_collider(isl, FORGE_DOOR + Vector3(0, 1.9, 0) - FORGE_OUT * 0.4, _box_shape(Vector3(4.8, 3.9, 1.2)), Vector3(0, rad_to_deg(yaw), 0))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.44, 0.16)
	l.omni_range = 5.5
	l.light_energy = 1.6
	l.position = FORGE_DOOR + FORGE_OUT * 1.4 + Vector3(0, 1.6, 0)
	isl.add_child(l)
	add_interactable(isl.to_global(FORGE_DOOR + FORGE_OUT * 1.5 + Vector3(0, 0.6, 0)), 2.6, "E  Try the iron door", _try_forge)
	_sign(isl, FORGE_DOOR + FORGE_OUT * 3.0 + Vector3(-FORGE_OUT.z, 0, FORGE_OUT.x) * 2.6, "\"STAFF ENTRANCE\"\nProtective clothing must be worn.\nNo, that doesn't count.")


func _build_emberwick() -> void:
	var c := EMBER_POS
	var r := 17.0
	var isl := _island(c, r, false, "Emberwick Isle")
	for n in isl.get_children():
		if n is MeshInstance3D and n.material_override is ShaderMaterial and n.material_override.get_shader_parameter("surface") in [6, 7]:
			n.material_override.set_shader_parameter("embers", 1.0)
	var basalt := Color(0.3, 0.27, 0.28)
	_terrain_shape(isl, Toon.cyl(2.2, 7.0, 8.0, 14), Vector3(0, 1.85 + 4.0, -4.5))
	_terrain_shape(isl, Toon.cyl(1.2, 2.3, 1.4, 14), Vector3(0, 1.85 + 8.6, -4.5))
	# A ridged cone with a glowing crater and lava creeping down its gullies.
	var foot := Vector3(0, 1.7, -4.5)
	Beasts._scenery(isl, "ember", DressScript.BASE, "em_cone", foot, 0.0, 1.0, {0: Color(0.40, 0.35, 0.36), 1: Color(0.25, 0.21, 0.23), 5: Color(1.0, 0.36, 0.08, 1.9), 8: Color(1.0, 0.80, 0.34, 2.4)})
	var hot := Toon.unshaded(Color(1.0, 0.42, 0.1))
	hot.cull_mode = BaseMaterial3D.CULL_DISABLED
	var lava := Toon.add(isl, Toon.cyl(1.35, 1.35, 0.1, 20), Color(1.0, 0.45, 0.1), foot + Vector3(0, 8.3, 0))
	lava.material_override = hot
	var crater_light := OmniLight3D.new()
	crater_light.light_color = Color(1.0, 0.5, 0.2)
	crater_light.light_energy = 2.0
	crater_light.omni_range = 9.0
	crater_light.position = foot + Vector3(0, 10.2, 0)
	isl.add_child(crater_light)
	var smoke := CPUParticles3D.new()
	smoke.amount = 18
	smoke.lifetime = 4.0
	smoke.preprocess = 4.0
	smoke.position = Vector3(0, 1.85 + 9.2, -4.5)
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.8
	smoke.direction = Vector3.UP
	smoke.spread = 12.0
	smoke.gravity = Vector3(0.4, 0.6, 0)
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 2.0
	smoke.scale_amount_min = 1.2
	smoke.scale_amount_max = 2.4
	var sq := QuadMesh.new()
	sq.size = Vector2(1.0, 1.0)
	smoke.mesh = sq
	var sm := Toon.soft(Color(0.35, 0.33, 0.35, 0.45))
	smoke.material_override = sm
	isl.add_child(smoke)
	for a in 6:
		var ang := a * TAU / 6.0 + 0.5
		var rp := Vector3(cos(ang) * 11.0, 1.85, sin(ang) * 11.0)
		if rp.z > 6.0 or absf(absf(rp.x) - 10.5) + absf(rp.z + 5.0) < 4.0:
			continue
		var big := rng.randf_range(0.8, 1.3)
		if Vector2(rp.x - FORGE_DOOR.x, rp.z - FORGE_DOOR.z).length() > 3.5:
			_rock(isl, rp, big)
	_palm(isl, Vector3(-11, 0.7, 9), 5.0)
	_palm(isl, Vector3(12, 0.7, 7), 4.6)
	# The vault: a niche in the volcano's south face, sealed by a stone door.
	var niche := Vector3(0, 1.85, 3.2)
	for sx in [-1.0, 1.0]:
		_collider(isl, niche + Vector3(sx * 1.75, 1.7, -0.2), _box_shape(Vector3(0.9, 3.4, 2.2)))
	var forged := {3: basalt.lightened(0.24), 4: basalt.lightened(0.10), 6: Color(0.62, 0.36, 0.20), 8: Color(0.88, 0.54, 0.26), 10: Color(0.10, 0.08, 0.09), 11: Color(0.24, 0.22, 0.25), 13: Color(0.44, 0.31, 0.27), 14: Color(1.0, 0.50, 0.16, 2.0)}
	Beasts._scenery(isl, "ember", DressScript.BASE, "dg_portal", niche + Vector3(0, -0.04, 0.55), PI, 0.80, forged)
	_build_forge_door(isl, forged)
	_collider(isl, niche + Vector3(0, 3.6, -0.2), _box_shape(Vector3(4.4, 0.6, 2.4)))
	_sign(isl, Vector3(4.5, 1.85, 9.5), "\"Emberwick Isle\"\nThe old fire never dies here. Four braziers guard the vault.\nCarry the flame on the wind and light them all at once.\nStaff and deliveries: round the back.")
	_gloops(c, r, 3, Color(0.95, 0.35, 0.15))
	_bramble_chest(c + Vector3(10.5, 1.85, -5), "thorn_e", "glass", 100)
	_bramble_chest(c + Vector3(-10.5, 1.85, -5), "thorn_w", "ember_hat", 0)
	var door: StaticBody3D = null
	var spots := [Vector3(-9, 1.85, 2), Vector3(-6.5, 1.85, -9.5), Vector3(6.5, 1.85, -9.5), Vector3(9, 1.85, 2)]
	var braziers: Array = []
	var src := BrazierScript.new()
	src.main = self
	src.eternal = true
	src.position = c + Vector3(-2.5, 1.85, 11)
	add_child(src)
	var chest_pos := c + niche + Vector3(0, 0, -0.3)
	if ember_solved:
		_chest(chest_pos, "ember_vault", "heart_container", 0)
		for sp in spots:
			var b := BrazierScript.new()
			b.main = self
			b.eternal = true
			b.position = c + sp
			add_child(b)
		return
	door = StaticBody3D.new()
	door.collision_layer = 1
	door.position = c + niche + Vector3(0, 0, 1.05)
	add_child(door)
	Beasts._scenery(door, "ember", DressScript.BASE, "dg_door_v", Vector3(0, -0.04, -0.25), PI, 0.80, forged)
	var gems: Array = []
	for k in 4:
		gems.append(Toon.add(door, Toon.sphere(0.13), Color(0.25, 0.22, 0.22), Vector3(-0.75 + k * 0.5, 0.8, 0.12)))
	_collider(door, Vector3(0, 1.6, 0), _box_shape(Vector3(2.7, 3.2, 0.4)))
	var chest_locked := func(): return not ember_solved
	_chest(chest_pos, "ember_vault", "heart_container", 0, chest_locked)
	for i in spots.size():
		var b := BrazierScript.new()
		b.main = self
		b.position = c + spots[i]
		b.on_lit = _ember_lit.bind(braziers, gems, door)
		b.on_out = _ember_gems.bind(braziers, gems)
		add_child(b)
		braziers.append(b)


func _bramble_chest(pos: Vector3, id: String, contents: String, amount: int) -> void:
	_chest(pos, id, contents, amount)
	if brambles_burnt.has(id):
		return
	var br := BrambleScript.new()
	br.main = self
	br.bramble_id = id
	br.position = pos
	add_child(br)


func _ember_gems(braziers: Array, gems: Array) -> int:
	var n := 0
	for b in braziers:
		if b.lit:
			n += 1
	for k in gems.size():
		if is_instance_valid(gems[k]):
			gems[k].material_override = Toon.unshaded(Color(1.0, 0.6, 0.2)) if k < n else Toon.mat(Color(0.25, 0.22, 0.22))
	return n


func _ember_lit(braziers: Array, gems: Array, door: Node3D) -> void:
	if ember_solved:
		return
	var n := _ember_gems(braziers, gems)
	if n < braziers.size():
		hud.show_message("A brazier blazes! (%d / %d)" % [n, braziers.size()], 2.0)
		return
	ember_solved = true
	for b in braziers:
		b.keep_lit()
	save_game()
	play_sfx("pearl")
	shake_camera(0.4)
	hud.show_message("The volcano rumbles... the vault door sinks into the earth!", 3.5)
	var tw := door.create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(door, "position:y", door.position.y - 3.6, 1.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(door.queue_free)


func _build_hookspire() -> void:
	var c := HOOK_C
	var isl := _island(c, 14.0, false, "Hookspire")
	grapple = GrappleScript.new()
	grapple.main = self
	add_child(grapple)
	for gs in grapple_spots:
		grapple.add_point(gs[0], gs[1])
	var wood := Color(0.5, 0.33, 0.18)
	var brass := Color(0.95, 0.75, 0.3)
	# A rigger's camp: tent, crates and a rope rack.
	_tent(isl, "bell", Vector3(-5, 1.8, -3), 62.0, Color(0.92, 0.84, 0.66), Color(0.2, 0.45, 0.5))
	for k in 3:
		var bp := Vector3(-8.5 + k * 1.15, 2.35, 3.5)
		Toon.add(isl, Toon.model("crate_frame"), wood.lightened(0.15), bp, Vector3(0, k * 17, 0)).material_override = Toon.mat_surface(wood.lightened(0.15), 4)
		_collider(isl, bp, _box_shape(Vector3(1.0, 1.0, 1.0)))
	for k in 3:
		Toon.add(isl, Toon.torus(0.35, 0.55), Color(0.8, 0.68, 0.45), Vector3(4.5, 2.4 + k * 0.3, -7), Vector3(90, 0, 0))
	_palm(isl, Vector3(9, 0.7, 6))
	_palm(isl, Vector3(-10, 0.7, 7), 6.2)
	_rock(isl, Vector3(7, 1.85, -5), 1.1)
	_sign(isl, Vector3(-2, 1.85, 9.5), "\"Hookspire\"\nThe rigger's Grapple Hook can bite into any brass ring in sight.\nThe Redsail crew took his camp. Send them packing and the hook is yours.")
	# The sea pillars, each with a brass hook ring on a post.
	var prev := c + Vector3(10, 1.85, -6)
	for i in HOOK_PILLARS.size():
		var info: Array = HOOK_PILLARS[i]
		var pc: Vector3 = c + info[0]
		var top: float = info[1]
		var pr: float = info[2]
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.position = pc
		add_child(body)
		var h := top + 6.0
		_terrain(body, Toon.cyl(pr, pr * 1.3, h, 12), ROCK.darkened(0.12 + 0.05 * (i % 2)), Vector3(0, top - h * 0.5, 0))
		_terrain(body, Toon.cyl(pr * 1.02, pr * 1.02, 0.35, 12), GRASS_DARK, Vector3(0, top + 0.05, 0))
		for k in 4:
			var a := k * TAU / 4.0 + i
			Toon.add(body, Toon.box(Vector3(0.35, 2.2, 0.2)), Color(0.25, 0.5, 0.3), Vector3(cos(a) * pr * 1.22, 0.2, sin(a) * pr * 1.22), Vector3(0, -rad_to_deg(a), 8))
		var post_off := Vector3.ZERO
		if i == HOOK_PILLARS.size() - 1:
			post_off = Vector3(-1.6, 0, 1.4)
		Toon.add(body, Toon.cyl(0.13, 0.16, 2.6, 6), wood, post_off + Vector3(0, top + 1.3, 0))
		_collider(body, post_off + Vector3(0, top + 1.2, 0), _cyl_shape(0.18, 2.4))
		var ring := Toon.add(body, Toon.torus(0.38, 0.58), brass, post_off + Vector3(0, top + 3.15, 0), Vector3(90, 0, 0))
		ring.material_override = Toon.mat(brass)
		var ring_pos: Vector3 = pc + post_off + Vector3(0, top + 3.15, 0)
		var dir := Vector3(prev.x - pc.x, 0, prev.z - pc.z).normalized()
		ring.rotation.y = atan2(dir.x, dir.z)
		var land: Vector3 = pc + post_off + dir * 1.3 + Vector3(0, top + 0.25, 0)
		grapple.add_point(ring_pos, land)
		prev = pc
	var summit: Vector3 = c + HOOK_PILLARS[3][0] + Vector3(0.8, HOOK_PILLARS[3][1] + 0.2, -0.8)
	_chest(summit, "hook_summit", "heart_container", 0)
	_scatter_glass(c + HOOK_PILLARS[1][0], 1.2, 3, HOOK_PILLARS[1][1] + 0.6)
	_build_hold_hatch(isl)
	# The hook chest, chained until the pirates are gone.
	var cpos := c + Vector3(-3, 1.85, 2)
	var guarded := func(): return _hook_pirates_left() > 0
	var ch := _chest(cpos, "grapple", "grapple", 0, guarded)
	add_interactable(cpos, 2.4, "E  Chained chest", func():
		hud.show_message("Chained shut. %d Redsail pirate%s still guard it!" % [_hook_pirates_left(), "" if _hook_pirates_left() == 1 else "s"], 2.5),
		func(): return not ch.opened and guarded.call())
	if not opened_chests.has("grapple"):
		for pp in [Vector3(3, 2.5, 4), Vector3(-6, 2.5, -7), Vector3(6, 2.5, -2)]:
			spawn_pirate(c + pp, c, 10.0)


func _build_fort() -> void:
	var c := FORT_C
	var isl := _island(c, 15.0, false, "Redsail Fort")
	var wood := Color(0.5, 0.33, 0.18)
	var to_home := Vector3(-c.x, 0, -c.z).normalized()
	var gate_a := atan2(to_home.z, to_home.x)
	var wall_r := 10.0
	var n := 40
	for i in n:
		var a := TAU * i / n
		if absf(wrapf(a - gate_a, -PI, PI)) < 0.2:
			continue
		var a2 := TAU * (i + 0.5) / n
		if absf(wrapf(a2 - gate_a, -PI, PI)) < 0.2:
			continue
		var sh := BoxShape3D.new()
		sh.size = Vector3(0.6, 4.0, wall_r * TAU / n + 0.3)
		_collider(isl, Vector3(cos(a2) * wall_r, 3.85, sin(a2) * wall_r), sh, Vector3(0, -rad_to_deg(a2), 0))
		# A run of hewn stakes lashed to two rails.
		var pal := Node3D.new()
		pal.position = Vector3(cos(a2) * wall_r, 1.85, sin(a2) * wall_r)
		pal.rotation.y = -a2
		isl.add_child(pal)
		pal.set_meta("fixed", true)
		Toon.part(pal, "pal_a" if i % 2 == 0 else "pal_b", wood.lightened(0.04).darkened(0.05 * (i % 3)), Vector3.ZERO, 4)
		Toon.part(pal, "pal_rails", wood.darkened(0.22), Vector3.ZERO, 4)
		Toon.part(pal, "pal_rope", Color(0.5, 0.38, 0.24), Vector3.ZERO, -1, false)
	var gp := Vector3(cos(gate_a) * wall_r, 1.85, sin(gate_a) * wall_r)
	for side in [-1.0, 1.0]:
		var tp: Vector3 = gp + Vector3(-sin(gate_a), 0, cos(gate_a)) * 2.4 * side
		Toon.add(isl, Toon.cyl(0.45, 0.5, 5.0, 8), wood.darkened(0.1), tp + Vector3(0, 2.5, 0))
		Toon.add(isl, Toon.box(Vector3(1.2, 0.3, 1.2)), Color(0.85, 0.15, 0.15), tp + Vector3(0, 5.1, 0))
	Toon.add(isl, Toon.box(Vector3(0.5, 0.5, 5.4)), wood.darkened(0.1), gp + Vector3(0, 4.6, 0), Vector3(0, -rad_to_deg(gate_a), 0))
	if fort_towers.size() < TOWER_SPOTS.size():
		fort_gate = StaticBody3D.new()
		fort_gate.collision_layer = 1
		fort_gate.position = c + gp
		fort_gate.rotation.y = -gate_a
		add_child(fort_gate)
		var gs := BoxShape3D.new()
		gs.size = Vector3(0.6, 4.2, 4.4)
		var gcs := CollisionShape3D.new()
		gcs.shape = gs
		gcs.position.y = 2.1
		fort_gate.add_child(gcs)
		for k in 6:
			Toon.add(fort_gate, Toon.box(Vector3(0.2, 4.0, 0.55)), wood.lightened(0.05), Vector3(0, 2.0, -1.8 + k * 0.72))
		for y in [1.0, 3.0]:
			Toon.add(fort_gate, Toon.box(Vector3(0.3, 0.3, 4.4)), Color(0.3, 0.3, 0.34), Vector3(0, y, 0))
	_sign(isl, gp + Vector3(1.9, 0, 1.4), "\"Redsail Fort\"\nKEEP OUT. By order of the Redsail Pirates.\n(The gate only opens once the cannon towers stop guarding it.)")
	# Inside: flag, tent, treasure, and the cage.
	Toon.add(isl, Toon.cyl(0.12, 0.15, 9.0, 8), Color(0.35, 0.22, 0.12), Vector3(0, 6.35, 0))
	Toon.flag(isl, Vector2(3.2, 1.9), Color(0.85, 0.16, 0.14), Vector3(0, 9.7, 0.12), -90.0, Color(0.95, 0.9, 0.78), 1, Color(0.12, 0.1, 0.12), 0.0, 0.25).name = "fort_flag"
	Toon.add(isl, Toon.sphere(0.2, 10, 5), Color(0.86, 0.66, 0.3), Vector3(0, 10.95, 0))
	var tent_p := -to_home * 5.5 + Vector3(0, 1.85, 0) + Vector3(to_home.z, 0, -to_home.x) * 3.0
	_tent(isl, "tent", tent_p, rad_to_deg(atan2(to_home.x, to_home.z)), Color(0.9, 0.82, 0.64), Color(0.76, 0.2, 0.16))
	var ts := BoxShape3D.new()
	ts.size = Vector3(3.0, 2.0, 3.0)
	_collider(isl, tent_p + Vector3(0, 1.0, 0), ts)
	_barrels(isl, [tent_p + Vector3(2.5, 0, 1.0), tent_p + Vector3(2.0, 0, 2.2)])
	_chest(c + tent_p + Vector3(-2.6, 0, -0.5), "fort_chest", "glass", 100)
	var cage_p := c - Vector3(to_home.z, 0, -to_home.x) * 5.0 - to_home * 2.0 + Vector3(0, 1.85, 0)
	_npc("skipper", cage_p, "Skipper Tess", _talk_tess)
	if not fort_freed:
		tess_cage = Node3D.new()
		tess_cage.position = cage_p
		add_child(tess_cage)
		for k in 10:
			var a := TAU * k / 10.0
			Toon.add(tess_cage, Toon.cyl(0.06, 0.06, 2.6, 6), Color(0.3, 0.3, 0.34), Vector3(cos(a) * 1.0, 1.3, sin(a) * 1.0))
		Toon.add(tess_cage, Toon.cyl(1.1, 1.1, 0.15, 14), Color(0.3, 0.3, 0.34), Vector3(0, 2.65, 0))
		Toon.add(tess_cage, Toon.cyl(1.1, 1.1, 0.15, 14), Color(0.3, 0.3, 0.34), Vector3(0, 0.05, 0))
		Join.run(tess_cage, [], 100.0)
	if not fort_freed:
		for k in 4:
			var a := TAU * k / 4.0 + 0.5
			spawn_pirate(c + Vector3(cos(a) * 5.5, 2.6, sin(a) * 5.5), c, 8.6)
	gallery = GalleryScript.new()
	gallery.main = self
	gallery.centre = c
	add_child(gallery)
	for i in TOWER_SPOTS.size():
		var tid := "tower_%d" % i
		if fort_towers.has(tid):
			continue
		var tw := FortTowerScript.new()
		tw.main = self
		tw.tower_id = tid
		tw.position = c + TOWER_SPOTS[i]
		add_child(tw)


func on_tower_down(tid: String) -> void:
	if fort_towers.has(tid):
		return
	fort_towers.append(tid)
	if fort_towers.size() >= TOWER_SPOTS.size():
		play_sfx("pearl")
		hud.show_message("The last tower falls! Redsail Fort's gate swings open!", 3.5)
		if is_instance_valid(fort_gate):
			var tw := fort_gate.create_tween()
			tw.tween_property(fort_gate, "position:y", fort_gate.position.y - 4.5, 1.5)
			tw.tween_callback(fort_gate.queue_free)
	else:
		hud.show_message("Tower down! %d to go." % (TOWER_SPOTS.size() - fort_towers.size()), 2.5)
	save_game()


func _fort_pirates_left() -> int:
	var left := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get_script() == PirateScript:
			var d: Vector3 = e.global_position - FORT_C
			if Vector2(d.x, d.z).length() < 12.0:
				left += 1
	return left


func _talk_tess() -> void:
	if fort_freed:
		if gallery.state != "":
			open_dialog("Skipper Tess", ["The gallery's set up! Hop in your boat and sail out into the bay."])
			return
		var intro := "Fancy some target practice? I've set floating targets all over the bay. You get %d seconds. Golden ones are worth 3!" % int(GalleryScript.LENGTH)
		if gallery_won:
			intro = "Back for more target practice? Your best is %d. I'll pay 2 doubloons a target." % gallery_best
		else:
			intro += " Score %d or more and I'll pay you 200 doubloons." % GalleryScript.GOAL
		open_dialog("Skipper Tess", ["Hold the spyglass to your eye with Z (or d-pad down). Great for spotting treasure glints and far-off isles!", intro],
			["Start the Cannon Gallery", "Gun work", "Maybe later"], func(choice):
				if choice == 0:
					gallery.arm()
				elif choice == 1:
					_tess_gun_work())
		return
	var left := _fort_pirates_left()
	if left > 0:
		open_dialog("Skipper Tess", ["Psst! Over here! The Redsails locked me up when they took my ship.",
			"Deal with the %d pirate%s still prowling the fort and I can slip the lock. Watch out: they parry plain sword swings. Block their slash with your shield, then strike!" % [left, "" if left == 1 else "s"]])
		return
	fort_freed = true
	play_sfx("pearl")
	hud.flash(Color(1, 1, 1, 0.6), 0.8)
	if is_instance_valid(tess_cage):
		var tw := tess_cage.create_tween()
		tw.tween_property(tess_cage, "position:y", tess_cage.position.y + 4.0, 1.0)
		tw.tween_callback(tess_cage.queue_free)
	save_game()
	open_dialog("Skipper Tess", ["You did it! The whole crew, sent packing! I'm free!",
		"I've nothing left but this, my trusty old spyglass. Take it, sailor.",
		"You got the SPYGLASS! Hold Z (or d-pad down) to look through it. It works on land and at sea."])


func _tess_gun_work() -> void:
	var picks: Array = []
	var opts: Array = []
	for g in weapons.ORDER:
		if weapons.owned.has(g) and not weapons.upgraded.has(g):
			var up: Dictionary = weapons.UPGRADES[g]
			picks.append(g)
			opts.append("%s: %s (%d)" % [g, up.name, up.price])
	if picks.is_empty():
		var msg := "Every gun you carry is already tuned up. Bring me something new and I'll see what I can do."
		if weapons.upgraded.size() < weapons.ORDER.size():
			msg = "That's all I can do for the guns you've got. Find more and come back."
		open_dialog("Skipper Tess", [msg])
		return
	opts.append("Never mind")
	open_dialog("Skipper Tess", ["I was a gunsmith before I was a skipper. One proper job per gun, and it'll never shoot the same again."], opts, func(choice):
		if choice >= picks.size():
			return
		var g: String = picks[choice]
		var up: Dictionary = weapons.UPGRADES[g]
		if glass < int(up.price):
			play_sfx("tick")
			open_dialog("Skipper Tess", ["The %s costs %d doubloons. Come back when your purse is heavier." % [up.name, up.price]])
			return
		glass -= int(up.price)
		weapons.upgraded.append(g)
		play_sfx("pearl")
		save_game()
		open_dialog("Skipper Tess", ["There. Your %s now has a %s: %s." % [g, up.name, up.desc]]))


func on_gallery_done(score: int) -> void:
	var msg := "Time's up! You hit %d points." % score
	if score > gallery_best:
		gallery_best = score
		msg += "  New best!"
	if not gallery_won and score >= GalleryScript.GOAL:
		gallery_won = true
		glass += 200
		msg += "\nSkipper Tess pays you 200 doubloons. Fine shooting!"
		play_sfx("pearl")
	elif gallery_won and score > 0:
		glass += score * 2
		msg += "\n+%d doubloons." % (score * 2)
		play_sfx("heart")
	elif score < GalleryScript.GOAL:
		msg += "\nYou need %d to win Tess's prize. Talk to her to try again." % GalleryScript.GOAL
		play_sfx("tick")
	hud.show_message(msg, 5.0)
	save_game()


func on_kraken_beaten(pos: Vector3) -> void:
	many_beaten = true
	glass += 350
	play_sfx("pearl")
	hud.flash(Color(0.7, 0.8, 1.0, 0.6), 0.8)
	for i in 12:
		spawn_pickup("glass", 20 if i % 3 == 0 else 5, pos + Vector3(randf_range(-8, 8), 0.5, randf_range(-8, 8)), false, true)
	save_game()
	get_tree().create_timer(5.0).timeout.connect(func():
		open_dialog("", ["The water goes flat, and then it goes light. You hadn't noticed how dark it was.",
			"Something long is wound round your anchor. You keep it: it's stronger than any rope you've ever owned.",
			"Your harpoon line is now a length of OLD MANY'S ARM. It reels half as fast again and takes three times the strain. (+350 doubloons)"]))


func on_tidecoil_slain(pos: Vector3) -> void:
	tide_slain = true
	glass += 200
	play_sfx("pearl")
	shake_camera(0.7)
	hud.flash(Color(0.7, 0.9, 1.0, 0.6), 0.8)
	for i in 8:
		spawn_pickup("glass", 5, pos + Vector3(randf_range(-5, 5), 0.5, randf_range(-5, 5)), false, true)
	save_game()
	var tw := create_tween()
	tw.tween_interval(2.0)
	tw.tween_callback(func():
		open_dialog("", ["The Tidecoil sinks into the deep. The Coilwater falls calm.",
			"Among the wreckage you find a second cannon barrel, polished smooth by the serpent's scales.",
			"Your boat now has a TWIN CANNON! It fires two shots at once and reloads faster. (+200 doubloons)"]))


func on_phantom_sunk(pos: Vector3) -> void:
	play_sfx("pearl")
	shake_camera(0.6)
	hud.flash(Color(0.7, 1.0, 0.85, 0.5), 0.6)
	for i in 6:
		spawn_pickup("glass", 5, pos + Vector3(randf_range(-4, 4), 0.5, randf_range(-4, 4)), false, true)
	spawn_pickup("plank", 3, pos + Vector3(randf_range(-4, 4), 0.5, randf_range(-4, 4)), false, true)
	if not phantom_sunk:
		phantom_sunk = true
		glass += 150
		hud.show_message("The Phantom Ship sinks beneath the waves!\n+150 doubloons from its haunted hold!", 4.5)
	else:
		hud.show_message("The Phantom Ship sinks... until next night.", 3.5)
	save_game()


func spawn_divebird(home_pos: Vector3, home_r: float, ground := 1.85) -> Node3D:
	var b := DivebirdScript.new()
	b.main = self
	b.home = home_pos
	b.home_radius = home_r
	b.ground_y = ground
	b.circle_r = rng.randf_range(5.0, 8.0)
	add_child.call_deferred(b)
	_record_spawn(spawn_divebird.bind(home_pos, home_r, ground), b, home_pos)
	return b


func spawn_shellback(pos: Vector3, home_pos: Vector3, home_r: float) -> Node3D:
	var b := ShellbackScript.new()
	b.main = self
	b.home = home_pos
	b.home_radius = home_r
	add_child.call_deferred(b)
	b.position = pos
	_record_spawn(spawn_shellback.bind(pos, home_pos, home_r), b, pos)
	return b


func spawn_stray(kind: String, pos: Vector3, home_pos: Vector3, home_r: float, sort := "") -> Node3D:
	var b: CharacterBody3D = STRAY_SCRIPTS[kind].new()
	b.main = self
	b.home = home_pos
	b.home_radius = home_r
	if kind == "maw" and sort != "":
		b.ground = sort
	elif kind == "hush":
		b.cold = sort == "cold"
	b.position = pos
	add_child.call_deferred(b)
	_record_spawn(spawn_stray.bind(kind, pos, home_pos, home_r, sort), b, pos)
	return b


const SHIFTS := {"Gull Rock": 2, "Ruin Isle": 2, "Hookspire": 2, "Wreckers' Reach": 3, "The Mainland": 3, "Lenswick": 2}


func _place_the_late_shift() -> void:
	## Along the beaches, where they come up. Somewhere flat, and dry, and not on top of anybody.
	var g := RandomNumberGenerator.new()
	g.seed = 77
	for isl in islands:
		if not SHIFTS.has(isl.name) or not isl.has("land") or isl.land.is_empty():
			continue
		var rings: Array = Land.coasts(isl.land)
		var put: Array = []
		for go in 160:
			if put.size() >= SHIFTS[isl.name] or rings.is_empty():
				break
			var ring: PackedVector2Array = rings[g.randi() % rings.size()]
			var e: Vector2 = ring[g.randi() % ring.size()]
			var q := e - e.normalized() * 3.0
			var y := Land.y_at(isl.land, q.x, q.y)
			if y < 0.45 or y > 1.9 or absf(Land.y_at(isl.land, q.x + 1.5, q.y) - Land.y_at(isl.land, q.x - 1.5, q.y)) > 0.9 or put.any(func(o): return o.distance_to(q) < 5.0):
				continue
			var at: Vector3 = isl.pos + Vector3(q.x, y, q.y)
			if interactables.any(func(it): return it.pos.distance_to(at) < 5.0):
				continue
			put.append(q)
			spawn_stray("late", at + Vector3.UP * 0.3, at, 11.0)


func _place_strays() -> void:
	_place_the_late_shift()
	for q in STRAYS:
		if q[5] != "" and bool(get(q[5].substr(1))):
			continue
		for isl in islands:
			if isl.name == q[1]:
				var at: Vector3 = isl.pos + q[2]
				var floor_: float = maxf(Land.ground(isl, at), 1.85)
				at.y = floor_ + 1.15
				spawn_stray(q[0], at, Vector3(at.x, floor_, at.z), q[3], q[4])


func _record_spawn(again: Callable, node: Node3D, pos: Vector3) -> void:
	if recording_spawns:
		spawn_records.append({"again": again, "node": node, "pos": pos, "dead_t": 0.0})


func _update_respawns(delta: float) -> void:
	respawn_tick -= delta
	if respawn_tick > 0.0:
		return
	respawn_tick = 2.0
	for r in spawn_records:
		var n = r.node
		var gone: bool = not is_instance_valid(n) or ("dead" in n and n.dead)
		if not gone:
			r.dead_t = 0.0
			continue
		r.dead_t += 2.0
		if r.dead_t >= RESPAWN_TIME and player.global_position.distance_to(r.pos) > 60.0:
			r.node = r.again.call()
			r.dead_t = 0.0


func enemy_drop(pos: Vector3, size: float) -> void:
	renown.count("foes")
	if has_bombs and bombs < bomb_cap() and rng.randf() < (0.3 if renown.has("pockets") else 0.15):
		spawn_pickup("bomb", 3, pos, true)
		return
	if size >= 2.0:
		for i in 3:
			spawn_pickup("glass", 20, pos, true)
		spawn_pickup("heart", 1, pos, true)
		return
	if player.health < player.max_health and rng.randf() < 0.35:
		spawn_pickup("heart", 1, pos, true)
	else:
		spawn_pickup("glass", 5 if rng.randf() < 0.3 else 1, pos, true)
		if size > 1.2:
			spawn_pickup("glass", 5, pos, true)


func spawn_burst(pos: Vector3, color: Color, count: int, size: float) -> void:
	FX.burst(self, pos, color, count, size)


# ---------------------------------------------------------------- game rules

func collect(p: Node) -> void:
	match p.kind:
		"glass":
			glass += int(ceil(p.value * (2 if moon_charm else 1) * (1.25 if renown.has("comber") else 1.0) * galley.gives("luck")))
			play_sfx("chime")
		"bomb":
			bombs = mini(bombs + p.value, bomb_cap())
			play_sfx("chime")
		"heart":
			player.heal(2)
			play_sfx("heart")
		"plank":
			planks = mini(planks + p.value, plank_cap())
			play_sfx("chime")
			hud.show_message("+%d plank%s  (%d)" % [p.value, "" if p.value == 1 else "s", planks], 1.5)
		"bottle":
			bottles.append(p.pearl_id)
			play_sfx("pearl")
			if bottles.size() >= BOTTLES_TOTAL:
				hud.show_message("All 5 bottled letters found!\nBring them to Pell on Home Isle.", 4.0)
			else:
				hud.show_message("A message in a bottle!  (%d / %d)\nPell the Trader might want this." % [bottles.size(), BOTTLES_TOTAL], 3.5)
			save_game()
		"page":
			daybook.found(int(p.pearl_id))
		"feather":
			feathers.append(p.pearl_id)
			play_sfx("chime")
			spawn_burst(p.global_position, Color(0.85, 0.95, 1.0), 16, 0.12)
			var hint := "" if feathers_known else "\nOld Wren on Breezy Isle collects these."
			hud.show_message("Sky Feather!  (%d / %d)%s" % [feathers.size(), FEATHER_SPOTS.size(), hint], 3.0)
			save_game()
		"pearl":
			pearls += 1
			collected_pearls.append(p.pearl_id)
			play_sfx("pearl")
			hud.flash(Color(1, 1, 1, 0.7), 1.0)
			spawn_burst(p.global_position, Color(0.8, 0.93, 1.0), 40, 0.18)
			if pearls >= PEARLS_TOTAL:
				shake_camera(0.6)
				if not might.storm_open():
					hud.show_message("All three Lodestones are yours!\nBut a storm stands in the NORTH like a wall. The great foes are feeding it. Break %d of them and it breaks too." % might.STORM_NEEDS, 8.0)
			elif pearls == 1 and not has_conch:
				hud.show_message("You found a Lodestone!  (1 / %d)\nCaptain Brine has something for you back on Home Isle." % PEARLS_TOTAL, 5.0)
			else:
				hud.show_message("You found a Lodestone!  (%d / %d)" % [pearls, PEARLS_TOTAL], 4.0)
			scenes.stone(pearls)
			save_game()


func on_player_hurt(from_dir := Vector3.ZERO) -> void:
	hurt_by = Advice.who_hit(player, from_dir)
	hud.flash(Color(1, 0.1, 0.1, 0.15), 0.3)
	hitmarks.hurt(from_dir)
	play_sfx("hurt")
	shake_camera(0.35)
	_hitstop(0.08)


func player_died() -> void:
	if died_timer >= 0.0:
		return
	if galley.revive() or stair.revive() or crew.revive():
		return
	if tonics > 0 and player.global_position.y > -20.0:
		tonics -= 1
		player.health = player.max_health
		player.invuln = 2.0
		play_sfx("heart")
		hud.flash(Color(1.0, 0.75, 0.85, 0.8), 0.8)
		spawn_burst(player.global_position + Vector3.UP, Color(1.0, 0.6, 0.75), 30, 0.2)
		hud.show_message("Your Revive Tonic kicks in! Health restored.%s" % ("" if tonics > 0 else "\nBuy another from Pell."), 3.0)
		save_game()
		return
	died_timer = 2.2
	player.controls_enabled = false
	set_lock(null)
	hud.show_message("You were knocked out...", 2.0)
	hud.blackout(1.2, 0.8)


func _shore_to_wake_on() -> Dictionary:
	## Where to come round after a knock-out: the last beach you stepped off at, if it's anywhere near.
	if last_shore.is_empty() or player.in_boat or player.global_position.y < -20.0 and not in_cave:
		return {}
	var away := Vector2(player.global_position.x - last_shore.isle.x, player.global_position.z - last_shore.isle.z).length()
	if away > last_shore.r + 90.0 and not in_cave:
		return {}
	return last_shore.merged({"dry": in_cave})


func _wake_ashore(shore: Dictionary) -> void:
	## Follows _respawn(), which has already healed the player and moored the boat at home.
	if shore.is_empty():
		hud.flash(Color(0, 0, 0, 1), 0.9)
		return
	var inland: Vector3 = shore.isle - shore.player
	inland.y = 0.0
	player.global_position = shore.player
	player.facing = inland.normalized() if inland.length() > 0.5 else Vector3.FORWARD
	player.invuln = 2.5
	boat.global_position = shore.boat
	boat.heading = shore.heading
	boat.speed = 0.0
	boat.anchored = true
	cam_rig.yaw = atan2(-player.facing.x, -player.facing.z)
	cam_rig.pitch = -0.35
	cam_rig.snap()
	hud.flash(Color(0, 0, 0, 1), 0.9)
	hud.show_message("You %s by your boat on %s, %s.\n%s" % ["come round" if shore.dry else "wash up", shore.name, "sore but whole" if shore.dry else "soggy but whole", Advice.about(hurt_by) if might.met <= might.ready_for() else "That was danger %d, and you're fitted out for %d. Ma Clinker could do something about that." % [might.met, might.ready_for()]], 6.5)


func _remember_shore(landing: Vector3) -> void:
	for isl in islands:
		if isl.name == "" or Vector2(landing.x - isl.pos.x, landing.z - isl.pos.z).length() > Land.reach(isl, landing) + isl.r * 0.4:
			continue
		last_shore = {}
		if isl.name != "Home Isle":
			last_shore = {"name": isl.name, "isle": Vector3(isl.pos.x, 0, isl.pos.z), "player": landing, "boat": boat.global_position, "heading": boat.heading, "r": isl.r}
		return


func _respawn() -> void:
	if gallery and gallery.state != "":
		gallery.cancel("")
	if race_state != "":
		_clear_race()
	if player.in_boat:
		_leave_boat()
	harpoon.stow()
	in_cave = false
	if grapple:
		grapple.cancel()
	_clear_race()
	var had_passenger: bool = castaways.active()
	castaways.lose()
	player.respawn(HOME_SPAWN)
	boat.clear_damage()
	if wake_shore.is_empty():
		last_shore = {}
	if cargo.active() and wake_shore.is_empty():
		cargo_rolls += 1
		cargo.cancel()
	boat.global_position = BOAT_DOCK
	boat.heading = -PI / 2.0
	boat.speed = 0.0
	player.controls_enabled = state != "dialog"
	cam_rig.yaw = 0.0
	cam_rig.snap()
	hud.flash(Color(1, 1, 1, 1), 1.0)
	hud.show_message("Back on Home Isle. Health restored!" + ("\nYour passenger found another ride." if had_passenger else ""), 3.0)


func _board_boat() -> void:
	player.in_boat = true
	player.velocity = Vector3.ZERO
	boat.occupied = true
	player.reparent(boat.visual, false)
	player.position = Vector3(0, 0.62 + 0.28, 2.02)
	player.rotation = Vector3.ZERO
	player.take_helm()
	cam_rig.target = boat
	cam_rig.distance = 17.0
	cam_rig.height = 3.2
	cam_rig.auto_follow_heading = true
	play_sfx("pop")


func _leave_boat() -> void:
	var out: Vector3 = boat.global_position + boat.forward() * 4.6 + Vector3.UP * 1.5
	# Step onto a deck, quay or beach if there is one on any side, bow first.
	var fwd: Vector3 = boat.forward()
	var starboard := Vector3(-fwd.z, 0, fwd.x)
	for way in [fwd * 4.6, fwd * 5.6, starboard * 3.0, -starboard * 3.0, starboard * 4.0, -starboard * 4.0, -fwd * 4.4]:
		var top: Vector3 = boat.global_position + way
		var probe := PhysicsRayQueryParameters3D.create(Vector3(top.x, 3.4, top.z), Vector3(top.x, 0.45, top.z), 1)
		var ledge := get_world_3d().direct_space_state.intersect_ray(probe)
		if not ledge.is_empty() and ledge.normal.y > 0.7:
			out = Vector3(top.x, maxf(ledge.position.y + 0.25, boat.global_position.y + 1.5 if way == fwd * 4.6 else 0.0), top.z)
			break
	if harpoon.busy():
		harpoon.let_go()
	_remember_shore(out)
	player.reparent(self, false)
	player.global_position = out
	player.rotation = Vector3.ZERO
	player.in_boat = false
	player.facing = boat.forward()
	player.velocity = Vector3.ZERO
	boat.occupied = false
	boat.anchored = true
	cam_rig.target = player
	cam_rig.distance = 9.0
	cam_rig.height = 1.6
	cam_rig.auto_follow_heading = false
	gun_buf = 0.0


func set_wind(angle: float, secs: float) -> void:
	## Somebody has told the wind which way to blow. It goes round the short way and stays.
	wind_target = wind_angle + wrapf(angle - wind_angle, -PI, PI)
	wind_timer = secs
	wind_told = true


func _update_wind(delta: float) -> void:
	if not lesson.holds_wind():
		wind_timer -= delta
	if wind_timer <= 0.0:
		wind_timer = rng.randf_range(70.0, 130.0)
		wind_target = wind_angle + rng.randf_range(0.5, 1.3) * (1.0 if rng.randf() < 0.5 else -1.0)
	wind_angle = move_toward(wind_angle, wind_target, (0.16 if wind_told else 0.03) * delta)
	if wind_angle == wind_target:
		wind_told = false
	wind_dir = Vector3(sin(wind_angle), 0, cos(wind_angle))
	wind_strength = 0.85 + 0.15 * sin(time * 0.11) * sin(time * 0.037 + 1.3)
	# Turn the sea's wind pattern about the camera rather than the middle of the map,
	# so it doesn't sweep sideways underfoot.
	var w := Vector2(wind_dir.x, wind_dir.z)
	if w != wind_was:
		var eye := Vector2(cam_rig.global_position.x, cam_rig.global_position.z)
		wind_off += Vector2(eye.dot(wind_was) - eye.dot(w), eye.dot(w.orthogonal()) - eye.dot(wind_was.orthogonal()))
		wind_was = w
	ocean_mat.set_shader_parameter("wind", Vector4(w.x, w.y, wind_off.x, wind_off.y))
	sky_drift -= w * delta * 0.0045


func _process(delta: float) -> void:
	time += delta
	_update_weather(delta)
	_update_atmosphere(delta)
	nap_t -= delta
	if nap_t <= 0.0:
		nap_t = 0.25
		update_sleepers()
	_update_music(delta)
	_update_lock()
	cam_rig.zooming = fort_freed and state == "play" and not hud.dialog_panel.visible and not hud.map_open \
		and player.health > 0 and Input.is_action_pressed("spyglass")
	if player.in_boat:
		player.visual.visible = cam_rig.zoom <= 0.2
	if (cam_rig.zoom > 0.3) != vr_zoomed:
		vr_zoomed = cam_rig.zoom > 0.3
		var k := 4.0 if vr_zoomed else 1.0
		for n in get_tree().get_nodes_in_group("vr"):
			n.visibility_range_end = n.get_meta("vr") * k
	if state == "play":
		_update_raid(delta)
		_update_respawns(delta)
		_update_visited(delta)
	var fade_at: Vector3 = player.global_position
	if player.in_boat or state == "title" or cam_rig.cam == null:
		fade_at = cam_rig.global_position
	RenderingServer.global_shader_parameter_set("player_pos", fade_at)
	if state == "play":
		_update_race(delta)
		_update_sloops(delta)
		_update_wanted()
		_update_ram(delta)
		if boom_fire > 0.0:
			boom_fire = maxf(boom_fire - delta, 0.0)
	RenderingServer.global_shader_parameter_set("sea_time", time)
	if is_instance_valid(squall):
		squall_vec = Vector4(squall.global_position.x, squall.global_position.z, squall.radius, squall.strength)
	else:
		squall_vec.w = 0.0
	if squall_vec.w > 0.0 or squall_sent:
		squall_sent = squall_vec.w > 0.0
		ocean_mat.set_shader_parameter("squall", squall_vec)
		for fm in foam_mats:
			fm.set_shader_parameter("squall", squall_vec)
	var focus: Vector3 = cam_rig.global_position
	ocean.global_position = Vector3(snappedf(focus.x, SEA_SNAP), 0, snappedf(focus.z, SEA_SNAP))
	wind_fx.global_position = focus - wind_dir * 12.0 + Vector3.UP * 2.0
	wind_cooldown = maxf(wind_cooldown - delta, 0.0)
	_update_wind(delta)
	cam_rig.aiming = player.aiming and not player.in_boat
	if player.in_boat:
		boat.aim_cannon(cam_rig.yaw)
	cannon_cooldown = maxf(cannon_cooldown - delta, 0.0)
	gun_buf = maxf(gun_buf - delta, 0.0)
	broadside_cool = maxf(broadside_cool - delta, 0.0)
	cam_rig.indoors = in_cave
	for room in [dungeon, vault, hold, underforge, mine]:
		if room.visible != in_cave:
			room.visible = in_cave
	for hub in windmill_blades:
		hub.rotation.z += delta * (0.6 + 1.6 * absf(wind_dir.dot(Vector3(0, 0, -1))))

	for i in clouds.size():
		var c := clouds[i]
		c.position += wind_dir * 3.0 * delta
		# Bad weather brings the ceiling down.
		c.position.y = cloud_heights[i] - 14.0 * overcast
		c.scale = Vector3.ONE * (1.0 + 0.6 * overcast)
		var off := c.position - Vector3(focus.x, c.position.y, focus.z)
		if off.length() > 450.0:
			c.position -= off * 1.9
	for b in birds:
		var ang: float = b.phase + time * b.speed
		var n: Node3D = b.node
		n.position = b.center + Vector3(cos(ang) * b.r, b.h + sin(time * 0.7 + b.phase) * 1.5, sin(ang) * b.r)
		var tangent := Vector3(-sin(ang), 0, cos(ang)) * signf(b.speed)
		n.look_at(n.position + tangent, Vector3.UP)
		n.rotate_object_local(Vector3.FORWARD, 0.3 * signf(b.speed))
		# A few beats, then a long glide.
		var beat := smoothstep(-0.2, 0.4, sin(time * 0.5 + b.phase * 3.0))
		DivebirdScript.pose_bird(b.rig, lerpf(0.14, sin(time * 8.0 + b.phase) * 0.6, beat), 0.0, 0.0, 0.0, time + b.phase)

	if died_timer >= 0.0:
		died_timer -= delta
		if died_timer < 0.0:
			wake_shore = _shore_to_wake_on()
			_respawn()
			_wake_ashore(wake_shore)
			wake_shore = {}
	_update_hull(delta)

	if state == "dialog" and hud.dialog_open:
		var adv := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept")
		var mv := 0
		if Input.is_action_just_pressed("move_back"):
			mv = 1
		elif Input.is_action_just_pressed("move_forward"):
			mv = -1
		if adv and not hud.choice_ready(true):
			adv = false
		if adv or mv != 0:
			hud.dialog_input(adv, mv)
	if storm_clouds.size() > 0:
		lightning_timer -= delta
		var near := player.global_position.distance_to(STORM_CENTER) < 140.0
		if lightning_timer <= 0.0:
			lightning_timer = rng.randf_range(3.0, 7.0)
			if near:
				hud.flash(Color(0.85, 0.9, 1.0, 0.45), 0.25)
				play_sfx("thunder")
	if state == "play" or state == "fish":
		playtime += delta
		autosave_timer -= delta
		if autosave_timer <= 0.0:
			autosave_timer = 30.0
			save_game()
	_update_phantom()
	if state == "play" and Input.is_action_just_pressed("map") and in_cave:
		hud.show_message("No sea chart down here!" if indoors.inside == "" else "The chart's on the boat. It's rude to read in company.", 1.5)
	elif state == "play" and Input.is_action_just_pressed("map"):
		hud.map_open = not hud.map_open
		play_sfx("tick")
	if state != "play":
		hud.map_open = false
	if state == "play" and died_timer < 0.0:
		_update_interaction()
		if player.in_boat:
			cam_rig.follow_heading = boat.heading
	elif state != "dialog" and state != "fish":
		hud.set_prompt("")


func _update_interaction() -> void:
	var prompt := ""
	if Engine.get_process_frames() == dialog_closed_frame:
		return
	if player.in_boat:
		prompt = lesson.prompt()
		if Input.is_action_just_pressed("attack"):
			gun_buf = 0.2
		if (chain_shot > 0 or fire_shot > 0) and lesson.line == "":
			prompt += "      B  Shot"
		if Input.is_action_just_pressed("ammo"):
			cycle_ammo()
		if has_harpoon:
			if Input.is_action_just_pressed("harpoon") and not harpoon.busy():
				harpoon.fire()
		if has_broadside:
			if Input.is_action_just_pressed("boomerang") and broadside_cool <= 0.0:
				_fire_broadside()
		if has_conch:
			prompt += "      T  Tide Conch" if lesson.line == "" else ""
			if Input.is_action_just_pressed("warp"):
				if cargo.active():
					hud.show_message("The conch's tide won't carry a loaded hold. Sail the cargo there yourself!", 2.5)
				elif castaways.active():
					hud.show_message("Your passenger won't trust the conch. Sail them there yourself!", 2.5)
				else:
					_open_conch()
					return
		if _shore_ahead():
			prompt = "R  Drop anchor"
		var spot = null
		for sv in get_tree().get_nodes_in_group("salvage"):
			var dd: Vector3 = sv.global_position - boat.global_position
			if Vector2(dd.x, dd.z).length() < 5.5:
				spot = sv
		if spot != null:
			prompt = "E  Haul up sunken treasure!"
		var ship = null
		for ms in get_tree().get_nodes_in_group("merchants"):
			var md: Vector3 = ms.global_position - boat.global_position
			if Vector2(md.x, md.z).length() < 11.0 and ms.can_hail():
				ship = ms
		if ship != null:
			prompt = "E  Hail the merchant"
		var tibbs: bool = ship == null and regatta.can_hail()
		if tibbs:
			prompt = "E  Hail the committee boat"
		var knell: bool = ship == null and not tibbs and bell.can_ring()
		if knell:
			prompt = "E  Ring the bell"
		var dive: int = reef.near_buoy() if ship == null and not tibbs and not knell else -1
		if dive > 0:
			prompt = "E  Bucket on, and down"
		var maw = null
		if is_instance_valid(flagship) and flagship.can_board():
			var fd: Vector3 = flagship.global_position - boat.global_position
			if Vector2(fd.x, fd.z).length() < 16.0:
				maw = flagship
				prompt = "E  Board the Crimson Maw"
		var prey: Node3D = boardable()
		if prey != null and maw == null:
			maw = prey
			prompt = "E  Grapple alongside and board"
		if shanty.on or (shanty.can_sing() and prompt.begins_with("E  Leave boat")):
			prompt += "      Space  %s" % ("HAUL on the beat" if shanty.on else "Sing")
		if Input.is_action_just_pressed("jump") and shanty.can_sing():
			shanty.press()
		if Input.is_action_just_pressed("interact") and maw != null:
			maw.board()
		elif Input.is_action_just_pressed("interact") and ship != null:
			ship.hail()
		elif Input.is_action_just_pressed("interact") and tibbs:
			boat.speed = 0.0
			regatta.hail()
		elif Input.is_action_just_pressed("interact") and knell:
			boat.speed = 0.0
			bell.ring()
		elif Input.is_action_just_pressed("interact") and dive > 0:
			boat.speed = 0.0
			reef.go_down(dive)
		elif Input.is_action_just_pressed("interact") and spot != null:
			boat.speed = 0.0
			spot.haul()
		elif Input.is_action_just_pressed("interact"):
			_leave_boat()
		elif gun_buf > 0.0 and cannon_cooldown <= 0.0:
			_try_cannon()
		elif Input.is_action_just_pressed("anchor"):
			boat.toggle_anchor()
	elif theatre.on:
		prompt = ""
	elif player.cart != null:
		prompt = player.cart.prompt()
		if Input.is_action_just_pressed("warp") and not galley.bag.is_empty():
			galley.eat_something()
		elif Input.is_action_just_pressed("bomb") and has_bombs and bombs > 0 and player.cart == balloon and not balloon.landed and get_tree().get_nodes_in_group("bombs").size() < 3:
			bombs -= 1
			balloon.bombs_away()
	else:
		var best = null
		var best_d := 999.0
		for it in interactables:
			if it.has("valid") and not it.valid.call():
				continue
			var d: float = player.global_position.distance_to(it.pos)
			if d < it.r and d < best_d:
				best = it
				best_d = d
		if Input.is_action_just_pressed("grapple") and has_grapple and grapple != null:
			if not grapple.fire() and not grapple.busy():
				hud.show_message("No brass ring in sight to hook onto.", 1.5)
		if grapple != null and grapple.target != null and best == null:
			prompt = "X  Grapple"
		if Input.is_action_just_pressed("swap_arm") and player.attack_timer <= 0.0:
			might.next_arm()
		if Input.is_action_just_pressed("warp") and not player.swimming and not player.diving and not galley.bag.is_empty():
			galley.eat_something()
			return
		if Input.is_action_just_pressed("boomerang") and has_boomerang and boomerang_node == null and not player.swimming and player.input_lock <= 0.0:
			_throw_boomerang()
		if Input.is_action_just_pressed("lock"):
			if lock_target != null:
				set_lock(null)
			else:
				set_lock(_find_lock_target())
		if Input.is_action_just_pressed("bomb") and has_bombs and player.diving:
			(reef if reef.inside else quiet).wet_powder()
		elif Input.is_action_just_pressed("bomb") and has_bombs and not player.swimming and player.input_lock <= 0.0:
			if indoors.inside != "":
				hud.show_message("Not in the house.", 1.6)
			elif bombs <= 0:
				hud.show_message("Out of bombs! Pell sells more, and foes sometimes drop them.", 2.5)
			elif get_tree().get_nodes_in_group("bombs").size() < 3:
				_throw_bomb()
		var hooked: bool = grapple != null and grapple.busy()
		if counter_target() != null:
			prompt = "Click / J  Counter!"
		elif best != null:
			prompt = best.prompt
			if Input.is_action_just_pressed("interact") and not hooked:
				best.action.call()
		elif player.global_position.distance_to(boat.global_position) < 5.0:
			prompt = "E  Board boat"
			if Input.is_action_just_pressed("interact") and not hooked:
				_board_boat()
	hud.set_prompt(prompt)


func _shore_ahead() -> bool:
	## True while running at a beach fast enough that only the anchor will stop you short of it.
	if boat.anchored or boat.speed < 7.0 or race_state == "running":
		return false
	var room: float = boat.speed * boat.speed / 14.0 + boat.speed * 0.6 + 2.0
	var f: Vector3 = boat.forward()
	for isl in islands:
		var to := Vector3(isl.pos.x - boat.global_position.x, 0, isl.pos.z - boat.global_position.z)
		var shore: float = Land.reach(isl, boat.global_position) + isl.r * 0.2
		var ahead := to.dot(f)
		if to.length() < shore + room and ahead > 0.0 and absf(to.cross(f).y) < shore:
			return true
	return false


func counter_target() -> Node3D:
	if player.in_boat or player.swimming or state != "play":
		return null
	var best: Node3D = null
	var best_d := 999.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.has_method("counter_window") or not e.counter_window():
			continue
		var d: Vector3 = e.global_position - player.global_position
		if absf(d.y) > 2.0:
			continue
		d.y = 0.0
		var sz: float = float(e.get("size")) if e.get("size") != null else 1.0
		if d.length() < 3.6 + sz * 0.6 and d.length() < best_d:
			best = e
			best_d = d.length()
	return best


func _find_lock_target() -> Node3D:
	var fwd := Vector3(-sin(cam_rig.yaw), 0, -cos(cam_rig.yaw))
	var best: Node3D = null
	var best_score := -INF
	for e in get_tree().get_nodes_in_group("enemies"):
		if "dead" in e and e.dead:
			continue
		var d: Vector3 = e.global_position - player.global_position
		var dist := Vector2(d.x, d.z).length()
		if dist > 16.0 or absf(d.y) > 10.0:
			continue
		var facing_score := fwd.dot(Vector3(d.x, 0, d.z).normalized()) if dist > 0.1 else 1.0
		var score := facing_score * 2.0 - dist / 16.0
		if score > best_score:
			best_score = score
			best = e
	if best == null:
		play_sfx("tick")
	return best


func set_lock(t: Node3D) -> void:
	lock_target = t
	cam_rig.lock_target = t
	if t != null:
		play_sfx("tick")


func _update_lock() -> void:
	if lock_target == null:
		return
	var ok: bool = is_instance_valid(lock_target) and not ("dead" in lock_target and lock_target.dead) \
		and lock_target.is_inside_tree() and state == "play" and not player.in_boat and player.health > 0
	if ok:
		var d: Vector3 = lock_target.global_position - player.global_position
		ok = Vector2(d.x, d.z).length() < 24.0
	if not ok:
		set_lock(null)


func plank_cap() -> int:
	return PLANK_CAP + (10 if homestead.has("store") else 0)


func bomb_cap() -> int:
	return (20 if big_bag else 10) + (5 if renown.has("pockets") else 0) + (5 if homestead.has("store") else 0)


func _throw_bomb() -> void:
	bombs -= 1
	var fwd := Vector3(-sin(cam_rig.yaw), 0, -cos(cam_rig.yaw))
	player.facing = fwd
	var b := BombScript.new()
	b.main = self
	b.add_to_group("bombs")
	add_child(b)
	b.global_position = player.global_position + Vector3.UP * 1.4 + fwd * 0.7
	var flat := Vector3(player.velocity.x, 0, player.velocity.z) * 0.4
	b.velocity = fwd * 7.0 + Vector3.UP * 5.0 + flat
	play_sfx("whirr")


func on_hawk_defeated() -> void:
	sky_cleared = true
	glass += 200
	sky.on_hawk_defeated()
	play_sfx("pearl")
	hud.flash(Color(1, 1, 1, 0.7), 1.0)
	hud.show_message("The Thunderhawk is defeated!\n+200 doubloons. A treasure chest appears at the shrine.", 5.0)
	save_game()


func on_rock_blasted(r: Node) -> void:
	rocks_broken.append(r.rock_id)
	for spot in ROCK_SPOTS:
		if spot.id == r.rock_id:
			_chest(spot.pos, "rock_" + spot.id, spot.contents, spot.amount)
	hud.show_message("The boulder shatters! Something was hidden underneath.", 3.0)
	save_game()


func _throw_boomerang() -> void:
	var fwd := Vector3(-sin(cam_rig.yaw), 0, -cos(cam_rig.yaw))
	var from := player.global_position + Vector3.UP * 1.1
	var aim := from + fwd * 15.0
	var best_score := 0.0
	var best_node: Node3D = null
	var best_off := 0.0
	var cands: Array = get_tree().get_nodes_in_group("hittable") + get_tree().get_nodes_in_group("pickups")
	for n in cands:
		var off: float = float(n.get_meta("hit_offset", 0.6 * n.size)) if n.has_method("hit") else 0.3
		var pos: Vector3 = n.global_position + Vector3.UP * off
		var d := pos - from
		var flat := Vector3(d.x, 0, d.z)
		var dist := flat.length()
		if dist < 1.5 or dist > BoomerangScript.RANGE or d.length() > BoomerangScript.RANGE + 2.0:
			continue
		var dot := fwd.dot(flat / dist)
		if dot < 0.88:
			continue
		var bonus := 0.0
		if n is TargetScript or n.is_in_group("enemies"):
			bonus = 0.6
		elif not n.has_method("hit"):
			bonus = 0.3
		var score := (dot - 0.88) / 0.12 * 2.0 - dist / BoomerangScript.RANGE * 0.5 + bonus
		if score > best_score:
			best_score = score
			aim = pos
			best_node = n
			best_off = off
	player.facing = Vector3(aim.x - from.x, 0, aim.z - from.z).normalized()
	boomerang_node = BoomerangScript.new()
	boomerang_node.main = self
	add_child(boomerang_node)
	boomerang_node.launch(from, aim, best_node, best_off)


func boomerang_returned() -> void:
	boomerang_node = null


func add_interactable(pos: Vector3, r: float, prompt: String, action: Callable, valid := Callable()) -> void:
	var it := {"pos": pos, "r": r, "prompt": prompt, "action": action}
	if valid.is_valid():
		it["valid"] = valid
	interactables.append(it)


func open_dialog(speaker: String, pages: Array, options: Array = [], callback := Callable()) -> void:
	state = "dialog"
	player.controls_enabled = false
	player.clear_buffers()
	player.velocity.x = 0.0
	player.velocity.z = 0.0
	hud.set_prompt("")
	hud.open_dialog(speaker, pages, options, func(choice):
		state = "play"
		player.controls_enabled = true
		player.input_lock = 0.2
		dialog_closed_frame = Engine.get_process_frames()
		if callback.is_valid():
			callback.call(choice))


func _barrels(body: StaticBody3D, positions: Array) -> void:
	for pos in positions:
		var b := BarrelScript.new()
		b.main = self
		b.position = body.to_global(pos)
		add_child(b)


func _build_reach() -> void:
	# Wreckers' Reach: a salvage camp built around a beached hulk, far to the north, east of Storm Isle.
	var c := REACH_POS
	var isl := _island(c, 16.0, false, "Wreckers' Reach")
	var timber := Color(0.38, 0.28, 0.2)
	var old_wood := Color(0.46, 0.4, 0.33)
	# The hulk: a keel and ribs arching out of the sand.
	var hulk := Node3D.new()
	hulk.position = Vector3(-2.0, 1.85, -1.0)
	hulk.rotation.y = 0.5
	isl.add_child(hulk)
	hulk.set_meta("fixed", true)
	var bones := {0: Color(0.58, 0.47, 0.35), 3: Color(0.55, 0.42, 0.29), 4: timber, 11: Color(0.30, 0.27, 0.26), 12: Color(0.86, 0.80, 0.68)}
	Beasts._scenery(hulk, "wreck", DressScript.BASE, "storm_wreck", Vector3(0, -0.6, 0), 0.0, 2.6, bones)
	for q in [["wreck_mast", Vector3(-3.4, 0.25, 2.6), 0.7, 1.5], ["wreck_plank", Vector3(2.6, 0.08, 2.4), 1.9, 1.2], ["wreck_plank", Vector3(-2.4, 0.08, -3.2), 0.4, 1.35], ["wreck_plank", Vector3(1.2, 0.08, 5.0), 2.6, 1.0]]:
		Beasts._scenery(hulk, "wreck", DressScript.BASE, q[0], q[1], q[2], q[3], bones)
	# The hull is solid; you can clamber among the bare ribs at the open end.
	for q in [[Vector3(0.4, 1.7, -2.0), Vector3(2.9, 3.6, 4.6)], [Vector3(0.2, 0.7, 1.3), Vector3(2.4, 1.6, 2.4)]]:
		_collider(isl, hulk.transform * (q[0] as Vector3), _box_shape(q[1]), Vector3(0, rad_to_deg(0.5), 0))
	# Stilt shacks at the shore.
	for sh in [[Vector3(9.5, 0, -6.5), -40.0], [Vector3(-10.5, 0, 5.0), 120.0]]:
		var f := Node3D.new()
		f.position = sh[0] + Vector3(0, 2.4, 0)
		f.rotation_degrees.y = sh[1]
		isl.add_child(f)
		Toon.part(f, "sh_posts", timber.darkened(0.15), Vector3.ZERO, 4)
		Toon.part(f, "sh_deck", Color(0.56, 0.44, 0.31), Vector3.ZERO, 4)
		Toon.add(f, Toon.box(Vector3(2.5, 2.0, 2.1)), Color(0.12, 0.09, 0.07), Vector3(0, 1.1, 0))
		Toon.part(f, "sh_wall_a", Color(0.5, 0.38, 0.27), Vector3.ZERO, 4)
		Toon.part(f, "sh_wall_b", Color(0.42, 0.33, 0.25), Vector3.ZERO, 4)
		Toon.part(f, "sh_roof_a", Color(0.26, 0.42, 0.42))
		Toon.part(f, "sh_roof_b", Color(0.62, 0.36, 0.24))
		Toon.add(f, Toon.box(Vector3(0.72, 1.45, 0.05)), Color(0.1, 0.08, 0.07), Vector3(0.4, 0.84, 1.17))
		for fr in [[Vector3(0.1, 1.55, 0.08), Vector3(0.0, 0.87, 1.19)], [Vector3(0.1, 1.55, 0.08), Vector3(0.8, 0.87, 1.19)], [Vector3(0.96, 0.1, 0.08), Vector3(0.4, 1.62, 1.19)]]:
			Toon.add(f, Toon.box(fr[0]), Color(0.66, 0.52, 0.36), fr[1])
		Toon.add(f, Toon.model("lantern_frame"), Color(0.2, 0.2, 0.22), Vector3(-0.85, 1.55, 1.34))
		Toon.add(f, Toon.model("lantern_glass"), Color(1.0, 0.7, 0.3), Vector3(-0.85, 1.55, 1.34)).material_override = Toon.unshaded(Color(1.0, 0.8, 0.42))
		_collider(isl, sh[0] + Vector3(0, 3.5, 0), _box_shape(Vector3(2.6, 2.0, 2.6)))
	# A salvage crane with a net of loot hanging off it.
	var crane := Vector3(5.5, 1.85, 4.5)
	Toon.add(isl, Toon.cyl(0.18, 0.24, 5.0, 7), timber, crane + Vector3(0, 2.5, 0))
	Toon.add(isl, Toon.box(Vector3(0.16, 0.16, 4.2)), timber, crane + Vector3(0, 4.8, -1.5), Vector3(-12, 0, 0))
	Toon.add(isl, Toon.cyl(0.02, 0.02, 2.2, 4), Color(0.7, 0.62, 0.45), crane + Vector3(0, 4.0, -3.4))
	Toon.add(isl, Toon.sphere(0.6, 7, 4), Color(0.35, 0.33, 0.25), crane + Vector3(0, 2.7, -3.4), Vector3.ZERO, Vector3(1, 0.85, 1))
	_collider(isl, crane + Vector3(0, 2.5, 0), _cyl_shape(0.25, 5.0))
	for cp in [Vector3(-6, 1.85, -7), Vector3(-5, 1.85, -8), Vector3(3, 1.85, 8), Vector3(7.5, 1.85, 0.5)]:
		Toon.add(isl, Toon.model("crate_frame"), old_wood, cp + Vector3(0, 0.45, 0), Vector3(0, rng.randf() * 90, 0), Vector3.ONE * 0.9).material_override = Toon.mat_surface(Color(0.55, 0.42, 0.29), 4)
		_collider(isl, cp + Vector3(0, 0.45, 0), _box_shape(Vector3(0.9, 0.9, 0.9)))
	Toon.add(isl, Toon.torus(0.15, 0.4), Color(0.7, 0.62, 0.45), Vector3(-4.0, 1.9, -6.0), Vector3.ZERO, Vector3(1, 0.5, 1))
	_barrels(isl, [Vector3(4, 1.85, -7.5), Vector3(-7.5, 1.85, 2.5)])
	_palm(isl, Vector3(-11, 0.7, -6), 5.0)
	_palm(isl, Vector3(11.5, 0.7, 6), 5.5)
	_sign(isl, Vector3(1.5, 1.85, 12.0), "\"Wreckers' Reach\"\nWhat the sea takes, we keep.\nTrespassers get a lead welcome.")
	_npc("wright", c + Vector3(1.5, 1.85, 1.5), "Tamsin the Shipwright", _talk_tamsin)
	_trade_board(isl, Vector3(-3.0, 1.85, 9.5), "Wreckers' Reach", func(): return reach_cleared)
	if not reach_cleared:
		var spots := [Vector3(6, 3, -3), Vector3(-6, 3, 7), Vector3(-8, 3, -3), Vector3(2, 3, 8), Vector3(8, 3, 3)]
		wreckers_left = spots.size()
		for sp in spots:
			var m := MusketeerScript.new()
			m.main = self
			m.home = c + Vector3(0, 1.85, 0)
			m.home_radius = 16.0 * 0.68
			m.on_down = _wrecker_down
			m.position = c + sp
			add_child(m)


func _wrecker_down() -> void:
	wreckers_left -= 1
	if wreckers_left > 0:
		hud.show_message("Wreckers left: %d" % wreckers_left, 1.6)
		return
	reach_cleared = true
	glass += 120
	planks = mini(planks + 5, plank_cap())
	play_sfx("pearl")
	hud.show_message("Wreckers' Reach is free!\nTamsin pays you 120 doubloons and 5 planks. Her shop is open.", 4.5)
	save_game()


func _talk_tamsin() -> void:
	if not reach_cleared:
		open_dialog("Tamsin the Shipwright", ["Psst! Down here, behind the hulk!",
			"Wreckers took my yard. Five of them, with long muskets. Watch for the red glint when they take aim, then get out of the way.",
			"Or raise your shield. Run them off and you'll never pay full price for a plank again."])
		return
	var options: Array = []
	var actions: Array = []
	if planks < plank_cap():
		options.append("Bundle of 5 planks  (12 doubloons, you have %d / %d)" % [planks, plank_cap()])
		actions.append("planks")
	if fire_shot < AMMO_CAP:
		options.append("5 fire shot  (45 doubloons, you have %d / %d)" % [fire_shot, AMMO_CAP])
		actions.append("fire")
	if not ironbound:
		options.append("Ironbound Hull  (200 doubloons): leaks half as fast")
		actions.append("iron")
	if not has_jib:
		options.append("Jib Sail  (120 doubloons): turns much sharper")
		actions.append("jib")
	if not has_pump:
		options.append("Bilge Pump  (100 doubloons): slower leaks, drains fast")
		actions.append("pump")
	if not deep_hold:
		options.append("Deep Hold  (150 doubloons): cargo pays more, no drag")
		actions.append("hold")
	if not has_deckhand:
		options.append("Hire Ollie as deckhand  (%d doubloons): patches holes for you" % DECKHAND_PRICE)
		actions.append("crew")
	options.append("Just looking")
	actions.append("")
	open_dialog("Tamsin the Shipwright", ["Every hull leaks eventually. Mine just leak slower. What'll it be?"], options, func(i: int):
		var act: String = actions[i] if i >= 0 and i < actions.size() else ""
		if act == "planks":
			_buy(12, func():
				planks = mini(planks + 5, plank_cap())
				hud.show_message("Planks: %d. Hold H in the boat to patch a hole." % planks, 3.0), "Tamsin the Shipwright")
		elif act == "fire":
			_buy(45, func():
				fire_shot = mini(fire_shot + 5, AMMO_CAP)
				hud.show_message("Fire shot: %d. In the boat, press B to load it.\nIt sets ships burning." % fire_shot, 3.5), "Tamsin the Shipwright")
		elif act == "crew":
			_buy(DECKHAND_PRICE, func():
				has_deckhand = true
				boat.set_deckhand(true)
				hud.show_message("OLLIE joins your crew!\nWhen you're holed he nails planks over the holes himself,\nand bails when the planks run out.", 5.0), "Tamsin the Shipwright")
		elif act == "jib":
			_buy(120, func():
				has_jib = true
				boat.set_jib(true)
				hud.show_message("JIB SAIL rigged!\nYour boat turns much sharper now.", 4.0), "Tamsin the Shipwright")
		elif act == "pump":
			_buy(100, func():
				has_pump = true
				boat.pump = true
				hud.show_message("BILGE PUMP fitted!\nHoles leak slower and the hold drains twice as fast.", 4.0), "Tamsin the Shipwright")
		elif act == "hold":
			_buy(150, func():
				deep_hold = true
				hud.show_message("DEEP HOLD built!\nCargo contracts pay more, and a full hold no longer slows you.", 4.0), "Tamsin the Shipwright")
		elif act == "iron":
			_buy(200, func():
				ironbound = true
				boat.ironbound = true
				hud.show_message("IRONBOUND HULL fitted!\nHoles now leak half as fast.", 4.0), "Tamsin the Shipwright"))


func _npc(style: String, pos: Vector3, npc_name: String, talk: Callable) -> void:
	var n := NpcScript.new()
	n.main = self
	n.style = style
	n.who = npc_name
	n.position = pos
	add_child(n)
	add_interactable(pos, 2.8, "E  Talk to " + npc_name, func(): favours.talk(npc_name, talk))


func _chest(pos: Vector3, id: String, contents: String, amount: int, locked := Callable()) -> Node3D:
	var c := ChestScript.new()
	c.main = self
	c.chest_id = id
	c.contents = contents
	c.amount = amount
	c.opened = opened_chests.has(id)
	c.position = pos
	c.rotation.y = rng.randf() * TAU
	add_child(c)
	add_interactable(pos, 2.4, "E  Open chest", c.open, func(): return not c.opened and not (locked.is_valid() and locked.call()))
	return c


func on_salvaged(sv: Node) -> void:
	salvaged.append(sv.salvage_id)
	glass += sv.amount
	play_sfx("pearl")
	hud.show_message("Sunken treasure! +%d doubloons" % sv.amount, 3.0)
	save_game()


func on_chest_opened(c: Node) -> void:
	if not opened_chests.has(c.chest_id):
		opened_chests.append(c.chest_id)
	play_sfx("pearl")
	spawn_burst(c.global_position + Vector3.UP, Color(1, 0.9, 0.4), 30, 0.12)
	if c.contents == "vault_key":
		vault_key = true
		hud.show_message("You got the Vault Key!\nIt opens the locked door past the pit.", 3.5)
	elif c.contents == "big_bomb_bag":
		big_bag = true
		bombs = bomb_cap()
		hud.flash(Color(1, 1, 1, 0.6), 0.8)
		open_dialog("", ["You got the BIG BOMB BAG!",
			"You can now carry 20 bombs, and it came already full!"])
	elif c.contents == "small_key":
		has_small_key = true
		hud.show_message("You got a Small Key!\nIt opens a locked door in this cave.", 3.5)
	elif c.contents == "boomerang":
		has_boomerang = true
		hud.flash(Color(1, 1, 1, 0.6), 0.8)
		open_dialog("", ["You got the GALE BOOMERANG!",
			"Press Q to throw it. It flies toward whatever you're looking at, then comes back.",
			"It stuns foes, snatches doubloons from afar and can strike targets far out of sword reach!"])
	elif c.contents == "hold_key":
		hold_key = true
		hud.show_message("You got the Rigger's Key!\nIt opens the locked door in this hold.", 3.5)
	elif c.contents == "grapple":
		has_grapple = true
		if is_instance_valid(hold_lid):
			var lt := hold_lid.create_tween()
			lt.tween_property(hold_lid, "rotation_degrees:x", -110.0, 0.8).set_trans(Tween.TRANS_BACK)
		hud.flash(Color(1, 1, 1, 0.6), 0.8)
		open_dialog("", ["You got the GRAPPLE HOOK!",
			"Look toward a brass ring and press X (or d-pad left) to fire it. The hook bites and reels you right up!",
			"Those sea pillars beside Hookspire are dotted with rings. Something is waiting at the top...",
			"And the pirates' trapdoor has swung open. Rigger's Hold lies below!"])
	elif c.contents == "ember_hat":
		if not hats_owned.has("Ember Circlet"):
			hats_owned.append("Ember Circlet")
		hat = "Ember Circlet"
		apply_hat()
		hud.show_message("You found the EMBER CIRCLET!\nA crown of little flames. Change hats at Pell's shop.", 4.0)
	elif c.contents == "heart_container":
		heart_upgrades += 1
		player.max_health += 2
		player.health = player.max_health
		hud.show_message("You found a Vigor Charm!\nYour health grows.", 4.0)
	elif c.contents == "burning_glass":
		weapons.give("Burning Glass")
		hud.flash(Color(1, 0.95, 0.7, 0.7), 0.9)
		open_dialog("", ["You got the BURNING GLASS!", "Aim and HOLD the trigger. It's one long beam of sun, for as long as the lens can stand it.", "It lights braziers, burns brambles, and doesn't stop at one foe if you're quick with it. Let it cool between goes.",
			"There's a note in the bottom of the chest. \"Took me nine years. Works beautifully. Can't look at anything with it.\""])
	elif c.contents == "iron":
		might.earn(c.amount, "a lump at the bottom of a chest")
	else:
		glass += c.amount
		hud.show_message("You found %d doubloons!" % c.amount, 3.0)
	save_game()


func _update_raid(delta: float) -> void:
	raid_tick -= delta
	if raid_tick > 0.0:
		return
	raid_tick = 0.5
	if raid_done or died_timer >= 0.0 or (raid_state == "" and (pearls < 2 or boss_defeated or trials.on != "")):
		return
	var d := Vector2(player.global_position.x, player.global_position.z).length()
	if raid_state == "":
		if d < 22.0 and not player.in_boat and player.global_position.y < 10.0 and not in_cave:
			_start_raid()
		return
	raid_nodes = raid_nodes.filter(func(n): return is_instance_valid(n) and not n.dead)
	if raid_nodes.is_empty():
		_end_raid()


func _start_raid() -> void:
	raid_state = "on"
	raid_nodes.clear()
	play_sfx("boom")
	shake_camera(0.5)
	hud.flash(Color(1.0, 0.5, 0.3, 0.4), 0.6)
	for k in 2:
		var a := PI * k + 0.4
		var p := Vector3(cos(a) * 9.0, 3.0, sin(a) * 9.0)
		var pr := PirateScript.new()
		pr.main = self
		pr.home = Vector3.ZERO
		pr.home_radius = 13.0
		pr.position = p
		add_child(pr)
		pr.set_meta("danger", might.sea_danger())
		raid_nodes.append(pr)
	for k in 3:
		var a := TAU * k / 3.0 + 1.4
		var g := spawn_enemy(Vector3(cos(a) * 7.0, 3.0, sin(a) * 7.0), Vector3.ZERO, 13.0, Color(0.3, 0.32, 0.45), 1.2)
		g.set_meta("danger", might.sea_danger())
		raid_nodes.append(g)
	open_dialog("Captain Brine", ["Sailor! Thank the winds you're back! Raiders! Redsail pirates, and bogtoads black as storm clouds!",
		"They must have heard about the lodestones. Drive them off Home Isle!"])


func _end_raid() -> void:
	raid_state = ""
	raid_done = true
	glass += 100
	play_sfx("pearl")
	save_game()
	var news := "Those storm toads worry me, though. The Squall King must be stirring. Find the last Lodestone, quickly!"
	if boss_defeated:
		news = "And word is you've beaten the Squall King himself! That lot must have missed the news."
	elif pearls >= PEARLS_TOTAL:
		news = "Those storm toads worry me, though. The Squall King has woken." + (" Sail NORTH to Storm Isle and finish this!" if might.storm_open() else " Every great foe you beat takes some of the wind out of him.")
	open_dialog("Captain Brine", ["You sent them packing! Home Isle owes you one.",
		news,
		"Here, take this for your trouble. (+100 doubloons)"])


func raid_hud_text() -> String:
	if raid_state == "on":
		return "Drive the raiders off Home Isle!  (%d left)" % raid_nodes.size()
	return ""


func _storm_signals() -> void:
	## After the King: put the danger back up, for better pay.
	var pages := ["See that bare mast by the hut? Run a storm signal up it and every foul thing on this sea takes it as an invitation." if might.highest == 0 else "%s flying. %s" % [["None", "One", "Two", "Three"][might.raised], "Peaceful, isn't it?" if might.raised == 0 else "And you can tell."],
		"Everything goes up a danger for each one, great foes and all. But the hunt board fills up again, the papers pay more, and so does Marlo. Three's the most the mast will take."]
	var rows: Array = []
	var acts: Array = []
	if might.raised < 3:
		rows.append("Run %s up" % ("one" if might.raised == 0 else "another"))
		acts.append(might.signal_up)
	if might.raised > 0:
		rows.append("Take one down")
		acts.append(might.signal_down)
	rows.append("Leave it as it is")
	open_dialog("Captain Brine", pages, rows, func(c: int):
		if c < acts.size():
			acts[c].call())


func _talk_captain() -> void:
	if raid_state == "on":
		open_dialog("Captain Brine", ["Don't mind me, I'm hiding behind this barrel! Get those raiders!"])
		return
	if pearls >= 1 and not has_conch:
		has_conch = true
		play_sfx("pearl")
		save_game()
		open_dialog("Captain Brine", ["A Lodestone! You're the real thing, sailor. Here, take my old TIDE CONCH.",
			"Blow it from your boat (press T) and the tide will carry you to any island you've already set foot on. Saves a lot of sailing!",
			"And if it's sights you want: due west, past Stone Isle, there's a drowned forest called Lanternmire. I'll mark it on your chart."],
			[], func(_c): hud.show_message("You got the Tide Conch!\nPress T in your boat to travel to islands you've visited.", 4.0))
		return
	var pages: Array
	var chapter := 4 if boss_defeated else mini(pearls, PEARLS_TOTAL)
	var again := brine_heard >= chapter
	brine_heard = maxi(brine_heard, chapter)
	if boss_defeated:
		pages = ["The isles owe you one, sailor. Sail wherever the wind takes you!"]
		if not again:
			pages.push_front("Ha! The sky's clear as a bell. You did it!")
	elif pearls >= PEARLS_TOTAL and might.storm_open():
		pages = ["Storm Isle's due NORTH. When the Squall King leaps, JUMP over his shockwave with Space, and strike when he lands. Wear his guard down with spins, shot and counters, or you'll be there till Tuesday."]
		if not again:
			pages.push_front("The storm's broken open! He's got nothing left to hide behind.")
		if might.ready_for() < 5:
			pages.append("I'll be honest with you. He's danger 6, and that gear of yours is good for %d. See Ma Clinker first." % might.ready_for())
	elif pearls >= PEARLS_TOTAL:
		var g: String = might.next_foe()
		pages = ["The Squall King's hiding behind that wall of weather. The great foes feed it. Beat %d of them and it'll come down. You've done %d." % [might.STORM_NEEDS, might.toward_storm()]]
		if not again:
			pages.push_front("All three lodestones! But that storm to the north... I've never seen one stand still before.")
		if g != "":
			pages.append("If it were me I'd start with %s. Danger %d. That's %s." % [might.GREAT[g][1], might.GREAT[g][2], might.GREAT[g][4]])
		pages.append("Pick your own order. But mind the flags: if there's more red than white over a thing's head, get your gear seen to first.")
	elif pearls > 0:
		pages = ["%d down, %d to go. Follow the beams of light, or press M for your sea chart. The lodestones are marked in teal." % [pearls, PEARLS_TOTAL - pearls]]
		if not again:
			pages.append("Mind the wind: watch the pennant on the masthead. With the wind on your beam she flies!")
		if not visited.has("The Mainland") and not rumours.has("The Mainland"):
			pages.append("And if you want to stretch your legs, there's the Mainland. South-west, past Windspire, and keep going. It isn't the mainland, but nobody's had the heart. Biggest isle there is. I'll mark it on your chart.")
		if pearls >= 2 and not visited.has("Rimehold") and not rumours.has("Rimehold"):
			pages.append("One more thing. Far north, past where the storms sit, the sea freezes over. Folk call it Rimehold. I'll mark it on your chart. Take a coat.")
	elif again:
		pages = ["Still here? Breezy Isle's the green one to the east, under the beam. %s" % _wind_word(Vector3(105, 0, -50))]
	else:
		pages = ["Ahoy there, young sailor! The winds have gone wild since the three Lodestones were scattered over the isles.",
			"See the beams of light in the sky? That's where they lie. Start with Breezy Isle, just east. %s" % _wind_word(Vector3(105, 0, -50)),
			"My boat's tied up at the end of the dock. Hop in with E. Tap W to raise the sail, tap it again for full sail. A and D turn the wheel, and R drops the anchor when you want to stop.",
			"Mind the Bogtoads out there! And if you find doubloons in a barrel or two, Pell at the hut will gladly take them off you."]
	var options := ["Thanks, Captain", "Any tips, Captain?"]
	if race_state != "":
		options.append("Call off the race")
	elif sail_lesson >= 4 or pearls >= 1 or race_best > 0.0:
		options.append("Try the Ring Race!" + ("" if race_best <= 0.0 else "  (best: %.1fs)" % race_best))
	if boss_defeated:
		options.append("About those storm signals" + ("" if might.raised == 0 else "  (%d flying)" % might.raised))
	var racing := race_state != ""
	open_dialog("Captain Brine", pages, options, func(choice):
		if choice == options.size() - 1 and boss_defeated:
			_storm_signals()
		elif choice == 1:
			open_dialog("Captain Brine", [_captain_tip()])
		elif choice == 2 and racing:
			_clear_race()
			hud.show_message("Race called off.", 2.0)
		elif choice == 2:
			_arm_race())


func _wind_word(to: Vector3) -> String:
	## What the breeze will do for you on the way there from home.
	return "The wind's kind today." if to.normalized().dot(wind_dir) > -0.35 else "The wind's against you, mind, so you'll have to zig-zag."


func _talk_quill() -> void:
	if daybook.to_quill():
		return
	var seen := 0
	var missing: Array = []
	for n in CHART_ISLES:
		if visited.has(n):
			seen += 1
		else:
			missing.append(n)
	if quill_paid:
		open_dialog("Professor Quill", ["Your chart of the isles is the finest I've seen! I read it every night.",
			"Did you know? These ruins were built by the Windsmiths, who sang to the gales. The Lodestones were their greatest work."])
		return
	if missing.is_empty():
		quill_paid = true
		glass += 150
		weapons.give("Gale Blaster")
		play_sfx("pearl")
		save_game()
		open_dialog("Professor Quill", ["You've set foot on every one of the great isles! Remarkable!",
			"Please accept 150 doubloons for your chart. And take this: a Windsmith relic I dug up. They called it a Gale Blaster.",
			"It fires bottled storm! Do be careful where you point it."], [],
			func(_c): hud.show_message("Got the GALE BLASTER and 150 doubloons!\nPress 4 to ready it, right click to aim.", 4.0))
		return
	var hint := ""
	if missing.size() <= 3:
		hint = "\nYou still need: " + ", ".join(missing) + "."
	open_dialog("Professor Quill", ["Ah, a traveller! I am Professor Quill, scholar of the Windsmith ruins.",
		"I'm charting the %d great isles of this sea, but I get terribly seasick. Would you visit them for me?" % CHART_ISLES.size(),
		"Set foot on each one. So far you've been to %d of %d.%s Come back when you've seen them all!" % [seen, CHART_ISLES.size(), hint]])


func _update_visited(delta: float) -> void:
	visit_tick -= delta
	if visit_tick > 0.0:
		return
	visit_tick = 1.0
	var pp := player.global_position
	for isl in islands:
		if isl.name == "" or visited.has(isl.name):
			continue
		var d: Vector3 = pp - isl.pos
		d.y = 0.0
		if d.length() < Land.reach(isl, pp) + isl.r * 0.2 and pp.y < 30.0:
			visited.append(isl.name)
			if isl.name != "Home Isle":
				var seen := CHART_ISLES.filter(func(n): return visited.has(n)).size()
				var danger := "Danger %d" % might.danger_at(isl.pos) + ("      Isles charted  %d / %d" % [seen, CHART_ISLES.size()] if CHART_ISLES.has(isl.name) else "")
				if not scenes.arrive(isl, danger):
					hud.show_card(isl.name, IsleLore.LINES.get(isl.name, ""), danger)
	# What you sail past goes on the chart too.
	for sv in get_tree().get_nodes_in_group("salvage"):
		var id := "wreck:" + str(sv.salvage_id)
		if not rumours.has(id) and pp.distance_to(sv.global_position) < 60.0:
			rumours.append(id)
			hud.toast("Something glints under the water. Marked on your chart.", "c_wreck")
	if not tide_slain and not rumours.has(IsleLore.COIL) and pp.distance_to(TidecoilScript.LAIR) < TidecoilScript.LAIR_R + 30.0:
		rumours.append(IsleLore.COIL)
	if not many_beaten and not rumours.has(IsleLore.DARK) and pp.distance_to(KrakenScript.LAIR) < KrakenScript.LAIR_R + 35.0:
		rumours.append(IsleLore.DARK)


func hear(text: String) -> void:
	## Any place somebody names goes on the chart as a pencilled outline.
	var marked: Array = []
	for n in IsleLore.named_in(text):
		if IsleLore.KNOWN.has(n) or visited.has(n) or rumours.has(n) or (n == IsleLore.COIL and tide_slain) or (n == IsleLore.DARK and many_beaten):
			continue
		rumours.append(n)
		if n == "Storm Isle" and not storm_spawned:
			continue
		marked.append(n)
		hud.mark_fresh(n)
	if not marked.is_empty():
		hud.toast("Marked on your chart: %s" % ", ".join(marked))


func _conch_spot(isl: Dictionary) -> Vector3:
	var out: Vector3 = -isl.pos
	out.y = 0.0
	if out.length() < 1.0:
		out = Vector3(1, 0, 0)
	return isl.pos + out.normalized() * (Land.reach(isl, isl.pos + out) + isl.r * 0.45 + 5.0)


func _open_conch() -> void:
	if race_state == "running" or (arena and arena.active) or phantom_engaged() or (gallery and gallery.state == "running"):
		hud.show_message("The conch won't sound right now!", 2.0)
		return
	var names: Array = []
	var spots: Array = []
	for isl in islands:
		if isl.name != "" and visited.has(isl.name):
			names.append(isl.name)
			spots.append(_conch_spot(isl))
	if names.is_empty():
		hud.show_message("Set foot on an island first, then the conch can take you back.", 3.0)
		return
	names.append("Never mind")
	play_sfx("whirr")
	open_dialog("Tide Conch", ["The conch hums with the sound of the sea. Where should the tide carry you?"], names, func(choice):
		if choice < 0 or choice >= spots.size():
			return
		var spot: Vector3 = spots[choice]
		var to_isl: Vector3 = islands.filter(func(i): return i.name == names[choice])[0].pos - spot
		hud.flash(Color(0.75, 0.9, 1.0, 1.0), 1.0)
		play_sfx("splash")
		harpoon.stow()
		boat.global_position = Vector3(spot.x, boat.global_position.y, spot.z)
		boat.heading = atan2(-to_isl.x, -to_isl.z)
		boat.speed = 0.0
		cam_rig.yaw = boat.heading
		cam_rig.snap()
		hud.show_message("The tide carries you to %s." % names[choice], 2.5))


func phantom_engaged() -> bool:
	return phantom != null and is_instance_valid(phantom) and "engaged" in phantom and phantom.engaged


func _talk_wren() -> void:
	feathers_known = true
	if balloon.got.size() >= balloon.KITES.size() and not balloon.told:
		_wren_and_the_kites()
		return
	var n := feathers.size()
	var tiers := mini(n / 4, 3)
	if wren_paid < tiers:
		wren_paid += 1
		var pages: Array
		match wren_paid:
			1:
				glass += 60
				pages = ["Oh my! Four Sky Feathers! The gulls shed them only in the windiest places.", "Here, 60 doubloons for your trouble. Bring me more!"]
			2:
				heart_upgrades += 1
				player.max_health += 2
				player.health = player.max_health
				pages = ["Eight feathers! My, my. You climb like a gull.", "Take this Vigor Charm. I found it in a nest years ago!"]
			3:
				has_glider = true
				pages = ["All twelve Sky Feathers! I've waited my whole life to finish this...",
					"I've sewn them into a FEATHER CAPE for you. It's yours!",
					"Hold JUMP while falling to glide on the wind. Try leaping off something high!",
					"And dearie... far to the south-west, on Windspire Islet, a great wind climbs to the clouds. The old Sky Temple floats up there. With wings, you could reach it."]
		play_sfx("pearl")
		save_game()
		open_dialog("Old Wren", pages, [], func(_c):
			if wren_paid < mini(feathers.size() / 4, 3):
				_talk_wren())
		return
	var left := FEATHER_SPOTS.size() - n
	if left <= 0:
		if sky_cleared:
			open_dialog("Old Wren", ["You flew all the way to the Sky Temple and beat the Thunderhawk? Oh, my feathers did you proud!"])
		else:
			open_dialog("Old Wren", ["How's the Feather Cape? Remember: hold JUMP in the air to glide.",
				"The great wind on Windspire Islet, south-west, will carry you to the Sky Temple. Glide from isle to isle!"])
		return
	var talk := ["Hello, dearie. I'm Old Wren, and I collect Sky Feathers.",
		"There are %d of them about, always somewhere high. You've found %d so far." % [FEATHER_SPOTS.size(), n],
		"Some are too high to reach. A thrown boomerang might snatch them down! I'll mark them on your sea chart.",
		"Every 4 you bring earns a gift. All 12... well, that's a surprise!"]
	if not visited.has("Driftmarket") and not rumours.has("Driftmarket"):
		talk.append("And if you're ever far to the south-west, look for Driftmarket. A whole town on the water! My sister swears by the pies. I'll mark it on your chart.")
	open_dialog("Old Wren", talk)


func _wren_and_the_kites() -> void:
	open_dialog("Old Wren", ["What's that you've got on your boat, dearie? Is that... oh. Oh, it's a KITE.",
		"I was seven. We'd not been here long. There was one up over the water, every day, a long way off. I never could see who had the string.",
		"So I made one. I'd nothing to write with. I put a biscuit on it.",
		"The next day there wasn't one. I thought I'd frightened them off. I've thought that for sixty-one years."],
		["Give her the last one"], func(_c):
			balloon.told = true
			heart_upgrades += 1
			player.max_health += 2
			player.health = player.max_health
			play_sfx("heart")
			save_game()
			open_dialog.call_deferred("Old Wren", ["\"Kite 12,\" she reads. \"It had a biscuit on it.\"", "She reads it again. Then she reads it to the birds.",
				"They SAW it. Well. Well, then. Sit down, dearie. I've biscuits in.\n(You got a Vigor Charm! Your health grows.)"]))


func _captain_tip() -> String:
	## Works down the list, so asking again always gets something new until it runs out.
	var tips := captain_tips()
	if tips.is_empty():
		return "Tips? You've done it all, sailor! Now you're teaching ME a thing or two."
	var fresh := tips.filter(func(t): return not tips_told.has(_tip_key(t)))
	if fresh.is_empty():
		tips_told.clear()
		fresh = tips
	tips_told.append(_tip_key(fresh[0]))
	return fresh[0]


func _tip_key(tip: String) -> int:
	return hash(tip.substr(0, 40))


func pause_hints() -> Array:
	## The next step of the main voyage and one thing on the side. They stay put until you do them.
	var out: Array = []
	var main_goal := _main_hint()
	if main_goal != "":
		out.append(main_goal)
	for tip in _sorted_tips():
		if tip[2]:
			out.append(tip[1])
			if out.size() >= 2:
				break
	return out


func _main_hint() -> String:
	if boss_defeated:
		return ""
	if pearls >= PEARLS_TOTAL:
		if might.storm_open():
			return "The Squall King is awake on Storm Isle, due north. It's danger 6, and you're fitted out for %d. Bring a Revive Tonic from Pell if you can spare the coin." % might.ready_for()
		return "The storm won't let you past until %d great foes are beaten. You've done %d. Try %s: %s." % [might.STORM_NEEDS, might.toward_storm(), might.GREAT[might.next_foe()][1] if might.next_foe() != "" else "the Phantom Ship", might.GREAT[might.next_foe()][4] if might.next_foe() != "" else "open water on a dark night"]
	if pearls == 0 and brine_heard < 0:
		return "Captain Brine is waiting by the dock on Home Isle. He has a boat, and nobody daft enough to sail it. Yet."
	if pearls >= 1 and not has_conch:
		return "Show that Lodestone to Captain Brine on Home Isle. He has something for you."
	match _next_stone():
		"east":
			return "There's a Lodestone on Breezy Isle, just east of home. Ride the rising wind to the top of the spire."
		"west":
			return "There's a Lodestone on Stone Isle, west of home. A horned Shellback guards it: block its charge with your shield (hold F), then strike."
		"south":
			return "There's a Lodestone on Ruin Isle, to the south among the old pillars. Its guardian is big and in no hurry."
	return ""


func captain_tips() -> Array:
	return _sorted_tips().map(func(t): return t[1])


func _tip_stage() -> int:
	## How far along you are: 1 before the first stone, 2 after it, 4 once you're ready for anything.
	if pearls >= 2 or sword_level > 0 or weapons.owned.size() >= 3:
		return 4
	return 2 if pearls >= 1 else 1


func _sorted_tips() -> Array:
	var all := _all_tips()
	var out: Array = []
	for stage in _tip_stage() + 1:
		for tip in all:
			if typeof(tip) == TYPE_STRING:
				if stage == 2:
					out.append([2, tip, false])
			elif tip[0] == stage:
				out.append(tip)
	return out


func _all_tips() -> Array:
	# Each is [stage, text, goal]. Stages: 0 basics, 1 near home, 2 after the first stone,
	# 3 after the second, 4 long collections. A goal is something you can finish, so the pause menu may suggest it.
	var tips: Array = []
	if has_grapple and not (opened_chests.has("perch_stone") and opened_chests.has("perch_breezy") and opened_chests.has("perch_ruin")):
		tips.append([3, "Brass rings on stakes have turned up along the shores of Stone, Breezy and Ruin Isle. Look out to sea from them... and bring your Grapple Hook.", true])
	if not visited.has("Clinker's Rock"):
		tips.append([1, "See the smoke just WEST of here? That's Clinker's Rock. Ma Clinker makes blades bite and coats turn a blow. Bring her storm iron, and shout.", true])
	elif hunts.total < 8:
		tips.append([2 if hunts.total == 0 else 4, "The hunt board on Clinker's Rock is all over papers. Named beasts, every one, and good storm iron for each. Start at the bottom of the danger and work up.", true])
	if ember_solved and not forge_beaten:
		tips.append([3, "That iron door round the back of Emberwick's volcano leads down to the Windsmiths' forge. It's still running, and nobody's told the Foreman they've gone. You'll need a Mail-lined Coat to get past the heat.", true])
	if not weapons.owned.has("Burning Glass") and pearls >= 1:
		tips.append([3, "There was a lens-grinder once, away to the SOUTH-EAST past Ruin Isle. Lenswick. Went to find a star and never came back for her tea. You can still see something flashing down there of an afternoon.", true])
	if pearls >= 1 and camps.mine.size() < 3:
		tips.append([3, "The Redsails have pitched camps on half the isles out there, round the back, where they think nobody walks. There's always one with a HORN. Get him first, from as far off as you can manage, or you'll be fighting his cousins.", false])
	if not trials.met:
		tips.append([2, "There's a STONE up behind the village, with a hole in it. There's one on every isle with any size to it. My gran used to say they were for looking through. My other gran used to say they were for ENTERING.", true])
	elif trials.won() < TrialsScript.LIST.size():
		tips.append([4, "%d of the sixteen stones, is it? Nobody's ever done the lot. Nobody who's come back and mentioned it." % trials.won(), false])
	if has_glider and falls.best.is_empty():
		tips.append([4, "You've got the cape now, so you'll have seen the boards. On top of the hills. The Society for Falling Off Things. It's one fellow, and nobody's met him, only heard him go past.", false])
	if not mainland.met and pearls >= 1:
		tips.append([3, "Ever been to the Mainland? Go SOUTH-WEST, past Windspire, and don't stop. It's not the mainland. It's big, though. There's a woman there who's lost six goats, and I've never known anybody so calm about it.", true])
	elif mainland.called and not mainland.beaten:
		tips.append([4, "They say something's pacing about in the ring of stones on the Mainland. When it charges you, stand in front of a STONE. Then stand somewhere else.", false])
	if laird_beaten and not mine_beaten:
		tips.append([4, "The Muckles had a mine, once, off the side of that tunnel through the tor. Shut it when something moved in and started asking for TIMESHEETS. You'd want a gun that means it, and something to hold on to.", true])
	if balloon.for_sale():
		tips.append([4, "Zuzu, at Driftmarket. She's been buying up old sails. All of them. I asked her what for and she just pointed UP, and she didn't blink.", true])
	elif balloon.owned and balloon.got.size() < balloon.KITES.size():
		tips.append([4, "Kites, up there? There was a lad flew kites off the headland when the Windsmiths were packing up. Every day, one a day. Nobody had the heart to ask him who for.", true])
	if reef.bucket == 0:
		tips.append([1, "There's a lass out on a raft, just NORTH of the dock, selling BUCKETS. To put on your HEAD. I told her it'd never work, and she said had I tried it, and I said no, and she looked at me until I went away.", true])
	elif reef.book.size() < ReefScript.BOOK.size():
		tips.append([2, "How's the bucket? I hear there's more of those blue barrels about. One up north-west by the little islets, and one past the Plot. There's a ship under that one. The Good Riddance. Everybody was very sad about how well she was named.", true])
	if balloon.owned and not attic.seen:
		tips.append([4, "You know when you put a thing somewhere safe, and it's never seen again? It's all up THERE. North and a bit west, high as you can get. There's a clock and everything. I can see it on a clear day, and I think I can see my BOTTLE.", true])
	elif attic.found.size() > attic.given.size():
		tips.append([4, "Whatever you've got in that pocket's ticking. Is it Zuzu's? Take it back to her. Take it back quite soon.", true] if attic.due("Zuzu Sparks") >= 0 else [4, "You've been in the Attic, haven't you. You've got that look. Well, go on, it won't give itself back.", true])
	if airship.there() and not loft_beaten:
		tips.append([4, "Have you SEEN it? Out east, going round and round? Somebody's hung a Redsail ship off two great bags. If you go up after it, don't stay at one height. That's what they're aiming at. And I'd keep off the edges, only I hear HE'S worse.", true])
	if theatre.best.is_empty() and not theatre.bill().is_empty():
		tips.append([3, "They're putting on a play about you at Driftmarket. I've SEEN it. You've a much bigger hat in it. The director's looking for somebody to be you, and I said I might know a person.", false])
	if not lodger.met and pearls >= 2:
		tips.append([3, "I saw a lighthouse off the west side yesterday. Blue one. Today it's gone, and there's one just like it to the south. I've stopped having the strong rum.", true])
	if bell.settled() < bell.owed().size():
		tips.append([3, "There's a bell out past Marlo's ring, straight off the landing. The Grudge Bell. You ring it and say a name, and whoever it was you sank comes back up to argue. I rang it once for my brother-in-law. Nothing. He was in the pub.", true])
	if regatta.best.is_empty() and pearls >= 1:
		tips.append([3, "Seen the boat with all the flags on, out north-east? That's the race committee. Commodore Tibbs. He's got a cannon and nobody to stop him. Pull up alongside and he'll sign you on.", true])
	elif not regatta.won_all() and randf() < 0.5:
		tips.append([5, "Tibbs was asking after you. There's a course or two you've not come first in, and he will NOT let it lie. (%d of %d won)" % [regatta.wins(), RegattaScript.COURSES.size()], true])
	if not homestead.owned and pearls >= 1:
		tips.append([4 if glass < HomesteadScript.DEED else 2, "There's an isle for sale, out south-east. Empty. A hundred and fifty doubloons for the deed, and then you can put up whatever you like. I'd have it myself, but I'd have to row there.", true])
	elif homestead.owned and homestead.built.size() < HomesteadScript.PLANS.size() and planks >= 8:
		tips.append([4, "Got planks to spare? The plans are on the table, out at your Plot. (%d of %d built)" % [homestead.built.size(), HomesteadScript.PLANS.size()], [heights.done.size(), HeightsScript.TOPS.size()], true])
	if not daybook.done() and pearls >= 1:
		tips.append([4, "Bits of an old book keep blowing about. Windsmiths' handwriting, terrible. There's a page on most of the isles, if you look round the back of things. Quill'd give his other glove for the set. (%d of %d)" % [pages.size(), DaybookScript.PAGES.size()], true])
	if not many_beaten and (tide_slain or pearls >= 3):
		tips.append([4, "Far to the SOUTH, past Ruin Isle, there's a patch of sea called the Long Dark. Boats go in. It's something with a great many arms. You'll want better guns than you've got, and a deck full of planks.", true])
	if boss_defeated and might.highest == 0:
		tips.append([4, "Too quiet for you? I could run a storm signal up that mast. Ask me when you're feeling brave.", true])
	if bounty_claimed and not flagship_beaten:
		tips.append([3, "The Crimson Maw is anchored east of Redsail Fort. Her guns only fire broadside, so come at her from an angle and keep moving. Then board her and mind Redmane's parries!", true])
	if pearls >= 1 and sloops_sunk == 0:
		tips.append([2, "Redsail sloops prowl the open sea by day now. Keep moving so their shots fall short, and answer with your cannon. They carry doubloons!", false])
	if not has_boomerang:
		tips.append([2, "They say the old windsmith hid a boomerang on Gull Rock, far to the south-west. Handy for knocking birds out of the sky!", true])
	if has_boomerang and not ember_solved:
		tips.append([2, "Far to the WEST smokes Emberwick Isle. Throw your boomerang through its undying fire, then carry the flame to the other braziers.", true])
	if has_boomerang and not opened_chests.has("gull_cage"):
		tips.append([2, "Those eyes on poles at Gull Rock... hit both with your boomerang and something opens up, I'd wager.", true])
	if not cave_cleared:
		tips.append([2 if has_boomerang else 3, "There's a cave on Stone Isle, the old windsmith's workshop. The Bogtoad Mother lives at the bottom. Bring the boomerang!", true])
	if feathers.size() < FEATHER_SPOTS.size():
		tips.append([1 if feathers.is_empty() else 4, "Old Wren on Breezy Isle collects Sky Feathers. Look up high on every island!", true])
	if salvaged.size() < 6:
		tips.append([1 if salvaged.is_empty() else 4, "Watch the water for golden glints. Sail over one and press E to haul up sunken treasure. %d of 6 still down there." % (6 - salvaged.size()), true])
	if pearls >= 1 and caches_dug == 0:
		tips.append([2, "Tarred map tins with little red flags drift up while you sail. Grab one and it marks a buried cache on an island. Dig five and you earn a new sail dye.", true])
	if bottles.size() < BOTTLES_TOTAL and not bottle_reward:
		tips.append([4, "Pell lost some letters in bottles. They drift in the far corners of the sea.", true])
	if fish_log.size() < FishingScript.ORDER.size():
		tips.append([1 if fish_log.is_empty() else 4, "Try fishing off the end of my dock. Some fish only bite at night, and the golden ones are rare!", true])
	if stacks_broken.size() < STACK_SPOTS.size():
		tips.append([1 if stacks_broken.is_empty() else 4, "See those cracked rocks standing in the sea? A couple of cannonballs will crack them open. Treasure inside!", true])
	if not weapons.owned.has("Crossbow"):
		tips.append([2, "Pell has a crossbow for sale. A bolt shot through a fire catches alight, and burns whatever it hits next.", true])
	if not reach_cleared and pearls >= 1:
		tips.append([2, "Wreckers have dug in on a beached hulk far to the north, east of Storm Isle: Wreckers' Reach. Their muskets punch holes in hulls. Go ashore and clear them out, and the shipwright there will owe you.", true])
	if not has_harpoon:
		tips.append([2, "Far to the SOUTH-WEST, out past Gull Rock, there's a whole town with no land under it. Driftmarket! Grett there fits harpoons. You'll want one: there's fish out there bigger than your boat.", true])
	elif not shipback_beaten:
		tips.append([3, "There's a wreck in the far NORTH-EAST corner, beyond Redsail Fort, that moves about when nobody's looking. If you go near it, take your harpoon.", true])
	if stars_total == 0:
		tips.append([2, "On clear nights the stars fall right into the sea. Sail to the shafts of light and scoop them up. A carver at Driftmarket wants them.", true])
	if not gulper_beaten:
		tips.append([3, "There's a drowned forest out past Stone Isle, due west: Lanternmire. The mushrooms grow taller than masts and the lamplighter's lost his lights. Watch the small ones, they bite. Well, burst.", true])
	if fort_freed and stair.best < 10:
		tips.append([2, "That well in Redsail Fort? The pirates wouldn't drink from it. They said it goes down for ever and there's something on every floor.", true])
	if pearls >= 1 and not quiet_beaten:
		tips.append([2, "There's a barge called the Kettle moored out past the Coilwater, on the far side, with a copper bell on a crane. The lad aboard says there's a whole town on the sea bed. I say leave it there. But you won't.", true])
	if pearls >= 1 and not jarl_beaten:
		tips.append([3, "Past Storm Isle the sea freezes over. There's a harpooner called Halla keeping a fire at Rimehold, and something under the ice she's afraid of. Go slow through the drift ice!", true])
	if pearls >= 1 and castaways_saved < 3:
		tips.append([2, "If you see red flares over open water, that's somebody on a raft. Slow down beside them and haul them aboard, then take them wherever they ask.", true])
	if voyages_done < VOYAGE_GOAL:
		tips.append([1 if voyages_done == 0 else 4, "See the trade board by my dock? Haul cargo to the other isles for coin. Keep your hull dry and your hold won't spoil. Do five runs and the Traders' Guild will give you their colours.", true])
	if pearls >= 1:
		tips.append([2, "Squalls roll across the open sea. The wind inside will fill your sail like nothing else, but lightning hunts boats. When the water glows under you, turn hard!", false])
	if pearls >= 1 and wanted_done.size() < WANTED.size():
		tips.append([3, "There's a wanted board beside the bounty board. Redsail captains with real ships, real guns, and real prices on their heads. Bring chain shot.", true])
	if pearls >= 1 and chain_shot == 0 and fire_shot == 0:
		tips.append([2, "Pell sells chain shot for your cannon: it shreds a ship's sails so it can't run or dodge. Press B in the boat to switch shot. Tamsin at Wreckers' Reach makes fire shot too.", false])
	if planks < 3:
		tips.append([1, "Keep planks aboard! A hit holes your hull and water pours in. Hold H in the boat to nail a plank over each hole before you founder.", false])
	if reach_cleared and not (ironbound and has_jib and has_pump and deep_hold and has_deckhand):
		tips.append([3, "Tamsin at Wreckers' Reach builds boat upgrades: an Ironbound Hull, a Jib Sail for sharper turns, a Bilge Pump and a Deep Hold for cargo runs. She can also send her deckhand Ollie to crew for you.", true])
	if pearls == 0:
		tips.append([0, "That straw fellow by the lighthouse won't hit back. Three quick clicks and you'll spin like a top.", false])
		tips.append([0, "Smash every barrel you see. Somebody keeps leaving doubloons in them, and it isn't me.", false])
		tips.append([0, "Bogtoads can't turn in the air. Roll aside with Shift, then clout them when they land.", false])
	if pearls >= 1 and not crew.hired.has("mags"):
		tips.append([2, "You want a bosun. There's a woman called Mags propping up the quay at Driftmarket. Settle her tab and she'll have your sails up in half the time.", true])
	elif not crew.hired.is_empty() and crew.hired.size() < 3:
		tips.append([2, "You've room for two hands aboard, and more can wait here on Home Isle. A lookout, a cook, a surgeon... good people turn up when you do good turns.", true])
	if sloops_sunk >= 3 and boardings == 0:
		tips.append([2, "The Redsail have started sending cutters. Don't sink one! Batter her below half, come alongside while she's helpless and press E to board. What you do with her after is up to you.", true])
	tips.append([0, "Sail with the wind on your beam, side-on, for top speed. Straight into the wind you'll barely move: zig-zag instead.", false])
	tips.append([1, "Whirlpools drag boats in. Get full sail up with the wind on your beam and you'll break free.", false])
	if not phantom_sunk:
		tips.append([3, "Sailors whisper of a Phantom Ship that rises on dark nights. Keep your cannon ready and keep moving, its shots are slow.", true])
	if not fort_freed:
		tips.append([3, "Pirates! The Redsails have built a fort far to the north-east. Their cannon towers fire on any boat that comes close. Knock the towers down with your cannon and the gate should open.", true])
	if not has_grapple and pearls >= 1:
		tips.append([2, "Way out east, past Breezy Isle, there's a rigger's camp called Hookspire. Pirates took it over. The rigger's Grapple Hook is still in there somewhere!", true])
	elif has_grapple and not hold_cleared:
		tips.append([3, "Rigger's Hold under Hookspire has a nasty tenant: the Barnacle King. They say swords just bounce off its shell. Maybe that hook of yours can pry it open?", true])
	if has_grapple and not opened_chests.has("hook_summit"):
		tips.append([2, "Those tall sea pillars at Hookspire have brass rings on top. Hook from one to the next and see what's on the tallest!", true])
	if has_grapple and not opened_chests.has("lighthouse"):
		tips.append([2, "See that brass ring up on my lighthouse? The old keeper used to stash his pay on the balcony. Hook on up!", true])
	if not (treasure_chart and moon_charm and nyx_heart):
		tips.append([2, "On clear nights a strange trader called Nyx moors her skiff on our west beach. Can't sleep? The hammock by my dock helps the hours pass.", true])
	if not tide_slain and pearls >= 1:
		tips.append([3, "Stay clear of the Coilwater, that ring of black rocks north of Stone Isle. A great sea serpent lives there. Only a cannon can hurt it, and it only shows its head to spit.", true])
	if not race_won:
		tips.append([1, "My Ring Race is a good test of sailing. Full sail, wind on your side, and cut the corners close.", true])
	if not has_bombs:
		tips.append([1, "Pell sells bombs. Good for cracked boulders. There's one right here on Home Isle, behind the lighthouse!", true])
	elif not vault_cleared:
		tips.append([3, "There's an old sealed hatch on Ruin Isle, the Tidewell Vault. Now that you've got bombs, why not blast it open?", true])
	if has_bombs and rocks_broken.size() < ROCK_SPOTS.size():
		tips.append([2 if rocks_broken.is_empty() else 4, "I've seen cracked boulders on Home Isle, Breezy Isle and the Ruins. A bomb will open 'em right up.", true])
	if not sky_cleared:
		if has_glider:
			tips.append([3, "With wings like yours, you could ride the great wind on Windspire Islet, far south-west. They say a Sky Temple floats above it!", true])
		else:
			tips.append([3, "There's a Sky Temple floating above Windspire Islet in the south-west. You'd need wings to cross between its isles. Old Wren might know about that.", true])
	if not arena_won:
		tips.append([3, "Far to the south-east there's an island with a fighting ring. Marlo runs it. Beat his five waves and he'll hand over a mighty fine sword!", true])
	if arena_won and not gauntlet_won:
		tips.append([3, "Word is Marlo has a second fight for proven champions. The Gauntlet, they call it. Seven waves, and none of them play fair.", true])
	if shop_hearts < 2 or not swift_sail:
		tips.append([1, "Pell's Swift Sail and Vigor Charms are worth every doubloon.", true])
	if tonics == 0 and pearls >= 1:
		tips.append([2, "Heading into a tough fight? Pell sells Revive Tonics. If your health runs out, one brings you right back on the spot.", false])
	return tips


# ---------------------------------------------------------------- ring race

const RACE_LIMIT := 65.0
var race_best := 0.0
var race_won := false
var race_state := ""   # "", "armed", "running"
var race_index := 0
var race_time := 0.0
var race_rings: Array[Node3D] = []
var race_ring_mats: Array = []


func _race_course() -> Array:
	var pts: Array = []
	for i in 8:
		var a := -PI / 2.0 + i * TAU / 8.0
		var r := 58.0 + (14.0 if i % 2 == 0 else -6.0)
		pts.append(Vector3(cos(a) * r + 6.0, 0, sin(a) * r))
	return pts


func _arm_race() -> void:
	_clear_race()
	var pts := _race_course()
	for i in pts.size():
		var ring := Node3D.new()
		add_child(ring)
		ring.global_position = pts[i]
		var nxt: Vector3 = pts[(i + 1) % pts.size()]
		var prv: Vector3 = pts[(i - 1 + pts.size()) % pts.size()]
		var dir := (nxt - prv).normalized()
		ring.rotation.y = atan2(-dir.x, -dir.z)
		var tm := TorusMesh.new()
		tm.inner_radius = 3.6
		tm.outer_radius = 4.2
		tm.rings = 32
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		var mat := Toon.mat_unique(Color(0.95, 0.8, 0.3))
		mi.material_override = mat
		mi.rotation_degrees = Vector3(90, 0, 0)
		mi.position.y = 3.9
		ring.add_child(mi)
		race_rings.append(ring)
		race_ring_mats.append(mat)
	race_state = "armed"
	race_index = 0
	race_time = 0.0
	_refresh_rings()
	hud.show_message("Ring Race! Sail through all 8 golden rings in order within %d seconds.\nThe clock starts at the first ring." % int(RACE_LIMIT), 5.0)


func _clear_race() -> void:
	for r in race_rings:
		r.queue_free()
	race_rings.clear()
	race_ring_mats.clear()
	race_state = ""
	regatta.stop()


func _refresh_rings() -> void:
	for i in race_rings.size():
		var m: ShaderMaterial = race_ring_mats[i]
		if i < race_index:
			race_rings[i].visible = false
		elif i == race_index:
			race_rings[i].visible = true
			m.set_shader_parameter("albedo", Color(1.0, 0.85, 0.3))
			m.set_shader_parameter("emission_color", Color(1.0, 0.8, 0.3, 0.6))
		else:
			race_rings[i].visible = true
			m.set_shader_parameter("albedo", Color(0.55, 0.6, 0.75))
			m.set_shader_parameter("emission_color", Color(0, 0, 0, 0))


func _update_race(delta: float) -> void:
	if race_state == "":
		return
	if race_state == "armed" and Vector2(boat.global_position.x, boat.global_position.z).length() > 130.0:
		_clear_race()
		hud.show_message("Race called off. Talk to Captain Brine to try again.", 3.0)
		return
	if race_state == "running":
		race_time += delta
		if race_time > RACE_LIMIT:
			hud.show_message("Out of time! Talk to Captain Brine to try again.", 3.5)
			play_sfx("hurt")
			_clear_race()
			return
	for ring in race_rings:
		ring.position.y = wave_height(ring.position.x, ring.position.z)
		ring.get_child(0).rotation.y += delta
	if race_state == "armed" and boat.global_position.length() > 170.0:
		hud.show_message("The race rings sink back into the sea. Talk to Captain Brine to race.", 3.0)
		_clear_race()
		return
	if not player.in_boat or race_index >= race_rings.size():
		return
	var target: Node3D = race_rings[race_index]
	var d := boat.global_position - target.global_position
	if Vector2(d.x, d.z).length() < 4.5:
		if race_state == "armed":
			race_state = "running"
			race_time = 0.0
			hud.show_message("GO!", 1.0)
		play_sfx("chime")
		spawn_burst(target.global_position + Vector3.UP * 3.9, Color(1, 0.9, 0.4), 24, 0.15)
		race_index += 1
		if race_index >= race_rings.size():
			_finish_race()
		else:
			_refresh_rings()


func _finish_race() -> void:
	var t := race_time
	var msg := "Finished in %.1f seconds!" % t
	if race_best <= 0.0 or t < race_best:
		race_best = t
		msg += "  New best!"
	if not race_won:
		race_won = true
		glass += 150
		msg += "\nCaptain Brine's prize: 150 doubloons!"
	play_sfx("pearl")
	hud.show_message(msg, 5.0)
	_clear_race()
	save_game()


func race_hud_text() -> String:
	if regatta.on():
		return regatta.hud_text()
	if race_state == "running":
		return "Ring %d / %d     %.1f s" % [race_index + 1, race_rings.size(), RACE_LIMIT - race_time]
	elif race_state == "armed":
		return "Ring Race: sail through the first golden ring!"
	return ""


func _talk_shop(row := -1) -> void:
	var options: Array = []
	var actions: Array = []
	if shop_hearts < 2:
		options.append("Vigor Charm  (60 doubloons)")
		actions.append("heart")
	if not swift_sail:
		options.append("Swift Sail  (80 doubloons)")
		actions.append("sail")
	if not has_bombs:
		options.append("Bomb Bag with 10 bombs  (70 doubloons)")
		actions.append("bombbag")
	elif bombs < bomb_cap():
		options.append("Refill bombs to %d  (20 doubloons)" % bomb_cap())
		actions.append("bombs")
	if planks < plank_cap():
		options.append("Bundle of 5 planks  (20 doubloons, you have %d / %d)" % [planks, plank_cap()])
		actions.append("planks")
	if pearls >= 1 and chain_shot < AMMO_CAP:
		options.append("5 chain shot  (30 doubloons, you have %d / %d)" % [chain_shot, AMMO_CAP])
		actions.append("chain")
	if tonics < TONIC_MAX:
		options.append("Revive Tonic  (50 doubloons, you have %d / %d)" % [tonics, TONIC_MAX])
		actions.append("tonic")
	if not weapons.owned.has("Crossbow"):
		options.append("Crossbow  (150 doubloons)")
		actions.append("crossbow")
	elif not weapons.owned.has("Blunderbuss"):
		options.append("Blunderbuss  (240 doubloons)")
		actions.append("blunderbuss")
	options.append("Sail dyes...")
	actions.append("dyes")
	options.append("Hats...")
	actions.append("hats")
	var errands: bool = not fishing.dock_done() or not bottle_reward
	if errands:
		options.append("Any jobs going?")
		actions.append("jobs")
	options.append("Just looking, thanks")
	actions.append("none")
	if bottles.size() >= BOTTLES_TOTAL and not bottle_reward:
		bottle_reward = true
		heart_upgrades += 1
		player.max_health += 2
		player.health = player.max_health
		glass += 100
		save_game()
		play_sfx("pearl")
		open_dialog("Pell the Trader", ["All five letters! Oh, these are from my sister on the far isles. I thought they were lost forever!",
			"Please, take this. A Vigor Charm and 100 doubloons. You've earned it!"],
			[], func(_c): hud.show_message("Got a Vigor Charm and 100 doubloons!", 3.0))
		return
	if fishing.dock_done() and not fish_reward:
		fish_reward = true
		glass += 120
		save_game()
		play_sfx("pearl")
		open_dialog("Pell the Trader", ["Is that... a full fish log? Sardine, Snapper, Moonfish AND a Golden Galefish!",
			"You're a true angler. Here, 120 doubloons for that log. Worth every piece!"],
			[], func(_c): hud.show_message("Got 120 doubloons for the fish log!", 3.0))
		return
	var intro := "Welcome, welcome! Pell's Goods, finest on the isles. What'll it be?"
	if row >= 0:
		intro = "Sold! Anything else?"
	elif row == -2:
		intro = "Anything else?"
	var again := func(at: int): _talk_shop.call_deferred(at)
	open_dialog("Pell the Trader", [intro],
		options, func(choice):
			var act: String = actions[choice]
			var paid := glass
			if act == "jobs":
				_talk_jobs()
			elif act == "heart":
				_buy(60, func():
					heart_upgrades += 1
					shop_hearts += 1
					player.max_health += 2
					player.health = player.max_health
					hud.show_message("Vigor Charm bought! Max health up.", 3.0))
			elif act == "sail":
				_buy(80, func():
					swift_sail = true
					boat.speed_mult = 1.35
					hud.show_message("Swift Sail fitted! Your boat is faster.", 3.0))
			elif act == "bombbag":
				_buy(70, func():
					has_bombs = true
					bombs = bomb_cap()
					hud.show_message("Bomb Bag! Press G to throw a bomb.\nCracked boulders hide secrets. Stand back!", 4.0))
			elif act == "crossbow":
				_buy(150, _gun_bought.bind("Crossbow"))
			elif act == "blunderbuss":
				_buy(240, _gun_bought.bind("Blunderbuss"))
			elif act == "dyes":
				_dye_menu.call_deferred(0)
			elif act == "hats":
				_hat_menu.call_deferred(0)
			elif act == "tonic":
				_buy(50, _tonic_bought)
			elif act == "chain":
				_buy(30, func():
					chain_shot = mini(chain_shot + 5, AMMO_CAP)
					hud.show_message("Chain shot: %d. In the boat, press B to load it.\nIt shreds sails and slows ships to a crawl." % chain_shot, 3.5))
			elif act == "planks":
				_buy(20, func():
					planks = mini(planks + 5, plank_cap())
					hud.show_message("Planks: %d. Hold H in the boat to patch a hole." % planks, 3.0))
			elif act == "bombs":
				_buy(20, func():
					bombs = bomb_cap()
					hud.show_message("Bombs refilled!", 2.0))
			if glass < paid:
				again.call(choice))
	if row != -1:
		hud.dialog_choice = clampi(row, 0, options.size() - 1)


func _talk_jobs() -> void:
	var pages: Array = []
	if not fishing.dock_done():
		pages.append("Fish off the end of the dock! There are %d kinds, and you've shown me %d. Bring me the lot and I'll pay well. Moonfish only bite at night." % [FishingScript.DOCK.size(), FishingScript.DOCK.filter(func(k): return fish_log.has(k)).size()])
	if not bottle_reward:
		letters_known = true
		pages.append("And, psst: my sister's letters, %d of them, went overboard in bottles. You've found %d. Bring me all of them and I'll make it worth your while. I'll mark them on your chart." % [BOTTLES_TOTAL, bottles.size()])
	open_dialog("Pell the Trader", pages, [], func(_c): _talk_shop.call_deferred(-2))


func hat_unlocked(n: String) -> bool:
	if n == "Tricorn":
		return flagship_beaten
	if n == "Gale Crown":
		return golden
	return hats_owned.has(n)


func apply_hat() -> void:
	if hat != "" and not hat_unlocked(hat):
		hat = ""
	player.set_hat(hat)


func _hat_menu(row := -1) -> void:
	## row: which line to start on. Opened from Pell's list it is 0 or more, and
	## backing out returns there.
	var options: Array = []
	var actions: Array = []
	for n in Wardrobe.HATS:
		if hat_unlocked(n):
			options.append(("Wear the %s" % n) + ("  (now)" if n == hat else ""))
			actions.append(["use", n])
		elif HAT_PRICES.has(n):
			options.append("%s  (%d doubloons)" % [n, HAT_PRICES[n]])
			actions.append(["buy", n])
	if hat != "":
		options.append("Take off your hat")
		actions.append(["use", ""])
	options.append("Never mind")
	actions.append(["none", ""])
	var lines := ["Hats! Every sailor needs one. Own it once, wear it any time."]
	if row > 0:
		lines = ["Suits you! Another?"]
	elif not flagship_beaten or not golden:
		lines.append("Rumour has it the Redsail captain wears a fine tricorn... and a crown waits for whoever finishes every last task on the isles.")
	open_dialog("Pell the Trader", lines, options, _hat_pick.bind(actions, row >= 0))
	hud.dialog_choice = clampi(row, 0, options.size() - 1)


func _hat_pick(choice: int, actions: Array, in_shop := false) -> void:
	if choice < 0 or choice >= actions.size():
		return
	var act: Array = actions[choice]
	if act[0] == "use":
		hat = act[1]
		apply_hat()
		play_sfx("chime")
		save_game()
	elif act[0] == "buy":
		if glass < HAT_PRICES[act[1]]:
			in_shop = false
		_buy(HAT_PRICES[act[1]], _hat_bought.bind(act[1]))
	if in_shop:
		if act[0] == "none":
			_talk_shop.call_deferred(-2)
		else:
			_hat_menu.call_deferred(maxi(choice, 1))


func _gun_bought(gun: String) -> void:
	weapons.give(gun)
	hud.show_message("You got the %s!\n%s\nHold right click to aim, 1-7 to switch guns." % [gun.to_upper(), WeaponsScript.SPECS[gun].desc], 4.5)


func _tonic_bought() -> void:
	tonics += 1
	hud.show_message("Revive Tonic bought! If your health runs out, it brings you right back.", 3.5)


func _hat_bought(n: String) -> void:
	if not hats_owned.has(n):
		hats_owned.append(n)
	hat = n
	apply_hat()
	hud.show_message("You bought the %s!" % n, 2.5)


func apply_sail() -> void:
	if sail_dye == "Golden" and golden:
		boat.set_golden(true)
	elif sail_dye == "Corsair" and bounty_claimed:
		boat.set_sail(PRIZE_DYE[0], PRIZE_DYE[1])
	elif sail_dye == "Trader" and voyages_done >= VOYAGE_GOAL:
		boat.set_sail(TRADER_DYE[0], TRADER_DYE[1])
	elif sail_dye == "Hunter" and wanted_done.size() >= WANTED.size():
		boat.set_sail(HUNTER_DYE[0], HUNTER_DYE[1])
	elif sail_dye == "Castaway" and caches_dug >= CachesScript.GOAL:
		boat.set_sail(CASTAWAY_DYE[0], CASTAWAY_DYE[1])
	elif sail_dye == "Deepwell":
		boat.set_sail(DEEP_DYE[0], DEEP_DYE[1])
	elif sail_dye == "Chequers":
		boat.set_sail(Color(0.95, 0.94, 0.90), Color(0.13, 0.13, 0.17))
	elif sail_dye == "Skyline":
		boat.set_sail(Color(0.62, 0.84, 0.96), Color(0.98, 0.62, 0.40))
	elif sail_dye == "Rosette":
		boat.set_sail(Color(0.96, 0.93, 0.84), Color(0.16, 0.46, 0.50))
	elif sail_dye == "Good Neighbour":
		boat.set_sail(Color(0.96, 0.80, 0.52), Color(0.80, 0.34, 0.36))
	elif sail_dye == "White Ensign":
		boat.set_sail(ENSIGN_DYE[0], ENSIGN_DYE[1])
	elif sail_dye == "Lifeline" and castaways_saved >= 3:
		boat.set_sail(LIFELINE_DYE[0], LIFELINE_DYE[1])
	elif SAIL_DYES.has(sail_dye):
		boat.set_sail(SAIL_DYES[sail_dye][0], SAIL_DYES[sail_dye][1])


func _dye_menu(row := -1) -> void:
	var options: Array = []
	var actions: Array = []
	var names: Array = SAIL_DYES.keys()
	if golden:
		names.append("Golden")
	if bounty_claimed:
		names.append("Corsair")
	if voyages_done >= VOYAGE_GOAL:
		names.append("Trader")
	if wanted_done.size() >= WANTED.size():
		names.append("Hunter")
	if caches_dug >= CachesScript.GOAL:
		names.append("Castaway")
	if castaways_saved >= 3:
		names.append("Lifeline")
	if tide.beaten:
		names.append("White Ensign")
	if regatta.won_all():
		names.append("Chequers")
	if stair.best >= 15:
		names.append("Deepwell")
	if heights.done.size() >= HeightsScript.TOPS.size():
		names.append("Skyline")
	if favours.done.size() >= FavoursScript.ENOUGH:
		names.append("Good Neighbour")
	for n in names:
		if n == "Classic" or n == "Golden" or n == "Corsair" or n == "Trader" or n == "Hunter" or n == "Castaway" or n == "Lifeline" or n == "White Ensign" or n == "Good Neighbour" or n == "Skyline" or n == "Rosette" or n == "Chequers" or sail_dyes.has(n):
			options.append(("Use %s" % n) + ("  (now)" if n == sail_dye else ""))
			actions.append(["use", n])
		else:
			options.append("%s dye  (%d doubloons)" % [n, DYE_PRICE])
			actions.append(["buy", n])
	options.append("Never mind")
	actions.append(["none", ""])
	open_dialog("Pell the Trader", ["Sail dyes! Brighten up that boat of yours. Once you own a colour, you can switch back to it for free." if row <= 0 else "She'll look a picture. Another?"],
		options, func(choice):
			var act: Array = actions[choice]
			var broke: bool = act[0] == "buy" and glass < DYE_PRICE
			if act[0] == "use":
				sail_dye = act[1]
				apply_sail()
				play_sfx("chime")
				hud.show_message("Your sail is now %s!" % act[1], 2.0)
				save_game()
			elif act[0] == "buy":
				_buy(DYE_PRICE, func():
					sail_dyes.append(act[1])
					sail_dye = act[1]
					apply_sail()
					hud.show_message("%s dye bought! Your sail has a fresh new look." % act[1], 3.0))
			if row >= 0 and act[0] == "none":
				_talk_shop.call_deferred(-2)
			elif row >= 0 and not broke:
				_dye_menu.call_deferred(maxi(choice, 1)))
	hud.dialog_choice = clampi(row, 0, options.size() - 1)


func _buy(cost: int, give: Callable, seller := "Pell the Trader") -> void:
	if glass < cost:
		open_dialog(seller, ["Ah... you'll need %d more doubloons for that one." % (cost - glass)], [], func(_c):
			if seller == "Pell the Trader":
				_talk_shop.call_deferred(-2))
		return
	glass -= cost
	give.call()
	play_sfx("heart")
	save_game()


func objective_text() -> String:
	if quiet and quiet.inside:
		return quiet.objective()
	if reef and reef.inside:
		return reef.objective()
	if stair and stair.inside:
		return stair.objective()
	var race := race_hud_text()
	if race != "":
		return race
	if trials and trials.on != "":
		return trials.line()
	if gallery and gallery.state != "":
		return gallery.hud_text()
	if raid_state == "on":
		return raid_hud_text()
	if mainland and mainland.rent.on:
		return "Rent Day: %d of 6 goats safe      Lot %d of %d" % [mainland.rent.left(), maxi(mainland.rent.lot, 1), mainland.rent.lots()]
	if cargo and cargo.active():
		return cargo.hud_text()
	if castaways and castaways.active():
		return castaways.hud_text()
	if lanternmire and lanternmire.near > 0.4 and not gulper_beaten and (mire_lamps.size() > 0 or lanternmire.carried):
		return "Relight the great lanterns (%d/4)" % mire_lamps.size() if mire_lamps.size() < 4 else "Something stirs in the lantern pool..."
	if player.in_boat and game_catch.size() >= DeepScript.DECK_FISH:
		return "Deck's full of fish: sell them to Grett at Driftmarket"
	if rimehold and rimehold.near > 0.55 and not jarl_beaten and rime_seals.size() > 0:
		return "Free the rune stones (%d/3)" % rime_seals.size() if rime_seals.size() < 3 else "Face the Rime Jarl at the barrow"
	if hunts.objective() != "":
		return hunts.objective()
	if tide and tide.objective() != "":
		return tide.objective()
	if boss_defeated:
		return "The isles are at peace. Explore freely!"
	if pearls >= PEARLS_TOTAL:
		if might.storm_open():
			return "Sail NORTH to Storm Isle and defeat the Squall King"
		return "Break the storm: beat great foes (%d/%d)" % [might.toward_storm(), might.STORM_NEEDS]
	if pearls >= 1 and not has_conch:
		return "Show the Lodestone to Captain Brine on Home Isle"
	if pearls == 0:
		var first := _first_steps()
		if first != "":
			return first
	return "Find the Lodestones (%d/%d): follow the beams of light" % [pearls, PEARLS_TOTAL]


const STONES := {"east": ["Breezy Isle", Vector3(105, 0, -50)], "west": ["Stone Isle", Vector3(-110, 0, -40)], "south": ["Ruin Isle", Vector3(25, 0, 140)]}
const BRINE_AT := Vector3(12.5, 1.85, -2.2)


func _flat_from(p: Vector3) -> float:
	return Vector2(player.global_position.x - p.x, player.global_position.z - p.z).length()


func _first_steps() -> String:
	if in_cave:
		return ""
	if player.in_boat:
		return "Sail east to Breezy Isle, under the beam of light"
	if _flat_from(STONES.east[1]) < 26.0:
		return "Ride the rising wind to the top of the spire"
	if _flat_from(Vector3.ZERO) > 40.0:
		return ""
	return "Talk to Captain Brine by the dock" if brine_heard < 0 else "Board your boat at the end of the dock"


func _next_stone() -> String:
	## The Lodestone to make for: Breezy's first, then whichever is nearer.
	if not collected_pearls.has("east"):
		return "east"
	if goal_stone == "" or collected_pearls.has(goal_stone):
		goal_stone = ""
	for id in STONES:
		if collected_pearls.has(id):
			continue
		# Only change its mind when the other one is clearly closer.
		if goal_stone == "" or _flat_from(STONES[id][1]) < _flat_from(STONES[goal_stone][1]) - 40.0:
			goal_stone = id
	return goal_stone


func _objective_spot() -> Array:
	## [where, what to call it, is it a Lodestone], or [] when there is nowhere in particular to be.
	if state == "title" or in_cave or (gallery and gallery.state != ""):
		return []
	if regatta.on() and not regatta.gates.is_empty() and regatta.state != "after":
		return [regatta.next_gate(), "the next gate", false]
	if race_state != "" and race_index < race_rings.size():
		return [race_rings[race_index].global_position, "the golden ring", false]
	if mainland.rent.on:
		return mainland.rent.spot()
	if raid_state == "on":
		return [Vector3.ZERO, "Home Isle", false]
	if cargo and cargo.active():
		return [cargo.target_pos(), str(cargo.job.to), false]
	if castaways and castaways.active():
		return [castaways.target_pos(), castaways.port, false]
	if player.in_boat and game_catch.size() >= DeepScript.DECK_FISH:
		return [Vector3(DriftmarketScript.POS), "Driftmarket", false]
	if not hunts.target().is_empty():
		return hunts.target()
	if tide and not tide.target().is_empty():
		return tide.target()
	if boss_defeated:
		return []
	if pearls >= PEARLS_TOTAL:
		if might.storm_open():
			return [STORM_CENTER, "Storm Isle", false]
		var g: String = might.next_foe()
		return [] if g == "" else [might.GREAT[g][3], might.GREAT[g][1], false]
	if pearls == 0 and brine_heard < 0 and not player.in_boat and _flat_from(Vector3.ZERO) < 40.0:
		return [BRINE_AT, "Captain Brine", false]
	if pearls == 0 and not player.in_boat and _flat_from(Vector3.ZERO) < 40.0:
		return [boat.global_position, "your boat", false]
	if pearls >= 1 and not has_conch:
		return [BRINE_AT, "Home Isle", false]
	var id := _next_stone()
	if id == "":
		return []
	return [STONES[id][1], STONES[id][0], true]


func objective_target() -> Variant:
	## Where the objective line is sending you, as a Vector3, or null. For compass and chart marks.
	var spot := _objective_spot()
	return null if spot.is_empty() else spot[0]


func objective_place() -> String:
	var spot := _objective_spot()
	return "" if spot.is_empty() else spot[1]


func objective_is_stone() -> bool:
	var spot := _objective_spot()
	return not spot.is_empty() and spot[2]


func wind_alarm() -> bool:
	## True while the sailing lesson is telling you the wind is in your face; the compass flashes its no-go wedge.
	return lesson != null and lesson.tack == 1


func open_storm() -> void:
	## Three Lodestones, and enough of the great foes beaten: the wall in the north comes down.
	_spawn_storm_isle()
	_send_isles_to_ocean()
	play_sfx("thunder")
	shake_camera(0.8)
	hud.flash(Color(0.85, 0.95, 1.0, 0.6), 0.8)
	scenes.later("storm")
	hud.show_card("The Storm Breaks", "Storm Isle is open. The Squall King knows you're coming.", "Danger 6")
	save_game()


func _spawn_storm_isle() -> void:
	if storm_spawned:
		return
	storm_spawned = true
	var body := _island(STORM_CENTER, 17.0, false, "Storm Isle", StormIsleScript.LOOK)
	for a in 10:
		var ang := a * TAU / 10.0
		_rock(body, Vector3(cos(ang) * 11.5, 1.85, sin(ang) * 11.5), rng.randf_range(1.0, 1.8))
	for a in 6:
		var ang := a * TAU / 6.0 + 0.2
		_rock(body, Vector3(cos(ang) * 15.5, 0.7, sin(ang) * 15.5), rng.randf_range(1.5, 2.4))
	if not boss_defeated:
		var b := BossScript.new()
		b.main = self
		b.home = STORM_CENTER
		b.home_radius = 17.0 * 0.68
		b.size = 3.2
		b.color = Color(0.3, 0.3, 0.5)
		b.damage = 2
		b.position = STORM_CENTER + Vector3(0, 4, 0)
		add_child.call_deferred(b)
	else:
		_chest(STORM_CENTER + Vector3(0, 1.85, 0), "storm", "glass", 200)
	var scene := StormIsleScript.new()
	scene.main = self
	scene.stormy = not boss_defeated
	scene.position = STORM_CENTER
	add_child(scene)


func on_boss_defeated() -> void:
	boss_defeated = true
	won = true
	play_sfx("pearl")
	shake_camera(0.8)
	hud.flash(Color(1, 1, 1, 1), 2.0)
	hud.show_message("The Squall King is defeated!\nThe storm lifts and calm winds return to the isles.\n\nThank you for playing SEAWARD TRIALS!", 12.0)
	for c in storm_clouds:
		var tw := create_tween()
		tw.tween_property(c, "position:y", 160.0, 6.0)
		tw.tween_callback(c.queue_free)
	storm_clouds.clear()
	for i in 10:
		get_tree().create_timer(0.35 * i).timeout.connect(func():
			spawn_burst(player.global_position + Vector3(rng.randf_range(-6, 6), rng.randf_range(5, 10), rng.randf_range(-6, 6)),
				Color.from_hsv(rng.randf(), 0.6, 1.0), 30, 0.15)
			play_sfx("pop"))
	_chest(STORM_CENTER + Vector3(0, 1.85, 0), "storm", "glass", 200)
	if not credits_shown:
		credits_shown = true
		get_tree().create_timer(9.0).timeout.connect(_show_credits)
	tide.begin()
	save_game()


func _show_credits() -> void:
	if state != "play" or died_timer >= 0.0:
		get_tree().create_timer(1.0).timeout.connect(_show_credits)
		return
	if scenes.ending(_show_credits):
		return
	var mins := int(playtime / 60.0)
	open_dialog("~ Seaward Trials ~", [
		"The Squall King is defeated, and gentle winds blow across the isles once more.",
		"Captain Brine tells the tale of your voyage in every harbour. Pell even names a sail after you.",
		"Your voyage:\n  Time at sea: %d min\n  Doubloons: %d\n  Bottled letters: %d / %d\n  Sunken treasures: %d / 6\n  Vigor Charms: %d / %d" % [mins, glass, bottles.size(), BOTTLES_TOTAL, salvaged.size(), heart_upgrades, CHARMS_TOTAL],
		"Thank you for playing SEAWARD TRIALS!\nThe sea is yours. Keep exploring for anything you missed."])


func shake_camera(amount: float) -> void:
	cam_rig.shake = maxf(cam_rig.shake, amount)


func set_paused(on: bool, page := "log") -> void:
	if state == "title":
		return
	get_tree().paused = on
	hud.show_pause(on, page)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	if not on:
		save_game()


func completion() -> float:
	if crew == null or tide == null:
		return 0.0
	var chests := 0
	for id in opened_chests:
		if str(id) != "storm":
			chests += 1
	var parts := [
		[pearls, PEARLS_TOTAL], [1 if boss_defeated else 0, 1], [chests, CHEST_TOTAL],
		[rocks_broken.size(), ROCK_SPOTS.size()], [1 if arena_won else 0, 1], [1 if sky_cleared else 0, 1],
		[1 if has_boomerang else 0, 1], [1 if phantom_sunk else 0, 1], [1 if cave_cleared else 0, 1],
		[feathers.size(), FEATHER_SPOTS.size()], [1 if has_glider else 0, 1], [salvaged.size(), 6],
		[stacks_broken.size(), STACK_SPOTS.size()], [bottles.size(), BOTTLES_TOTAL], [1 if bottle_reward else 0, 1],
		[fish_log.size(), FishingScript.ORDER.size()], [1 if fish_reward else 0, 1], [1 if race_won else 0, 1],
		[1 if has_bombs else 0, 1], [1 if swift_sail else 0, 1], [shop_hearts, 2],
		[1 if quill_paid else 0, 1], [1 if tide_slain else 0, 1], [1 if many_beaten else 0, 1], [lens_lit.size(), 3], [mainland.home.size(), 6], [falls.golds(), FallsScript.HILLS.size()], [trials.won(), TrialsScript.LIST.size()], [mini(camps.taken, CampsScript.LIST.size()), CampsScript.LIST.size()], [1 if laird_beaten else 0, 1], [1 if mine_beaten else 0, 1], [1 if loft_beaten else 0, 1], [1 if moth_beaten else 0, 1], [attic.given.size(), AtticScript.LOST.size()], [reef.book.size(), ReefScript.BOOK.size()], [reef.marbles.size(), 15], [mini(fauna.met.size(), 60), 60], [benches.sat.size(), BenchesScript.LIST.size()], [indoors.houses.gifts.size(), indoors.houses.PLACES], [1 if vault_cleared else 0, 1], [fort_towers.size(), TOWER_SPOTS.size()], [1 if fort_freed else 0, 1], [1 if gallery_won else 0, 1], [1 if has_grapple else 0, 1], [1 if hold_cleared else 0, 1], [1 if reach_cleared else 0, 1], [rime_seals.size(), 3], [1 if jarl_beaten else 0, 1], [1 if has_ram else 0, 1], [mire_lamps.size(), 4], [1 if gulper_beaten else 0, 1], [1 if has_harpoon else 0, 1], [game_best.size(), 3], [figures.size(), 4], [1 if shipback_beaten else 0, 1], [mini(dice_wins, 3), 3], [mini(castaways_saved, 3), 3], [mini(voyages_done, VOYAGE_GOAL), VOYAGE_GOAL], [wanted_done.size(), WANTED.size()],
		[(1 if treasure_chart else 0) + (1 if moon_charm else 0) + (1 if nyx_heart else 0), 3],
		[crew.hired.size(), CrewScript.ORDER.size()], [boardings, 1], [1 if tide.beaten else 0, 1],
		[1 if quiet_beaten else 0, 1], [quiet_pearls.size(), 3], [1 if has_fins else 0, 1], [stair.best, 10],
		[pages.size(), DaybookScript.PAGES.size()], [1 if has_boots else 0, 1], [homestead.built.size(), HomesteadScript.PLANS.size()], [regatta.wins(), RegattaScript.COURSES.size()], [1 if lodger.saved else 0, 1], [1 if has_pane else 0, 1], [favours.done.size(), FavoursScript.LIST.size()], [galley.cooked.size(), GalleyScript.MENU.size()], [mini(hunts.total, HuntsScript.LIST.size()), HuntsScript.LIST.size()], [might.beaten(), might.GREAT.size()],
		[might.TRACKS.map(func(k): return might.grade(k)).reduce(func(a, b): return a + b, 0), might.TRACKS.size() * might.MAX_GRADE],
	]
	var got := 0.0
	var total := 0.0
	for pr in parts:
		got += minf(float(pr[0]), float(pr[1]))
		total += float(pr[1])
	return got / total


func _check_completion() -> void:
	if golden or completion() < 0.999:
		return
	golden = true
	sail_dye = "Golden"
	apply_sail()
	hat = "Gale Crown"
	apply_hat()
	play_sfx("pearl")
	hud.flash(Color(1.0, 0.9, 0.5, 0.7), 1.2)
	open_dialog("Seaward Trials", ["100% complete! Every lodestone, chest, feather, fish and secret of the isles is yours.",
		"The winds themselves salute you. Your sail now shines GOLD, and the Gale Crown is yours to wear. Thank you for playing!"])


func progress_rows() -> Array:
	## [group, name, how it stands, met]. The log only shows a row once you have
	## met the thing: been there, own it, begun it, or heard somebody name it.
	var chests := 0
	for id in opened_chests:
		if str(id) != "storm":
			chests += 1
	var mins := int(playtime / 60.0)
	var wares := (1 if treasure_chart else 0) + (1 if moon_charm else 0) + (1 if nyx_heart else 0)
	var been := func(n: String) -> bool: return visited.has(n) or rumours.has(n)
	return [
		["", "Completion", "%d%%" % int(floor(completion() * 100.0)), true],
		["", "Lodestones", "%d / %d" % [pearls, PEARLS_TOTAL], true],
		["", "Isles charted", "%d / %d" % [CHART_ISLES.filter(func(n): return visited.has(n)).size(), CHART_ISLES.size()], true],
		["", "Treasure chests", "%d / %d" % [chests, CHEST_TOTAL], true],
		["Voyage", "Tide Conch", "found", has_conch],
		["Voyage", "Bomb Bag", "%d bombs" % bombs, has_bombs],
		["Voyage", "Gale Boomerang", "found", has_boomerang],
		["Voyage", "Grapple Hook", "found", has_grapple],
		["Voyage", "Gale Cave", "cleared" if cave_cleared else "not cleared", cave_cleared or cave_door_open or has_small_key],
		["Voyage", "Emberwick vault", "open" if ember_solved else "shut", ember_solved or visited.has("Emberwick Isle")],
		["Voyage", "Tidewell Vault", "cleared" if vault_cleared else "open", vault_cleared or vault_open],
		["Voyage", "Rigger's Hold", "cleared" if hold_cleared else "open", has_grapple],
		["Voyage", "Lenswick's lights", "%d / 3" % lens_lit.size(), visited.has("Lenswick")],
		["Voyage", "Ishbel's goats", "%d / 6 home" % mainland.home.size(), mainland.met],
		["Collections", "Acquaintances", "%d / %d" % [fauna.met.size(), fauna.total], fauna.met.size() > 0],
		["Collections", "Lookouts climbed", "%d / %d" % [trimmings.climbed.size(), TrimmingsScript.VIEWS.size()], not trimmings.climbed.is_empty()],
		["Collections", "Benches sat on", "%d / %d" % [benches.sat.size(), BenchesScript.LIST.size()], benches.sat.size() > 0],
		["Collections", "Housewarming presents", "%d / %d" % [indoors.houses.gifts.size(), indoors.houses.PLACES], indoors.houses.been.size() > 0],
		["Collections", "Scenes seen", "%d / %d" % [scenes.reels.seen().size(), scenes.reels.TITLES.size()], scenes.reels.seen().size() > 0],
		["Collections", "Nettie's book", "%d / %d" % [reef.book.size(), ReefScript.BOOK.size()], reef.bucket > 0],
		["Collections", "Nettie's marbles", "%d / 15" % reef.marbles.size(), reef.bucket > 0],
		["Voyage", "Things out of the Attic", "%d / %d given back" % [attic.given.size(), AtticScript.LOST.size()], attic.seen],
		["Voyage", "Muckle's Mine", "closed for good" if mine_beaten else "under new management", mine_beaten or mine_engine],
		["Voyage", "The Underforge", "shut down" if forge_beaten else "still running", forge_beaten or forge_bridge or visited.has("Emberwick Isle")],
		["Voyage", "Redsail Fort", "freed" if fort_freed else "%d / 3 towers" % fort_towers.size(), fort_freed or fort_towers.size() > 0 or been.call("Redsail Fort")],
		["Voyage", "Wreckers' Reach", "cleared" if reach_cleared else "held by wreckers", reach_cleared or visited.has("Wreckers' Reach")],
		["Voyage", "Rune stones", "%d / 3 freed" % rime_seals.size(), rime_seals.size() > 0 or visited.has("Rimehold")],
		["Voyage", "Great lanterns", "%d / 4 lit" % mire_lamps.size(), mire_lamps.size() > 0 or visited.has("Lanternmire")],
		["Voyage", "Sky Temple", "cleared" if sky_cleared else "not reached", sky_cleared or (has_glider and been.call("Windspire Islet"))],
		["Voyage", "Cargo voyages", "%d  (trusted)" % voyages_done if voyages_done >= VOYAGE_GOAL else "%d / %d" % [voyages_done, VOYAGE_GOAL], voyages_done > 0],
		["Voyage", "Castaways rescued", "%d" % castaways_saved if castaways_saved >= 3 else "%d / 3" % castaways_saved, castaways_saved > 0],
		["Voyage", "Crew", "%d / %d" % [crew.hired.size(), CrewScript.ORDER.size()], not crew.hired.is_empty()],
		["Voyage", "Prizes taken", "%d" % prizes, prizes > 0],
		["Foes", "Ships boarded", "%d" % boardings, boardings > 0],
		["Foes", "The Redsail Tide", "turned back" if tide.beaten else "%d / %d flags" % [mini(tide.flags, TideScript.FLAGS_NEEDED), TideScript.FLAGS_NEEDED], tide.on or tide.beaten],
		["Voyage", "Merchants rescued", "%d" % merchant_rescues, merchant_rescues > 0],
		["Foes", "Brawler's Ring", "gauntlet champion" if gauntlet_won else ("champion" if arena_won else "not won"), arena_won or visited.has("Brawler's Ring")],
		["Foes", "Pirate sloops sunk", "%d%s" % [sloops_sunk, "" if bounty_claimed else " / %d" % BOUNTY_GOAL], sloops_sunk > 0],
		["Foes", "Wanted captains sunk", "%d / %d" % [wanted_done.size(), WANTED.size()], wanted_done.size() > 0 or wanted_active != ""],
		["Foes", "Captain Redmane", "beaten" if flagship_beaten else "at large", flagship_beaten or bounty_claimed],
		["Foes", "Phantom Ship", "sunk", phantom_sunk],
		["Foes", "Tidecoil", "slain", tide_slain],
		["Foes", "Old Many", "beaten", many_beaten],
		["Foes", "The Rime Jarl", "beaten", jarl_beaten],
		["Foes", "Old Gulper", "beaten", gulper_beaten],
		["Foes", "The Sexton", "evicted", quiet_beaten],
		["Foes", "The Laird", "sat down", laird_beaten],
		["Foes", "The Adjudicator", "having a go", judge_beaten],
		["Foes", "Air Commodore Loft", "living in a cellar", loft_beaten],
		["Foes", "Mothilda", "sat down with a jumper", moth_beaten],
		["Foes", "Redsail camps yours", "%d / %d%s" % [camps.mine.size(), CampsScript.LIST.size(), "" if camps.taken <= camps.mine.size() else "  (%d taken in all)" % camps.taken], camps.taken > 0],
		["Foes", "Raids on the Overhang seen off", "%d" % airship.raids, airship.raids > 0],
		["Foes", "Rent Days seen off", "%d  (most goats kept: %d)" % [mainland.rent.level, mainland.rent.best], mainland.rent.level > 0],
		["Foes", "The Stair", "floor %d" % stair.best, stair.best > 0],
		["Collections", "Built on the Plot", "%d / %d" % [homestead.built.size(), HomesteadScript.PLANS.size()], homestead.owned],
		["Collections", "Daybook pages", "%d / %d" % [pages.size(), DaybookScript.PAGES.size()], not pages.is_empty()],
		["Voyage", "The Seaward Trials", "%d / %d  (%d gold)" % [trials.won(), TrialsScript.LIST.size(), trials.golds()], trials.met],
		["Collections", "Golds for falling off things", "%d / %d" % [falls.golds(), FallsScript.HILLS.size()], not falls.best.is_empty()],
		["Collections", "Meals cooked", "%d / %d" % [galley.cooked.size(), GalleyScript.MENU.size()], not galley.cooked.is_empty()],
		["Collections", "Favours done", "%d / %d" % [favours.done.size(), FavoursScript.LIST.size()], not favours.done.is_empty() or not favours.active.is_empty()],
		["Foes", "Grudges settled", "%d" % arena.wins.values().reduce(func(a, b): return int(a) + int(b), 0), not arena.wins.is_empty()],
		["Foes", "Scores settled at sea", "%d / %d" % [bell.settled(), BellScript.FOES.size()], bell.seen or bell.settled() > 0],
		["Foes", "Great foes", "%d / %d" % [might.beaten(), might.GREAT.size()], might.beaten() > 0],
		["Foes", "Hunts", "%d" % hunts.total if hunts.total >= HuntsScript.LIST.size() else "%d / %d" % [hunts.total, HuntsScript.LIST.size()], hunts.total > 0 or visited.has("Clinker's Rock")],
		["Collections", "Pearls from the Quiet", "%d / 3" % quiet_pearls.size(), not quiet_pearls.is_empty()],
		["Foes", "Old Shipback", "sunk", shipback_beaten],
		["Collections", "Sky Feathers", "%d / %d" % [feathers.size(), FEATHER_SPOTS.size()], feathers_known or feathers.size() > 0],
		["Collections", "Letters in bottles", "%d / %d" % [bottles.size(), BOTTLES_TOTAL], letters_known or bottles.size() > 0],
		["Collections", "Fish log", "%d / %d" % [fish_log.size(), FishingScript.ORDER.size()], fish_log.size() > 0],
		["Collections", "Big fish", "%d / 3" % game_best.size(), has_harpoon],
		["Collections", "Figureheads", "%d / 4" % figures.size(), figures.size() > 0],
		["Collections", "Moonlit wares", "%d / 3" % wares, wares > 0],
		["Collections", "Sunken treasure", "%d / 6" % salvaged.size(), salvaged.size() > 0],
		["Collections", "Cracked boulders", "%d / %d" % [rocks_broken.size(), ROCK_SPOTS.size()], rocks_broken.size() > 0],
		["Collections", "Cracked sea stacks", "%d / %d" % [stacks_broken.size(), STACK_SPOTS.size()], stacks_broken.size() > 0],
		["Collections", "Cannon Gallery best", "%d" % gallery_best, gallery_best > 0],
		["Voyage", "The Lodger", "Lamp lit, dinner cancelled" if lodger.saved else ("Lamp lit" if lodger.lamp else "Lamp out"), visited.has("The Lodger")],
		["Collections", "Cairns with your stone on", "%d / %d" % [heights.done.size(), HeightsScript.TOPS.size()], not heights.done.is_empty()],
		["Collections", "Regatta courses won", "%d / %d" % [regatta.wins(), RegattaScript.COURSES.size()], not regatta.best.is_empty()],
		["Collections", "Ring Race best", "%.1f s" % race_best, race_best > 0.0],
		["", "Time played", "%dh %02dm" % [mins / 60, mins % 60], true],
	]


func set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)


func set_setting(key: String, v: float) -> void:
	if key == "low_gfx":
		key = "gfx"
		v = 0.0 if v > 0.5 else 1.0
	settings[key] = v
	if key == "sens":
		cam_rig.sensitivity = v
	elif key == "invert_y":
		cam_rig.invert_y = v > 0.5
	elif key == "gfx":
		_apply_gfx(int(v))
	else:
		var idx := AudioServer.get_bus_index(key)
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.001)))


func _apply_gfx(level: int) -> void:
	## 0 low, 1 medium, 2 high. Words and maps stay sharp at every level: only
	## the 3D picture is drawn smaller and stretched.
	sun.shadow_enabled = level > 0
	sun.directional_shadow_max_distance = 80.0 if level > 1 else 50.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level > 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	get_viewport().msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][level]
	get_viewport().mesh_lod_threshold = [4.0, 2.5, 1.5][level]
	env.glow_enabled = level > 0
	if not get_window().size_changed.is_connected(_fit_gfx):
		get_window().size_changed.connect(_fit_gfx)
	_fit_gfx()


func _fit_gfx() -> void:
	var level := int(settings.get("gfx", 1.0))
	var tall := float(maxi(get_window().size.y, 1))
	get_viewport().scaling_3d_scale = minf(0.75, 720.0 / tall) if level == 0 else clampf((1440.0 if level > 1 else 900.0) / tall, 0.5, 1.0)


func save_settings() -> void:
	## From the title screen: keep a voyage already on disk, change only its settings.
	if not has_save or not FileAccess.file_exists(SAVE_PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		return
	data["settings"] = settings
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func save_game() -> void:
	if state == "play" and not golden and completion() >= 0.999:
		_check_completion.call_deferred()
	if crew != null and tide != null:
		fleet_saved = {"crew": crew.pack(), "tide": tide.pack(), "boardings": boardings, "prizes": prizes, "spared": spared}
	var data := {
		"fleet": fleet_saved, "papers": renown.pack(), "trials": trials.pack(), "trimmings": trimmings.pack(), "might": might.pack(), "hunts": hunts.pack(), "galley": galley.pack(), "favours": favours.pack(), "homestead": homestead.pack(), "outfit": outfit, "regatta": regatta.pack(), "bell": bell.pack(), "heights": heights.pack(), "mainland": mainland.pack(), "falls": falls.pack(), "camps": camps.pack(), "theatre": theatre.pack(), "crumb": crumb.pack(), "balloon": balloon.pack(), "airship": airship.pack(), "attic": attic.pack(), "reef": reef.pack(), "fauna": fauna.pack(), "benches": benches.pack(), "indoors": indoors.pack(), "mine_beaten": mine_beaten, "mine_engine": mine_engine, "mine_kegs": mine_kegs, "has_rifling": has_rifling, "lodger": lodger.pack(), "has_pane": has_pane, "day_count": day_count, "grudges": grudge_wins if arena == null else arena.pack(), "forge_beaten": forge_beaten, "many_beaten": many_beaten, "lens_lit": lens_lit, "pages": pages, "has_boots": has_boots, "forge_bridge": forge_bridge, "has_regulator": has_regulator, "quiet_beaten": quiet_beaten, "quiet_pearls": quiet_pearls, "has_fins": has_fins, "stair_best": stair.best if stair else stair_best,
		"glass": glass, "pearls": collected_pearls, "chests": opened_chests,
		"heart_upgrades": heart_upgrades, "swift_sail": swift_sail,
		"shop_hearts": shop_hearts, "bottles": bottles, "bottle_reward": bottle_reward, "letters_known": letters_known,
		"salvaged": salvaged, "playtime": playtime, "moon_day": moon_day, "credits_shown": credits_shown,
		"race_best": race_best, "race_won": race_won,
		"fish_log": fish_log, "fish_reward": fish_reward, "has_boomerang": has_boomerang, "has_grapple": has_grapple, "phantom_sunk": phantom_sunk, "tide_slain": tide_slain, "vault_open": vault_open, "vault_wall_open": vault_wall_open, "vault_bridge": vault_bridge, "vault_key": vault_key, "vault_door_open": vault_door_open, "vault_cleared": vault_cleared, "hold_key": hold_key, "hold_door_open": hold_door_open, "hold_cleared": hold_cleared, "sloops_sunk": sloops_sunk, "bounty_claimed": bounty_claimed, "merchant_rescues": merchant_rescues, "flagship_beaten": flagship_beaten, "ember_solved": ember_solved, "reach_cleared": reach_cleared, "rime_seals": rime_seals, "jarl_beaten": jarl_beaten, "has_ram": has_ram, "gauntlet_won": gauntlet_won, "mire_lamps": mire_lamps, "gulper_beaten": gulper_beaten, "has_harpoon": has_harpoon, "game_catch": game_catch, "game_best": game_best, "game_sold": game_sold, "angler_paid": angler_paid, "star_iron": star_iron, "stars_total": stars_total, "figures": figures, "figure": figure, "shipback_beaten": shipback_beaten, "has_broadside": has_broadside, "dice_wins": dice_wins, "castaways_saved": castaways_saved, "voyages_done": voyages_done, "wanted_done": wanted_done, "wanted_active": wanted_active, "cargo_rolls": cargo_rolls, "cargo_job": cargo.job if cargo else {}, "boat_at": [boat.global_position.x, boat.global_position.z, boat.heading] if cargo and cargo.active() else [], "caches_dug": caches_dug, "cache_dig": caches.dig if caches else {}, "brambles_burnt": brambles_burnt, "hats_owned": hats_owned, "guns": weapons.owned, "gun_upgrades": weapons.upgraded, "gun": weapons.current, "tonics": tonics, "planks": planks, "chain_shot": chain_shot, "fire_shot": fire_shot, "ironbound": ironbound, "has_jib": has_jib, "has_pump": has_pump, "deep_hold": deep_hold, "has_deckhand": has_deckhand, "hat": hat, "moon_charm": moon_charm, "treasure_chart": treasure_chart, "nyx_heart": nyx_heart, "big_bag": big_bag, "fort_towers": fort_towers, "fort_freed": fort_freed, "gallery_best": gallery_best, "gallery_won": gallery_won, "raid_done": raid_done, "sail_dyes": sail_dyes, "sail_dye": sail_dye, "has_small_key": has_small_key, "cave_door_open": cave_door_open, "cave_cleared": cave_cleared, "feathers": feathers, "feathers_known": feathers_known, "wren_paid": wren_paid, "has_glider": has_glider, "stacks_broken": stacks_broken, "has_bombs": has_bombs, "bombs": bombs, "rocks_broken": rocks_broken, "arena_won": arena_won, "sky_cleared": sky_cleared, "golden": golden, "has_conch": has_conch, "quill_paid": quill_paid, "visited": visited, "rumours": rumours, "sword_level": sword_level,
		"boss_defeated": boss_defeated, "settings": settings,
		"sail_lesson": sail_lesson, "brine_heard": brine_heard, "tips_told": tips_told,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func _bring_voyage_over() -> void:
	## Older versions kept their voyages in a folder with another name. Fetches yours, the first time only, and
	## leaves the old one where it is.
	var mark := "user://moved_in"
	if FileAccess.file_exists(mark):
		return
	var f := FileAccess.open(mark, FileAccess.WRITE)
	if f:
		f.store_string("yes")
		f.close()
	var old := ProjectSettings.globalize_path("user://").path_join("../Gale Isles/gale_isles_save.json").simplify_path()
	if FileAccess.file_exists(old) and not FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(old, ProjectSettings.globalize_path(SAVE_PATH))


func _load_game() -> void:
	_bring_voyage_over()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	has_save = true
	glass = int(data.get("glass", 0))
	collected_pearls = data.get("pearls", [])
	pearls = collected_pearls.size()
	opened_chests = data.get("chests", [])
	heart_upgrades = int(data.get("heart_upgrades", 0))
	shop_hearts = int(data.get("shop_hearts", 0))
	bottles = data.get("bottles", [])
	bottle_reward = bool(data.get("bottle_reward", false))
	letters_known = bool(data.get("letters_known", false))
	salvaged = data.get("salvaged", [])
	playtime = float(data.get("playtime", 0.0))
	moon_day = int(data.get("moon_day", 2))
	credits_shown = bool(data.get("credits_shown", false))
	race_best = float(data.get("race_best", 0.0))
	race_won = bool(data.get("race_won", false))
	fish_log = data.get("fish_log", {})
	fish_reward = bool(data.get("fish_reward", false))
	has_boomerang = bool(data.get("has_boomerang", false))
	has_grapple = bool(data.get("has_grapple", false))
	hold_key = bool(data.get("hold_key", false))
	hold_door_open = bool(data.get("hold_door_open", false))
	hold_cleared = bool(data.get("hold_cleared", false))
	forge_beaten = bool(data.get("forge_beaten", false))
	mine_beaten = bool(data.get("mine_beaten", false))
	mine_engine = bool(data.get("mine_engine", false))
	mine_kegs = int(data.get("mine_kegs", 0))
	has_rifling = bool(data.get("has_rifling", false))
	forge_bridge = bool(data.get("forge_bridge", false))
	has_regulator = bool(data.get("has_regulator", false))
	sloops_sunk = int(data.get("sloops_sunk", 0))
	bounty_claimed = bool(data.get("bounty_claimed", false))
	merchant_rescues = int(data.get("merchant_rescues", 0))
	flagship_beaten = bool(data.get("flagship_beaten", false))
	ember_solved = bool(data.get("ember_solved", false))
	reach_cleared = bool(data.get("reach_cleared", false))
	rime_seals = data.get("rime_seals", [])
	jarl_beaten = bool(data.get("jarl_beaten", false))
	has_ram = bool(data.get("has_ram", false))
	gauntlet_won = bool(data.get("gauntlet_won", false))
	mire_lamps = data.get("mire_lamps", [])
	gulper_beaten = bool(data.get("gulper_beaten", false))
	for k in ["has_harpoon", "angler_paid", "shipback_beaten", "has_broadside"]:
		set(k, bool(data.get(k, false)))
	for k in ["game_sold", "star_iron", "stars_total", "dice_wins"]:
		set(k, int(data.get(k, 0)))
	game_catch = data.get("game_catch", [])
	game_best = data.get("game_best", {})
	figures = data.get("figures", [])
	figure = str(data.get("figure", "Seabird"))
	castaways_saved = int(data.get("castaways_saved", 0))
	brambles_burnt = data.get("brambles_burnt", [])
	hats_owned = data.get("hats_owned", [])
	weapons.owned = data.get("guns", ["Flintlock"])
	weapons.upgraded = data.get("gun_upgrades", [])
	weapons.current = str(data.get("gun", "Flintlock"))
	if bool(data.get("quill_paid", false)) and not weapons.owned.has("Gale Blaster"):
		weapons.owned.append("Gale Blaster")
	if not weapons.owned.has(weapons.current):
		weapons.current = weapons.owned[0]
	tonics = int(data.get("tonics", 0))
	planks = int(data.get("planks", 8))
	voyages_done = int(data.get("voyages_done", 0))
	chain_shot = int(data.get("chain_shot", 0))
	wanted_done = data.get("wanted_done", [])
	wanted_active = str(data.get("wanted_active", ""))
	fire_shot = int(data.get("fire_shot", 0))
	cargo_rolls = int(data.get("cargo_rolls", 0))
	caches_dug = int(data.get("caches_dug", 0))
	cache_saved = data.get("cache_dig", {})
	if typeof(cache_saved) != TYPE_DICTIONARY or not cache_saved.has("x"):
		cache_saved = {}
	cargo_saved = data.get("cargo_job", {})
	if typeof(cargo_saved) != TYPE_DICTIONARY:
		cargo_saved = {}
	var at = data.get("boat_at", [])
	boat_saved = at if typeof(at) == TYPE_ARRAY and at.size() == 3 else []
	ironbound = bool(data.get("ironbound", false))
	has_jib = bool(data.get("has_jib", false))
	has_pump = bool(data.get("has_pump", false))
	deep_hold = bool(data.get("deep_hold", false))
	has_deckhand = bool(data.get("has_deckhand", false))
	quiet_beaten = bool(data.get("quiet_beaten", false))
	has_fins = bool(data.get("has_fins", false))
	stair_best = int(data.get("stair_best", 0))
	quiet_pearls = data.get("quiet_pearls", []).map(func(v): return int(v))
	var papers: Variant = data.get("papers", {})
	renown.unpack(papers if typeof(papers) == TYPE_DICTIONARY else {})
	var strong: Variant = data.get("might", {})
	might.unpack(strong if typeof(strong) == TYPE_DICTIONARY else {})
	var papers_up: Variant = data.get("hunts", {})
	hunts.unpack(papers_up if typeof(papers_up) == TYPE_DICTIONARY else {})
	var meals: Variant = data.get("galley", {})
	galley.unpack(meals if typeof(meals) == TYPE_DICTIONARY else {})
	day_count = int(data.get("day_count", 1))
	outfit = str(Wardrobe.coat(str(data.get("outfit", ""))).id)
	var plot: Variant = data.get("homestead", {})
	homestead.unpack(plot if typeof(plot) == TYPE_DICTIONARY else {})
	has_pane = bool(data.get("has_pane", false))
	var crab: Variant = data.get("lodger", {})
	lodger.unpack(crab if typeof(crab) == TYPE_DICTIONARY else {})
	var cups: Variant = data.get("regatta", {})
	regatta.unpack(cups if typeof(cups) == TYPE_DICTIONARY else {})
	var knells: Variant = data.get("bell", {})
	bell.unpack(knells if typeof(knells) == TYPE_DICTIONARY else {})
	var moor: Variant = data.get("mainland", {})
	mainland.unpack(moor if typeof(moor) == TYPE_DICTIONARY else {})
	var tents: Variant = data.get("camps", {})
	camps.unpack(tents if typeof(tents) == TYPE_DICTIONARY else {})
	var bills = data.get("theatre", {})
	theatre.unpack(bills if typeof(bills) == TYPE_DICTIONARY else {})
	var kid = data.get("crumb", {})
	crumb.unpack(kid if typeof(kid) == TYPE_DICTIONARY else {})
	var bag = data.get("balloon", {})
	balloon.unpack(bag if typeof(bag) == TYPE_DICTIONARY else {})
	var ship: Variant = data.get("airship", {})
	airship.unpack(ship if typeof(ship) == TYPE_DICTIONARY else {})
	var junk: Variant = data.get("attic", {})
	attic.unpack(junk if typeof(junk) == TYPE_DICTIONARY else {})
	var wet: Variant = data.get("reef", {})
	reef.unpack(wet if typeof(wet) == TYPE_DICTIONARY else {})
	var friends: Variant = data.get("fauna", {})
	fauna.unpack(friends if typeof(friends) == TYPE_DICTIONARY else {})
	var rests: Variant = data.get("benches", {})
	benches.unpack(rests if typeof(rests) == TYPE_DICTIONARY else {})
	var homes: Variant = data.get("indoors", {})
	indoors.unpack(homes if typeof(homes) == TYPE_DICTIONARY else {})
	var drops: Variant = data.get("falls", {})
	falls.unpack(drops if typeof(drops) == TYPE_DICTIONARY else {})
	var goes: Variant = data.get("trials", {})
	trials.unpack(goes if typeof(goes) == TYPE_DICTIONARY else {})
	judge_beaten = trials.beaten
	var extras: Variant = data.get("trimmings", {})
	trimmings.unpack(extras if typeof(extras) == TYPE_DICTIONARY else {})
	var tops: Variant = data.get("heights", {})
	heights.unpack(tops if typeof(tops) == TYPE_DICTIONARY else {})
	var asks: Variant = data.get("favours", {})
	favours.unpack(asks if typeof(asks) == TYPE_DICTIONARY else {})
	var grudges: Variant = data.get("grudges", {})
	grudge_wins = grudges if typeof(grudges) == TYPE_DICTIONARY else {}
	fleet_saved = data.get("fleet", {})
	if typeof(fleet_saved) != TYPE_DICTIONARY:
		fleet_saved = {}
	boardings = int(fleet_saved.get("boardings", 0))
	prizes = int(fleet_saved.get("prizes", 0))
	spared = int(fleet_saved.get("spared", 0))
	if boat:
		boat.ironbound = ironbound
		boat.pump = has_pump
	hat = str(data.get("hat", ""))
	moon_charm = bool(data.get("moon_charm", false))
	treasure_chart = bool(data.get("treasure_chart", false))
	nyx_heart = bool(data.get("nyx_heart", false))
	phantom_sunk = bool(data.get("phantom_sunk", false))
	many_beaten = bool(data.get("many_beaten", false))
	pages = Array(data.get("pages", [])).map(func(i): return int(i))
	has_boots = bool(data.get("has_boots", false))
	lens_lit = Array(data.get("lens_lit", [])).map(func(i): return int(i))
	tide_slain = bool(data.get("tide_slain", false))
	for k in ["vault_open", "vault_wall_open", "vault_bridge", "vault_key", "vault_door_open", "vault_cleared", "big_bag"]:
		set(k, bool(data.get(k, false)))
	fort_towers = data.get("fort_towers", [])
	fort_freed = bool(data.get("fort_freed", false))
	gallery_best = int(data.get("gallery_best", 0))
	gallery_won = bool(data.get("gallery_won", false))
	raid_done = bool(data.get("raid_done", false))
	sail_dyes = data.get("sail_dyes", [])
	has_small_key = bool(data.get("has_small_key", false))
	cave_door_open = bool(data.get("cave_door_open", false))
	cave_cleared = bool(data.get("cave_cleared", false))
	feathers = data.get("feathers", [])
	feathers_known = bool(data.get("feathers_known", false))
	wren_paid = int(data.get("wren_paid", 0))
	has_glider = bool(data.get("has_glider", false))
	stacks_broken = data.get("stacks_broken", [])
	has_bombs = bool(data.get("has_bombs", false))
	bombs = int(data.get("bombs", 0))
	rocks_broken = data.get("rocks_broken", [])
	arena_won = bool(data.get("arena_won", false))
	sky_cleared = bool(data.get("sky_cleared", false))
	golden = bool(data.get("golden", false))
	sail_dye = str(data.get("sail_dye", "Golden" if golden else "Classic"))
	has_conch = bool(data.get("has_conch", false))
	quill_paid = bool(data.get("quill_paid", false))
	visited = data.get("visited", [])
	rumours = data.get("rumours", [])
	sword_level = int(data.get("sword_level", 0))
	swift_sail = bool(data.get("swift_sail", false))
	boss_defeated = bool(data.get("boss_defeated", false))
	won = boss_defeated
	# Saves from before the sailing lesson belong to people who can sail.
	var seasoned := pearls > 0 or playtime > 300.0
	sail_lesson = int(data.get("sail_lesson", LessonScript.DONE if seasoned else 0))
	brine_heard = int(data.get("brine_heard", 0 if seasoned else -1))
	for h in data.get("tips_told", []):
		tips_told.append(int(h))
	var st: Dictionary = data.get("settings", {})
	for k in st:
		settings[k] = float(st[k])
	if settings.has("low_gfx"):
		# Saves from before there were three levels.
		if settings.low_gfx > 0.5 and not st.has("gfx"):
			settings["gfx"] = 0.0
		settings.erase("low_gfx")


func save_and_quit() -> void:
	save_game()
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and state != "title":
		save_game()


# ---------------------------------------------------------------- audio

func play_swing(hit: bool, weight := "light") -> void:
	## weight: grass, light, spin, kill or charged. Heavier blows stop the clock for longer.
	play_sfx("hit" if hit and weight != "grass" else "swing")
	if not hit:
		return
	match weight:
		"light":
			_hitstop(0.05)
		"spin":
			_hitstop(0.09)
			shake_camera(0.15)
		"kill":
			_deepen_sfx(0.74)
			_hitstop(0.10)
			shake_camera(0.12)
		"charged":
			_deepen_sfx(0.82)
			_hitstop(0.12)
			shake_camera(0.3)


func _deepen_sfx(pitch: float) -> void:
	## Lowers the sound that has just been started.
	sfx_players[(sfx_index - 1 + sfx_players.size()) % sfx_players.size()].pitch_scale = pitch


var hitstop_end := 0


func _hitstop(duration: float) -> void:
	hitstop_end = maxi(hitstop_end, Time.get_ticks_msec() + int(duration * 1000.0))
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	# A longer pause that began meanwhile gets to finish.
	while Time.get_ticks_msec() < hitstop_end:
		await get_tree().process_frame
	Engine.time_scale = 1.0


func play_sfx(sfx_name: String) -> void:
	if not sfx.has(sfx_name):
		return
	var p := sfx_players[sfx_index]
	sfx_index = (sfx_index + 1) % sfx_players.size()
	p.stream = sfx[sfx_name]
	p.pitch_scale = rng.randf_range(0.93, 1.07)
	p.play()


func _gen_bubbles(each: Array, secs: float, loud: float, rate: int) -> PackedFloat32Array:
	## [when, how low, how long]. A bubble's a note that's in a hurry to get to the top.
	var out := PackedFloat32Array()
	out.resize(int(secs * rate))
	for b in each:
		var ph := 0.0
		var from := int(b[0] * rate)
		for i in int(b[2] * 2.2 * rate):
			if from + i >= out.size():
				break
			var t: float = i / float(rate) / b[2]
			ph += TAU * b[1] * (1.0 + 1.5 * pow(minf(t, 1.4), 1.6)) / rate
			out[from + i] += sin(ph) * exp(-t * 3.0) * minf(t * 14.0, 1.0) * loud
	return out


func _build_audio() -> void:
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		p.bus = "SFX"
		add_child(p)
		sfx_players.append(p)
	var rate := 22050
	sfx["swing"] = _wav(_gen_noise_sweep(0.22, 0.05, 0.45, 0.6), rate)
	sfx["wind"] = _wav(_gen_noise_sweep(1.3, 0.02, 0.12, 0.9), rate)
	var hit := PackedFloat32Array()
	for i in int(rate * 0.2):
		var t := float(i) / rate
		hit.append(sin(TAU * 130.0 * t) * exp(-t * 22.0) * 0.8 + randf_range(-1, 1) * exp(-t * 35.0) * 0.5)
	sfx["hit"] = _wav(hit, rate)
	var pop := PackedFloat32Array()
	for i in int(rate * 0.14):
		var t := float(i) / rate
		pop.append(sin(TAU * (300.0 * t + 2500.0 * t * t)) * exp(-t * 14.0) * 0.6)
	sfx["pop"] = _wav(pop, rate)
	sfx["chime"] = _wav(_gen_notes([1318.5, 1760.0], 0.06, 0.4, 0.35), rate)
	sfx["heart"] = _wav(_gen_notes([659.3, 880.0, 1108.7], 0.07, 0.5, 0.35), rate)
	sfx["pearl"] = _wav(_gen_notes([587.3, 740.0, 880.0, 1174.7, 1480.0, 1760.0], 0.11, 1.6, 0.35), rate)
	var hurt := PackedFloat32Array()
	for i in int(rate * 0.28):
		var t := float(i) / rate
		var f := lerpf(420.0, 140.0, t / 0.28)
		hurt.append((1.0 if fmod(t * f, 1.0) < 0.5 else -1.0) * 0.25 * (1.0 - t / 0.28))
	sfx["hurt"] = _wav(hurt, rate)
	var boom := PackedFloat32Array()
	var by := 0.0
	for i in int(rate * 0.6):
		var t := float(i) / rate
		by += 0.08 * (randf_range(-1, 1) - by)
		boom.append((by * 5.0 + sin(TAU * 60.0 * t) * 0.8) * exp(-t * 7.0))
	sfx["boom"] = _wav(boom, rate)
	sfx["splash"] = _wav(_gen_noise_sweep(0.45, 0.1, 0.5, 0.5), rate)
	sfx["tick"] = _wav(_gen_notes([1046.5], 0.0, 0.08, 0.2), rate)
	sfx["glug"] = _wav(_gen_bubbles([[0.0, 210.0, 0.10], [0.075, 260.0, 0.09], [0.14, 235.0, 0.10], [0.215, 330.0, 0.08], [0.28, 420.0, 0.07]], 0.42, 0.42, rate), rate)
	sfx["blub"] = _wav(_gen_bubbles([[0.0, 300.0, 0.07], [0.11, 380.0, 0.06], [0.17, 340.0, 0.06], [0.31, 470.0, 0.05], [0.39, 430.0, 0.05], [0.52, 560.0, 0.04]], 0.65, 0.13, rate), rate)
	var thunder := PackedFloat32Array()
	var ty := 0.0
	for i in int(rate * 2.0):
		var t := float(i) / rate
		ty += 0.04 * (randf_range(-1, 1) - ty)
		thunder.append(ty * 6.0 * exp(-t * 1.8) * (0.6 + 0.4 * sin(t * 23.0)))
	sfx["thunder"] = _wav(thunder, rate)
	for q in [["bell", 164.8, 3.4, 0.30], ["bell_small", 523.3, 1.9, 0.26]]:
		var toll := PackedFloat32Array()
		for i in int(rate * q[2]):
			var t := float(i) / rate
			var v := 0.0
			for h in [[0.5, 0.55, 0.9], [1.0, 1.0, 1.3], [1.19, 0.6, 1.9], [1.56, 0.35, 2.6], [2.0, 0.5, 2.8], [2.66, 0.28, 4.4], [3.76, 0.2, 7.0], [5.1, 0.12, 11.0]]:
				v += sin(TAU * q[1] * h[0] * t) * h[1] * exp(-t * h[2] * (3.4 / q[2]))
			toll.append(v * q[3])
		sfx[q[0]] = _wav(toll, rate)
	var zap := PackedFloat32Array()
	for i in int(rate * 0.28):
		var t := float(i) / rate
		zap.append(signf(sin(TAU * (90.0 + 40.0 * sin(t * 160.0)) * t)) * randf_range(0.2, 0.5) * exp(-t * 9.0))
	sfx["zap"] = _wav(zap, rate)
	var whirr := PackedFloat32Array()
	var wy := 0.0
	for i in int(rate * 0.7):
		var t := float(i) / rate
		wy += 0.25 * (randf_range(-1, 1) - wy)
		var pulse := 0.5 + 0.5 * sin(TAU * 18.0 * t)
		whirr.append(wy * 1.6 * pulse * minf(t * 12.0, 1.0) * (1.0 - t / 0.7))
	sfx["whirr"] = _wav(whirr, rate)
	var clang := PackedFloat32Array()
	for i in int(rate * 0.4):
		var t := float(i) / rate
		var v := sin(TAU * 523.0 * t) * 0.5 + sin(TAU * 1307.0 * t) * 0.3 + sin(TAU * 2213.0 * t) * 0.2
		clang.append(v * 0.4 * exp(-t * 11.0) + randf_range(-1, 1) * 0.25 * exp(-t * 60.0))
	sfx["clang"] = _wav(clang, rate)
	# A big bell that's been under water: the hum's an octave down, and the third in the middle is a sad one.
	var toll := PackedFloat32Array()
	for i in int(rate * 0.5 * 3.2):
		var t := float(i) / (rate * 0.5)
		var v := 0.0
		for q in [[49.0, 0.50, 0.8], [98.0, 0.42, 1.3], [117.6, 0.36, 1.7], [147.0, 0.20, 2.2], [196.0, 0.34, 2.6], [294.0, 0.14, 4.2], [398.0, 0.10, 6.0], [612.0, 0.07, 9.0]]:
			v += sin(TAU * q[0] * t) * q[1] * exp(-t * q[2])
		toll.append((v * 0.46 + randf_range(-1, 1) * 0.16 * exp(-t * 70.0)) * minf(t * 400.0, 1.0) * clampf((3.2 - t) * 2.0, 0.0, 1.0))
	sfx["toll"] = _wav(toll, rate / 2)
	var squawk := PackedFloat32Array()
	for i in int(rate * 0.35):
		var t := float(i) / rate
		var f := 900.0 + sin(TAU * 7.0 * t) * 250.0 - t * 900.0
		var saw := fmod(t * f, 1.0) * 2.0 - 1.0
		squawk.append(saw * 0.22 * sin(PI * t / 0.35) + randf_range(-1, 1) * 0.05)
	sfx["squawk"] = _wav(squawk, rate)
	var eerie := PackedFloat32Array()
	for i in int(rate * 2.5):
		var t := float(i) / rate
		var env := sin(PI * t / 2.5)
		eerie.append((sin(TAU * 220.0 * t + sin(TAU * 3.0 * t) * 4.0) * 0.5 + sin(TAU * 277.2 * t + sin(TAU * 2.2 * t) * 5.0) * 0.4) * 0.3 * env)
	sfx["eerie"] = _wav(eerie, rate)
	var roar := PackedFloat32Array()
	var ry := 0.0
	for i in int(rate * 1.2):
		var t := float(i) / rate
		ry += 0.08 * (randf_range(-1, 1) - ry)
		var f := 95.0 - t * 30.0
		var growl := (fmod(t * f, 1.0) * 2.0 - 1.0) * (0.6 + 0.4 * sin(TAU * 11.0 * t))
		roar.append((growl * 0.3 + ry * 2.5) * minf(t * 8.0, 1.0) * (1.0 - t / 1.2))
	sfx["roar"] = _wav(roar, rate)
	# Wolves: a rising, wavering call and a short snarl.
	var howl := PackedFloat32Array()
	var ph := 0.0
	for i in int(rate * 2.4):
		var t := float(i) / rate
		var u := t / 2.4
		var f := lerpf(290.0, 560.0, smoothstep(0.0, 0.28, u)) - 150.0 * smoothstep(0.62, 1.0, u) + sin(TAU * 5.2 * t) * 9.0 * smoothstep(0.25, 0.5, u)
		ph += TAU * f / rate
		var body := sin(ph) + 0.42 * sin(2.0 * ph) + 0.16 * sin(3.0 * ph)
		howl.append((body * 0.24 + randf_range(-1, 1) * 0.012) * smoothstep(0.0, 0.10, u) * smoothstep(1.0, 0.72, u))
	sfx["howl"] = _wav(howl, rate)
	var snarl := PackedFloat32Array()
	var ny := 0.0
	for i in int(rate * 0.5):
		var t := float(i) / rate
		ny += 0.22 * (randf_range(-1, 1) - ny)
		var f := 118.0 + 50.0 * sin(PI * t / 0.5)
		var rasp := (fmod(t * f, 1.0) * 2.0 - 1.0) * (0.55 + 0.45 * sin(TAU * 31.0 * t))
		snarl.append((rasp * 0.30 + ny * 1.1) * sin(PI * t / 0.5))
	sfx["snarl"] = _wav(snarl, rate)
	# The lookout's horn: brass, a bit cracked, going up at the end.
	var brass := PackedFloat32Array()
	var bph := 0.0
	for i in int(rate * 1.5):
		var t := float(i) / rate
		bph += (174.6 if t < 0.55 else 233.1) * (1.0 + 0.004 * sin(TAU * 5.5 * t)) / rate
		var v := 0.0
		for h in 8:
			v += sin(TAU * bph * (h + 1)) * [1.0, 0.8, 0.65, 0.5, 0.34, 0.22, 0.14, 0.08][h]
		brass.append(v * 0.13 * minf(t * 14.0, 1.0) * clampf((1.5 - t) * 4.0, 0.0, 1.0) * (0.35 if t > 0.50 and t < 0.56 else 1.0))
	sfx["horn"] = _wav(brass, rate)
	# Goats, and the one in charge of them: a reedy buzz that shakes, high and short or low and long.
	for q in [["bleat", 430.0, 0.62, 13.0, 0.34], ["bellow", 118.0, 1.25, 8.0, 0.62]]:
		var cry := PackedFloat32Array()
		var turn := 0.0
		for i in int(rate * q[2]):
			var t := float(i) / rate
			var u: float = t / q[2]
			turn += q[1] * (1.0 + 0.10 * sin(PI * u) - 0.16 * u + 0.025 * sin(TAU * q[3] * t)) / rate
			var v := 0.0
			for h in 7:
				v += sin(TAU * turn * (h + 1)) * [0.5, 1.0, 0.85, 0.5, 0.42, 0.25, 0.16][h]
			v *= 0.62 + 0.38 * sin(TAU * q[3] * t)
			cry.append((v * 0.34 + randf_range(-0.05, 0.05)) * minf(t * 26.0, 1.0) * pow(1.0 - u, 0.7) * q[4])
		sfx[q[0]] = _wav(cry, rate)
	# A small, damp audience: clapping and a whoop or two, or the other thing.
	var ovation := PackedFloat32Array()
	ovation.resize(int(rate * 1.7))
	for c in 150:
		var from := int(rate * (0.02 + 1.35 * pow(randf(), 0.8)))
		var loud := randf_range(0.05, 0.17)
		var last := 0.0
		for i in 190:
			last += 0.55 * (randf_range(-1, 1) - last)
			ovation[from + i] += last * loud * exp(-i / 42.0) * minf(i / 6.0, 1.0)
	for w in [[0.12, 520.0], [0.46, 610.0]]:
		var turn := 0.0
		for i in int(rate * 0.42):
			var u: float = i / (rate * 0.42)
			turn += TAU * w[1] * (1.0 + 0.55 * sin(PI * u * 0.8)) / rate
			ovation[int(rate * w[0]) + i] += (sin(turn) + 0.4 * sin(2.0 * turn)) * 0.045 * sin(PI * u)
	sfx["cheer"] = _wav(ovation, rate)
	var jeer := PackedFloat32Array()
	var throats := [138.0, 151.0, 117.0, 166.0, 184.0]
	var hum := [0.0, 0.0, 0.0, 0.0, 0.0]
	for i in int(rate * 1.15):
		var u: float = i / (rate * 1.15)
		var v := 0.0
		for k in 5:
			hum[k] += TAU * throats[k] * (1.06 - 0.22 * u + 0.012 * sin(u * 31.0 + k)) / rate
			v += sin(hum[k]) + 0.5 * sin(2.0 * hum[k]) + 0.13 * sin(3.0 * hum[k])
		jeer.append(v * 0.055 * smoothstep(0.0, 0.16, u) * smoothstep(1.0, 0.6, u))
	sfx["boo"] = _wav(jeer, rate)
	# Ice: a dry crack, then a scatter of glassy pings.
	var ice := PackedFloat32Array()
	var pings := [[2637.0, 0.00], [3520.0, 0.03], [3136.0, 0.07], [4186.0, 0.10], [2349.0, 0.15], [3951.0, 0.21], [2960.0, 0.28]]
	for i in int(rate * 0.8):
		var t := float(i) / rate
		var v := randf_range(-1, 1) * 0.55 * exp(-t * 42.0) + randf_range(-1, 1) * 0.10 * exp(-t * 9.0)
		for q in pings:
			var dt: float = t - q[1]
			if dt > 0.0:
				v += sin(TAU * q[0] * dt) * 0.085 * exp(-dt * 17.0)
		ice.append(v)
	sfx["ice"] = _wav(ice, rate)

	sounds = SoundscapeScript.new()
	sounds.main = self
	add_child(sounds)

	# Ocean ambience loop.
	var sea := PackedFloat32Array()
	var b := 0.0
	var n := rate * 6
	for i in n:
		b = b * 0.995 + randf_range(-1, 1) * 0.03
		var t := float(i) / rate
		sea.append(b * (0.55 + 0.45 * sin(TAU * t / 3.0)) * 1.4)
	var sea_p := AudioStreamPlayer.new()
	sea_ambience = sea_p
	sea_p.stream = _wav(sea, rate, true)
	sea_p.volume_db = -10.0
	sea_p.bus = "SFX"
	sea_p.autoplay = true
	add_child(sea_p)

	# Music: a sea shanty while exploring, a battle theme during the boss fight.
	music_sea = AudioStreamPlayer.new()
	music_sea.stream = load("res://audio/sea_theme.wav")
	music_sea.volume_db = -12.0
	music_sea.bus = "Music"
	music_sea.autoplay = true
	add_child(music_sea)
	music_boss = AudioStreamPlayer.new()
	music_boss.stream = load("res://audio/boss_theme.wav")
	music_boss.volume_db = -80.0
	music_boss.bus = "Music"
	add_child(music_boss)
	music_sky = AudioStreamPlayer.new()
	music_sky.stream = load("res://audio/sky_theme.wav")
	music_sky.volume_db = -80.0
	music_sky.bus = "Music"
	add_child(music_sky)
	music_market = AudioStreamPlayer.new()
	music_market.stream = load("res://audio/market_theme.wav")
	music_fight = AudioStreamPlayer.new()
	music_fight.stream = load("res://audio/fight_theme.wav")
	music_fight.bus = "Music"
	music_fight.volume_db = -80.0
	add_child(music_fight)
	music_market.volume_db = -80.0
	music_market.bus = "Music"
	add_child(music_market)
	for id in ["land", "mine", "show", "attic", "reef", "home", "night", "ember", "fort", "hearth", "pub", "trial", "judge"]:
		var tune := AudioStreamPlayer.new()
		tune.stream = load("res://audio/%s_theme.wav" % id)
		tune.volume_db = -80.0
		tune.bus = "Music"
		add_child(tune)
		tunes[id] = tune
	music_mire = AudioStreamPlayer.new()
	music_mire.stream = load("res://audio/mire_theme.wav")
	music_mire.volume_db = -80.0
	music_mire.bus = "Music"
	add_child(music_mire)
	music_frost = AudioStreamPlayer.new()
	music_frost.stream = load("res://audio/frost_theme.wav")
	music_frost.volume_db = -80.0
	music_frost.bus = "Music"
	add_child(music_frost)
	music_cave = AudioStreamPlayer.new()
	music_cave.stream = load("res://audio/cave_theme.wav")
	music_cave.volume_db = -80.0
	music_cave.bus = "Music"
	add_child(music_cave)


func _update_music(delta: float) -> void:
	var judge_on: bool = trials.phase == "court"
	var trial_on: bool = trials.on != "" and not judge_on
	_tune("trial", trial_on, -11.0, clampf(delta * 1.5, 0.0, 1.0))
	_tune("judge", judge_on and hud.boss_name != "", -9.0, clampf(delta * 1.5, 0.0, 1.0))
	var boss_on: bool = hud.boss_name != "" or judge_on or trial_on      # either way, everybody else pipes down
	var fighting: bool = boss_on and not judge_on and not trial_on
	if fighting and not music_boss.playing:
		music_boss.play()
	var k := clampf(delta * 1.5, 0.0, 1.0)
	var show_on: bool = theatre.on
	var mine_on: bool = in_cave and not boss_on and mine.inside()
	var land_on: bool = not boss_on and not in_cave and state != "title" and mainland.near() and not mainland.rent.on
	_tune("show", show_on, -9.5, k)
	_tune("mine", mine_on, -11.0, k)
	_tune("land", land_on, -11.0, k)
	var attic_on: bool = not boss_on and not in_cave and state != "title" and player.global_position.y > 80.0 and attic.here(14.0)
	_tune("attic", attic_on, -10.0, k)
	_tune("reef", reef.inside and not boss_on, -10.5, k)
	if reef.inside:
		# The same tune all over, only lower the further down you are.
		tunes.reef.pitch_scale = {"tub": 1.0, "grass": 0.92, "riddance": 0.82}[reef.site.id]
	tunes.mine.pitch_scale = move_toward(tunes.mine.pitch_scale, 1.14 if mine.riding == "out" else 1.0, delta * 0.2)
	var cave_on: bool = in_cave and not boss_on and not mine_on and not (quiet and quiet.inside) and not reef.inside and indoors.inside == ""
	_tune("pub", indoors.rowdy(), -12.0, k)
	_tune("hearth", indoors.inside != "" and not indoors.rowdy(), -14.0, k)
	if cave_on and not music_cave.playing:
		music_cave.play()
	var sky_on: bool = not boss_on and not in_cave and state != "title" and player.global_position.y > 30.0 and not land_on and not attic_on and airship.phase != "raid"
	if sky_on and not music_sky.playing:
		music_sky.play()
	music_sky.volume_db = lerpf(music_sky.volume_db, -11.0 if sky_on else -80.0, k)
	if not sky_on and music_sky.playing and music_sky.volume_db < -60.0:
		music_sky.stop()
	var high: bool = player.global_position.y > 45.0      # out of earshot of all that
	var frost_on: bool = not boss_on and not in_cave and state != "title" and rimehold.near > 0.35 and not high
	if frost_on and not music_frost.playing:
		music_frost.play()
	var mire_on: bool = not boss_on and not in_cave and state != "title" and lanternmire.near > 0.45 and not high
	if mire_on and not music_mire.playing:
		music_mire.play()
	music_mire.volume_db = lerpf(music_mire.volume_db, -10.5 if mire_on else -80.0, k)
	if not mire_on and music_mire.playing and music_mire.volume_db < -60.0:
		music_mire.stop()
	var fight_on: bool = not boss_on and not in_cave and state != "title" and (sea_fight() or regatta.state == "race" or lodger.fight != "" or mainland.rent.on or airship.phase == "raid")
	if fight_on and not music_fight.playing:
		music_fight.play()
	music_fight.volume_db = lerpf(music_fight.volume_db, -9.5 if fight_on else -80.0, k * (1.0 if fight_on else 0.35))
	if not fight_on and music_fight.playing and music_fight.volume_db < -60.0:
		music_fight.stop()
	var singing: bool = shanty != null and shanty.on
	var market_on: bool = not boss_on and not in_cave and state != "title" and driftmarket.near > 0.3 and not show_on and not high
	if market_on and not music_market.playing:
		music_market.play()
	music_market.volume_db = lerpf(music_market.volume_db, -11.0 if market_on else -80.0, k)
	if not market_on and music_market.playing and music_market.volume_db < -60.0:
		music_market.stop()
	music_frost.volume_db = lerpf(music_frost.volume_db, -10.0 if frost_on else -80.0, k)
	if not frost_on and music_frost.playing and music_frost.volume_db < -60.0:
		music_frost.stop()
	# Whose isle it is, if nothing louder's going on.
	var plain: bool = not (boss_on or in_cave or sky_on or frost_on or mire_on or market_on or fight_on or singing or show_on or land_on or attic_on or high) and state != "title" and state != "opening"
	var isle_: String = sounds.isle if plain and sounds.coast > -9.0 else ""
	var fort_on: bool = isle_ == "Redsail Fort" and not fort_freed
	var ember_on: bool = plain and sounds.isle == "Emberwick Isle" and sounds.coast > -22.0
	var home_on: bool = isle_ == "Home Isle" and night < 0.6 and not player.in_boat and raid_state != "on"
	var night_on: bool = plain and night > 0.55 and not fort_on and not ember_on
	_tune("fort", fort_on, -11.5, k)
	_tune("ember", ember_on, -10.5, k)
	_tune("home", home_on, -11.0, k)
	_tune("night", night_on, -10.5, k)
	var elsewhere: bool = fort_on or ember_on or home_on or night_on
	music_boss.volume_db = lerpf(music_boss.volume_db, -10.0 if fighting else -80.0, k)
	music_cave.volume_db = lerpf(music_cave.volume_db, -11.0 if cave_on else -80.0, k)
	music_sea.volume_db = lerpf(music_sea.volume_db, -80.0 if boss_on or in_cave or sky_on or frost_on or mire_on or market_on or fight_on or singing or show_on or land_on or attic_on or elsewhere else -12.0, k)
	if not cave_on and music_cave.playing and music_cave.volume_db < -60.0:
		music_cave.stop()
	if not fighting and music_boss.playing and music_boss.volume_db < -60.0:
		music_boss.stop()


func _tune(n: String, playing: bool, loud: float, k: float) -> void:
	var p: AudioStreamPlayer = tunes[n]
	if playing and not p.playing:
		p.play()
	p.volume_db = lerpf(p.volume_db, loud if playing else -80.0, k)
	if not playing and p.playing and p.volume_db < -60.0:
		p.stop()


func _wav(samples: PackedFloat32Array, rate: int, loop := false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


func _gen_noise_sweep(length: float, a_min: float, a_max: float, amp: float) -> PackedFloat32Array:
	var rate := 22050
	var out := PackedFloat32Array()
	var y := 0.0
	var n := int(rate * length)
	for i in n:
		var p := float(i) / n
		var env := sin(PI * p)
		var a := lerpf(a_min, a_max, env)
		y += a * (randf_range(-1, 1) - y)
		out.append(y * env * amp * 2.0)
	return out


func _gen_notes(freqs: Array, gap: float, length: float, amp: float) -> PackedFloat32Array:
	var rate := 22050
	var out := PackedFloat32Array()
	out.resize(int(rate * length))
	for k in freqs.size():
		var start := int(k * gap * rate)
		for i in range(start, out.size()):
			var t := float(i - start) / rate
			out[i] += (sin(TAU * freqs[k] * t) + 0.3 * sin(TAU * freqs[k] * 2.0 * t)) * exp(-t * 7.0) * amp
	return out
