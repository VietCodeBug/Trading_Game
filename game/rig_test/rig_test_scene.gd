extends Node3D

var arena: RigTestArena
var player: RigTestPlayer
var hud: RigTestHUD

func _ready() -> void:
	arena = RigTestArena.new()
	arena.name = "TestArena"
	add_child(arena)

	player = RigTestPlayer.new()
	player.name = "RigPlayer"
	player.position = Vector3(0.0, 0.05, 0.8)
	add_child(player)
	player.bind_arena(arena)

	hud = RigTestHUD.new()
	hud.name = "TestHUD"
	add_child(hud)
	hud.setup(player, arena)
