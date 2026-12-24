extends Node3D

const CityHUD := preload("res://game/ui/gta_hud.gd")

var world: DistrictAWorld
var player: RigTestPlayer
var hud: CanvasLayer

func _ready() -> void:
	world = DistrictAWorld.new()
	world.name = "DistrictAWorld"
	add_child(world)

	# Spawn Ian (untouched res://3D/base_basic_pbr.glb) in Direct First-Person mode
	# on the SW avenue sidewalk curb looking NNW across the street so frame 1 immediately
	# showcases Trọ Khu A Floor 1, Bưu Cục Ship Zone, Streetlamp, Trees, Moving Traffic, and Urban Sky!
	player = RigTestPlayer.new()
	player.name = "RigPlayer"
	player.position = Vector3(-11.4, 0.18, 5.1)
	add_child(player)
	player.configure_spawn(Vector3(-11.4, 0.18, 5.1), 0.16, 0.08)
	player.bind_arena(world)

	# Spawn living District A exterior & shop-interior NPCs (untouched res://3D/MINA/base_basic_pbr.glb)
	world.spawn_npcs(player)

	# Keep the HUD and its sprite atlas in the main scene's export dependencies.
	hud = CityHUD.new()
	hud.name = "GtaHUD"
	add_child(hud)
	hud.setup(player, world)
	if world.has_method("bind_hud"):
		world.bind_hud(hud)
