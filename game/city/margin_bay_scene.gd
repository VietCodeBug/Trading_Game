extends Node3D

const CityHUD := preload("res://game/ui/gta_hud.gd")

const Store := preload("res://game/save/campaign_store.gd")
const Snapshot := preload("res://game/save/campaign_snapshot.gd")
const LoadSheet := preload("res://game/ui/campaign_load.gd")
const LOAD_KEY := &"margin_bay_selected_save"
const AUTO_INTERVAL := 60.0

var saves: Store
var elapsed := 0.0
var loading := false
var confirmation: LoadSheet
var world: DistrictAWorld
var player: RigTestPlayer
var hud: CanvasLayer

func _ready() -> void:
	saves = Store.new()
	var selected := get_tree().has_meta(LOAD_KEY)
	var campaign: Dictionary = get_tree().get_meta(LOAD_KEY) if selected else saves.read()
	if selected:
		get_tree().remove_meta(LOAD_KEY)
	world = DistrictAWorld.new()
	if not campaign.is_empty():
		world.manage_campaign()
		world.campaign_layout = campaign.room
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
	if not campaign.is_empty():
		Snapshot.restore_world(campaign,world,player)

	# Keep the HUD and its sprite atlas in the main scene's export dependencies.
	hud = CityHUD.new()
	hud.name = "GtaHUD"
	add_child(hud)
	hud.setup(player, world, campaign)
	if world.has_method("bind_hud"):
		world.bind_hud(hud)
	hud.save_requested.connect(manual_save)
	hud.load_requested.connect(request_load)
	if not campaign.is_empty():
		if not campaign.post.is_empty():
			hud.open_post_counter()
			hud.post_counter.restore(campaign.post)
		hud.post_restock = campaign.restock
	if saves.blocked:
		_notice("SAVE_PROTECTED",true)
	elif saves.damaged:
		_notice("SAVE_RECOVERED",true)
	elif not campaign.is_empty():
		_notice("SAVE_RESUMED")


func _notice(key: String, warning := false) -> void:
	hud._show_toast(tr(key), Color("#fd977c") if warning else Color("#64deb5"))


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_F5, KEY_F9]:
			get_viewport().set_input_as_handled()
			if loading or (is_instance_valid(confirmation) and confirmation.visible):
				return
			if event.physical_keycode == KEY_F5:
				manual_save()
			else:
				request_load()


func _process(delta: float) -> void:
	if loading or player.menu_open or saves.blocked:
		return
	elapsed += delta
	if elapsed >= AUTO_INTERVAL and not _busy():
		_store(Store.AUTO)


func _busy() -> bool:
	return world._shop_transitioning or player.placement_mode or player.is_using_toilet or hud.club_panel != null


func manual_save() -> void:
	if loading or _busy():
		_notice("SAVE_BUSY",true)
	elif _store(Store.MANUAL) == OK:
		_notice("SAVE_DONE")


func _store(slot: String) -> Error:
	if saves.blocked:
		_notice("SAVE_PROTECTED",true)
		return ERR_UNAVAILABLE
	var err := saves.write(slot,Snapshot.capture(world,player,hud))
	elapsed = 0.0
	if err != OK:
		_notice("SAVE_FAILED",true)
		return err
	world.manage_campaign()
	return OK


func request_load() -> void:
	if loading or _busy():
		_notice("SAVE_BUSY",true)
		return
	if saves.latest.is_empty():
		_notice("SAVE_MISSING",true)
		return
	confirmation = LoadSheet.new()
	hud.hud_root.add_child(confirmation)
	confirmation.chosen.connect(load_slot,CONNECT_DEFERRED)
	confirmation.present(hud,saves)


func load_slot(slot: String) -> void:
	if loading:
		return
	var data := saves.read(slot)
	if data.is_empty():
		_notice("SAVE_MISSING",true)
		return
	loading = true
	get_tree().set_meta(LOAD_KEY,data)
	if get_tree().reload_current_scene() != OK:
		loading = false
		get_tree().remove_meta(LOAD_KEY)
		_notice("SAVE_FAILED",true)


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST or loading or not is_node_ready() or saves.blocked:
		return
	# As with leaving the table, settle an already confirmed draw before exit.
	if hud.club_panel:
		hud.club_panel.finish_wager()
	if _store(Store.AUTO) != OK:
		push_warning("Margin Bay could not save on close. Previous checkpoints retained.")
