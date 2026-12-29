class_name GtaDistrictHUD
extends CanvasLayer

# Urban Life Sim HUD for Broke Trader — District A (Margin Bay)
# Features:
#  1. Circular radar and four survival meters
#  2. Top-Right Cash ($), Day/Clock, Weather Widget, Bike Rental Speedometer & Compact Control Strip
#  3. Clean 3-Slot Physical Item Hotbar ([1] Tay không, [2] Điện thoại [P], [3] Đang cầm) + [G] Throw hint
#  4. Authentic Android Smartphone OS (330x610px) with 6 custom PNG icons & 6 functional apps:
#       - TradeX (Đầu tư), VibeMusic (Nghe nhạc), GrabBite (Đặt đồ ăn),
#       - ShopZone (Mua đồ + Đổi Tường/Sàn Phòng 101), Messages (Nhắn tin + Live SMS), MarginNews (Đọc báo)
#  5. Bottom-Center Cinematic NPC Subtitle & Interactive Choice Dialogue Box (typewriter + indie blips + [1-3] keys)
#  6. Smooth Shop Interior Screen Fade Overlay (play_screen_fade)
#  7. Full-Screen Interactive District Map & Pause Menu ([M] / [ESC]) + Optional [F2] Anim Studio Drawer

const EastPort := preload("res://game/city/district_c.gd")
const Quay := preload("res://game/city/quay_layout.gd")
const LanguagePreference := preload("res://game/i18n/language.gd")

var player: RigTestPlayer
var world: Node

# Typography (clean Segoe UI with Emoji/Symbol fallback for crisp Vietnamese diacritics)
var font_regular: Font
var font_semibold: Font
var font_bold: Font
var font_black: Font

# Root & Gameplay Layers
var hud_root: Control
var gameplay_layer: Control
var crosshair_ctrl: CrosshairControl
var fade_overlay: ColorRect
var _fade_tween: Tween

# 1. Radar and survival meters
var minimap_dock: PanelContainer
var lbl_radar_district: Label
var radar_ctrl: MinimapRadarControl
var stat_bar_hunger: ProgressBar
var stat_val_hunger: Label
var stat_bar_thirst: ProgressBar
var stat_val_thirst: Label
var stat_bar_bladder: ProgressBar
var stat_val_bladder: Label
var stat_lbl_bladder: Label
var stat_fill_bladder: StyleBoxFlat
var stat_bar_mood: ProgressBar
var stat_val_mood: Label
var stat_fill_mood: StyleBoxFlat

# 2. Top-Right Status Header (Cash, Clock, Weather, Bike Rental)
var lbl_cash: Label
var lbl_cash_delta: Label
var lbl_day_clock: Label
var lbl_weather_badge: Label
const StatusIcon := preload("res://game/ui/status_icon.gd")
enum HudSky { SUNNY, CLOUDY, RAIN, NIGHT, SUNSET }
const SKY_LABELS := ["HUD_SUN", "HUD_CLOUD", "HUD_RAIN", "HUD_NIGHT", "HUD_SUNSET"]
const SKY_GLYPHS := ["☀️", "⛅", "🌧️", "🌙", "🌅"]
var weather_icon: StatusIcon
var bike_status_pill: PanelContainer
var lbl_bike_status: Label
var _last_known_cash: int = -999999
var _cash_flash_timer: float = 0.0

# 3. Toast Notification Banner (Top-Center)
var toast_panel: PanelContainer
var _toast_stack: VBoxContainer
const Badge := preload("res://game/ui/harbor_badge.gd")
var toast_badge: Badge
var _cash_count: Tween
var _slot_keys: Array[Label] = []
var lbl_toast_stamp: Label
var lbl_toast: Label
var _toast_timer: float = 0.0
var _toast_duration: float = 3.2

# 4. Center-Bottom Prompts, Water Gauge, Placement Hint & 3-Slot Physical Hotbar
const ActionPrompt := preload("res://game/ui/action_prompt.gd")
var prompt_panel: ActionPrompt
var water_panel: PanelContainer
var water_bar: ProgressBar
var lbl_water: Label
var placement_banner: PanelContainer
var lbl_placement_hint: Label
var hotbar_panel: PanelContainer
var hotbar_buttons: Array[Button] = []
var hotbar_item_icon: CarryIcon
var lbl_carried_item: Label
var lbl_item_hint: Label
var _last_carried_signature: String = ""

# 5. Authentic Android Smartphone OS Overlay (PhoneAndroidOverlay)
var phone_panel: PanelContainer
var lbl_phone_clock: Label
var lbl_phone_cash: Label
var lbl_phone_hero_clock: Label
var lbl_phone_hero_weather: Label
var lbl_phone_hero_sub: Label
var phone_screens: Dictionary = {}
var phone_icon_rects: Dictionary = {}
var phone_icon_fallbacks: Dictionary = {}
var phone_sms_badge: PanelContainer
var lbl_phone_sms_badge: Label
var _active_phone_screen: String = "home"
var _local_phone_open: bool = false
const ForexSession := preload("res://game/trading/district_forex_session.gd")
const ForexPanel := preload("res://game/ui/district_forex_panel.gd")
var _forex: ForexSession
var _forex_terminal_open := false
var _fridge_open := false
var _fridge_overlay: PanelContainer
var _fridge_rows: VBoxContainer
var _fridge_store: Button
var _fridge_count: Label
var _fridge_minute := -1
var _fridge_expiry_labels: Array[Label] = []
var _fridge_use_buttons: Array[Button] = []
var _jobs_button: Button
var _jobs_progress: Label
var _stock_stop: LineEdit
var _stock_target: LineEdit
var _forex_terminal_overlay: ColorRect
var _forex_news: VBoxContainer
var _phone_art_atlases: Dictionary = {}

# Android App 1: TradeX (Live-ticking stocks)
var _stocks: Array[Dictionary] = []
var _selected_stock_idx: int = 0
const SpotMarket := preload("res://game/trading/spot_market.gd")
var market: SpotMarket
const MarketFlash := preload("res://game/ui/market_flash.gd")
var market_flash: MarketFlash
var _market_news: VBoxContainer
var _news_scroll: ScrollContainer
const TradeMobile := preload("res://game/ui/tradex_mobile.gd")
var tradex: TradeMobile
var lbl_tradex_cash: Label
var _trade_dim: ColorRect
var _wallpaper: TextureRect
var _nav_buttons: Array[Button] = []

# Android App 2: VibeMusic (Lo-Fi Player)
var music_art_ctrl: AlbumArtControl
var lbl_music_title: Label
var lbl_music_artist: Label
var lbl_music_state: Label
var btn_music_play: Button
var sld_music_vol: HSlider
var lbl_music_vol: Label
var music_track_buttons: Array[Button] = []
var _local_music_idx: int = 0
var _local_music_playing: bool = false
var _local_music_volume: float = 0.75

# Android App 4: ShopZone (Room 101 Wall & Floor Themes)
var _selected_wall_key: String = "cream"
var _selected_floor_key: String = "wood_warm"
var wall_theme_buttons: Dictionary = {}
var floor_theme_buttons: Dictionary = {}

# Android App 5: Messages (Live SMS Inbox)
var _sms_messages: Array[Dictionary] = []
var _unread_sms_count: int = 2
var sms_list_box: VBoxContainer
var lbl_sms_header_count: Label

# Android App 6: MarginNews (Weather + News)
var lbl_phone_weather_status: Label

# 6. NPC Subtitle & Interactive Choice Dialogue Box
const StreetDialogue := preload("res://game/ui/street_dialogue.gd")
const ClubTable := preload("res://game/ui/club_table.gd")
var club_panel: ClubTable
var dialogue_panel: StreetDialogue
var lbl_dialogue_subtitle: Label
var _dialogue_open: bool = false
var _dialogue_full_text: String = ""
var _dialogue_visible_chars: int = 0
var _dialogue_char_accum: float = 0.0
var _dialogue_last_blip_char: int = -10
var _dialogue_blip_key: String = "npc1"
var _dialogue_choices: Array[Dictionary] = []
var _dialogue_session_id: int = 0

# 7. Full-Screen Interactive Map & Pause Menu
var menu_overlay: ColorRect
var menu_tab_buttons: Array[Button] = []
var menu_tab_underlines: Array[ColorRect] = []
var menu_tab_pages: Array[Control] = []
var lbl_menu_clock_cash: Label
var full_map_ctrl: FullMapCanvas
var harbor_focus: Button
var atlas_map_view: TextureRect
var lbl_map_hover_info: Label
var fast_pin_box: VBoxContainer
var fast_pin_buttons: Dictionary = {}
var district_buttons: Dictionary = {}

# Menu Tab 2: Detailed Survival & Needs widgets
var detail_hunger_bar: ProgressBar
var detail_hunger_val: Label
var detail_hunger_desc: Label
var detail_thirst_bar: ProgressBar
var detail_thirst_val: Label
var detail_thirst_desc: Label
var detail_bladder_bar: ProgressBar
var detail_bladder_val: Label
var detail_bladder_desc: Label
var detail_bladder_fill: StyleBoxFlat
var detail_mood_bar: ProgressBar
var detail_mood_val: Label
var detail_mood_desc: Label
var detail_mood_fill: StyleBoxFlat
var lbl_detail_cash: Label
var lbl_detail_day: Label
var lbl_detail_district: Label
var lbl_detail_waypoint: Label
var lbl_detail_weather: Label

# Menu Tab 3: Settings & Scene Travel widgets
var sld_sensitivity: HSlider
var lbl_sensitivity_val: Label
var menu_cam_buttons: Array[Button] = []
var chk_menu_greenbound: CheckBox
var chk_menu_bones: CheckBox
var btn_menu_model_swap: Button

# Optional Dev Drawer ([F2] — 85 Studio Animations)
var dev_drawer: PanelContainer
var dev_group_buttons: Dictionary = {}
var dev_anim_buttons: Dictionary = {}
var dev_anim_list_box: VBoxContainer
var btn_dev_stop_preview: Button
var active_anim_group: String = "STUDIO"

# Internal UI Sync State
var _syncing_ui: bool = false
var _local_menu_open: bool = false
var _local_dev_open: bool = false
var _local_waypoint: Vector3 = Vector3(-14.0, 0.14, -9.4)
var _local_waypoint_label: String = "Trọ Khu A (Phòng 101)"
var _active_menu_tab: int = 0
var _pulse_time: float = 0.0
var _last_pin_signature: String = ""

const PHONE_ICON_DIR: String = "res://game/assets/ui/phone_icons/"
const HARBOR_WALLPAPER := "res://game/assets/ui/margin_bay_wallpaper.webp"
const RoomFridge := preload("res://game/city/district_fridge.gd")

const PHONE_APPS: Array[Dictionary] = [
	{"id": "invest", "label": "TradeX", "file": "tradex.svg", "color": Color("#f6c64d"), "glyph": "↗"},
	{"id": "music", "label": "VibeMusic", "file": "harbor_vibe.svg", "color": Color("#dcbd9e"), "glyph": "♫"},
	{"id": "food", "label": "GrabBite", "file": "harbor_bite.svg", "color": Color("#e6bb7d"), "glyph": "🍜"},
	{"id": "shop", "label": "ShopZone", "file": "harbor_shop.svg", "color": Color("#afc9c9"), "glyph": "▣"},
	{"id": "chat", "label": "Tin nhắn", "file": "harbor_chat.svg", "color": Color("#c6c6a0"), "glyph": "…"},
	{"id": "news", "label": "MarginNews", "file": "harbor_news.svg", "color": Color("#e3d2ac"), "glyph": "▤"},
	{"id": "jobs", "label": "Việc làm", "file": "harbor_jobs.svg", "color": Color("#d9a366"), "glyph": "✓"},
]

const FALLBACK_MUSIC_TRACKS: Array[Dictionary] = [
	{"id": "slay_the_bells", "title": "Slay the Bells", "artist": "VibeMusic"},
	{"id": "steady_flame", "title": "Steady Flame", "artist": "VibeMusic"},
	{"id": "music_night_drive", "title": "Neon Night Drive", "artist": "Synth City"},
]

const CARRIED_ITEM_LABELS: Dictionary = {
	"broom": "Chổi quét",
	"bucket": "Xô nước",
	"scanner": "Máy Scan 3D",
	"mug": "Cốc cà phê",
	"parcel": "Kiện hàng",
	"food_bag": "Túi đồ ăn",
	"box": "Thùng hàng",
	"trash": "Rác trong phòng",
}

const DEFAULT_BUILDINGS: Array[Dictionary] = [
	{"pos": Vector2(-14.0, -14.0), "size": Vector2(10.4, 8.8), "color": Color("#7c5a3c"), "label": "TRỌ KHU A"},
	{"pos": Vector2(13.5, -14.0), "size": Vector2(10.6, 8.2), "color": Color("#2d6a4f"), "label": "MINA MART"},
	{"pos": Vector2(26.0, -14.0), "size": Vector2(8.6, 7.6), "color": Color("#6f4e37"), "label": "CAFÉ"},
	{"pos": Vector2(-13.5, 14.0), "size": Vector2(10.0, 7.8), "color": Color("#9c3d35"), "label": "QUÁN PHỞ"},
	{"pos": Vector2(-26.0, 14.0), "size": Vector2(8.6, 7.4), "color": Color("#3b5284"), "label": "TECH 24/7"},
	{"pos": Vector2(15.0, 15.0), "size": Vector2(12.2, 8.8), "color": Color("#4a5568"), "label": "KHO VIỆC LÀM"},
]

const DEFAULT_LANDMARKS: Array[Dictionary] = [
	{"id": "apt_a", "name": "Trọ Khu A (Phòng 101)", "short": "Trọ Khu A", "pos": Vector3(-14.0, 0.14, -9.4), "color": Color("#fbbf24"), "type": "apartment"},
	{"id": "shipping", "name": "Bưu Cục / Nhận Ship", "short": "Bưu Cục", "pos": Vector3(-7.8, 0.14, -8.8), "color": Color("#38bdf8"), "type": "shipping"},
	{"id": "mina_mart", "name": "Mina Noodles Mart", "short": "Mina Mart", "pos": Vector3(13.5, 0.14, -9.2), "color": Color("#34d399"), "type": "shop"},
	{"id": "cafe", "name": "Margin Brew Café", "short": "Café", "pos": Vector3(26.0, 0.14, -9.4), "color": Color("#d97706"), "type": "coffee"},
	{"id": "diner", "name": "Quán Phở Bình Dân", "short": "Quán Phở", "pos": Vector3(-13.5, 0.14, 9.4), "color": Color("#f97316"), "type": "food"},
	{"id": "trash", "name": "Khu Thùng Rác", "short": "Thùng Rác", "pos": Vector3(-21.2, 0.14, -9.5), "color": Color("#a3e635"), "type": "trash"},
	{"id": "warehouse", "name": "Kho Việc Làm", "short": "Kho Hàng", "pos": Vector3(15.0, 0.14, 9.8), "color": Color("#facc15"), "type": "warehouse"},
]


signal save_requested
signal load_requested


func setup(target_player: RigTestPlayer, target_world: Node, campaign := {}) -> void:
	player = target_player
	world = target_world
	layer = 20
	if world is DistrictAWorld:
		_forex = world.forex_session

	_init_fonts()
	if campaign.is_empty():
		_init_tradex_stocks()
		_init_default_sms()
	else:
		market = SpotMarket.new(0,0)
		market.restore(campaign.market)
		_stocks = market.instruments
		_selected_stock_idx = campaign.selected
		_sms_messages.assign(campaign.sms)
		_unread_sms_count = 0
		for message in _sms_messages:
			if message.unread:
				_unread_sms_count += 1
	_build_ui()
	if _forex:
		_build_forex_terminal()
		_forex.changed.connect(_refresh_forex_news)
		_forex.changed.connect(_schedule_market_story)
		_schedule_market_story()

	if player != null:
		if player.has_signal("state_changed") and not player.is_connected("state_changed", _on_player_state_changed):
			player.connect("state_changed", _on_player_state_changed)
		if player.has_signal("stats_changed") and not player.is_connected("stats_changed", _on_player_stats_changed):
			player.connect("stats_changed", _on_player_stats_changed)
		if player.has_signal("toast_requested") and not player.is_connected("toast_requested", _on_toast_requested):
			player.connect("toast_requested", _on_toast_requested)
		var v_vm: Variant = player.get("fp_viewmodel")
		if v_vm != null and v_vm is Node:
			var vm_node: Node = v_vm as Node
			if vm_node.has_signal("water_level_changed") and not vm_node.is_connected("water_level_changed", _on_water_changed):
				vm_node.connect("water_level_changed", _on_water_changed)
		_last_known_cash = _p_int("cash", 420)
		_local_waypoint = _p_vec3("active_waypoint", _local_waypoint)
		_local_waypoint_label = _p_str("active_waypoint_label", _local_waypoint_label)

	if world != null and world.has_signal("interact_target_changed"):
		if not world.is_connected("interact_target_changed", _on_interact_target_changed):
			world.connect("interact_target_changed", _on_interact_target_changed)

	_rebuild_fast_pin_list()
	_populate_anim_group("STUDIO")
	_select_menu_tab(0)
	_open_phone_screen("home")
	_refresh_sms_list_ui()
	_refresh_tradex_ui()
	_refresh_music_ui()
	_refresh_all()


# ==============================================================================
# Public API for World / NPCs / Verification
# ==============================================================================
func open_club_table(model: RefCounted, index: int) -> void:
	if _dialogue_open:
		return
	_dialogue_open = true
	_dialogue_full_text = ""
	club_panel = ClubTable.new()
	hud_root.add_child(club_panel)
	club_panel.setup(self, model, index)
	player.set_dialogue_open(true)
	_play_ui_sfx("ui_open", -8.0)


func open_dialogue(npc_name: String, accent_color: Color, subtitle: String, choices: Array = [],
		blip_key: String = "", speaker: Node3D = null) -> void:
	if club_panel:
		close_dialogue()
	_dialogue_session_id += 1
	_dialogue_open = true
	_dialogue_full_text = subtitle
	_dialogue_visible_chars = 1 if subtitle.length() > 0 else 0
	_dialogue_char_accum = float(_dialogue_visible_chars)
	_dialogue_last_blip_char = -10
	_dialogue_blip_key = blip_key if blip_key != "" else _infer_blip_key(npc_name)

	# Close phone if open so dialogue owns focus cleanly
	if _is_phone_open():
		_set_phone_open_safe(false)

	# Normalize choices safely (accepts Array or Array[Dictionary])
	_dialogue_choices.clear()
	for raw_c: Variant in choices:
		if raw_c is Dictionary:
			_dialogue_choices.append(raw_c as Dictionary)
	if _dialogue_choices.is_empty():
		_dialogue_choices.append({"label": "Đóng hội thoại", "callback": Callable()})

	dialogue_panel.present(npc_name, accent_color, subtitle, _dialogue_choices, speaker)
	lbl_dialogue_subtitle.visible_characters = _dialogue_visible_chars

	if player != null and player.has_method("set_dialogue_open"):
		player.call("set_dialogue_open", true)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	_play_npc_blip(_dialogue_blip_key)


func close_dialogue() -> void:
	if not _dialogue_open and (dialogue_panel == null or not dialogue_panel.visible):
		return
	_dialogue_open = false
	if club_panel:
		club_panel.finish_wager()
		club_panel.hide()
		club_panel.set_process(false)
		club_panel.queue_free()
		club_panel = null
	_dialogue_choices.clear()
	if dialogue_panel != null:
		dialogue_panel.visible = false
	if player != null and player.has_method("set_dialogue_open"):
		player.call("set_dialogue_open", false)
	elif not _is_menu_open() and not _is_phone_open() and not _is_dev_open():
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func is_dialogue_open() -> bool:
	return _dialogue_open


func finish_dialogue_typewriter() -> void:
	if not _dialogue_open:
		return
	_dialogue_visible_chars = _dialogue_full_text.length()
	_dialogue_char_accum = float(_dialogue_visible_chars)
	if lbl_dialogue_subtitle != null:
		lbl_dialogue_subtitle.visible_characters = -1


func play_screen_fade(mid_callback: Callable = Callable()) -> void:
	if fade_overlay == null:
		if mid_callback.is_valid():
			mid_callback.call()
		return
	if _fade_tween != null and is_instance_valid(_fade_tween):
		_fade_tween.kill()
	fade_overlay.visible = true
	fade_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_tween = create_tween()
	_fade_tween.tween_property(fade_overlay, "color:a", 1.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_callback(func() -> void:
		if mid_callback.is_valid():
			mid_callback.call()
	)
	_fade_tween.tween_interval(0.05)
	_fade_tween.tween_property(fade_overlay, "color:a", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_fade_tween.tween_callback(func() -> void:
		if fade_overlay != null:
			fade_overlay.visible = false
	)


func push_phone_sms(sender: String, body: String) -> void:
	var ts: String = _get_formatted_clock()
	var is_viewing_chat: bool = _is_phone_open() and _active_phone_screen == "chat"
	var entry: Dictionary = {
		"sender": sender,
		"body": body,
		"time": ts,
		"unread": not is_viewing_chat,
	}
	_sms_messages.push_front(entry)
	if _sms_messages.size() > 30:
		_sms_messages.resize(30)
	if not is_viewing_chat:
		_unread_sms_count += 1
	_update_sms_badge()
	_refresh_sms_list_ui()
	_play_ui_sfx("sms_notify", -3.0)
	_show_toast("💬 Tin nhắn mới từ %s" % sender, Color("#22c55e"))


func open_phone_app(app_id: String = "home") -> void:
	if _dialogue_open:
		close_dialogue()
	_forex_terminal_open = false
	_fridge_open = false
	_set_phone_open_safe(true)
	_open_phone_screen(app_id)


func close_phone() -> void:
	_forex_terminal_open = false
	_fridge_open = false
	_set_phone_open_safe(false)


func open_room_fridge() -> void:
	if _fridge_overlay == null:
		_build_fridge_overlay()
	_forex_terminal_open = false
	_fridge_open = true
	_set_phone_open_safe(true)
	_fridge_overlay.show()
	_refresh_fridge_rows()


func open_forex_terminal() -> void:
	if _forex_terminal_overlay == null or not player.seated_is_pc_desk:
		return
	_fridge_open = false
	_forex_terminal_open = true
	_set_phone_open_safe(true)
	_forex_terminal_overlay.show()


# ==============================================================================
# Process & Input Loops
# ==============================================================================
func _process(delta: float) -> void:
	_pulse_time += delta

	var is_menu: bool = _is_menu_open()
	if not is_menu:
		_tick_tradex_market()

	# Sync menu / dev drawer / phone / dialogue / placement visibility smoothly
	var is_dev: bool = _is_dev_open()
	var is_dlg: bool = _dialogue_open and (not is_menu)
	var is_phone: bool = _is_phone_open() and (not is_menu) and (not is_dlg)
	if not is_phone:
		_forex_terminal_open = false
		_fridge_open = false
	if _forex_terminal_overlay != null:
		_forex_terminal_overlay.visible = _forex_terminal_open
	if _fridge_overlay != null:
		_fridge_overlay.visible = _fridge_open
		if _fridge_open and int(world.call("fridge_now")) != _fridge_minute:
			_refresh_fridge_freshness()
	var show_phone := is_phone and not _forex_terminal_open and not _fridge_open and (not post_counter or post_counter.browsing)
	var is_placing: bool = _p_bool("placement_mode", false) and (not is_menu) and (not is_phone) and (not is_dlg)

	if menu_overlay != null and menu_overlay.visible != is_menu:
		menu_overlay.visible = is_menu
		if is_menu:
			_focus_location(_get_player_pos())
			_refresh_survival_bars()
			_refresh_settings_ui()
		_update_toast_anchor(is_menu)
	_trade_dim.visible = show_phone and _active_phone_screen in ["invest", "forex"]
	if gameplay_layer != null:
		gameplay_layer.visible = not is_menu and not is_dlg and not _trade_dim.visible
	if dev_drawer != null and dev_drawer.visible != is_dev:
		dev_drawer.visible = is_dev
	if phone_panel != null and phone_panel.visible != show_phone:
		phone_panel.visible = show_phone
		if show_phone:
			_refresh_phone_icons_if_missing()
			_refresh_phone_ui()
			_refresh_tradex_ui()
			_refresh_music_ui()
			_play_ui_sfx("ui_open", -6.0)
	if dialogue_panel != null:
		dialogue_panel.visible = is_dlg and club_panel == null
	if placement_banner != null and placement_banner.visible != is_placing:
		placement_banner.visible = is_placing
	if hotbar_panel != null:
		hotbar_panel.visible = not is_dlg and not is_phone and not is_dev and not is_placing
	if prompt_panel != null and is_dlg:
		prompt_panel.visible = false
	if crosshair_ctrl != null:
		crosshair_ctrl.visible = (not is_menu) and (not is_dev) and (not is_phone) and (not is_dlg)

	# NPC Dialogue typewriter reveal + soft indie blip
	if is_dlg and lbl_dialogue_subtitle != null:
		var total_len: int = _dialogue_full_text.length()
		if _dialogue_visible_chars < total_len:
			_dialogue_char_accum += delta * 64.0
			var next_chars: int = mini(total_len, int(_dialogue_char_accum))
			if next_chars > _dialogue_visible_chars:
				_dialogue_visible_chars = next_chars
				lbl_dialogue_subtitle.visible_characters = _dialogue_visible_chars
				if _dialogue_visible_chars - _dialogue_last_blip_char >= 3:
					var ch: String = _dialogue_full_text.substr(_dialogue_visible_chars - 1, 1)
					if ch != " " and ch != "\n" and ch != "." and ch != ",":
						_dialogue_last_blip_char = _dialogue_visible_chars
						_play_npc_blip(_dialogue_blip_key)

	# VibeMusic animated vinyl/EQ redraw when viewing Music app
	if is_phone and _active_phone_screen == "music" and music_art_ctrl != null:
		music_art_ctrl.anim_time = _pulse_time
		music_art_ctrl.is_playing = _is_music_playing_now()
		music_art_ctrl.track_idx = _get_music_track_index_now()
		music_art_ctrl.queue_redraw()

	# Toast animation fade
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if toast_panel != null:
			if _toast_timer <= 0.0:
				toast_panel.visible = false
			else:
				var alpha: float = 1.0
				if _toast_timer < 0.45:
					alpha = clampf(_toast_timer / 0.45, 0.0, 1.0)
				elif _toast_duration - _toast_timer < 0.18:
					alpha = clampf((_toast_duration - _toast_timer) / 0.18, 0.0, 1.0)
				toast_panel.modulate.a = alpha
				_position_toast(is_menu, alpha)

	# Cash delta flash fade
	if _cash_flash_timer > 0.0:
		_cash_flash_timer = maxf(0.0, _cash_flash_timer - delta)
		if lbl_cash_delta != null:
			lbl_cash_delta.visible = _cash_flash_timer > 0.0
			lbl_cash_delta.modulate.a = clampf(_cash_flash_timer / 0.5, 0.0, 1.0)

	# Keep carried hotbar slot responsive even if player changes item without emitting state_changed
	var carried_sig: String = "%d|%s|%s" % [
		_p_int("active_hotbar_idx", 0),
		_p_str("carried_item_id", ""),
		_get_carried_display_label(),
	]
	if carried_sig != _last_carried_signature:
		_last_carried_signature = carried_sig
		_refresh_hotbar()

	# Live header, survival bars, and map redraws
	_update_header_live()
	_refresh_survival_bars()

	if radar_ctrl != null and radar_ctrl.visible:
		radar_ctrl.pulse_time = _pulse_time
		radar_ctrl.queue_redraw()
	if full_map_ctrl != null and menu_overlay != null and menu_overlay.visible and _active_menu_tab == 0:
		full_map_ctrl.pulse_time = _pulse_time
		full_map_ctrl.queue_redraw()


func _input(event: InputEvent) -> void:
	if post_counter and event is InputEventKey:
		var code: Key = event.physical_keycode
		if code in [KEY_ESCAPE, KEY_P, KEY_M, KEY_F2] or (code == KEY_N and not post_counter.browsing):
			get_viewport().set_input_as_handled()
			if event.pressed and not event.echo:
				if code == KEY_ESCAPE or (post_counter.browsing and code == KEY_P):
					post_counter.leave()
				elif code in [KEY_P,KEY_N]:
					post_counter.show_phone("invest" if code == KEY_P else "news")
			return
	if (_forex_terminal_open or _fridge_open) and event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		close_phone()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M and not _dialogue_open:
		if _is_menu_open() and _active_menu_tab != 0:
			_select_menu_tab(0)
			get_viewport().set_input_as_handled()
			return
		_select_menu_tab(0)
	# Active NPC Dialogue intercepts [1-5], [Space/Enter], and [ESC] cleanly
	if _dialogue_open and event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if not kev.pressed or kev.echo:
			return
		var kc: Key = kev.physical_keycode
		if kc == KEY_ESCAPE:
			_play_ui_sfx("ui_click")
			if world != null and world.has_method("close_active_dialogue"):
				world.call("close_active_dialogue")
			else:
				close_dialogue()
			get_viewport().set_input_as_handled()
			return
		if club_panel:
			if kc == KEY_B:
				club_panel.toggle_mode()
			elif kc in [KEY_ENTER, KEY_KP_ENTER] and club_panel.confirm_button.visible:
				club_panel.confirm()
			elif kc >= KEY_1 and kc <= KEY_6:
				club_panel.choose(kc - KEY_1)
			elif kc >= KEY_KP_1 and kc <= KEY_KP_6:
				club_panel.choose(kc - KEY_KP_1)
			elif kc in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] and club_panel.buttons.size() == 1:
				club_panel.choose(0)
			get_viewport().set_input_as_handled()
			return
		if kc == KEY_SPACE or kc == KEY_ENTER or kc == KEY_KP_ENTER:
			if _dialogue_visible_chars < _dialogue_full_text.length():
				finish_dialogue_typewriter()
				get_viewport().set_input_as_handled()
				return
		var choice_idx: int = -1
		if kc == KEY_1 or kc == KEY_KP_1:
			choice_idx = 0
		elif kc == KEY_2 or kc == KEY_KP_2:
			choice_idx = 1
		elif kc == KEY_3 or kc == KEY_KP_3:
			choice_idx = 2
		elif kc == KEY_4 or kc == KEY_KP_4:
			choice_idx = 3
		elif kc == KEY_5 or kc == KEY_KP_5:
			choice_idx = 4
		if choice_idx >= 0 and choice_idx < _dialogue_choices.size():
			_trigger_dialogue_choice(choice_idx)
			get_viewport().set_input_as_handled()
			return


func _unhandled_input(event: InputEvent) -> void:
	# Fallback key toggles ONLY when player script does not own set_menu_open
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if not kev.pressed or kev.echo:
			return
		var kc: Key = kev.physical_keycode
		if player != null and player.has_method("set_menu_open"):
			return
		if kc == KEY_M or kc == KEY_ESCAPE:
			_set_menu_open_safe(not _local_menu_open)
			get_viewport().set_input_as_handled()
		elif kc == KEY_F2:
			_set_dev_open_safe(not _local_dev_open)
			get_viewport().set_input_as_handled()
		elif kc == KEY_P:
			_set_phone_open_safe(not _local_phone_open)
			get_viewport().set_input_as_handled()


# ==============================================================================
# Safe Property & Method Accessors (Zero-Crash Contract Layer)
# ==============================================================================
func _p_float(prop: String, fallback: float) -> float:
	if player == null:
		return fallback
	var v: Variant = player.get(prop)
	if v == null:
		return fallback
	return float(v)


func _p_int(prop: String, fallback: int) -> int:
	if player == null:
		return fallback
	var v: Variant = player.get(prop)
	if v == null:
		return fallback
	return int(v)


func _p_bool(prop: String, fallback: bool) -> bool:
	if player == null:
		return fallback
	var v: Variant = player.get(prop)
	if v == null:
		return fallback
	return bool(v)


func _p_str(prop: String, fallback: String) -> String:
	if player == null:
		return fallback
	var v: Variant = player.get(prop)
	if v == null:
		return fallback
	var s: String = str(v)
	return s if s != "" else fallback


func _p_vec3(prop: String, fallback: Vector3) -> Vector3:
	if player == null:
		return fallback
	var v: Variant = player.get(prop)
	if v is Vector3:
		return v as Vector3
	return fallback


func _is_menu_open() -> bool:
	if player != null and player.get("menu_open") != null:
		return bool(player.get("menu_open"))
	return _local_menu_open


func _is_dev_open() -> bool:
	if player != null and player.get("dev_panel_open") != null:
		return bool(player.get("dev_panel_open"))
	return _local_dev_open


func _is_phone_open() -> bool:
	if player != null and player.get("phone_app_open") != null:
		return bool(player.get("phone_app_open"))
	return _local_phone_open


func _set_phone_open_safe(open: bool) -> void:
	if not open and post_counter:
		post_counter.return_to_work()
		return
	_local_phone_open = open
	if player != null and player.has_method("set_phone_app_open"):
		player.call("set_phone_app_open", open)
	else:
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if phone_panel != null:
		phone_panel.visible = open and not _forex_terminal_open and not _fridge_open
		if phone_panel.visible:
			_refresh_phone_icons_if_missing()
			_refresh_phone_ui()
			_refresh_tradex_ui()
			_refresh_music_ui()


func _get_formatted_clock() -> String:
	var mins_total: float = _p_float("game_minutes", 990.0)
	var mins_int: int = int(floorf(mins_total)) % 1440
	if mins_int < 0:
		mins_int += 1440
	var hh: int = mins_int / 60
	var mm: int = mins_int % 60
	return "%02d:%02d" % [hh, mm]


func _get_weather_info() -> Dictionary:
	var mode: String = world.weather_mode if world is DistrictAWorld else "clear"
	var minute := floori(_p_float("game_minutes", 990.0)) % 1440
	var sky := HudSky.SUNNY
	# Show precipitation even at night. Keep the clear-sky dusk interval
	# through the 18:15 sunset preset, until the sun has faded below the bay.
	if mode == "rain":
		sky = HudSky.RAIN
	elif mode == "cloudy":
		sky = HudSky.CLOUDY
	elif minute < 6 * 60 or minute >= 18 * 60 + 30:
		sky = HudSky.NIGHT
	elif minute >= 17 * 60:
		sky = HudSky.SUNSET
	return {"sky": sky, "icon": SKY_GLYPHS[sky], "name": tr(SKY_LABELS[sky])}


func _apply_weather_preset(weather_mode: String, time_preset: String = "") -> void:
	if world != null and world.has_method("set_weather") and weather_mode != "":
		world.call("set_weather", weather_mode)
	if time_preset != "" and player != null:
		if player.has_method("set_time_preset"):
			player.call("set_time_preset", time_preset)
		else:
			var mins_map: Dictionary = {
				"morning": 480.0,
				"afternoon": 990.0,
				"sunset": 1095.0,
				"night": 1290.0,
			}
			if mins_map.has(time_preset):
				player.set("game_minutes", float(mins_map[time_preset]))
	_update_header_live()
	_refresh_phone_ui()
	_show_toast("🌤️ Đã cập nhật thời tiết & thời gian!", Color("#38bdf8"))


func _set_menu_open_safe(open: bool) -> void:
	_local_menu_open = open
	if player != null and player.has_method("set_menu_open"):
		player.call("set_menu_open", open)
	else:
		if DisplayServer.get_name() != "headless":
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if menu_overlay != null:
		menu_overlay.visible = open
		if open:
			_focus_location(_get_player_pos())
			_refresh_all()


func _set_dev_open_safe(open: bool) -> void:
	_local_dev_open = open
	if player != null and player.has_method("set_dev_panel_open"):
		player.call("set_dev_panel_open", open)
	elif open and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if dev_drawer != null:
		dev_drawer.visible = open


func _set_waypoint_safe(pos: Vector3, label_txt: String) -> void:
	_local_waypoint = pos
	_local_waypoint_label = label_txt
	if player != null and player.has_method("set_waypoint"):
		player.call("set_waypoint", pos, label_txt)
	else:
		if world != null and world.has_method("set_waypoint_beacon"):
			world.call("set_waypoint_beacon", pos, label_txt)
		_show_toast("📍 Đã ghim GPS: %s" % label_txt, Color("#38bdf8"))
	_refresh_fast_pin_highlights()
	if radar_ctrl != null:
		radar_ctrl.queue_redraw()
	if full_map_ctrl != null:
		if EastPort.contains(Vector2(pos.x,pos.z)) or full_map_ctrl.port:
			_focus_location(pos)
		elif full_map_ctrl.harbor and pos.z < 19.:
			_focus_harbor(false)
		full_map_ctrl.queue_redraw()


func _get_active_waypoint() -> Vector3:
	return _p_vec3("active_waypoint", _local_waypoint)


func _get_active_waypoint_label() -> String:
	return _p_str("active_waypoint_label", _local_waypoint_label)


func _get_player_pos() -> Vector3:
	if world is DistrictAWorld and world.active_interior_id == "second_chance":
		return Vector3(30.5, -42, 35)
	if player != null and is_instance_valid(player):
		return player.global_position if player.is_inside_tree() else player.position
	return Vector3(-12.5, 0.18, -5.2)


func _get_player_yaw() -> float:
	return _p_float("yaw", 0.0)


func _get_carried_item_id() -> String:
	if player == null:
		return ""
	var cid: Variant = player.get("carried_item_id")
	if cid != null:
		return str(cid)
	var held: Variant = player.get("held_prop_id")
	if held != null:
		var hs: String = str(held)
		if hs != "" and hs != "phone":
			return hs
	return ""


func _get_carried_display_label() -> String:
	var cid: String = _get_carried_item_id()
	if cid == "":
		return "Trống"
	if player != null:
		var lbl_v: Variant = player.get("carried_item_label")
		if lbl_v != null and str(lbl_v).strip_edges() != "":
			return str(lbl_v)
		var meta_v: Variant = player.get("carried_item_meta")
		if meta_v is Dictionary:
			var meta_d: Dictionary = meta_v as Dictionary
			var ml: String = str(meta_d.get("label", meta_d.get("name", "")))
			if ml != "":
				return ml
	return str(CARRIED_ITEM_LABELS.get(cid, cid.capitalize()))


func _get_world_buildings() -> Array[Dictionary]:
	if world != null and world.has_method("get_minimap_buildings"):
		var raw: Variant = world.call("get_minimap_buildings")
		if raw is Array:
			var arr: Array = raw as Array
			if not arr.is_empty():
				var typed: Array[Dictionary] = []
				for item: Variant in arr:
					if item is Dictionary:
						typed.append(item as Dictionary)
				if not typed.is_empty():
					return typed
	return DEFAULT_BUILDINGS


func _get_world_landmarks() -> Array[Dictionary]:
	if world != null and world.has_method("get_minimap_landmarks"):
		var raw: Variant = world.call("get_minimap_landmarks")
		if raw is Array:
			var arr: Array = raw as Array
			if not arr.is_empty():
				var typed: Array[Dictionary] = []
				for item: Variant in arr:
					if item is Dictionary:
						typed.append(item as Dictionary)
				if not typed.is_empty():
					return typed
	return DEFAULT_LANDMARKS


func _get_world_npcs() -> Array[Dictionary]:
	if world != null and world.has_method("get_npc_positions"):
		var raw: Variant = world.call("get_npc_positions")
		if raw is Array:
			var arr: Array = raw as Array
			var typed: Array[Dictionary] = []
			for item: Variant in arr:
				if item is Dictionary:
					typed.append(item as Dictionary)
			return typed
	return []


func _get_district_routes() -> Array[Dictionary]:
	var routes: Array[Dictionary] = []
	if world != null and world.has_method("get_district_route_links"):
		var data: Variant = world.call("get_district_route_links")
		if data is Array:
			for entry: Variant in data:
				if entry is Dictionary:
					routes.append(entry)
	return routes


func _get_sound_manager() -> Node:
	if not is_inside_tree():
		return null
	var tree := get_tree()
	if tree == null or tree.root == null:
		return null
	var sm: Node = tree.root.get_node_or_null("SoundManager")
	if sm != null:
		return sm
	return SoundManager.get_or_create(tree.root)


func _play_ui_sfx(sfx_name: String, vol_db: float = -5.0, pitch: float = 1.0) -> void:
	var sm: Node = _get_sound_manager()
	if sm != null and sm.has_method("play_sfx"):
		sm.call("play_sfx", sfx_name, vol_db, pitch)


func _play_npc_blip(char_key: String) -> void:
	var sm: Node = _get_sound_manager()
	if sm == null:
		return
	if sm.has_method("play_npc_blip"):
		sm.call("play_npc_blip", char_key)
	elif sm.has_method("play_sfx"):
		sm.call("play_sfx", "ui_click", -10.0, randf_range(0.95, 1.08))


func _infer_blip_key(npc_name: String) -> String:
	var low: String = npc_name.to_lower()
	if low.contains("mina"):
		return "mina"
	if low.contains("phở") or low.contains("pho") or low.contains("chef") or low.contains("bếp") or low.contains("ông") or low.contains("npc2"):
		return "npc2"
	return "npc1"


# ==============================================================================
# Signal Handlers
# ==============================================================================
func _on_player_state_changed() -> void:
	_refresh_all()


func _on_player_stats_changed() -> void:
	if tradex and tradex.is_visible_in_tree():
		tradex.update_cash(_p_int("cash", 420))
	_refresh_survival_bars()
	_update_header_live()


func _on_toast_requested(msg: String, color: Color) -> void:
	_show_toast(msg, color)


func _on_interact_target_changed(prompt_text: String, _target_id: String) -> void:
	if prompt_panel == null:
		return
	if _dialogue_open:
		prompt_panel.visible = false
		return
	prompt_panel.present(prompt_text, _target_id)
	_update_prompt_position()


func _on_water_changed(cur: float, max_v: float, active: bool) -> void:
	if water_panel == null:
		return
	water_panel.visible = active
	if water_bar != null:
		water_bar.max_value = max_v
		water_bar.value = cur
	if lbl_water != null:
		lbl_water.text = "XÔ NƯỚC   %.1f / %.1f L   ·   Giữ Chuột trái: Đổ nước   ·   [R] Đổ đầy" % [cur, max_v]
	_update_prompt_position()


func _update_prompt_position() -> void:
	if prompt_panel == null:
		return
	var water_vis: bool = (water_panel != null and water_panel.visible)
	prompt_panel.place(water_vis)


func _update_toast_anchor(menu_vis: bool) -> void:
	if toast_panel == null:
		return
	var portrait := phone_panel and phone_panel.visible and (_active_phone_screen == "forex" or (_active_phone_screen == "invest" and not tradex.wide))
	_toast_stack.offset_left = -445 if portrait else -235
	_toast_stack.offset_right = 25 if portrait else 235
	_position_toast(menu_vis, toast_panel.modulate.a)


func _position_toast(menu_vis: bool, alpha: float) -> void:
	# Move the wrapper only. The banner always fits the current message,
	# including when a long, wrapped notice is replaced by a short pickup.
	var top := hud_root.size.y - toast_panel.size.y - 28.0 if menu_vis else 16.0
	_toast_stack.position.y = top - 9.0 * (1.0 - alpha)


func _show_toast(msg: String, color: Color = Color("#38bdf8")) -> void:
	if toast_panel == null or lbl_toast == null:
		return
	_update_toast_anchor(_is_menu_open())
	lbl_toast.text = msg
	toast_badge.accent = color.lightened(.12)
	toast_badge.kind = "warning" if color.r > color.g and color.g < .65 else "check"
	# Survival notices already carry a source glyph. Render it in the badge.
	match msg.left(1):
		"☕", "🍜", "🚽":
			toast_badge.kind = {"☕":"water", "🍜":"food", "🚽":"wc"}[msg.left(1)]
			lbl_toast.text = msg.substr(1).strip_edges()
		_:
			if msg.contains("$") and toast_badge.kind != "warning":
				toast_badge.kind = "wallet"
	toast_badge.queue_redraw()
	if lbl_toast_stamp != null:
		lbl_toast_stamp.text = "MARGIN BAY   /   %s" % _get_formatted_clock()
		lbl_toast_stamp.add_theme_color_override("font_color", color.lightened(0.30))
	toast_panel.modulate.a = 0.0
	toast_panel.visible = true
	_toast_duration = 3.2
	_toast_timer = _toast_duration


# ==============================================================================
# Fonts & Reusable Styling Helpers
# ==============================================================================
func _init_fonts() -> void:
	var emoji_fb := SystemFont.new()
	emoji_fb.font_names = PackedStringArray(["Segoe UI Emoji", "Segoe UI Symbol", "Arial Unicode MS"])

	font_regular = _make_sys_font(400, emoji_fb)
	font_semibold = _make_sys_font(600, emoji_fb)
	font_bold = _make_sys_font(700, emoji_fb)
	font_black = _make_sys_font(800, emoji_fb)


func _make_sys_font(weight: int, fallback: Font) -> Font:
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Segoe UI", "Inter", "Tahoma", "Arial"])
	sf.font_weight = weight
	sf.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	sf.hinting = TextServer.HINTING_LIGHT
	sf.fallbacks = [fallback]
	return sf


func _glass_style(bg: Color, radius: int, border: Color = Color(0.28, 0.38, 0.50, 0.50), border_w: int = 1, pad_h: int = 10, pad_v: int = 7) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(radius)
	if border.a > 0.0 and border_w > 0:
		st.set_border_width_all(border_w)
		st.border_color = border
	st.content_margin_left = pad_h
	st.content_margin_right = pad_h
	st.content_margin_top = pad_v
	st.content_margin_bottom = pad_v
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
	st.shadow_size = 7
	st.shadow_offset = Vector2(0, 3)
	return st


func _flat_style(bg: Color, radius: int, border: Color = Color(0, 0, 0, 0), border_w: int = 1, pad_h: int = 8, pad_v: int = 5) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.set_corner_radius_all(radius)
	if border.a > 0.0 and border_w > 0:
		st.set_border_width_all(border_w)
		st.border_color = border
	st.content_margin_left = pad_h
	st.content_margin_right = pad_h
	st.content_margin_top = pad_v
	st.content_margin_bottom = pad_v
	return st


func _make_label(text_val: String, sz: int, col: Color, font_ref: Font = null, shadow: bool = false) -> Label:
	var l := Label.new()
	l.text = text_val
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	if font_ref != null:
		l.add_theme_font_override("font", font_ref)
	elif font_regular != null:
		l.add_theme_font_override("font", font_regular)
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 2)
		l.add_theme_constant_override("shadow_outline_size", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _make_button(text_val: String, sz: int = 12, min_h: int = 30) -> Button:
	var b := Button.new()
	b.text = text_val
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", sz)
	if font_semibold != null:
		b.add_theme_font_override("font", font_semibold)
	b.custom_minimum_size = Vector2(0, min_h)
	_style_button(b, false)
	return b


func _style_button(b: Button, active: bool, accent: Color = Color("#38bdf8")) -> void:
	var bg: Color = accent.darkened(0.55) if active else Color(0.09, 0.125, 0.18, 0.92)
	bg.a = 0.96 if active else 0.90
	var border: Color = accent if active else Color(0.24, 0.32, 0.43, 0.65)
	var text_col: Color = Color("#ffffff") if active else Color("#d8e3ef")
	b.add_theme_color_override("font_color", text_col)
	b.add_theme_color_override("font_hover_color", Color("#ffffff"))
	b.add_theme_color_override("font_pressed_color", Color("#ffffff"))
	b.add_theme_stylebox_override("normal", _flat_style(bg, 6, border, 1, 9, 5))
	b.add_theme_stylebox_override("hover", _flat_style(bg.lightened(0.11), 6, accent.lightened(0.15), 1, 9, 5))
	b.add_theme_stylebox_override("pressed", _flat_style(accent.darkened(0.35), 6, Color("#ffffff"), 1, 9, 5))


func _make_checkbox(text_val: String, checked: bool) -> CheckBox:
	var c := CheckBox.new()
	c.text = text_val
	c.button_pressed = checked
	c.focus_mode = Control.FOCUS_NONE
	c.autowrap_mode = TextServer.AUTOWRAP_WORD
	c.add_theme_font_size_override("font_size", 12)
	if font_regular != null:
		c.add_theme_font_override("font", font_regular)
	c.add_theme_color_override("font_color", Color("#dbe6f3"))
	c.add_theme_color_override("font_hover_color", Color("#ffffff"))
	return c


func _make_stat_progress(fill_col: Color, bar_h: int = 6) -> Array:
	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = 100.0
	pb.value = 75.0
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, bar_h)
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.06, 0.09, 0.13, 0.96)
	bg_sb.set_corner_radius_all(3)
	bg_sb.set_border_width_all(1)
	bg_sb.border_color = Color(0.18, 0.25, 0.34, 0.55)
	pb.add_theme_stylebox_override("background", bg_sb)

	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = fill_col
	fill_sb.set_corner_radius_all(3)
	pb.add_theme_stylebox_override("fill", fill_sb)
	return [pb, fill_sb]


# ==============================================================================
# Build Master UI Hierarchy
# ==============================================================================
func _build_ui() -> void:
	hud_root = Control.new()
	hud_root.name = "DistrictHUDRoot"
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)

	gameplay_layer = Control.new()
	gameplay_layer.name = "GameplayHUD"
	gameplay_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gameplay_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(gameplay_layer)

	market_flash = MarketFlash.new()
	gameplay_layer.add_child(market_flash)
	market_flash.setup(self)
	_build_crosshair()
	_build_bottom_left_radar_and_stats()
	_build_top_right_status_header()
	_build_center_prompts_and_water()
	_build_placement_banner()
	_build_carry_dock()
	_build_npc_dialogue_box()
	_build_android_smartphone_overlay()
	_build_dev_anim_drawer()
	_build_district_pause_map_menu()
	_build_toast_banner()
	_build_screen_fade_overlay()


func _build_crosshair() -> void:
	crosshair_ctrl = CrosshairControl.new()
	crosshair_ctrl.name = "CenterCrosshair"
	crosshair_ctrl.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair_ctrl.offset_left = -12
	crosshair_ctrl.offset_right = 12
	crosshair_ctrl.offset_top = -12
	crosshair_ctrl.offset_bottom = 12
	crosshair_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gameplay_layer.add_child(crosshair_ctrl)


func _build_screen_fade_overlay() -> void:
	fade_overlay = ColorRect.new()
	fade_overlay.name = "ShopInteriorFadeOverlay"
	fade_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	fade_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_overlay.visible = false
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(fade_overlay)


# ------------------------------------------------------------------------------
# 1. Radar and survival meters
# ------------------------------------------------------------------------------
func _build_bottom_left_radar_and_stats() -> void:
	minimap_dock = PanelContainer.new()
	minimap_dock.name = "CompactMinimapDock"
	minimap_dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	minimap_dock.offset_left = 14
	minimap_dock.offset_right = 240
	minimap_dock.offset_top = -270
	minimap_dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	minimap_dock.offset_bottom = -14
	minimap_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap_dock.add_theme_stylebox_override("panel", _flat_style(Color.TRANSPARENT, 0, Color.TRANSPARENT, 0, 10, 9))
	gameplay_layer.add_child(minimap_dock)

	var dock_vb := VBoxContainer.new()
	dock_vb.add_theme_constant_override("separation", 4)
	dock_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap_dock.add_child(dock_vb)

	# Single crisp micro-title above 132px circular radar
	lbl_radar_district = _make_label("KHU A · 15m", 10, Color("#7dd3fc"), font_bold, true)
	lbl_radar_district.add_theme_constant_override("outline_size", 4)
	lbl_radar_district.add_theme_color_override("font_outline_color", Badge.INK)
	lbl_radar_district.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_radar_district.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	dock_vb.add_child(lbl_radar_district)

	# 132x132 Circular Radar Frame
	var radar_center_box := CenterContainer.new()
	radar_center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_vb.add_child(radar_center_box)

	var radar_frame := PanelContainer.new()
	radar_frame.custom_minimum_size = Vector2(132, 132)
	radar_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar_frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	radar_frame.add_theme_stylebox_override("panel", _flat_style(Color("#080c12"), 999, Color("#121b2b"), 2, 0, 0))
	radar_center_box.add_child(radar_frame)

	radar_ctrl = MinimapRadarControl.new()
	radar_ctrl.name = "CompactMinimapRadarCanvas"
	radar_ctrl.hud = self
	radar_ctrl.clip_contents = true
	radar_ctrl.custom_minimum_size = Vector2(132, 132)
	radar_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	radar_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	radar_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar_frame.add_child(radar_ctrl)

	# Two rows of status meters below the radar
	var stats_grid := GridContainer.new()
	stats_grid.columns = 2
	stats_grid.add_theme_constant_override("h_separation", 12)
	stats_grid.add_theme_constant_override("v_separation", 5)
	stats_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_vb.add_child(stats_grid)

	var c_hunger: Dictionary = _build_micro_stat_cell("HUD_FOOD", 5, Badge.GOLD)
	stats_grid.add_child(c_hunger["root"] as Control)
	stat_bar_hunger = c_hunger["bar"] as ProgressBar
	stat_val_hunger = c_hunger["val"] as Label

	var c_thirst: Dictionary = _build_micro_stat_cell("HUD_WATER", 6, Color("#63caff"))
	stats_grid.add_child(c_thirst["root"] as Control)
	stat_bar_thirst = c_thirst["bar"] as ProgressBar
	stat_val_thirst = c_thirst["val"] as Label

	var c_bladder: Dictionary = _build_micro_stat_cell("HUD_WC", 7, Color("#c3a5ff"))
	stats_grid.add_child(c_bladder["root"] as Control)
	stat_bar_bladder = c_bladder["bar"] as ProgressBar
	stat_val_bladder = c_bladder["val"] as Label
	stat_lbl_bladder = c_bladder["lbl"] as Label
	stat_fill_bladder = c_bladder["fill"] as StyleBoxFlat

	var c_mood: Dictionary = _build_micro_stat_cell("HUD_MOOD", 8, Badge.MINT)
	stats_grid.add_child(c_mood["root"] as Control)
	stat_bar_mood = c_mood["bar"] as ProgressBar
	stat_val_mood = c_mood["val"] as Label
	stat_fill_mood = c_mood["fill"] as StyleBoxFlat


func _build_micro_stat_cell(title: String, icon_index: int, accent: Color) -> Dictionary:
	var cell := VBoxContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.add_theme_constant_override("separation", 1)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 2)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(top)

	top.add_child(StatusIcon.new(icon_index, 26))
	var lbl_t := _make_label(title, 12, accent.lightened(0.12), font_bold)
	lbl_t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(lbl_t)

	var lbl_v := _make_label("80%", 12, Color("#e2e8f0"), font_black)
	for caption in [lbl_t, lbl_v]:
		caption.add_theme_constant_override("outline_size", 4)
		caption.add_theme_color_override("font_outline_color", Badge.INK)
	lbl_v.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(lbl_v)

	var pb_pair: Array = _make_stat_progress(accent, 8)
	var pb: ProgressBar = pb_pair[0] as ProgressBar
	var fill_sb: StyleBoxFlat = pb_pair[1] as StyleBoxFlat
	pb.add_theme_stylebox_override("background", _flat_style(Color("#344358"), 4, Color.TRANSPARENT, 0, 0, 0))
	fill_sb.set_corner_radius_all(4)
	fill_sb.border_width_bottom = 2
	fill_sb.border_color = Color("#0a132538")
	cell.add_child(pb)

	return {
		"root": cell,
		"bar": pb,
		"val": lbl_v,
		"lbl": lbl_t,
		"fill": fill_sb,
	}


# ------------------------------------------------------------------------------
# 2. TOP-RIGHT: STATUS HEADER (Cash, Day/Clock, Weather, Bike Rental, Key Strip)
# ------------------------------------------------------------------------------
func _build_top_right_status_header() -> void:
	var tr_vb := VBoxContainer.new()
	tr_vb.name = "TopRightStatusHeader"
	tr_vb.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tr_vb.offset_left = -450
	tr_vb.offset_right = -18
	tr_vb.offset_top = 14
	tr_vb.offset_bottom = 160
	tr_vb.add_theme_constant_override("separation", 5)
	tr_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gameplay_layer.add_child(tr_vb)

	# Row 1: Cash + Day/Clock + Weather pill
	var r1 := HBoxContainer.new()
	r1.alignment = BoxContainer.ALIGNMENT_END
	r1.add_theme_constant_override("separation", 10)
	r1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_vb.add_child(r1)

	lbl_cash_delta = _make_label("+$15", 14, Color("#86efac"), font_bold, true)
	lbl_cash_delta.add_theme_stylebox_override("normal", _harbor_panel(7, 4))
	lbl_cash_delta.visible = false
	lbl_cash_delta.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r1.add_child(lbl_cash_delta)

	var cash_card := PanelContainer.new()
	cash_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cash_card.add_theme_stylebox_override("panel", _harbor_panel(11, 5))
	r1.add_child(cash_card)

	var wallet := HBoxContainer.new()
	wallet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet.add_theme_constant_override("separation", 7)
	cash_card.add_child(wallet)
	wallet.add_child(Badge.new("wallet", 27))
	lbl_cash = _make_label("$420", 23, Badge.MINT, font_black)
	wallet.add_child(lbl_cash)

	var clock_card := PanelContainer.new()
	clock_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_card.add_theme_stylebox_override("panel", _harbor_panel(11, 4))
	r1.add_child(clock_card)

	var time_weather := HBoxContainer.new()
	time_weather.add_theme_constant_override("separation", 8)
	time_weather.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_card.add_child(time_weather)
	weather_icon = StatusIcon.new(HudSky.SUNNY, 42)
	weather_icon.name = "SkyCondition"
	weather_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	time_weather.add_child(weather_icon)

	var clock_vb := VBoxContainer.new()
	clock_vb.add_theme_constant_override("separation", -3)
	clock_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	time_weather.add_child(clock_vb)

	lbl_day_clock = _make_label("", 21, Color("#fff6df"), font_black)
	clock_vb.add_child(lbl_day_clock)
	lbl_weather_badge = _make_label("", 11, Badge.GOLD, font_bold)
	lbl_weather_badge.custom_minimum_size.x = 110
	clock_vb.add_child(lbl_weather_badge)

	# Row 2: Motorbike Rental Indicator (visible only when riding)
	var bike_row := HBoxContainer.new()
	bike_row.alignment = BoxContainer.ALIGNMENT_END
	bike_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_vb.add_child(bike_row)

	bike_status_pill = PanelContainer.new()
	bike_status_pill.visible = false
	bike_status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bike_status_pill.add_theme_stylebox_override("panel", _glass_style(Color(0.04, 0.12, 0.14, 0.88), 6, Color("#2dd4bf"), 1, 10, 4))
	bike_row.add_child(bike_status_pill)

	lbl_bike_status = _make_label("🏍️ Xe thuê: -$1/18m | Tốc độ: 0 km/h", 11, Color("#99f6e4"), font_bold, true)
	bike_status_pill.add_child(lbl_bike_status)

	# Row 3: Subtle compact control strip
	var hint_row := HBoxContainer.new()
	hint_row.alignment = BoxContainer.ALIGNMENT_END
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr_vb.add_child(hint_row)

	var hint_pill := PanelContainer.new()
	hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_pill.add_theme_stylebox_override("panel", _flat_style(Color(0.04, 0.055, 0.082, 0.72), 5, Color(0.22, 0.30, 0.42, 0.40), 1, 9, 3))
	hint_row.add_child(hint_pill)

	var lbl_strip := _make_label("[Esc] Sổ tay & phím chơi   [M] Bản đồ   [P] Điện thoại", 10, Color("#cbd5e1"), font_semibold)
	hint_pill.add_child(lbl_strip)


# ------------------------------------------------------------------------------
# 3. TOP-CENTER TOAST BANNER & CENTER-BOTTOM INTERACTION / WATER GAUGE
# ------------------------------------------------------------------------------
func _harbor_panel(x: int, y: int) -> StyleBoxFlat:
	var shell := _flat_style(Color("#121b2bf5"), 16, Color("#506074"), 1, x, y)
	shell.shadow_size = 5
	shell.shadow_offset = Vector2(0, 3)
	shell.shadow_color = Color("#06091266")
	return shell


func _build_toast_banner() -> void:
	_toast_stack = VBoxContainer.new()
	_toast_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(_toast_stack)
	_toast_stack.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast_stack.offset_left = -235
	_toast_stack.offset_right = 235
	toast_panel = PanelContainer.new()
	toast_panel.name = "ToastBanner"
	toast_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.add_theme_stylebox_override("panel", _harbor_panel(13, 8))
	_toast_stack.add_child(toast_panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.add_child(hb)

	toast_badge = Badge.new("check", 33)
	hb.add_child(toast_badge)

	var slip := VBoxContainer.new()
	slip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip.add_theme_constant_override("separation", 1)
	hb.add_child(slip)
	lbl_toast_stamp = _make_label("MARGIN BAY", 10, Color("#d6e1b1"), font_black)
	slip.add_child(lbl_toast_stamp)
	lbl_toast = _make_label("", 14, Color("#fff7e5"), font_bold)
	lbl_toast.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_toast.max_lines_visible = 4
	lbl_toast.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	slip.add_child(lbl_toast)


func _build_center_prompts_and_water() -> void:
	prompt_panel = ActionPrompt.new()
	gameplay_layer.add_child(prompt_panel)
	prompt_panel.setup(self)

	# Water Bucket Gauge (visible ONLY when holding physical Water Bucket)
	water_panel = PanelContainer.new()
	water_panel.name = "WaterBucketGauge"
	water_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	water_panel.offset_left = -215
	water_panel.offset_right = 215
	water_panel.offset_top = -126
	water_panel.offset_bottom = -80
	water_panel.visible = false
	water_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	water_panel.add_theme_stylebox_override("panel", _flat_style(Color("#121b2bf7"), 12, Color("#506074"), 1, 12, 6))
	gameplay_layer.add_child(water_panel)

	var wvb := VBoxContainer.new()
	wvb.add_theme_constant_override("separation", 4)
	wvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	water_panel.add_child(wvb)

	lbl_water = _make_label("XÔ NƯỚC   4.8 / 6.0 L", 11, Color("#bae6fd"), font_semibold)
	lbl_water.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wvb.add_child(lbl_water)

	var wb_pair: Array = _make_stat_progress(ActionPrompt.MINT, 8)
	water_bar = wb_pair[0] as ProgressBar
	water_bar.min_value = 0.0
	water_bar.max_value = 6.0
	water_bar.value = 4.8
	wvb.add_child(water_bar)


func _build_placement_banner() -> void:
	placement_banner = PanelContainer.new()
	placement_banner.name = "RoomPlacementHintBanner"
	placement_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	placement_banner.offset_left = -355
	placement_banner.offset_right = 355
	placement_banner.offset_top = -124
	placement_banner.offset_bottom = -86
	placement_banner.visible = false
	placement_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placement_banner.add_theme_stylebox_override("panel", _glass_style(Color(0.05, 0.14, 0.18, 0.94), 9, Color("#2dd4bf"), 2, 14, 7))
	gameplay_layer.add_child(placement_banner)

	lbl_placement_hint = _make_label(
		"KÊ ĐỒ  ·  [Chuột trái] Đặt   [R] Xoay 45°   [Esc / Chuột phải] Hủy",
		11,
		Color("#ecfeff"),
		font_bold,
		true
	)
	lbl_placement_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placement_banner.add_child(lbl_placement_hint)


# ------------------------------------------------------------------------------
# 4. CLEAN 3-SLOT PHYSICAL ITEM HOTBAR ([1] Tay không, [2] Điện thoại, [3] Đang cầm)
# ------------------------------------------------------------------------------
func _build_carry_dock() -> void:
	hotbar_panel = PanelContainer.new()
	hotbar_panel.name = "PhysicalItemHotbar"
	hotbar_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hotbar_panel.offset_left = -264
	hotbar_panel.offset_right = -18
	hotbar_panel.offset_top = -172
	hotbar_panel.offset_bottom = -18
	hotbar_panel.add_theme_stylebox_override("panel", _harbor_panel(11, 10))
	gameplay_layer.add_child(hotbar_panel)

	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 5)
	hotbar_panel.add_child(hvb)

	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 6)
	hvb.add_child(hrow)

	var slot_names: Array[String] = ["HUD_HAND", "HUD_PHONE", "HUD_ITEM"]
	var slot_icons: Array[String] = ["fist", "phone", "empty"]
	for i: int in range(slot_names.size()):
		var btn := _make_button("", 10, 64)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.tooltip_text = slot_names[i]
		var idx: int = i
		btn.pressed.connect(func() -> void:
			_play_ui_sfx("ui_click")
			if player != null and player.has_method("select_hotbar"):
				player.call("select_hotbar", idx)
		)
		hrow.add_child(btn)
		hotbar_buttons.append(btn)

		var icon := CarryIcon.new()
		icon.kind = slot_icons[i]
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn.add_child(icon)
		if i == 2:
			hotbar_item_icon = icon

		var key := _make_label(str(i + 1), 11, Badge.INK, font_black)
		_slot_keys.append(key)
		key.position = Vector2(4, 4)
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(key)

	lbl_carried_item = _make_label("Tay không", 15, Color("#ffda88"), font_black)
	lbl_carried_item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hvb.add_child(lbl_carried_item)
	lbl_item_hint = _make_label("[E] Tương tác   [Esc] Phím chơi", 12, Color("#c8d6e7"), font_regular)
	lbl_item_hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	hvb.add_child(lbl_item_hint)


# ------------------------------------------------------------------------------
# 5. NPC SPEECH AND INTERACTIVE REPLIES
# ------------------------------------------------------------------------------
func _build_npc_dialogue_box() -> void:
	dialogue_panel = StreetDialogue.new()
	hud_root.add_child(dialogue_panel)
	dialogue_panel.setup(font_regular, font_semibold)
	dialogue_panel.reveal_requested.connect(finish_dialogue_typewriter)
	dialogue_panel.chosen.connect(_trigger_dialogue_choice)
	lbl_dialogue_subtitle = dialogue_panel.subtitle


func _trigger_dialogue_choice(idx: int) -> void:
	if not _dialogue_open or idx < 0 or idx >= _dialogue_choices.size():
		return
	var ch: Dictionary = _dialogue_choices[idx]
	var prev_session: int = _dialogue_session_id
	_play_ui_sfx("ui_click")
	var cb_v: Variant = ch.get("callback", Callable())
	if cb_v is Callable:
		var cb: Callable = cb_v as Callable
		if cb.is_valid():
			cb.call()
	# If callback didn't chain into a new dialogue page, close dialogue cleanly!
	if _dialogue_session_id == prev_session:
		close_dialogue()


# ------------------------------------------------------------------------------
# 6. AUTHENTIC ANDROID SMARTPHONE OS (PhoneAndroidOverlay — 330x610px)
# ------------------------------------------------------------------------------
func _build_android_smartphone_overlay() -> void:
	# Outer Dark Titanium Smartphone Chassis (330 x 610px)
	_trade_dim = ColorRect.new()
	_trade_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_trade_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trade_dim.hide()
	hud_root.add_child(_trade_dim)
	phone_panel = PanelContainer.new()
	phone_panel.name = "PhoneAndroidOverlay"
	phone_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	phone_panel.offset_left = -354
	phone_panel.offset_right = -24 # exact 330px width
	phone_panel.offset_top = -305
	phone_panel.offset_bottom = 305 # exact 610px height
	phone_panel.visible = false
	phone_panel.mouse_filter = Control.MOUSE_FILTER_STOP

	var chassis_sb := StyleBoxFlat.new()
	chassis_sb.bg_color = Color("#131823")
	chassis_sb.set_corner_radius_all(30)
	chassis_sb.set_border_width_all(2)
	chassis_sb.border_color = Color(0.50, 0.60, 0.72, 0.78)
	chassis_sb.content_margin_left = 7
	chassis_sb.content_margin_right = 7
	chassis_sb.content_margin_top = 7
	chassis_sb.content_margin_bottom = 7
	chassis_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.60)
	chassis_sb.shadow_size = 18
	chassis_sb.shadow_offset = Vector2(0, 8)
	phone_panel.add_theme_stylebox_override("panel", chassis_sb)
	hud_root.add_child(phone_panel)

	# Inner Rounded OLED Display (clips wallpaper & app screens cleanly)
	var oled_frame := PanelContainer.new()
	oled_frame.name = "AndroidOLEDDisplay"
	oled_frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	oled_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oled_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	oled_frame.add_theme_stylebox_override("panel", _flat_style(Color("#080d18"), 23, Color(0.20, 0.28, 0.40, 0.75), 1, 0, 0))
	phone_panel.add_child(oled_frame)

	var screen_stack := Control.new()
	screen_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	oled_frame.add_child(screen_stack)

	var wallpaper := TextureRect.new()
	_wallpaper = wallpaper
	wallpaper.name = "AndroidWallpaper"
	wallpaper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wallpaper.texture = _load_ui_texture(HARBOR_WALLPAPER)
	wallpaper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wallpaper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	wallpaper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen_stack.add_child(wallpaper)

	# Layer 1: Status Bar + Active Screen Host + Bottom Android Nav Bar
	var os_vb := VBoxContainer.new()
	os_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	os_vb.add_theme_constant_override("separation", 0)
	screen_stack.add_child(os_vb)

	# --- Android Status Bar (5G  16:30  [o]  $420  92%) ---
	var status_bar := PanelContainer.new()
	status_bar.custom_minimum_size = Vector2(0, 30)
	status_bar.add_theme_stylebox_override("panel", _flat_style(Color(0.03, 0.05, 0.09, 0.68), 0, Color(0.22, 0.32, 0.46, 0.25), 0, 12, 4))
	os_vb.add_child(status_bar)

	var sb_hb := HBoxContainer.new()
	sb_hb.add_theme_constant_override("separation", 6)
	status_bar.add_child(sb_hb)

	var left_sb := HBoxContainer.new()
	left_sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_sb.add_theme_constant_override("separation", 7)
	sb_hb.add_child(left_sb)

	left_sb.add_child(_make_label("5G", 10, Color("#7dd3fc"), font_black))
	lbl_phone_clock = _make_label("16:30", 11, Color("#f8fafc"), font_bold)
	left_sb.add_child(lbl_phone_clock)

	# Top-Center Punch-Hole Camera Circle
	var cam_center := CenterContainer.new()
	cam_center.custom_minimum_size = Vector2(20, 20)
	cam_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sb_hb.add_child(cam_center)
	var punch_cam := PunchHoleCameraControl.new()
	punch_cam.custom_minimum_size = Vector2(14, 14)
	punch_cam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cam_center.add_child(punch_cam)

	var right_sb := HBoxContainer.new()
	right_sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_sb.alignment = BoxContainer.ALIGNMENT_END
	right_sb.add_theme_constant_override("separation", 7)
	sb_hb.add_child(right_sb)

	lbl_phone_cash = _make_label("$420", 11, Color("#4ade80"), font_black)
	right_sb.add_child(lbl_phone_cash)
	right_sb.add_child(_make_label("92%", 10, Color("#a7f3d0"), font_bold))

	# --- Screen Content Host ---
	var content_host := Control.new()
	content_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_host.clip_contents = true
	os_vb.add_child(content_host)

	var pages_map: Dictionary = {
		"home": _build_android_home_screen(),
		"invest": _build_android_app_invest(),
		"music": _build_android_app_music(),
		"food": _build_android_app_food(),
		"shop": _build_android_app_shop(),
		"chat": _build_android_app_chat(),
		"news": _build_android_app_news(),
		"jobs": _build_android_app_jobs(),
	}
	if _forex:
		pages_map["forex"] = _build_android_app_forex()
	for k: Variant in pages_map.keys():
		var key_str: String = str(k)
		var pg: Control = pages_map[k] as Control
		pg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pg.visible = (key_str == "home")
		content_host.add_child(pg)
		phone_screens[key_str] = pg

	# --- Android Bottom Navigation Bar (◀ Quay lại · ● Home · ✕ Cất máy) ---
	var nav_bar := PanelContainer.new()
	nav_bar.custom_minimum_size = Vector2(0, 46)
	nav_bar.add_theme_stylebox_override("panel", _flat_style(Color(0.03, 0.045, 0.08, 0.92), 0, Color(0.24, 0.34, 0.48, 0.35), 1, 8, 5))
	os_vb.add_child(nav_bar)

	var nav_vb := VBoxContainer.new()
	nav_vb.add_theme_constant_override("separation", 4)
	nav_bar.add_child(nav_vb)

	var nav_hb := HBoxContainer.new()
	nav_hb.add_theme_constant_override("separation", 6)
	nav_vb.add_child(nav_hb)

	var btn_back := _make_button("◀ Quay lại", 10, 28)
	btn_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_back, false, Color("#7dd3fc"))
	btn_back.pressed.connect(func() -> void:
		_play_ui_sfx("ui_click")
		if _active_phone_screen == "forex":
			_open_phone_screen("invest")
		elif _active_phone_screen != "home":
			_open_phone_screen("home")
		else:
			_set_phone_open_safe(false)
	)
	nav_hb.add_child(btn_back)

	var btn_home := _make_button("● Home", 10, 28)
	btn_home.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_home, false, Color("#38bdf8"))
	btn_home.pressed.connect(func() -> void:
		_play_ui_sfx("ui_click")
		_open_phone_screen("home")
	)
	nav_hb.add_child(btn_home)

	var btn_close := _make_button("✕ Cất máy", 10, 28)
	btn_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_close, false, Color("#f43f5e"))
	btn_close.pressed.connect(func() -> void:
		_play_ui_sfx("ui_click")
		_set_phone_open_safe(false)
	)
	nav_hb.add_child(btn_close)
	_nav_buttons = [btn_back, btn_home, btn_close]

	# Sleek Android bottom gesture pill
	var pill_c := CenterContainer.new()
	pill_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nav_vb.add_child(pill_c)
	var pill := PanelContainer.new()
	pill.custom_minimum_size = Vector2(88, 3)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", _flat_style(Color(0.75, 0.84, 0.94, 0.45), 2, Color(0, 0, 0, 0), 0, 0, 0))
	pill_c.add_child(pill)


func _load_phone_icon_texture(file_name: String) -> Texture2D:
	return _load_ui_texture(PHONE_ICON_DIR + file_name)


func _load_ui_texture(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res: Resource = load(res_path)
		if res is Texture2D:
			return res as Texture2D
	# Pre-import disk fallback so crisp PNGs display even before Godot --import runs!
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.new()
		if img.load(abs_path) == OK and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _image_card(texture: Texture2D, minimum: Vector2) -> TextureRect:
	var picture := TextureRect.new()
	picture.custom_minimum_size = minimum
	picture.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture = texture
	return picture


func _phone_tile(atlas_name: String, tile: int, columns: int, rows: int, fallback: String) -> Texture2D:
	if not _phone_art_atlases.has(atlas_name):
		_phone_art_atlases[atlas_name] = _load_ui_texture("res://game/assets/ui/" + atlas_name + ".webp")
	var atlas := _phone_art_atlases[atlas_name] as Texture2D
	if atlas == null:
		return _load_phone_icon_texture(fallback)
	var tile_size := Vector2(atlas.get_width() / float(columns), atlas.get_height() / float(rows))
	var origin := Vector2(tile % columns, floori(float(tile) / columns)) * tile_size
	var texture := AtlasTexture.new()
	texture.atlas = atlas
	texture.region = Rect2(origin + Vector2.ONE, tile_size - Vector2(2, 2))
	texture.filter_clip = true
	return texture


func _refresh_phone_icons_if_missing() -> void:
	for app: Dictionary in PHONE_APPS:
		var app_id: String = str(app["id"])
		var fname: String = str(app["file"])
		var tr: TextureRect = phone_icon_rects.get(app_id, null) as TextureRect
		var fb: Control = phone_icon_fallbacks.get(app_id, null) as Control
		if tr == null:
			continue
		if tr.texture == null:
			var tex: Texture2D = _load_phone_icon_texture(fname)
			if tex != null:
				tr.texture = tex
				tr.visible = true
				if fb != null:
					fb.visible = false


func _build_android_home_screen() -> Control:
	var root := MarginContainer.new()
	root.add_theme_constant_override("margin_left", 14)
	root.add_theme_constant_override("margin_right", 14)
	root.add_theme_constant_override("margin_top", 14)
	root.add_theme_constant_override("margin_bottom", 12)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	root.add_child(vb)

	# 1. Clock & Weather Hero Widget
	var hero_card := PanelContainer.new()
	hero_card.add_theme_stylebox_override("panel", _glass_style(Color(0.055, 0.10, 0.09, 0.84), 5, Color("#9d8862"), 1, 14, 9))
	vb.add_child(hero_card)

	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 2)
	hero_card.add_child(hvb)

	lbl_phone_hero_clock = _make_label("16:30", 33, Color("#f3dfb0"), font_black, true)
	hvb.add_child(lbl_phone_hero_clock)

	lbl_phone_hero_weather = _make_label("☀️ Nắng đẹp · Khu vực A", 12, Color("#fde68a"), font_bold, true)
	hvb.add_child(lbl_phone_hero_weather)

	lbl_phone_hero_sub = _make_label("Ngày 1 · Margin Bay · Ví $420", 10, Color("#cbd5e1"), font_semibold)
	hvb.add_child(lbl_phone_hero_sub)

	# 2. 3x2 Grid of 6 Android App Icons
	var grid_center := CenterContainer.new()
	grid_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(grid_center)

	var app_grid := GridContainer.new()
	app_grid.columns = 4
	app_grid.add_theme_constant_override("h_separation", 6)
	app_grid.add_theme_constant_override("v_separation", 11)
	grid_center.add_child(app_grid)

	for app: Dictionary in PHONE_APPS:
		var app_id: String = str(app["id"])
		var app_lbl: String = str(app["label"])
		var app_file: String = str(app["file"])
		var app_col: Color = app["color"] as Color
		var app_glyph: String = str(app["glyph"])

		var tile_vb := VBoxContainer.new()
		tile_vb.custom_minimum_size = Vector2(64, 72)
		tile_vb.add_theme_constant_override("separation", 5)
		tile_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		app_grid.add_child(tile_vb)

		# Square icon button holder (64x64)
		var icon_center := CenterContainer.new()
		tile_vb.add_child(icon_center)

		var icon_holder := Control.new()
		icon_holder.custom_minimum_size = Vector2(51, 51)
		icon_center.add_child(icon_holder)

		var tex: Texture2D = _load_phone_icon_texture(app_file)

		# Clean Fallback Rounded Card (visible only if PNG not yet imported/generated)
		var fb_card := PanelContainer.new()
		fb_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		fb_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fb_card.add_theme_stylebox_override("panel", _glass_style(app_col.darkened(0.18), 16, app_col.lightened(0.35), 2, 0, 0))
		fb_card.visible = (tex == null)
		icon_holder.add_child(fb_card)

		var fb_lbl := _make_label(app_glyph, 26, Color("#ffffff"), font_bold, true)
		fb_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fb_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		fb_card.add_child(fb_lbl)
		phone_icon_fallbacks[app_id] = fb_card

		# Crisp PNG Icon TextureRect
		var tr := TextureRect.new()
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = tex
		tr.visible = (tex != null)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_holder.add_child(tr)
		phone_icon_rects[app_id] = tr

		# Transparent interactive overlay button for clean hover/press feedback
		var tap_btn := Button.new()
		tap_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tap_btn.focus_mode = Control.FOCUS_NONE
		tap_btn.flat = false
		tap_btn.add_theme_stylebox_override("normal", _flat_style(Color(0, 0, 0, 0), 16, Color(1, 1, 1, 0.08), 1, 0, 0))
		tap_btn.add_theme_stylebox_override("hover", _flat_style(Color(1, 1, 1, 0.14), 16, Color(1, 1, 1, 0.55), 2, 0, 0))
		tap_btn.add_theme_stylebox_override("pressed", _flat_style(Color(0, 0, 0, 0.25), 16, Color("#ffffff"), 2, 0, 0))
		tap_btn.pressed.connect(func() -> void:
			_play_ui_sfx("ui_click")
			_open_phone_screen(app_id)
		)
		icon_holder.add_child(tap_btn)

		# Red Unread Badge Counter on "Nhắn tin"
		if app_id == "chat":
			phone_sms_badge = PanelContainer.new()
			phone_sms_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			phone_sms_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			phone_sms_badge.offset_left = -18
			phone_sms_badge.offset_right = 4
			phone_sms_badge.offset_top = -4
			phone_sms_badge.offset_bottom = 18
			phone_sms_badge.add_theme_stylebox_override("panel", _flat_style(Color("#ef4444"), 11, Color("#ffffff"), 1, 4, 1))
			icon_holder.add_child(phone_sms_badge)

			lbl_phone_sms_badge = _make_label("2", 10, Color("#ffffff"), font_black)
			lbl_phone_sms_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl_phone_sms_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			phone_sms_badge.add_child(lbl_phone_sms_badge)
			_update_sms_badge()

		var lbl_name := _make_label(app_lbl, 11, Color("#f1f5f9"), font_bold, true)
		lbl_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tile_vb.add_child(lbl_name)

	# 3. Quick Dock Strip at Bottom of Home Screen
	var dock_pill := PanelContainer.new()
	dock_pill.add_theme_stylebox_override("panel", _glass_style(Color(0.05, 0.08, 0.14, 0.78), 16, Color(0.32, 0.48, 0.66, 0.35), 1, 8, 7))
	vb.add_child(dock_pill)

	var dock_hb := HBoxContainer.new()
	dock_hb.add_theme_constant_override("separation", 8)
	dock_pill.add_child(dock_hb)

	var btn_find_bike := _make_button("📍 Tìm Xe Máy", 11, 32)
	btn_find_bike.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_find_bike, true, Color("#14b8a6"))
	btn_find_bike.pressed.connect(func() -> void:
		_play_ui_sfx("ui_click")
		var bike_pos := Vector3(-9.5, 0.14, -10.5)
		if world != null and world.has_method("get_rental_bike_pos"):
			var v: Variant = world.call("get_rental_bike_pos")
			if v is Vector3:
				bike_pos = v as Vector3
		_set_waypoint_safe(bike_pos, "Xe Máy Thuê Khu A")
	)
	dock_hb.add_child(btn_find_bike)

	var btn_arrange_room := _make_button("🛠️ Xếp Đồ Trọ [B]", 11, 32)
	btn_arrange_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_arrange_room, true, Color("#0ea5e9"))
	btn_arrange_room.pressed.connect(func() -> void:
		_play_ui_sfx("ui_click")
		_set_phone_open_safe(false)
		if player != null and player.has_method("start_furniture_placement"):
			player.call("start_furniture_placement", "")
		else:
			_show_toast("Nhấn [B] hoặc [F] trong Phòng 101 để sắp xếp đồ!", Color("#2dd4bf"))
	)
	dock_hb.add_child(btn_arrange_room)

	return root


func _make_app_shell(title: String, accent: Color, bg_tint: Color) -> Array:
	var root := PanelContainer.new()
	root.add_theme_stylebox_override("panel", _flat_style(Color(0.042, 0.058, 0.095, 0.96), 0, Color(0, 0, 0, 0), 0, 0, 0))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	root.add_child(vb)

	var hdr := PanelContainer.new()
	hdr.add_theme_stylebox_override("panel", _flat_style(bg_tint, 0, accent.darkened(0.15), 1, 12, 9))
	vb.add_child(hdr)

	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 8)
	hdr.add_child(hdr_hb)

	var lbl_t := _make_label(title, 13, Color("#ffffff"), font_black, true)
	lbl_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_hb.add_child(lbl_t)

	var body_margin := MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 10)
	body_margin.add_theme_constant_override("margin_right", 10)
	body_margin.add_theme_constant_override("margin_top", 8)
	body_margin.add_theme_constant_override("margin_bottom", 8)
	vb.add_child(body_margin)

	return [root, hdr_hb, body_margin]


func _build_fridge_overlay() -> void:
	_fridge_overlay = PanelContainer.new()
	_fridge_overlay.name = "Room101FridgeInventory"
	_fridge_overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_fridge_overlay.offset_left = -252.0
	_fridge_overlay.offset_right = 252.0
	_fridge_overlay.offset_top = -226.0
	_fridge_overlay.offset_bottom = 226.0
	_fridge_overlay.add_theme_stylebox_override("panel", _flat_style(Color("#13282a"), 9, Color("#7eaa9b"), 2, 16, 14))
	hud_root.add_child(_fridge_overlay)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 9)
	_fridge_overlay.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	var title := _make_label("Ngăn mát  /  Phòng 101", 20, Color("#f7e7bf"), font_black)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := _make_button("Đóng [Esc]", 11, 30)
	_style_button(close, false, Color("#9bcaba"))
	close.pressed.connect(close_phone)
	header.add_child(close)
	_fridge_count = _make_label("", 11, Color("#a9cbc1"), font_bold)
	content.add_child(_fridge_count)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)
	_fridge_rows = VBoxContainer.new()
	_fridge_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fridge_rows.add_theme_constant_override("separation", 6)
	scroll.add_child(_fridge_rows)
	_fridge_store = _make_button("Cất phần ăn đang mang", 12, 35)
	_style_button(_fridge_store, true, Color("#9bcaba"))
	_fridge_store.pressed.connect(func() -> void:
		if world.call("store_fridge_food"):
			_refresh_fridge_rows()
	)
	content.add_child(_fridge_store)


func _refresh_fridge_rows() -> void:
	for row in _fridge_rows.get_children():
		_fridge_rows.remove_child(row)
		row.queue_free()
	_fridge_expiry_labels.clear()
	_fridge_use_buttons.clear()
	var fridge: RoomFridge = world.get("fridge")
	_fridge_count.text = "%d / %d phần ăn" % [fridge.items.size(), RoomFridge.CAPACITY]
	_fridge_store.disabled = not fridge.has_room() or String(player.get("carried_item_id")) != "food_bag"
	if fridge.items.is_empty():
		_fridge_rows.add_child(_make_label("Ngăn mát trống. Có thể cất phần ăn nhận từ GrabBite.", 13, Color("#b1cbc1")))
	for i in fridge.items.size():
		var food: Dictionary = RoomFridge.FOODS[fridge.items[i].id]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _flat_style(Color("#193736"), 6, Color("#46716a"), 1, 7, 6))
		_fridge_rows.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		card.add_child(row)
		row.add_child(_image_card(_phone_tile("margin_bay_editorial", int(food.tile), 2, 3, "harbor_bite.svg"), Vector2(77, 59)))
		var labels := VBoxContainer.new()
		labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(labels)
		labels.add_child(_make_label(String(food.name), 15, Color("#f4e2bd"), font_bold))
		var expiry := _make_label("", 11, Color("#9bcaba"))
		_fridge_expiry_labels.append(expiry)
		labels.add_child(expiry)
		var action := _make_button("Dùng", 11, 30)
		_style_button(action, true, Color("#9bcaba"))
		action.pressed.connect(_submit_fridge_item.bind(i, true))
		row.add_child(action)
		_fridge_use_buttons.append(action)
		var discard := _make_button("Bỏ", 11, 30)
		_style_button(discard, false, Color("#df9f85"))
		discard.pressed.connect(_submit_fridge_item.bind(i, false))
		row.add_child(discard)
	_refresh_fridge_freshness()


func _submit_fridge_item(index: int, eat: bool) -> void:
	if world.call("use_fridge_item", index, eat):
		_refresh_fridge_rows()


func _refresh_fridge_freshness() -> void:
	_fridge_minute = int(world.call("fridge_now"))
	var fridge: RoomFridge = world.get("fridge")
	for i in fridge.items.size():
		var remaining := int(fridge.items[i].expires) - _fridge_minute
		var ttl := "%d giờ %02d phút" % [floori(remaining / 60.0), remaining % 60] if remaining >= 60 else "%d phút" % remaining
		var badge := _fridge_expiry_labels[i]
		badge.text = "Đã hỏng" if remaining <= 0 else ("Sắp hỏng · " if remaining <= 90 else "Còn tươi · ") + ttl
		badge.add_theme_color_override("font_color", Color("#f2a68d") if remaining <= 0 else (Color("#f7ca83") if remaining <= 90 else Color("#a9d5b9")))
		_fridge_use_buttons[i].disabled = remaining <= 0


const PostCounter := preload("res://game/itch/counter.gd")
var post_counter: PostCounter
var post_restock := 0.0


func open_post_counter() -> void:
	if post_counter or _is_phone_open() or _is_menu_open() or _dialogue_open:
		return
	var wait := ceili(post_restock - ((player.day_number-1) * 1440.0 + player.game_minutes))
	if wait > 0:
		_show_toast(tr("POST_NEXT") % wait, Color("#ffc365"))
		return
	post_counter = PostCounter.new()
	hud_root.add_child(post_counter)
	hud_root.move_child(post_counter,_trade_dim.get_index())
	post_counter.setup(self)
	# Same movement and cursor lock as the phone. Time and survival stay live.
	player.set_phone_app_open(true)
	phone_panel.hide()


func close_post_counter() -> void:
	if not post_counter:
		return
	post_counter.hide()
	post_counter.queue_free()
	post_counter = null
	close_phone()


func _build_android_app_jobs() -> Control:
	var shell := _make_app_shell("Việc làm  /  Big Al", Color("#b77c4d"), Color("#372b21"))
	var body: MarginContainer = shell[2]
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	list.add_child(_image_card(_phone_tile("margin_bay_editorial", 4, 2, 3, "harbor_jobs.svg"), Vector2(0, 102)))
	var shift := _job_card(list, "Quét vỉa hè", "BIG AL", 12, "harbor_jobs.svg")
	_jobs_progress = _make_label("", 11, Color("#d5bea0"))
	_jobs_progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shift.add_child(_jobs_progress)
	var actions := HBoxContainer.new()
	shift.add_child(actions)
	_jobs_button = _make_button("Nhận ca", 11, 32)
	_style_button(_jobs_button, true, Color("#d9a366"))
	_jobs_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_jobs_button.pressed.connect(func() -> void:
		var street_shift: Node = world.get("street_shift")
		street_shift.call("accept", player)
		_pin_work("street_shift", "Quầy việc Big Al")
		_refresh_phone_jobs()
	)
	actions.add_child(_jobs_button)
	_job_pin(actions, "Chỉ đường", "street_shift", "Quầy việc Big Al")
	var warehouse := _job_card(list, "Bốc xếp", "KHO HÀNG", 22, "harbor_shop.svg")
	_job_pin(warehouse, "Chỉ đường", "warehouse_job", "Kho hàng")
	var post := _job_card(list, tr("POST_JOB"), tr("POST_NAME"), PostCounter.Shift.COUNT * PostCounter.Shift.RATE, "harbor_news.svg")
	var info := _make_label(tr("POST_GPS"),11,Color("#d5bea0"))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	post.add_child(info)
	_job_pin(post, "Chỉ đường", "shipping_station", "Quầy Bưu Cục")
	return shell[0]


func _job_card(parent: VBoxContainer, title: String, location: String, pay: int, icon: String) -> VBoxContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _flat_style(Color("#292520"), 5, Color("#735c43"), 1, 8, 7))
	parent.add_child(card)
	var column := VBoxContainer.new()
	card.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var badge := _image_card(_load_phone_icon_texture(icon), Vector2(31, 31))
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	header.add_child(badge)
	var labels := VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(labels)
	labels.add_child(_make_label(location, 9, Color("#cda986"), font_bold))
	labels.add_child(_make_label(title, 14, Color("#f2e1c1"), font_black))
	header.add_child(_make_label("$%d" % pay, 14, Color("#f2c37d"), font_black))
	return column


func _job_pin(parent: Container, title: String, id: String, place: String) -> void:
	var button := _make_button(title, 11, 30)
	_style_button(button, false, Color("#d9a366"))
	button.pressed.connect(_pin_work.bind(id, place))
	parent.add_child(button)


func _pin_work(id: String, place: String) -> void:
	if world != null and world.has_method("work_destination"):
		_set_waypoint_safe(world.call("work_destination", id), place)
		_show_toast("GPS · %s" % place, Color("#d9a366"))


func _refresh_phone_jobs() -> void:
	if world == null or not world.has_method("work_destination"):
		_jobs_button.disabled = true
		_jobs_progress.text = "Có ca làm tại Khu A."
		return
	var shift: Node = world.get("street_shift")
	var active := bool(shift.get("active"))
	var paid := int(shift.get("last_paid_day")) == _p_int("day_number", 1)
	var cleaned := int(shift.get("cleaned"))
	_jobs_button.disabled = active or paid
	_jobs_button.text = "Đã nhận ca" if active else ("Đã lĩnh công" if paid else "Nhận ca")
	if paid:
		_jobs_progress.text = "Phiếu hôm nay đã ký."
	elif active and cleaned == 3:
		_jobs_progress.text = "3/3 vệt sạch. Về quầy Big Al lĩnh công."
	elif active:
		_jobs_progress.text = "%d/3 vệt sạch. Cầm chổi rồi giữ chuột trái tại vệt." % cleaned
	else:
		_jobs_progress.text = "Quét 3 vệt, lĩnh công tại quầy Big Al."


# ------------------------------------------------------------------------------
# ANDROID APP 1: 📈 Đầu tư (TradeX)
# ------------------------------------------------------------------------------
func _market_minute() -> int:
	return (player.day_number - 1) * SpotMarket.MINUTES + floori(player.game_minutes)


func _init_tradex_stocks(run_seed := -1) -> void:
	if market_flash:
		market_flash.hide()
	market = SpotMarket.new(_market_minute(), run_seed)
	_stocks = market.instruments


func _schedule_market_story() -> void:
	if not _forex.has_session():
		return
	# Use the exact in-world publication times, including when sleeping through both.
	for bulletin in ForexSession.BULLETINS:
		market.schedule(_forex.start_minute + int(bulletin.offset), str(bulletin.id).to_upper())


func _tick_tradex_market() -> void:
	if not market or _is_menu_open():
		return
	var now := _market_minute()
	if now <= market.minute:
		return
	var previous := market.minute
	market.advance_to(now, _check_stock_limits)
	if not market.headlines.is_empty() and market.headlines.front().at > previous:
		_refresh_market_news()
		var latest: Dictionary = market.headlines.front()
		# Sleep and work skips go straight into the archive. Do not replay old alerts.
		if now == previous + 1 and post_counter:
			post_counter.announce(latest)
		elif now == previous + 1 and not _dialogue_open and not _is_dev_open() and not _is_phone_open():
			market_flash.announce(latest)
			if not str(latest.id).begins_with("RUMB_"):
				_play_ui_sfx("sms_notify", -8.0)
	market_flash.refresh(market)
	if tradex and tradex.is_visible_in_tree():
		_refresh_tradex_ui()


func _build_android_app_invest() -> Control:
	tradex = TradeMobile.new()
	tradex.setup(self)
	_stock_stop = tradex.stop
	_stock_target = tradex.target
	lbl_tradex_cash = tradex.cash
	return tradex


func _fit_phone() -> void:
	var trading := _active_phone_screen in ["invest", "forex"]
	var landscape := _active_phone_screen == "invest" and tradex.wide
	var frame := Vector2(436,756) if trading else Vector2(330,610)
	var right := 36 if trading else 24
	if landscape:
		frame = Vector2(1080,680)
	phone_panel.set_anchors_preset(Control.PRESET_CENTER if landscape else Control.PRESET_CENTER_RIGHT)
	phone_panel.offset_right = frame.x/2. if landscape else -right
	phone_panel.offset_left = phone_panel.offset_right - frame.x
	phone_panel.offset_top = -frame.y/2.
	phone_panel.offset_bottom = frame.y/2.
	_trade_dim.color = Color(.02,.03,.06,.67 if landscape else .36)
	_wallpaper.visible = not trading
	_update_toast_anchor(_is_menu_open())
	var keys := ["TX_BACK","TX_HOME","TX_CLOSE"]
	var standard := ["◀ Quay lại","● Home","✕ Cất máy"]
	for i in _nav_buttons.size():
		_nav_buttons[i].text = keys[i] if trading else standard[i]
		_nav_buttons[i].add_theme_font_size_override("font_size", 12 if trading else 10)


func _trade_stock(stock_idx: int, is_buy: bool) -> void:
	if stock_idx < 0 or stock_idx >= _stocks.size():
		return
	var st: Dictionary = _stocks[stock_idx]
	var sym: String = str(st["sym"])
	var price_int: int = maxi(1, int(roundf(float(st["price"]))))
	var cash_val: int = _p_int("cash", 420)
	var shares: int = int(st["shares"])

	if is_buy:
		if cash_val < price_int:
			_show_toast(tr("TX_FUNDS"), Color("#f87171"))
			return
		var prev_total_cost: float = float(st["avg_cost"]) * float(shares)
		shares += 1
		st["shares"] = shares
		st["avg_cost"] = (prev_total_cost + float(price_int)) / float(shares)
		_apply_cash_and_mood(-price_int, 2.0, tr("TX_BOUGHT").format({"sym":sym, "price":price_int}), Color("#4ade80"))
	else:
		if shares <= 0:
			_show_toast(tr("TX_EMPTY").format({"sym":sym}), Color("#f59e0b"))
			return
		_sell_stock(st, 1, price_int, tr("TX_MANUAL"))

	_selected_stock_idx = stock_idx
	_refresh_tradex_ui()
	_refresh_phone_ui()


func _save_stock_limits() -> void:
	var st := _stocks[_selected_stock_idx]
	var stop := _whole_stock_price(_stock_stop.text)
	var target := _whole_stock_price(_stock_target.text)
	var price := roundi(float(st.price))
	if stop < 0 or target < 0 or (stop > 0 and stop >= price) or (target > 0 and target <= price):
		_show_toast(tr("TX_INVALID").format({"price":price}), Color("#f0af9e"))
		return
	if int(st.shares) <= 0:
		return
	st["stop"] = stop
	st["target"] = target
	tradex.discard_limits(st.sym)
	_refresh_tradex_ui()
	_show_toast(tr("TX_SAVED").format({"sym":st.sym}), Color("#a7d9bd"))


func _whole_stock_price(value: String) -> int:
	var clean := value.strip_edges()
	if clean.is_empty():
		return 0
	if not clean.is_valid_int() or int(clean) <= 0:
		return -1
	return int(clean)


func _check_stock_limits(stock: Dictionary) -> void:
	if int(stock.shares) <= 0:
		return
	var price := roundi(float(stock.price))
	var stop := int(stock.get("stop", 0))
	var target := int(stock.get("target", 0))
	if stop > 0 and price <= stop:
		_sell_stock(stock, int(stock.shares), price, tr("TX_SL"))
	elif target > 0 and price >= target:
		_sell_stock(stock, int(stock.shares), price, tr("TX_TP"))


func _sell_stock(stock: Dictionary, count: int, price: int, reason: String) -> void:
	var profit := (float(price) - float(stock.avg_cost)) * count
	stock["shares"] = int(stock.shares) - count
	if int(stock.shares) == 0:
		stock["avg_cost"] = 0.0
		stock.erase("stop")
		stock.erase("target")
		tradex.discard_limits(stock.sym)
	var tint := Color("#a7d9bd") if profit >= 0.0 else Color("#f0af9e")
	_apply_cash_and_mood(price * count, 5.0 if profit >= 0.0 else -3.0,
		"TradeX · %s %d %s @ $%d · P/L %+.0f" % [reason, count, stock.sym, price, profit], tint)


func _apply_cash_and_mood(delta_cash: int, delta_mood: float, toast_msg: String, toast_col: Color) -> void:
	if player != null and player.has_method("modify_stats"):
		player.call("modify_stats", 0.0, 0.0, 0.0, delta_mood, delta_cash)
	elif player != null:
		player.set("cash", maxi(0, _p_int("cash", 420) + delta_cash))
		player.set("mood", clampf(_p_float("mood", 78.0) + delta_mood, 0.0, 100.0))
	_show_toast(toast_msg, toast_col)


func _refresh_tradex_ui() -> void:
	if tradex:
		tradex.refresh()


# ------------------------------------------------------------------------------
# ANDROID APP 2: 🎵 Nghe nhạc (VibeMusic)
# ------------------------------------------------------------------------------
func _build_android_app_music() -> Control:
	var shell: Array = _make_app_shell("VibeMusic  /  Lo-Fi", Color("#b87f65"), Color("#3b2b34"))
	var root: Control = shell[0] as Control
	var body_margin: MarginContainer = shell[2] as MarginContainer

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 9)
	body_margin.add_child(vb)

	var art_frame := PanelContainer.new()
	art_frame.custom_minimum_size = Vector2(0, 156)
	art_frame.add_theme_stylebox_override("panel", _flat_style(Color("#3b2b34"), 6, Color("#b28565"), 1, 8, 8))
	vb.add_child(art_frame)
	var album := HBoxContainer.new()
	album.add_theme_constant_override("separation", 13)
	art_frame.add_child(album)

	music_art_ctrl = AlbumArtControl.new()
	music_art_ctrl.custom_minimum_size.x = 102
	music_art_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	album.add_child(music_art_ctrl)

	var meta_vb := VBoxContainer.new()
	meta_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_vb.add_theme_constant_override("separation", 4)
	album.add_child(meta_vb)

	lbl_music_title = _make_label("Slay the Bells", 20, Color("#f6dfb1"), font_black)
	lbl_music_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta_vb.add_child(lbl_music_title)

	lbl_music_artist = _make_label("VibeMusic", 11, Color("#e0bbaa"), font_semibold)
	meta_vb.add_child(lbl_music_artist)

	lbl_music_state = _make_label("Đang tạm dừng", 10, Color("#bda5a7"), font_semibold)
	meta_vb.add_child(lbl_music_state)

	# Transport Buttons: ⏮ Trước / ▶ Phát-Dừng / ⏭ Sau
	var ctrl_hb := HBoxContainer.new()
	ctrl_hb.add_theme_constant_override("separation", 8)
	vb.add_child(ctrl_hb)

	var btn_prev := _make_button("⏮ Trước", 11, 36)
	btn_prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_prev, false, Color("#d3a587"))
	btn_prev.pressed.connect(func() -> void:
		_play_ui_sfx("ui_click")
		_music_prev()
	)
	ctrl_hb.add_child(btn_prev)

	btn_music_play = _make_button("▶ Phát", 12, 36)
	btn_music_play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_music_play, true, Color("#d3a587"))
	btn_music_play.pressed.connect(func() -> void:
		_play_ui_sfx("ui_click")
		_music_toggle_play()
	)
	ctrl_hb.add_child(btn_music_play)

	var btn_next := _make_button("⏭ Sau", 11, 36)
	btn_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_next, false, Color("#d3a587"))
	btn_next.pressed.connect(func() -> void:
		_play_ui_sfx("ui_click")
		_music_next()
	)
	ctrl_hb.add_child(btn_next)

	# Volume Slider
	var vol_card := PanelContainer.new()
	vol_card.add_theme_stylebox_override("panel", _flat_style(Color("#28242b"), 5, Color("#6c4d52"), 1, 10, 6))
	vb.add_child(vol_card)

	var vol_vb := VBoxContainer.new()
	vol_vb.add_theme_constant_override("separation", 3)
	vol_card.add_child(vol_vb)

	var vol_hdr := HBoxContainer.new()
	vol_vb.add_child(vol_hdr)
	var vlbl := _make_label("🔊 Âm lượng nhạc", 10, Color("#e9d5ff"), font_bold)
	vlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_hdr.add_child(vlbl)
	lbl_music_vol = _make_label("75%", 10, Color("#e2b78f"), font_black)
	vol_hdr.add_child(lbl_music_vol)

	sld_music_vol = HSlider.new()
	sld_music_vol.min_value = 0.0
	sld_music_vol.max_value = 1.0
	sld_music_vol.step = 0.05
	sld_music_vol.value = _local_music_volume
	sld_music_vol.focus_mode = Control.FOCUS_NONE
	sld_music_vol.value_changed.connect(func(v: float) -> void:
		_local_music_volume = v
		if lbl_music_vol != null:
			lbl_music_vol.text = "%d%%" % int(roundf(v * 100.0))
		var sm: Node = _get_sound_manager()
		if sm != null and sm.has_method("set_music_volume"):
			sm.call("set_music_volume", v)
	)
	vol_vb.add_child(sld_music_vol)

	# Playlist Selector
	vb.add_child(_make_label("Danh sách phát", 12, Color("#e0bbaa"), font_bold))
	music_track_buttons.clear()
	for i: int in range(FALLBACK_MUSIC_TRACKS.size()):
		var tr_info: Dictionary = FALLBACK_MUSIC_TRACKS[i]
		var tb := _make_button("%s  ·  %s" % [tr_info.title, tr_info.artist], 10, 33)
		tb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.icon = AlbumArtControl.COVERS[i] if i < AlbumArtControl.COVERS.size() else _load_phone_icon_texture("harbor_vibe.svg")
		tb.add_theme_constant_override("icon_max_width", 21)
		var tidx: int = i
		tb.pressed.connect(func() -> void:
			_play_ui_sfx("ui_click")
			_music_play_index(tidx)
		)
		vb.add_child(tb)
		music_track_buttons.append(tb)

	return root


func _music_play_index(idx: int) -> void:
	_local_music_idx = idx
	_local_music_playing = true
	var sm: Node = _get_sound_manager()
	if sm != null and sm.has_method("play_music"):
		sm.call("play_music", idx)
		if sm.has_method("set_music_volume"):
			sm.call("set_music_volume", _local_music_volume)
	_refresh_music_ui()


func _music_toggle_play() -> void:
	var sm: Node = _get_sound_manager()
	if sm != null and sm.has_method("toggle_music_pause"):
		if sm.has_method("get_current_track_index") and int(sm.call("get_current_track_index")) < 0 and sm.has_method("play_music"):
			sm.call("play_music", maxi(0, _local_music_idx))
			if sm.has_method("set_music_volume"):
				sm.call("set_music_volume", _local_music_volume)
		else:
			sm.call("toggle_music_pause")
	else:
		_local_music_playing = not _local_music_playing
	_refresh_music_ui()


func _music_next() -> void:
	var sm: Node = _get_sound_manager()
	if sm != null and sm.has_method("next_music"):
		sm.call("next_music")
	else:
		_local_music_idx = (_local_music_idx + 1) % FALLBACK_MUSIC_TRACKS.size()
		_local_music_playing = true
	_refresh_music_ui()


func _music_prev() -> void:
	var sm: Node = _get_sound_manager()
	if sm != null and sm.has_method("prev_music"):
		sm.call("prev_music")
	else:
		_local_music_idx = (_local_music_idx - 1 + FALLBACK_MUSIC_TRACKS.size()) % FALLBACK_MUSIC_TRACKS.size()
		_local_music_playing = true
	_refresh_music_ui()


func _is_music_playing_now() -> bool:
	var sm: Node = _get_sound_manager()
	if sm != null and sm.has_method("is_music_playing"):
		return bool(sm.call("is_music_playing"))
	return _local_music_playing


func _get_music_track_index_now() -> int:
	var sm: Node = _get_sound_manager()
	if sm != null and sm.has_method("get_current_track_index"):
		var idx: int = int(sm.call("get_current_track_index"))
		if idx >= 0:
			return idx
	return _local_music_idx


func _refresh_music_ui() -> void:
	var idx: int = _get_music_track_index_now()
	var playing: bool = _is_music_playing_now()
	var info: Dictionary = FALLBACK_MUSIC_TRACKS[idx % FALLBACK_MUSIC_TRACKS.size()]
	var sm: Node = _get_sound_manager()
	if sm != null and sm.has_method("get_current_track_info"):
		var raw_info: Variant = sm.call("get_current_track_info")
		if raw_info is Dictionary and not (raw_info as Dictionary).is_empty():
			info = raw_info as Dictionary

	if lbl_music_title != null:
		lbl_music_title.text = str(info.get("title", "Slay the Bells"))
	if lbl_music_artist != null:
		lbl_music_artist.text = str(info.get("artist", "VibeMusic"))
	if lbl_music_state != null:
		lbl_music_state.text = "● Đang phát" if playing else "Tạm dừng"
		lbl_music_state.add_theme_color_override("font_color", Color("#b5d8ab") if playing else Color("#d4b5ac"))
	if btn_music_play != null:
		btn_music_play.text = "⏸ Dừng" if playing else "▶ Phát"
		_style_button(btn_music_play, true, Color("#d3a587"))
	if sm != null and sm.has_method("get_music_volume") and sld_music_vol != null:
		var sm_vol: float = clampf(float(sm.call("get_music_volume")), 0.0, 1.0)
		_local_music_volume = sm_vol
		sld_music_vol.set_value_no_signal(sm_vol)
		if lbl_music_vol != null:
			lbl_music_vol.text = "%d%%" % int(roundf(sm_vol * 100.0))
	for i: int in range(music_track_buttons.size()):
		_style_button(music_track_buttons[i], i == idx, Color("#d3a587"))
	if music_art_ctrl != null:
		music_art_ctrl.track_idx = idx
		music_art_ctrl.is_playing = playing
		music_art_ctrl.queue_redraw()


# ------------------------------------------------------------------------------
# ANDROID APP 3: 🍔 Đặt đồ ăn (GrabBite -> Bưu cục / Khu Nhận Đồ Ship)
# ------------------------------------------------------------------------------
func _build_android_app_food() -> Control:
	var shell: Array = _make_app_shell("🍔 GrabBite · Đặt Đồ Ăn", Color("#f97316"), Color("#2c130a"))
	var root: Control = shell[0] as Control
	var body_margin: MarginContainer = shell[2] as MarginContainer

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	body_margin.add_child(vb)

	var banner := PanelContainer.new()
	banner.add_theme_stylebox_override("panel", _flat_style(Color(0.16, 0.09, 0.05, 0.90), 8, Color("#fb923c"), 1, 9, 6))
	vb.add_child(banner)
	var blbl := _make_label("Nhận túi tại Bưu Cục · [E] Nhặt · Chuột trái ăn", 11, Color("#fed7aa"), font_semibold)
	blbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	banner.add_child(blbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	var menu_items: Array[Dictionary] = [
		{"id": "pho_bo", "name": "Phở Bò Đặc Biệt", "price": 9, "desc": "+55 Đói · +15 Khát · +14 Vui"},
		{"id": "banh_mi", "name": "Bánh Mì Trứng", "price": 4, "desc": "+32 Đói · +6 Vui"},
		{"id": "tra_sua", "name": "Trà Sữa Trân Châu", "price": 5, "desc": "+42 Khát · +12 Vui"},
		{"id": "ga_ran", "name": "Combo Gà Rán", "price": 12, "desc": "+65 Đói · +15 Khát · +18 Vui"},
	]
	scroll.add_child(_build_photo_catalog(menu_items, "food", Color("#f97316")))

	var btn_pin_post := _make_button("📍 Dẫn GPS tới Bưu Cục Nhận Đồ", 11, 32)
	_style_button(btn_pin_post, false, Color("#38bdf8"))
	btn_pin_post.pressed.connect(func() -> void:
		_play_ui_sfx("ui_click")
		_set_waypoint_safe(Vector3(-7.8, 0.14, -8.8), "Bưu Cục / Nhận Ship")
	)
	vb.add_child(btn_pin_post)

	return root


func _build_photo_catalog(items: Array[Dictionary], category: String, accent: Color) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var is_food := category == "food"
	for i in items.size():
		var item: Dictionary = items[i]
		var item_id := str(item["id"])
		var item_name := str(item["name"])
		var price := int(item["price"])
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _flat_style(Color("#18261f"), 7, accent.darkened(0.58), 1, 7, 7))
		grid.add_child(card)
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 4)
		card.add_child(body)
		var photo := _phone_tile("margin_bay_editorial", i, 2, 3, "icon_food.png") if is_food else _phone_tile("shopzone_catalog", i, 3, 4, "icon_shop.png")
		var preview := _image_card(photo, Vector2(116, 81 if is_food else 110))
		if not is_food:
			preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		body.add_child(preview)
		var title := _make_label(item_name, 12, Color("#f2f1dc"), font_black)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(title)
		var description := _make_label(str(item["desc"]), 10, Color("#c5ceba"), font_regular)
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		description.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_child(description)
		var order := _make_button(("Đặt $%d" if is_food else "Mua $%d") % price, 11, 30)
		order.tooltip_text = item_name
		_style_button(order, true, accent)
		order.pressed.connect(func() -> void: _order_online(category, item_id, price, item_name))
		body.add_child(order)
	return grid


# ------------------------------------------------------------------------------
# ANDROID APP 4: 🛒 Mua đồ (ShopZone — Nội thất Bưu cục + Đổi màu Tường & Sàn)
# ------------------------------------------------------------------------------
func _build_android_app_shop() -> Control:
	var shell: Array = _make_app_shell("🛒 ShopZone · Nội Thất & Trọ", Color("#0ea5e9"), Color("#0a2033"))
	var root: Control = shell[0] as Control
	var body_margin: MarginContainer = shell[2] as MarginContainer

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_margin.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	scroll.add_child(vb)

	# --- Section A: Nội thất Trọ 101 (Giao tại Bưu cục) ---
	vb.add_child(_make_label("NỘI THẤT PHÒNG 101", 13, Color("#bae6fd"), font_black))
	var sub_a := _make_label("Nhận kiện tại Bưu Cục. Mang về phòng, bấm [E] để kê hoặc [G] mở nhanh.", 11, Color("#cbd5e1"), font_regular)
	sub_a.autowrap_mode = TextServer.AUTOWRAP_WORD
	vb.add_child(sub_a)

	var furn_items: Array[Dictionary] = [
		{"id": "FurnSofa", "name": "Ghế Sofa", "price": 45, "desc": "Ghế thư giãn"},
		{"id": "FurnTVStand", "name": "TV & Kệ", "price": 65, "desc": "Màn hình phẳng và kệ gỗ"},
		{"id": "FurnBookshelf", "name": "Kệ sách", "price": 35, "desc": "Kệ cao sát tường"},
		{"id": "FurnPlantPot", "name": "Cây cảnh", "price": 20, "desc": "Chậu đất nung"},
		{"id": "FurnRug", "name": "Thảm lót sàn", "price": 18, "desc": "Thảm dệt"},
		{"id": "FurnBed", "name": "Giường mới", "price": 80, "desc": "Nghỉ ngơi · +25 Cảm xúc"},
		{"id": "FurnDeskPC", "name": "Bàn Trading Pro", "price": 120, "desc": "Bàn máy hai màn hình"},
		{"id": "FurnFridge", "name": "Tủ lạnh mini", "price": 55, "desc": "Mì và nước mát"},
		{"id": "FurnOfficeChair", "name": "Ghế xoay văn phòng", "price": 28, "desc": "Ghế có bánh xe"},
		{"id": "FurnWorkTable", "name": "Bàn làm việc", "price": 55, "desc": "Mặt gỗ, chân sắt"},
		{"id": "FurnFileCabinet", "name": "Tủ hồ sơ", "price": 36, "desc": "Hai ngăn kéo"},
	]
	vb.add_child(_build_photo_catalog(furn_items, "furniture", Color("#0ea5e9")))

	vb.add_child(HSeparator.new())

	# --- Section B: Tuỳ biến Phòng Trọ (Đổi màu Tường & Sàn ngay lập tức!) ---
	vb.add_child(_make_label("🎨 TUỲ BIẾN PHÒNG TRỌ 101 (ĐỔI NGAY!)", 11, Color("#fde68a"), font_black))

	vb.add_child(_make_label("Màu Sơn Tường:", 10, Color("#cbd5e1"), font_bold))
	var wall_grid := GridContainer.new()
	wall_grid.columns = 2
	wall_grid.add_theme_constant_override("h_separation", 6)
	wall_grid.add_theme_constant_override("v_separation", 6)
	vb.add_child(wall_grid)

	wall_theme_buttons.clear()
	var wall_defs: Array[Dictionary] = [
		{"key": "cream", "label": "Kem ấm", "col": Color("#ede3d0")},
		{"key": "mint", "label": "Xanh Mint", "col": Color("#9fe2cf")},
		{"key": "slate", "label": "Xám Hiện đại", "col": Color("#94a3b8")},
		{"key": "warm_gold", "label": "Vàng Nắng", "col": Color("#f6d57a")},
	]
	for wd: Dictionary in wall_defs:
		var wk: String = str(wd["key"])
		var wl: String = str(wd["label"])
		var wc: Color = wd["col"] as Color
		var wb := _make_button("■ " + wl, 10, 30)
		wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wb.pressed.connect(func() -> void:
			_apply_room101_theme(wk, _selected_floor_key)
		)
		wall_grid.add_child(wb)
		wall_theme_buttons[wk] = {"btn": wb, "col": wc}

	vb.add_child(_make_label("Chất Liệu Sàn Nhà:", 10, Color("#cbd5e1"), font_bold))
	var floor_vb := VBoxContainer.new()
	floor_vb.add_theme_constant_override("separation", 5)
	vb.add_child(floor_vb)

	floor_theme_buttons.clear()
	var floor_defs: Array[Dictionary] = [
		{"key": "wood_warm", "label": "Sàn gỗ nâu", "col": Color("#b47b4e")},
		{"key": "tile_white", "label": "Gạch trắng sáng", "col": Color("#e2e8f0")},
		{"key": "wood_dark", "label": "Gỗ tối sang", "col": Color("#6d4c3d")},
	]
	for fd: Dictionary in floor_defs:
		var fk: String = str(fd["key"])
		var fl: String = str(fd["label"])
		var fc: Color = fd["col"] as Color
		var fb := _make_button("■ " + fl, 10, 30)
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		fb.pressed.connect(func() -> void:
			_apply_room101_theme(_selected_wall_key, fk)
		)
		floor_vb.add_child(fb)
		floor_theme_buttons[fk] = {"btn": fb, "col": fc}

	_refresh_room_theme_buttons()
	return root


func _order_online(category: String, item_id: String, price: int, item_name: String) -> void:
	var cash_val: int = _p_int("cash", 420)
	if cash_val < price:
		_show_toast("Không đủ tiền đặt %s (cần $%d)!" % [item_name, price], Color("#f87171"))
		return
	if world != null and world.has_method("order_online_item"):
		world.call("order_online_item", category, item_id, price, item_name)
	else:
		_play_ui_sfx("cash_register")
		_apply_cash_and_mood(-price, 3.0, "📦 Đã đặt '%s' (-$%d)! Ra Bưu cục nhận hàng!" % [item_name, price], Color("#38bdf8"))
		push_phone_sms("Bưu Cục Khu A", "Đơn '%s' đã sẵn sàng tại Bưu Cục / Khu Nhận Đồ Ship! Ra nhặt [E] mang về nhé." % item_name)
		_set_waypoint_safe(Vector3(-7.8, 0.14, -8.8), "Bưu Cục / Nhận Ship")
	_refresh_phone_ui()


func _apply_room101_theme(wall_key: String, floor_key: String) -> void:
	_selected_wall_key = wall_key
	_selected_floor_key = floor_key
	_play_ui_sfx("ui_click")
	if world != null and world.has_method("set_room101_theme"):
		world.call("set_room101_theme", wall_key, floor_key)
	_refresh_room_theme_buttons()
	_show_toast("🎨 Đã đổi phong cách Tường & Sàn Phòng 101!", Color("#fde68a"))


func _refresh_room_theme_buttons() -> void:
	for k: Variant in wall_theme_buttons.keys():
		var wk: String = str(k)
		var entry: Dictionary = wall_theme_buttons[k] as Dictionary
		_style_button(entry["btn"] as Button, wk == _selected_wall_key, entry["col"] as Color)
	for k: Variant in floor_theme_buttons.keys():
		var fk: String = str(k)
		var entry: Dictionary = floor_theme_buttons[k] as Dictionary
		_style_button(entry["btn"] as Button, fk == _selected_floor_key, entry["col"] as Color)


# ------------------------------------------------------------------------------
# ANDROID APP 5: 💬 Nhắn tin (Messages — Live SMS Inbox)
# ------------------------------------------------------------------------------
func _init_default_sms() -> void:
	_sms_messages = [
		{
			"sender": "Chủ trọ Mr. Ledger",
			"time": "16:20",
			"body": "ShopZone gửi kiện ở Bưu Cục. Mang về Phòng 101, [E] để kê hoặc [G] mở nhanh. Có rác thì ngoài sảnh còn thùng.",
			"unread": true,
		},
		{
			"sender": "Mina Mart",
			"time": "16:12",
			"body": "Chào Ian! Tiệm Mina vừa mở cửa vào bên trong rồi đó, ghé bấm [E] cửa trước để mua mì & nước mát nha!",
			"unread": true,
		},
		{
			"sender": "HypeKid",
			"time": "15:55",
			"body": "Đang xem dầu à? Đọc tin ở cảng Chartwell rồi mở OIL trên TradeX. Tin ban đầu có khi sai đấy!",
			"unread": false,
		},
	]
	_unread_sms_count = 2


func _build_android_app_chat() -> Control:
	var shell: Array = _make_app_shell("💬 Nhắn tin · Tin Nhắn", Color("#22c55e"), Color("#0a2717"))
	var root: Control = shell[0] as Control
	var hdr_hb: HBoxContainer = shell[1] as HBoxContainer
	var body_margin: MarginContainer = shell[2] as MarginContainer

	lbl_sms_header_count = _make_label("3 tin", 10, Color("#86efac"), font_bold)
	hdr_hb.add_child(lbl_sms_header_count)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_margin.add_child(scroll)

	sms_list_box = VBoxContainer.new()
	sms_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sms_list_box.add_theme_constant_override("separation", 8)
	scroll.add_child(sms_list_box)

	return root


func _refresh_sms_list_ui() -> void:
	if sms_list_box == null:
		return
	for c: Node in sms_list_box.get_children():
		c.queue_free()
	if lbl_sms_header_count != null:
		lbl_sms_header_count.text = "%d tin" % _sms_messages.size()

	for msg: Dictionary in _sms_messages:
		var sender: String = str(msg.get("sender", "Hệ thống"))
		var time_s: String = str(msg.get("time", "16:30"))
		var body: String = str(msg.get("body", ""))
		var unread: bool = bool(msg.get("unread", false))

		var accent: Color = Color("#22c55e")
		if sender.contains("Bưu Cục") or sender.contains("Grab"):
			accent = Color("#38bdf8")
		elif sender.contains("Ledger"):
			accent = Color("#f59e0b")
		elif sender.contains("Hype"):
			accent = Color("#a855f7")

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _flat_style(Color(0.08, 0.115, 0.16, 0.95), 10, accent if unread else Color(0.20, 0.30, 0.42, 0.55), 1, 10, 8))
		sms_list_box.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

		var top_hb := HBoxContainer.new()
		top_hb.add_theme_constant_override("separation", 6)
		cvb.add_child(top_hb)

		var dot := ColorRect.new()
		dot.color = accent
		dot.custom_minimum_size = Vector2(7, 7)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_hb.add_child(dot)

		var lbl_s := _make_label(sender, 11, accent.lightened(0.22), font_bold)
		lbl_s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_hb.add_child(lbl_s)

		if unread:
			top_hb.add_child(_make_label("MỚI", 9, Color("#4ade80"), font_black))
		top_hb.add_child(_make_label(time_s, 9, Color("#94a3b8"), font_semibold))

		var lbl_b := _make_label(body, 10, Color("#e2e8f0"), font_regular)
		lbl_b.autowrap_mode = TextServer.AUTOWRAP_WORD
		cvb.add_child(lbl_b)


func _update_sms_badge() -> void:
	if phone_sms_badge == null or lbl_phone_sms_badge == null:
		return
	phone_sms_badge.visible = (_unread_sms_count > 0)
	lbl_phone_sms_badge.text = str(mini(_unread_sms_count, 99))


# ------------------------------------------------------------------------------
# ANDROID APP 6: 📰 Đọc báo (MarginNews — Funny News + Weather & Time Pills)
# ------------------------------------------------------------------------------
func _build_android_app_news() -> Control:
	var shell: Array = _make_app_shell("MarginNews", Color("#eee5ba"), Color("#222d24"))
	var root: Control = shell[0] as Control
	var body_margin: MarginContainer = shell[2] as MarginContainer

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_margin.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)

	_news_scroll = scroll
	var w_card := PanelContainer.new()
	w_card.add_theme_stylebox_override("panel", _flat_style(Color("#314131"), 3, Color("#708066"), 1, 9, 4))
	vb.add_child(w_card)
	lbl_phone_weather_status = _make_label("☀️ Nắng đẹp · 16:30", 11, Color("#eeecbb"), font_bold)
	w_card.add_child(lbl_phone_weather_status)
	_market_news = VBoxContainer.new()
	_market_news.add_theme_constant_override("separation", 6)
	vb.add_child(_market_news)
	_refresh_market_news()
	if _forex:
		_forex_news = VBoxContainer.new()
		_forex_news.add_theme_constant_override("separation", 6)
		vb.add_child(_forex_news)
		_refresh_forex_news()

	vb.add_child(_news_card(
		"ĐI PHỐ",
		"Quán Phở, Mina Mart, Margin Brew và Tech 24/7 đón khách",
		"Bấm [E] trước cửa để vào. Qua giao lộ nhớ nhìn đèn.",
		_phone_tile("margin_bay_editorial", 4, 2, 3, "icon_news.png")
	))
	vb.add_child(_news_card(
		"BƯU CỤC",
		"Bàn mới tới kho. Mang về kê chỗ nào là chuyện của bạn.",
		"Nhặt kiện [E]. Về phòng, [E] để kê hoặc [G] để mở nhanh.",
		_phone_tile("shopzone_catalog", 11, 3, 4, "icon_shop.png")
	))

	return root


func _news_card(section: String, headline: String, body: String, photo: Texture2D, feature := false) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _flat_style(Color("#e5dfbf"), 3, Color("#b1a681"), 1, 7, 7))
	var layout: BoxContainer = VBoxContainer.new() if feature else HBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	card.add_child(layout)
	var image := _image_card(photo, Vector2(0, 133) if feature else Vector2(84, 84))
	if not feature:
		image.size_flags_horizontal = Control.SIZE_FILL
	layout.add_child(image)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 3)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(content)
	content.add_child(_make_label(section, 9, Color("#5c6241"), font_black))
	var title := _make_label(headline, 17 if feature else 13, Color("#222b22"), font_black)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(title)
	var summary := _make_label(body, 11, Color("#424637"), font_regular)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(summary)
	return card


func _build_android_app_forex() -> Control:
	var page := PanelContainer.new()
	page.add_theme_stylebox_override("panel", _flat_style(TradeMobile.BG, 0, Color.TRANSPARENT, 0, 0, 0))
	var layout := VBoxContainer.new()
	page.add_child(layout)
	var header := TradeMobile.Header.new()
	header.setup(self, true)
	layout.add_child(header)
	var padding := MarginContainer.new()
	padding.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["top","bottom","left","right"]:
		padding.add_theme_constant_override("margin_" + side, 16)
	layout.add_child(padding)
	var fx_panel := ForexPanel.new()
	fx_panel.setup(_forex)
	padding.add_child(fx_panel)
	return page


func _build_forex_terminal() -> void:
	_forex_terminal_overlay = ColorRect.new()
	_forex_terminal_overlay.color = Color(0.03, 0.07, 0.13, 0.85)
	_forex_terminal_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_forex_terminal_overlay.hide()
	hud_root.add_child(_forex_terminal_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_forex_terminal_overlay.add_child(center)
	var desk := PanelContainer.new()
	desk.custom_minimum_size = Vector2(756, 552)
	desk.add_theme_stylebox_override("panel", _flat_style(Color("#172520"), 7, Color("#a39365"), 2, 16, 13))
	center.add_child(desk)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 11)
	desk.add_child(layout)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	layout.add_child(header)
	var mark := _image_card(_load_phone_icon_texture("harbor_trade.svg"), Vector2(36, 36))
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	header.add_child(mark)
	var branding := VBoxContainer.new()
	branding.add_theme_constant_override("separation", -2)
	branding.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(branding)
	branding.add_child(_make_label("TradeX", 20, Color("#f1e1bb"), font_black))
	branding.add_child(_make_label("EUR/USD  /  Bàn Phòng 101", 11, Color("#bac3a5"), font_bold))
	var back := _make_button("Cất [Esc]", 11, 30)
	_style_button(back, false, Color("#dbbd86"))
	back.pressed.connect(close_phone)
	header.add_child(back)
	var leave := _make_button("Rời bàn", 12, 30)
	_style_button(leave, false, Color("#dbbd86"))
	leave.pressed.connect(func() -> void:
		close_phone()
		player.stand_up_from_desk()
	)
	header.add_child(leave)
	var panel := ForexPanel.new()
	panel.setup(_forex, Callable(world, "capture_forex_order"))
	layout.add_child(panel)


func _open_market_story() -> void:
	_open_phone_screen("news")
	_news_scroll.scroll_vertical = 0
	# A different symbol may have a newer story. Reveal the one in the ticker.
	var symbol: String = _stocks[_selected_stock_idx].sym
	# Opening the page queues a layout. Resolve the live node after it settles,
	# since a simultaneous release may have replaced all cards in the meantime.
	await get_tree().process_frame
	if not _news_scroll.is_visible_in_tree():
		return
	for card in _market_news.get_children():
		if card.has_meta("story") and SpotMarket.IMPACT[card.get_meta("story")].has(symbol):
			_news_scroll.ensure_control_visible(card)
			break


func _refresh_market_news() -> void:
	if not _market_news:
		return
	for child in _market_news.get_children():
		_market_news.remove_child(child)
		child.queue_free()
	_market_news.add_child(_make_label("TX_WIRE", 13, Color("#f6c64d"), font_black))
	var open := _make_button(tr("TX_RETURN"), 12, 31)
	open.pressed.connect(_open_phone_screen.bind("invest"))
	_market_news.add_child(open)
	for event in market.headlines:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _flat_style(Color("#ede6cc"), 4, Color("#93875f"), 1, 10, 7))
		card.set_meta("story", event.id)
		_market_news.add_child(card)
		var column := VBoxContainer.new()
		card.add_child(column)
		var row := HBoxContainer.new()
		column.add_child(row)
		var icon := TextureRect.new()
		icon.texture = MarketFlash.sticker(event.id)
		icon.custom_minimum_size = Vector2(44, 44)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var heading := VBoxContainer.new()
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(heading)
		var symbols := ", ".join(SpotMarket.IMPACT[event.id].keys())
		var stamp := "%s   /   %s" % [ForexSession.format_clock(event.at), symbols]
		heading.add_child(_make_label(stamp, 11, Color("#396353"), font_bold))
		var title := _make_label("TX_" + str(event.id), 14, Color("#1b2632"), font_bold)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		heading.add_child(title)
		var detail := _make_label("TX_DETAIL_" + str(event.id), 12, Color("#384b43"), font_regular)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(detail)
		var quote := "%s   $%.2f   ·   %s" % [event.sym, event.price, tr("TX_AT_RELEASE")]
		column.add_child(_make_label(quote, 11, Color("#396353"), font_bold))


func _refresh_forex_news() -> void:
	if _forex_news == null:
		return
	for child in _forex_news.get_children():
		_forex_news.remove_child(child)
		child.queue_free()
	var title := _make_label("LỊCH EUR/USD · HỌP BÁO RUMB", 12, Color("#c5e5d6"), font_black)
	_forex_news.add_child(title)
	if not _forex.has_session():
		var info := _make_label("Ngồi tại bàn Phòng 101 rồi bấm Enter để mở phiên tập.", 11, Color("#dedfc7"), font_semibold)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_forex_news.add_child(info)
		return
	for i in ForexSession.BULLETINS.size():
		var news: Dictionary = ForexSession.BULLETINS[i]
		var clock := ForexSession.format_clock(_forex.start_minute + int(news.offset))
		var published := i < _forex.quote_index
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _flat_style(Color("#f1e8cd"), 4, Color("#85a491"), 1, 9, 7))
		_forex_news.add_child(card)
		var content := VBoxContainer.new()
		card.add_child(content)
		var source := _make_label("%s · %s" % [clock, news.source], 10, Color("#286356"), font_bold)
		source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(source)
		var headline := _make_label(str(news.title) if published else "Chờ phát hành", 13, Color("#263744"), font_black)
		headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(headline)
		if published:
			var body := _make_label(str(news.body), 11, Color("#384b43"), font_regular)
			body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			content.add_child(body)
	var journal := _make_button("Mở báo giá và nhật ký EUR/USD", 11, 30)
	journal.pressed.connect(func() -> void: _open_phone_screen("forex"))
	_forex_news.add_child(journal)


func _open_phone_screen(screen_id: String) -> void:
	if not phone_screens.has(screen_id):
		screen_id = "home"
	_active_phone_screen = screen_id
	_fit_phone()
	for k: Variant in phone_screens.keys():
		var ks: String = str(k)
		(phone_screens[k] as Control).visible = (ks == screen_id)

	if screen_id == "chat":
		_unread_sms_count = 0
		for msg: Dictionary in _sms_messages:
			msg["unread"] = false
		_update_sms_badge()
		_refresh_sms_list_ui()
	elif screen_id == "invest":
		_tick_tradex_market()
		_refresh_tradex_ui()
	elif screen_id == "news":
		_tick_tradex_market()
		_refresh_market_news()
	elif screen_id == "music":
		_refresh_music_ui()
	elif screen_id == "jobs":
		_refresh_phone_jobs()
	elif screen_id == "shop":
		_refresh_room_theme_buttons()
	_refresh_phone_ui()


func _refresh_phone_ui() -> void:
	if phone_panel == null or not phone_panel.visible:
		return
	var cash_val: int = _p_int("cash", 420)
	var day_num: int = _p_int("day_number", 1)
	var clock_s: String = _get_formatted_clock()
	var winfo: Dictionary = _get_weather_info()
	if lbl_phone_clock != null:
		lbl_phone_clock.text = clock_s
	if lbl_phone_cash != null:
		lbl_phone_cash.text = "$%d" % cash_val
	if tradex and _active_phone_screen == "invest":
		tradex.update_cash(cash_val)
	if lbl_phone_hero_clock != null:
		lbl_phone_hero_clock.text = clock_s
	if lbl_phone_hero_weather != null:
		lbl_phone_hero_weather.text = "%s %s · Khu vực A" % [str(winfo["icon"]), str(winfo["name"])]
	if lbl_phone_hero_sub != null:
		lbl_phone_hero_sub.text = "Ngày %d · Margin Bay · Ví $%d" % [day_num, cash_val]
	if lbl_phone_weather_status != null:
		lbl_phone_weather_status.text = "%s %s · %s" % [str(winfo["icon"]), str(winfo["name"]), clock_s]


# ------------------------------------------------------------------------------
# 7. FULL INTERACTIVE MAP & PAUSE MENU ([M] / [ESC])
# ------------------------------------------------------------------------------
const MAP_PAPER := Color("#fbf3e4")
const MAP_INK := Color("#223a49")
const MAP_ROUTE := Color("#245b95")
const MAP_HOME := Color("#ab4930")
const MAP_NEIGHBOR := Color("#206755")
const ATLAS_DISTRICT_COLORS := {
	"A": MAP_HOME,
	"B": MAP_NEIGHBOR,
	"C": Color("#28678b"),
	"D": Color("#74518a"),
}


func _build_district_pause_map_menu() -> void:
	menu_overlay = ColorRect.new()
	menu_overlay.name = "DistrictPauseMenuOverlay"
	menu_overlay.color = Color(0.045, 0.064, 0.090, 0.97)
	menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_overlay.visible = false
	menu_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	hud_root.add_child(menu_overlay)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	menu_overlay.add_child(margin)

	var master_vb := VBoxContainer.new()
	master_vb.add_theme_constant_override("separation", 12)
	margin.add_child(master_vb)

	# --- Top Navigation Header ---
	var header_panel := PanelContainer.new()
	header_panel.add_theme_stylebox_override("panel", _flat_style(Color("#203140"), 7, Color("#526579"), 1, 16, 13))
	master_vb.add_child(header_panel)

	var header_hb := HBoxContainer.new()
	header_hb.add_theme_constant_override("separation", 16)
	header_panel.add_child(header_hb)

	var brand_vb := VBoxContainer.new()
	brand_vb.add_theme_constant_override("separation", 1)
	header_hb.add_child(brand_vb)

	brand_vb.add_child(_make_label("SỔ TAY MARGIN BAY", 25, MAP_PAPER, font_black, true))
	lbl_menu_clock_cash = _make_label("NGÀY 1 · 16:30   |   VÍ $420", 11, Color("#ddc3a0"), font_semibold)
	brand_vb.add_child(lbl_menu_clock_cash)

	var tab_hb := HBoxContainer.new()
	tab_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	tab_hb.add_theme_constant_override("separation", 8)
	header_hb.add_child(tab_hb)

	var tab_titles: Array[String] = [
		"BẢN ĐỒ",
		"ĐỜI SỐNG",
		"PHÍM CHƠI",
		"SHOP_SETTINGS",
	]
	for i: int in range(tab_titles.size()):
		var t_vb := VBoxContainer.new()
		t_vb.add_theme_constant_override("separation", 3)
		tab_hb.add_child(t_vb)

		var tb := _make_button(tab_titles[i], 12, 34)
		tb.custom_minimum_size = Vector2(112, 34)
		var idx: int = i
		tb.pressed.connect(func() -> void: _select_menu_tab(idx))
		t_vb.add_child(tb)
		menu_tab_buttons.append(tb)

		var ul := ColorRect.new()
		ul.custom_minimum_size = Vector2(0, 3)
		ul.color = Color("#efb682")
		ul.visible = (i == 0)
		ul.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_vb.add_child(ul)
		menu_tab_underlines.append(ul)

	var quick_save := _make_button("SAVE_WRITE",12,36)
	_style_button(quick_save,true,Badge.MINT)
	quick_save.pressed.connect(save_requested.emit)
	header_hb.add_child(quick_save)
	var quick_load := _make_button("SAVE_LOAD",12,36)
	quick_load.pressed.connect(load_requested.emit)
	header_hb.add_child(quick_load)

	var btn_resume_top := _make_button("TIẾP TỤC [ESC]", 12, 36)
	btn_resume_top.custom_minimum_size = Vector2(146, 36)
	_style_button(btn_resume_top, true, Color("#e2aa7f"))
	btn_resume_top.pressed.connect(func() -> void: _set_menu_open_safe(false))
	header_hb.add_child(btn_resume_top)

	var body_host := Control.new()
	body_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	master_vb.add_child(body_host)

	var pages: Array[Control] = [_build_menu_tab_map(), _build_menu_tab_needs(), _build_menu_tab_controls(), _build_menu_tab_settings()]
	for pg: Control in pages:
		pg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		body_host.add_child(pg)
		menu_tab_pages.append(pg)

	master_vb.add_child(_make_label("SAVE_HINT", 11, Color("#acbdca"), font_semibold))


func _build_menu_tab_controls() -> Control:
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 16)
	var controls := {
		"ĐI PHỐ": [
			["W A S D", "Di chuyển"],
			["Shift / Space / C", "Chạy / Nhảy / Cúi người"],
			["Chuột / V / Tab", "Xoay camera / Đổi góc nhìn / Khóa con trỏ"],
			["Chuột phải / Cuộn", "Giữ để xoay khi mở con trỏ / Thu phóng góc nhìn thứ ba"],
			["E", "Tương tác, nhặt đồ, lên hoặc xuống xe"],
			["P / M / Esc", "Điện thoại / Bản đồ / Sổ tay"],
			["1 / 2 / 3", "Tay không / Điện thoại / Vật đang mang"],
			["Chuột trái", "Dùng vật đang cầm, ăn, quét hoặc đổ nước"],
			["G", "Ném vật đang mang. Nhắm vào thùng để ném rác."],
			["R", "Đổ đầy xô khi đang cầm xô."],
			["W A S D / Space", "Ga, lái và phanh xe thuê / Phanh tay"],
		],
		"KÊ ĐỒ PHÒNG 101": [
			["E / B", "Cầm kiện nội thất vào phòng rồi mở chế độ kê đồ"],
			["G", "Mở nhanh kiện trong phòng khi gần chỗ trống"],
			["F", "Ngắm đồ đã đặt để nhấc lên và kê lại"],
			["R", "Xoay món đồ đang kê 45°"],
			["Chuột trái", "Đặt khi hình xem trước chuyển xanh"],
			["Esc / Chuột phải", "Hủy kê đồ"],
			["E", "Bỏ rác khi đứng cạnh thùng"],
			["Enter khi ngồi PC", "Mở phiên EUR/USD. Điện thoại xem tin, giá và biên lai."],
		],
	}
	for section: String in controls:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _flat_style(Color("#19271f"), 4, Color("#49583f"), 1, 18, 14))
		split.add_child(card)
		var rows := VBoxContainer.new()
		rows.add_theme_constant_override("separation", 10)
		card.add_child(rows)
		rows.add_child(_make_label(section, 20, Color("#e7e9be"), font_black))
		for entry: Array in controls[section]:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 14)
			rows.add_child(row)
			var keycap := PanelContainer.new()
			keycap.custom_minimum_size.x = 142
			keycap.add_theme_stylebox_override("panel", _flat_style(Color("#343e2e"), 3, Color("#606b48"), 1, 8, 5))
			row.add_child(keycap)
			keycap.add_child(_make_label(entry[0], 12, Color("#d9e899"), font_black))
			var meaning := _make_label(entry[1], 13, Color("#e1e5d5"), font_semibold)
			meaning.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			meaning.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			meaning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.add_child(meaning)
	return split


func _build_menu_tab_map() -> Control:
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 14)

	var map_card := PanelContainer.new()
	map_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_card.size_flags_stretch_ratio = 2.15
	map_card.add_theme_stylebox_override("panel", _flat_style(MAP_PAPER, 8, Color("#ccb997"), 1, 12, 10))
	split.add_child(map_card)

	var map_vb := VBoxContainer.new()
	map_vb.add_theme_constant_override("separation", 8)
	map_card.add_child(map_vb)

	var map_hdr := HBoxContainer.new()
	map_vb.add_child(map_hdr)
	var lbl_mtitle := _make_label("MARGIN BAY  /  A · B · C", 16, MAP_INK, font_black)
	lbl_mtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_hdr.add_child(lbl_mtitle)
	lbl_map_hover_info = _make_label("Chọn vị trí để ghim GPS", 12, MAP_ROUTE, font_semibold)
	lbl_map_hover_info.custom_minimum_size.x = 225
	lbl_map_hover_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_map_hover_info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	map_hdr.add_child(lbl_map_hover_info)

	var canvas_frame := PanelContainer.new()
	canvas_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas_frame.add_theme_stylebox_override("panel", _flat_style(Color("#f0e5ce"), 4, Color("#c2ad8b"), 1, 2, 2))
	map_vb.add_child(canvas_frame)

	full_map_ctrl = FullMapCanvas.new()
	full_map_ctrl.name = "InteractiveDistrictAMap"
	full_map_ctrl.hud = self
	full_map_ctrl.clip_contents = true
	full_map_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	full_map_ctrl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	full_map_ctrl.mouse_filter = Control.MOUSE_FILTER_STOP
	full_map_ctrl.mouse_exited.connect(full_map_ctrl.reset_hover)
	canvas_frame.add_child(full_map_ctrl)
	var atlas_texture := _load_ui_texture("res://game/assets/district_a/margin_bay_atlas.webp")
	if atlas_texture != null:
		atlas_map_view = _image_card(atlas_texture, Vector2.ZERO)
		atlas_map_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
		atlas_map_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		atlas_map_view.visible = false
		canvas_frame.add_child(atlas_map_view)

	var legend_hb := HBoxContainer.new()
	legend_hb.add_theme_constant_override("separation", 16)
	map_vb.add_child(legend_hb)
	legend_hb.add_child(_make_label("▲ IAN", 11, MAP_INK, font_bold))
	legend_hb.add_child(_make_label("■ PHÒNG 101", 11, MAP_HOME, font_bold))
	legend_hb.add_child(_make_label("● CƯ DÂN", 11, MAP_NEIGHBOR, font_bold))
	legend_hb.add_child(_make_label("┅ GPS", 11, MAP_ROUTE, font_bold))
	harbor_focus = _make_button("MAP_WATERFRONT",11,27)
	_style_map_button(harbor_focus,MAP_ROUTE,false)
	harbor_focus.pressed.connect(func() -> void: _focus_harbor(not full_map_ctrl.harbor))
	legend_hb.add_child(harbor_focus)
	if atlas_map_view != null:
		var atlas_view_button := _make_button("Xem toàn vịnh", 11, 27)
		_style_map_button(atlas_view_button, MAP_ROUTE, false)
		atlas_view_button.pressed.connect(func() -> void:
			var show_atlas := not atlas_map_view.visible
			atlas_map_view.visible = show_atlas
			full_map_ctrl.visible = not show_atlas
			harbor_focus.visible = not show_atlas
			lbl_map_hover_info.visible = not show_atlas
			lbl_mtitle.text = "ATLAS MARGIN BAY" if show_atlas else "MARGIN BAY  /  A · B · C"
			atlas_view_button.text = "Về bản đồ phố" if show_atlas else "Xem toàn vịnh"
		)
		legend_hb.add_child(atlas_view_button)

	var side_card := PanelContainer.new()
	side_card.custom_minimum_size = Vector2(328, 0)
	side_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_card.add_theme_stylebox_override("panel", _flat_style(MAP_PAPER, 8, Color("#ccb997"), 1, 12, 12))
	split.add_child(side_card)

	var side_scroll := ScrollContainer.new()
	side_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_card.add_child(side_scroll)

	var side_vb := VBoxContainer.new()
	side_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_vb.add_theme_constant_override("separation", 10)
	side_scroll.add_child(side_vb)

	side_vb.add_child(_make_label("ATLAS MARGIN BAY", 14, MAP_INK, font_black))
	var atlas := _image_card(atlas_texture, Vector2(0, 146))
	atlas.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if atlas.texture != null:
		side_vb.add_child(atlas)
	else:
		atlas.free()

	for dd: Dictionary in _get_district_routes():
		var did := str(dd["key"])
		var is_open := bool(dd["active"])
		var db := _make_button("%s   %s   %s" % [did, str(dd["name"]), "" if is_open else "· Lối quy hoạch"], 11, 30)
		db.alignment = HORIZONTAL_ALIGNMENT_LEFT
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.tooltip_text = str(dd.get("detail", ""))
		_style_map_button(db, ATLAS_DISTRICT_COLORS.get(did, MAP_ROUTE), false)
		db.pressed.connect(func() -> void:
			_set_waypoint_safe(dd["pos"], "%s · %s" % [did, dd["name"]])
			if not is_open:
				_show_toast("Đã ghim đến lối %s · %s" % [str(dd["name"]), str(dd["access"])], Color("#ffcf79"))
		)
		side_vb.add_child(db)
		district_buttons[did] = db

	side_vb.add_child(HSeparator.new())
	side_vb.add_child(_make_label("ĐIỂM DỪNG  ·  A + B + C", 11, MAP_HOME, font_bold))

	fast_pin_box = VBoxContainer.new()
	fast_pin_box.add_theme_constant_override("separation", 6)
	fast_pin_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_vb.add_child(fast_pin_box)

	return split


func _focus_location(pos: Vector3) -> void:
	var port := pos.y > -10. and EastPort.contains(Vector2(pos.x,pos.z))
	_focus_harbor(pos.z > 30. and not port,port)


func _focus_harbor(enable: bool, east := false) -> void:
	full_map_ctrl.port = east
	full_map_ctrl.harbor = enable
	harbor_focus.text = "MAP_BOTH" if enable else "MAP_WATERFRONT"
	_rebuild_fast_pin_list()
	full_map_ctrl.reset_hover()
	full_map_ctrl.queue_redraw()


func _style_map_button(button: Button, accent: Color, selected: bool) -> void:
	var base := MAP_PAPER.lerp(accent, 0.17 if selected else 0.08)
	var border := accent.lerp(MAP_PAPER, 0.18 if selected else 0.60)
	var normal := _flat_style(base, 4, border, 1, 10, 5)
	var hover := _flat_style(MAP_PAPER.lerp(accent, 0.22), 4, accent, 1, 10, 5)
	var pressed := _flat_style(MAP_PAPER.lerp(accent, 0.30), 4, accent, 1, 10, 5)
	for style in [normal, hover, pressed]:
		style.set_border_width(SIDE_LEFT, 4)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", MAP_INK)
	button.add_theme_color_override("font_hover_color", MAP_INK)
	button.add_theme_color_override("font_pressed_color", MAP_INK)


func _build_menu_tab_needs() -> Control:
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 16)

	var left_card := PanelContainer.new()
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_card.size_flags_stretch_ratio = 1.15
	left_card.add_theme_stylebox_override("panel", _glass_style(Color(0.05, 0.072, 0.106, 0.96), 10, Color(0.24, 0.36, 0.50, 0.65), 1, 18, 16))
	split.add_child(left_card)

	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 14)
	left_card.add_child(lvb)

	lvb.add_child(_make_label("CHỈ SỐ SINH TỒN & ĐỜI SỐNG CỦA IAN", 13, Color("#7dd3fc"), font_bold))

	var d_h: Dictionary = _build_detail_stat_block("ĐÓI BỤNG (HUNGER)", Color("#f59e0b"))
	lvb.add_child(d_h["root"] as Control)
	detail_hunger_bar = d_h["bar"] as ProgressBar
	detail_hunger_val = d_h["val"] as Label
	detail_hunger_desc = d_h["desc"] as Label

	var d_t: Dictionary = _build_detail_stat_block("KHÁT NƯỚC (THIRST)", Color("#38bdf8"))
	lvb.add_child(d_t["root"] as Control)
	detail_thirst_bar = d_t["bar"] as ProgressBar
	detail_thirst_val = d_t["val"] as Label
	detail_thirst_desc = d_t["desc"] as Label

	var d_b: Dictionary = _build_detail_stat_block("BUỒN ỈA / VỆ SINH (BLADDER)", Color("#eab308"))
	lvb.add_child(d_b["root"] as Control)
	detail_bladder_bar = d_b["bar"] as ProgressBar
	detail_bladder_val = d_b["val"] as Label
	detail_bladder_desc = d_b["desc"] as Label
	detail_bladder_fill = d_b["fill"] as StyleBoxFlat

	var d_m: Dictionary = _build_detail_stat_block("CẢM XÚC & TINH THẦN (MOOD)", Color("#22c55e"))
	lvb.add_child(d_m["root"] as Control)
	detail_mood_bar = d_m["bar"] as ProgressBar
	detail_mood_val = d_m["val"] as Label
	detail_mood_desc = d_m["desc"] as Label
	detail_mood_fill = d_m["fill"] as StyleBoxFlat

	lvb.add_child(HSeparator.new())

	var fin_grid := GridContainer.new()
	fin_grid.columns = 2
	fin_grid.add_theme_constant_override("h_separation", 12)
	fin_grid.add_theme_constant_override("v_separation", 8)
	lvb.add_child(fin_grid)

	lbl_detail_cash = _make_label("Tiền mặt: $420", 16, Color("#4ade80"), font_black, true)
	fin_grid.add_child(lbl_detail_cash)
	lbl_detail_day = _make_label("Thời gian: Ngày 1 · 16:30", 13, Color("#f8fafc"), font_bold)
	fin_grid.add_child(lbl_detail_day)
	lbl_detail_district = _make_label("Khu vực: KHU VỰC A — MARGIN BAY", 12, Color("#93c5fd"), font_semibold)
	fin_grid.add_child(lbl_detail_district)
	lbl_detail_waypoint = _make_label("GPS: Trọ Khu A (Phòng 101)", 12, Color("#fde68a"), font_semibold)
	fin_grid.add_child(lbl_detail_waypoint)
	lbl_detail_weather = _make_label("Thời tiết: ☀️ Nắng đẹp", 12, Color("#bae6fd"), font_semibold)
	fin_grid.add_child(lbl_detail_weather)

	var right_card := PanelContainer.new()
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_card.add_theme_stylebox_override("panel", _glass_style(Color(0.05, 0.072, 0.106, 0.96), 10, Color(0.24, 0.36, 0.50, 0.65), 1, 18, 16))
	split.add_child(right_card)

	var rscroll := ScrollContainer.new()
	rscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_card.add_child(rscroll)

	var rvb := VBoxContainer.new()
	rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rvb.add_theme_constant_override("separation", 10)
	rscroll.add_child(rvb)

	rvb.add_child(_make_label("THỜI TIẾT & CHU KỲ NGÀY/ĐÊM KHU A", 13, Color("#7dd3fc"), font_bold))

	var weather_grid := GridContainer.new()
	weather_grid.columns = 2
	weather_grid.add_theme_constant_override("h_separation", 8)
	weather_grid.add_theme_constant_override("v_separation", 8)
	rvb.add_child(weather_grid)

	var w_presets: Array[Dictionary] = [
		{"label": "☀️ Nắng sáng (08:00)", "w": "clear", "t": "morning", "col": Color("#fbbf24")},
		{"label": "🌇 Hoàng hôn (18:15)", "w": "clear", "t": "sunset", "col": Color("#f97316")},
		{"label": "🌙 Ban đêm (21:30)", "w": "clear", "t": "night", "col": Color("#6366f1")},
		{"label": "🌧️ Mưa rào đô thị", "w": "rain", "t": "", "col": Color("#38bdf8")},
		{"label": "⛅ Nhiều mây", "w": "cloudy", "t": "", "col": Color("#94a3b8")},
		{"label": "☀️ Nắng chiều (16:30)", "w": "clear", "t": "afternoon", "col": Color("#22c55e")},
	]
	for wp: Dictionary in w_presets:
		var wb := _make_button(str(wp["label"]), 11, 32)
		wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var w_mode: String = str(wp["w"])
		var t_preset: String = str(wp["t"])
		_style_button(wb, false, wp["col"] as Color)
		wb.pressed.connect(func() -> void:
			_apply_weather_preset(w_mode, t_preset)
		)
		weather_grid.add_child(wb)

	rvb.add_child(HSeparator.new())
	rvb.add_child(_make_label("MẸO SINH TỒN & ĐỊA ĐIỂM TẠI KHU A", 13, Color("#fde68a"), font_bold))

	rvb.add_child(_build_tip_card(
		"Giải quyết WC & Trang trí Phòng 101",
		"Dùng WC bằng [E]. Kiện nội thất lấy ở Bưu Cục, mang về Phòng 101 và bấm [E] để kê hoặc [G] mở nhanh.",
		Color("#eab308"),
		"Ghim GPS: Trọ Khu A",
		Vector3(-14.0, 0.14, -9.4),
		"Trọ Khu A (Phòng 101)"
	))
	rvb.add_child(_build_tip_card(
		"Vào bên trong 4 Cửa Hàng Khu A",
		"Bấm [E] ngay cửa trước Mina Mart, Margin Brew Café, Quán Phở hoặc Tech 24/7 để bước vào không gian mua sắm & trò chuyện trực tiếp!",
		Color("#f59e0b"),
		"Ghim GPS: Quán Phở",
		Vector3(-13.5, 0.14, 9.4),
		"Quán Phở Bình Dân"
	))
	rvb.add_child(_build_tip_card(
		"Kiếm tiền & Nhận Hàng Bưu Cục",
		"Nhặt chổi / xô nước / kiện hàng ngoài phố bằng [E], dùng Chuột trái để làm việc hoặc bấm [G] ném vật phẩm!",
		Color("#22c55e"),
		"Ghim GPS: Bưu Cục",
		Vector3(-7.8, 0.14, -8.8),
		"Bưu Cục / Nhận Ship"
	))

	return split


func _build_detail_stat_block(title: String, accent: Color) -> Dictionary:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _flat_style(Color(0.07, 0.10, 0.145, 0.92), 8, Color(0.20, 0.29, 0.40, 0.55), 1, 12, 9))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	card.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	var lbl_t := _make_label(title, 12, accent, font_bold)
	lbl_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(lbl_t)
	var lbl_v := _make_label("80%", 14, Color("#ffffff"), font_black)
	top.add_child(lbl_v)

	var pb_pair: Array = _make_stat_progress(accent, 11)
	var pb: ProgressBar = pb_pair[0] as ProgressBar
	var fill_sb: StyleBoxFlat = pb_pair[1] as StyleBoxFlat
	vb.add_child(pb)

	var lbl_d := _make_label("Trạng thái ổn định.", 11, Color("#b8cbe0"), font_regular)
	lbl_d.autowrap_mode = TextServer.AUTOWRAP_WORD
	vb.add_child(lbl_d)

	return {"root": card, "bar": pb, "val": lbl_v, "desc": lbl_d, "fill": fill_sb}


func _build_tip_card(title: String, body: String, accent: Color, btn_txt: String, wp_pos: Vector3, wp_label: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _flat_style(Color(0.072, 0.102, 0.148, 0.92), 8, accent.darkened(0.35), 1, 12, 10))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var hb := HBoxContainer.new()
	vb.add_child(hb)
	var lbl_t := _make_label(title, 12, accent.lightened(0.18), font_bold)
	lbl_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(lbl_t)

	var btn := _make_button(btn_txt, 11, 26)
	_style_button(btn, false, accent)
	btn.pressed.connect(func() -> void:
		_set_waypoint_safe(wp_pos, wp_label)
		_select_menu_tab(0)
	)
	hb.add_child(btn)

	var lbl_b := _make_label(body, 11, Color("#cbd5e1"), font_regular)
	lbl_b.autowrap_mode = TextServer.AUTOWRAP_WORD
	vb.add_child(lbl_b)

	return card


func _build_shop_language_picker(parent: VBoxContainer) -> void:
	parent.add_child(_make_label("SHOP_LANGUAGE", 13, Color("#7dd3fc"), font_bold))
	var picker := OptionButton.new()
	picker.name = "ShopLanguage"
	picker.custom_minimum_size.y = 38
	picker.add_theme_font_size_override("font_size", 14)
	_style_button(picker, true)
	parent.add_child(picker)
	var locales := TranslationServer.get_loaded_locales()
	for i in locales.size():
		var locale := locales[i]
		var catalog := TranslationServer.get_translation_object(locale)
		picker.add_item(catalog.get_message("SHOP_LANGUAGE_NAME"))
		picker.set_item_metadata(i, locale)
		if locale == TranslationServer.get_locale():
			picker.select(i)
	var help := _make_label("SHOP_LANGUAGE_HELP", 12, Color("#bac9dd"), font_regular)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(help)
	picker.item_selected.connect(func(index: int) -> void:
		var result := LanguagePreference.select_locale(picker.get_item_metadata(index))
		help.text = "SHOP_LANGUAGE_HELP" if result == OK else "SHOP_LANGUAGE_UNSAVED"
	)


func _build_menu_tab_settings() -> Control:
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 16)

	var left_card := PanelContainer.new()
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_card.add_theme_stylebox_override("panel", _glass_style(Color(0.05, 0.072, 0.106, 0.96), 10, Color(0.24, 0.36, 0.50, 0.65), 1, 18, 16))
	split.add_child(left_card)

	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 12)
	left_card.add_child(lvb)

	lvb.add_child(_make_label("ĐIỀU KHIỂN & GÓC NHÌN CAMERA", 13, Color("#7dd3fc"), font_bold))

	var sens_hb := HBoxContainer.new()
	lvb.add_child(sens_hb)
	var lbl_sens := _make_label("Độ nhạy chuột (Mouse Sensitivity)", 12, Color("#e2e8f0"), font_semibold)
	lbl_sens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sens_hb.add_child(lbl_sens)
	lbl_sensitivity_val = _make_label("0.0028", 12, Color("#7dd3fc"), font_bold)
	sens_hb.add_child(lbl_sensitivity_val)

	sld_sensitivity = HSlider.new()
	sld_sensitivity.min_value = 0.0008
	sld_sensitivity.max_value = 0.0070
	sld_sensitivity.step = 0.0002
	sld_sensitivity.value = 0.0028
	sld_sensitivity.focus_mode = Control.FOCUS_NONE
	sld_sensitivity.value_changed.connect(func(v: float) -> void:
		if lbl_sensitivity_val != null:
			lbl_sensitivity_val.text = "%.4f" % v
		if not _syncing_ui and player != null and player.get("mouse_sensitivity") != null:
			player.set("mouse_sensitivity", v)
	)
	lvb.add_child(sld_sensitivity)

	lvb.add_child(_make_label("Chế độ Góc nhìn (Phím [V])", 12, Color("#e2e8f0"), font_semibold))
	var cam_row := HBoxContainer.new()
	cam_row.add_theme_constant_override("separation", 8)
	lvb.add_child(cam_row)

	var cam_defs: Array[Dictionary] = [
		{"mode": 1, "label": "Góc nhìn 1 (FPS)"},
		{"mode": 0, "label": "Góc nhìn 3 (TPS)"},
		{"mode": 2, "label": "Soi cận cảnh"},
	]
	for cd: Dictionary in cam_defs:
		var mode_val: int = int(cd["mode"])
		var cb := _make_button(str(cd["label"]), 12, 34)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.set_meta("cam_mode", mode_val)
		cb.pressed.connect(func() -> void:
			if player != null and player.has_method("set_camera_mode"):
				player.call("set_camera_mode", mode_val)
		)
		cam_row.add_child(cb)
		menu_cam_buttons.append(cb)

	lvb.add_child(HSeparator.new())

	chk_menu_greenbound = _make_checkbox("Cầm đồ gọn mượt ở Góc nhìn 1 (vật phẩm nổi tự nhiên, không che tầm nhìn)", true)
	chk_menu_greenbound.toggled.connect(func(v: bool) -> void:
		if not _syncing_ui and player != null and player.has_method("set_greenbound_fp_mode"):
			player.call("set_greenbound_fp_mode", v)
	)
	lvb.add_child(chk_menu_greenbound)

	chk_menu_bones = _make_checkbox("Hiện khung xương Debug 52 bones", false)
	chk_menu_bones.toggled.connect(func(v: bool) -> void:
		if not _syncing_ui and player != null and player.has_method("set_debug_bones"):
			player.call("set_debug_bones", v)
	)
	lvb.add_child(chk_menu_bones)

	lvb.add_child(HSeparator.new())
	lvb.add_child(_make_label("TIỆN ÍCH NHANH & DEV STUDIO", 12, Color("#7dd3fc"), font_bold))

	var util_row := HBoxContainer.new()
	util_row.add_theme_constant_override("separation", 8)
	lvb.add_child(util_row)

	btn_menu_model_swap = _make_button("Model Ian: PBR ↔ Shaded", 11, 32)
	btn_menu_model_swap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_menu_model_swap.pressed.connect(func() -> void:
		if player != null and player.has_method("load_character"):
			var cur_key: String = _p_str("current_char_key", "ian")
			player.call("load_character", "ian_shaded" if cur_key == "ian" else "ian")
	)
	util_row.add_child(btn_menu_model_swap)

	var btn_reset := _make_button("Reset vị trí", 11, 32)
	btn_reset.pressed.connect(func() -> void:
		if player != null and player.has_method("reset_all"):
			player.call("reset_all")
	)
	util_row.add_child(btn_reset)

	var btn_open_anim := _make_button("Mở ngăn kéo 85 Anim Studio [F2]", 12, 34)
	btn_open_anim.pressed.connect(func() -> void:
		_set_menu_open_safe(false)
		_set_dev_open_safe(true)
	)
	lvb.add_child(btn_open_anim)

	var right_card := PanelContainer.new()
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_card.add_theme_stylebox_override("panel", _glass_style(Color(0.05, 0.072, 0.106, 0.96), 10, Color(0.24, 0.36, 0.50, 0.65), 1, 18, 16))
	split.add_child(right_card)

	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 12)
	right_card.add_child(rvb)

	_build_shop_language_picker(rvb)
	rvb.add_child(HSeparator.new())
	rvb.add_child(_make_label("CHUYỂN NHANH BẢN ĐỒ (SCENES)", 13, Color("#fde68a"), font_bold))

	var scene_defs: Array[Dictionary] = [
		{"title": "Khu vực A — Thành phố Margin Bay (Mặc định)", "path": "res://game/city/margin_bay_city.tscn", "accent": Color("#38bdf8")},
		{"title": "Phòng Test Grid & Vật cản (Rig Test Arena)", "path": "res://game/rig_test/rig_test.tscn", "accent": Color("#64748b")},
	]
	for sd: Dictionary in scene_defs:
		var spath: String = str(sd["path"])
		var sb := _make_button(str(sd["title"]), 12, 38)
		sb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_button(sb, false, sd["accent"] as Color)
		sb.pressed.connect(func() -> void:
			if player != null and player.has_method("release_mouse"):
				player.call("release_mouse")
			else:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().change_scene_to_file(spath)
		)
		rvb.add_child(sb)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rvb.add_child(spacer)

	var btn_resume_big := _make_button("TIẾP TỤC CHƠI [ESC]", 15, 48)
	btn_resume_big.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(btn_resume_big, true, Color("#22c55e"))
	btn_resume_big.pressed.connect(func() -> void: _set_menu_open_safe(false))
	rvb.add_child(btn_resume_big)

	return split


# ------------------------------------------------------------------------------
# 8. OPTIONAL RIGHT-SIDE DEV DRAWER ([F2] — 85 STUDIO ANIMATIONS, CLOSED DEFAULT)
# ------------------------------------------------------------------------------
func _build_dev_anim_drawer() -> void:
	dev_drawer = PanelContainer.new()
	dev_drawer.name = "DevAnimStudioDrawer"
	dev_drawer.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	dev_drawer.offset_left = -316
	dev_drawer.offset_right = -14
	dev_drawer.offset_top = 104
	dev_drawer.offset_bottom = -14
	dev_drawer.visible = false
	dev_drawer.add_theme_stylebox_override("panel", _glass_style(Color(0.045, 0.065, 0.098, 0.94), 10, Color(0.28, 0.44, 0.60, 0.72), 1, 10, 10))
	hud_root.add_child(dev_drawer)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	dev_drawer.add_child(vb)

	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	var lbl_dt := _make_label("ANIM STUDIO · 85 CLIPS", 12, Color("#7dd3fc"), font_bold)
	lbl_dt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(lbl_dt)
	var btn_close := _make_button("Đóng [F2]", 10, 24)
	btn_close.pressed.connect(func() -> void: _set_dev_open_safe(false))
	top_hb.add_child(btn_close)

	btn_dev_stop_preview = _make_button("← Trở về Tự do (WASD Live)", 11, 28)
	btn_dev_stop_preview.pressed.connect(func() -> void:
		if player != null and player.has_method("stop_preview_anim"):
			player.call("stop_preview_anim")
	)
	vb.add_child(btn_dev_stop_preview)

	var grp_grid := GridContainer.new()
	grp_grid.columns = 2
	grp_grid.add_theme_constant_override("h_separation", 4)
	grp_grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(grp_grid)

	var grp_defs: Array[Array] = [
		["STUDIO", "★ 85 Studio Clips"],
		["A", "A. Di chuyển"],
		["B", "B. Tương tác đồ"],
		["C", "C. Sinh hoạt"],
		["D", "D. 8 Nghề thêm"],
		["E", "E. Hài Comedy"],
		["F", "F. Đánh nhau hài"],
	]
	for gd: Array in grp_defs:
		var gid: String = str(gd[0])
		var glbl: String = str(gd[1])
		var b := _make_button(glbl, 10, 25)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: _populate_anim_group(gid))
		grp_grid.add_child(b)
		dev_group_buttons[gid] = b

	vb.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	dev_anim_list_box = VBoxContainer.new()
	dev_anim_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dev_anim_list_box.add_theme_constant_override("separation", 4)
	scroll.add_child(dev_anim_list_box)


func _populate_anim_group(gid: String) -> void:
	active_anim_group = gid
	if dev_anim_list_box == null:
		return
	for child: Node in dev_anim_list_box.get_children():
		child.queue_free()
	dev_anim_buttons.clear()

	if gid == "STUDIO":
		var clip_list: Array = []
		if player != null:
			var v_rig: Variant = player.get("rig")
			if v_rig != null and v_rig is Node and (v_rig as Node).has_method("get_studio_clip_list"):
				var raw_clips: Variant = (v_rig as Node).call("get_studio_clip_list")
				if raw_clips is Array:
					clip_list = raw_clips as Array
		for raw_c: Variant in clip_list:
			var clip_name: String = str(raw_c)
			var b := _make_button(clip_name, 10, 25)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(func() -> void:
				if player != null and player.has_method("play_raw_studio_clip"):
					player.call("play_raw_studio_clip", clip_name)
			)
			dev_anim_list_box.add_child(b)
			dev_anim_buttons[clip_name] = b
	else:
		var entries: Array[Dictionary] = IanAnimCatalog.get_by_group(gid)
		for entry: Dictionary in entries:
			var aid: String = str(entry.get("id", ""))
			var albl: String = str(entry.get("label", ""))
			var b := _make_button("%s — %s" % [aid, albl], 10, 25)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(func() -> void:
				if player != null and player.has_method("play_catalog_anim"):
					player.call("play_catalog_anim", aid)
			)
			dev_anim_list_box.add_child(b)
			dev_anim_buttons[aid] = b

	_refresh_dev_drawer_highlights()


# ==============================================================================
# Dynamic UI Refresh Routines
# ==============================================================================
func _select_menu_tab(idx: int) -> void:
	_active_menu_tab = idx
	for i: int in range(menu_tab_pages.size()):
		menu_tab_pages[i].visible = (i == idx)
	for i: int in range(menu_tab_buttons.size()):
		_style_button(menu_tab_buttons[i], i == idx, Color("#efb682"))
	for i: int in range(menu_tab_underlines.size()):
		menu_tab_underlines[i].visible = (i == idx)
	if idx == 0 and full_map_ctrl != null:
		full_map_ctrl.queue_redraw()


func _refresh_all() -> void:
	_update_header_live()
	_refresh_survival_bars()
	_refresh_hotbar()
	_refresh_settings_ui()
	_refresh_dev_drawer_highlights()
	_refresh_fast_pin_highlights()


func _display_wallet(amount: float) -> void:
	lbl_cash.text = "$%d" % roundi(amount)


func _update_header_live() -> void:
	var cash_val: int = _p_int("cash", 420)
	if _last_known_cash != -999999 and cash_val != _last_known_cash:
		var diff: int = cash_val - _last_known_cash
		if lbl_cash_delta != null:
			lbl_cash_delta.text = ("+$%d" % diff) if diff > 0 else ("-$%d" % absi(diff))
			lbl_cash_delta.add_theme_color_override("font_color", Color("#4ade80") if diff > 0 else Color("#f87171"))
			lbl_cash_delta.visible = true
			lbl_cash_delta.modulate.a = 1.0
			_cash_flash_timer = 2.0
		if _cash_count:
			_cash_count.kill()
		_cash_count = create_tween()
		_cash_count.tween_method(_display_wallet, float(lbl_cash.text.trim_prefix("$")), float(cash_val), .32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_last_known_cash = cash_val
	if lbl_cash and (not _cash_count or not _cash_count.is_running()):
		_display_wallet(cash_val)

	var day_num: int = _p_int("day_number", 1)
	var hhmm: String = _get_formatted_clock()
	var day_label := tr("HUD_DAY") % day_num
	var clock_str := "%s · %s" % [day_label, hhmm]
	var winfo := _get_weather_info()
	if lbl_day_clock != null:
		lbl_day_clock.text = hhmm
		lbl_weather_badge.text = "%s  ·  %s" % [day_label, winfo.name]
		weather_icon.select(winfo.sky)

	if bike_status_pill != null and lbl_bike_status != null:
		var riding: bool = _p_bool("is_riding_bike", false)
		bike_status_pill.visible = riding
		if riding:
			var spd_kmh: int = int(roundf(absf(_p_float("bike_speed", 0.0)) * 3.6))
			lbl_bike_status.text = "🏍️ Xe thuê: -$1/18m | Tốc độ: %d km/h" % spd_kmh

	if lbl_detail_weather != null:
		lbl_detail_weather.text = "Thời tiết: %s %s" % [winfo.icon, winfo.name]

	_refresh_phone_ui()

	var wp_pos: Vector3 = _get_active_waypoint()
	var wp_lbl: String = _get_active_waypoint_label()
	var ppos: Vector3 = _get_player_pos()
	var dist_m := _pin_metres(ppos,wp_pos)
	if lbl_radar_district != null:
		if ppos.y > -10. and EastPort.contains(Vector2(ppos.x,ppos.z)):
			lbl_radar_district.text = "C · BÁN ĐẢO CẢNG"
		elif ppos.z > 30.0 and ppos.x < 18.0:
			lbl_radar_district.text = "B · BẾN TÂY" if ppos.x < -22 else "B · CHỢ VÒM"
		elif ppos.z > 30.0:
			lbl_radar_district.text = "B · SECOND CHANCE" if ppos.y < -20.0 else "B · NIGHT MARKET"
		elif ppos.y < -20.0:
			lbl_radar_district.text = "KHU A · TRONG TIỆM"
		else:
			lbl_radar_district.text = "KHU A · %dm" % dist_m

	var dist_name: String = _p_str("district_name", "KHU VỰC A — MARGIN BAY")
	if ppos.y > -10. and EastPort.contains(Vector2(ppos.x,ppos.z)):
		dist_name = "KHU C — BÁN ĐẢO CẢNG"
	elif ppos.z > 30.:
		dist_name = "KHU B — BẾN CẢNG"
	if lbl_menu_clock_cash != null:
		lbl_menu_clock_cash.text = "%s    VÍ $%d" % [clock_str, cash_val]

	if lbl_detail_cash != null:
		lbl_detail_cash.text = "Tiền mặt: $%d" % cash_val
	if lbl_detail_day != null:
		lbl_detail_day.text = "Thời gian: %s" % clock_str
	if lbl_detail_district != null:
		lbl_detail_district.text = "Khu vực: %s" % dist_name
	if lbl_detail_waypoint != null:
		lbl_detail_waypoint.text = "GPS: %s (%dm)" % [wp_lbl, dist_m]


func _refresh_survival_bars() -> void:
	var hunger: float = clampf(_p_float("hunger", 82.0), 0.0, 100.0)
	var thirst: float = clampf(_p_float("thirst", 76.0), 0.0, 100.0)
	var bladder: float = clampf(_p_float("bladder", 28.0), 0.0, 100.0)
	var mood: float = clampf(_p_float("mood", 78.0), 0.0, 100.0)

	# 1. Đói
	if stat_bar_hunger != null:
		stat_bar_hunger.value = hunger
		var fill := stat_bar_hunger.get_theme_stylebox("fill") as StyleBoxFlat
		fill.bg_color = Color("#ff667b") if hunger < 25 else Badge.GOLD
	if stat_val_hunger != null:
		stat_val_hunger.text = "%d%%" % int(roundf(hunger))
		stat_val_hunger.add_theme_color_override("font_color", Color("#fca5a5") if hunger < 25.0 else Color("#e2e8f0"))

	# 2. Khát
	if stat_bar_thirst != null:
		stat_bar_thirst.value = thirst
		var fill := stat_bar_thirst.get_theme_stylebox("fill") as StyleBoxFlat
		fill.bg_color = Color("#ff667b") if thirst < 25 else Color("#63caff")
	if stat_val_thirst != null:
		stat_val_thirst.text = "%d%%" % int(roundf(thirst))
		stat_val_thirst.add_theme_color_override("font_color", Color("#fca5a5") if thirst < 25.0 else Color("#e2e8f0"))

	# 3. WC (Bladder) — pulses red > 75%
	var bladder_urgent: bool = bladder > 75.0
	var bladder_col: Color = Color("#c3a5ff")
	if bladder_urgent:
		var p_wave: float = 0.5 + 0.5 * sin(_pulse_time * 7.5)
		bladder_col = Color("#ef4444").lerp(Color("#fb923c"), p_wave * 0.45)
	elif bladder > 55.0:
		bladder_col = Color("#f59e0b")

	if stat_bar_bladder != null:
		stat_bar_bladder.value = bladder
	if stat_fill_bladder != null:
		stat_fill_bladder.bg_color = bladder_col
	if stat_lbl_bladder != null:
		stat_lbl_bladder.text = tr("HUD_WC") + ("!" if bladder_urgent else "")
		stat_lbl_bladder.add_theme_color_override("font_color", Color("#ff8793") if bladder_urgent else bladder_col.lightened(.12))
	if stat_val_bladder != null:
		stat_val_bladder.text = "%d%%" % int(roundf(bladder))
		stat_val_bladder.add_theme_color_override("font_color", Color("#fca5a5") if bladder_urgent else Color("#e2e8f0"))

	# 4. Vui (Mood)
	var mood_col: Color = Color("#22c55e")
	var mood_txt: String = "Vui vẻ"
	if mood >= 75.0:
		mood_col = Color("#22c55e")
		mood_txt = "Vui vẻ"
	elif mood >= 60.0:
		mood_col = Color("#22c55e")
		mood_txt = "Ổn định"
	elif mood >= 35.0:
		mood_col = Color("#facc15")
		mood_txt = "Mệt mỏi"
	else:
		mood_col = Color("#f43f5e")
		mood_txt = "Căng thẳng"

	if stat_bar_mood != null:
		stat_bar_mood.value = mood
	if stat_fill_mood != null:
		stat_fill_mood.bg_color = Badge.MINT if mood >= 60 else mood_col
	if stat_val_mood != null:
		stat_val_mood.text = "%d%%" % int(roundf(mood))
		stat_val_mood.add_theme_color_override("font_color", Color("#fca5a5") if mood < 35 else Color("#e2e8f0"))

	# Detailed Tab 2 Bars (Pause Menu)
	if detail_hunger_bar != null:
		detail_hunger_bar.value = hunger
		detail_hunger_val.text = "%d%%" % int(roundf(hunger))
		detail_hunger_desc.text = "No bụng, tràn đầy năng lượng." if hunger >= 60.0 else ("Bắt đầu đói — ghé Quán Phở hoặc đặt GrabBite trên Android." if hunger >= 25.0 else "Rất đói! Cảm xúc đang giảm nhanh, cần ăn ngay!")
	if detail_thirst_bar != null:
		detail_thirst_bar.value = thirst
		detail_thirst_val.text = "%d%%" % int(roundf(thirst))
		detail_thirst_desc.text = "Đủ nước, cơ thể tỉnh táo." if thirst >= 60.0 else ("Hơi khát — ghé Margin Brew Café hoặc đặt Trà Sữa!" if thirst >= 25.0 else "Khát khô cổ! Hãy mua nước uống ngay lập tức!")
	if detail_bladder_bar != null:
		detail_bladder_bar.value = bladder
		detail_bladder_val.text = "%d%%" % int(roundf(bladder))
		detail_bladder_fill.bg_color = bladder_col
		detail_bladder_desc.text = "Thoải mái, chưa cần đi vệ sinh." if bladder < 45.0 else ("Bụng bắt đầu lâm râm, nhớ WC Phòng 101." if bladder <= 75.0 else "CẢNH BÁO: Rất buồn ỉa! Chạy về WC Phòng 101 Trọ Khu A ngay!")
	if detail_mood_bar != null:
		detail_mood_bar.value = mood
		detail_mood_val.text = "%d%% · %s" % [int(roundf(mood)), mood_txt]
		detail_mood_fill.bg_color = mood_col
		detail_mood_desc.text = "Tinh thần lạc quan — sẵn sàng cày tiền & đầu tư!" if mood >= 60.0 else ("Hơi đuối sức — ngồi Sofa, nghe nhạc VibeMusic hoặc ăn ngon." if mood >= 35.0 else "Căng thẳng tột độ! Hãy nghỉ ngơi và hồi sinh tồn ngay.")


func _refresh_hotbar() -> void:
	var active_idx: int = clampi(_p_int("active_hotbar_idx", 0), 0, 2)
	var carried_id: String = _get_carried_item_id()
	var carried_lbl: String = _get_carried_display_label()

	if hotbar_item_icon != null:
		hotbar_item_icon.kind = carried_id if carried_id != "" else "empty"
		hotbar_item_icon.queue_redraw()

	for i: int in range(hotbar_buttons.size()):
		var active := i == active_idx
		var slot := _flat_style(Color("#444035") if active else Color("#202e41"), 11, Badge.GOLD if active else Color("#394b60"), 2 if active else 1, 0, 0)
		hotbar_buttons[i].add_theme_stylebox_override("normal", slot)
		hotbar_buttons[i].add_theme_stylebox_override("hover", _flat_style(Color("#304459"), 11, Badge.MINT, 2, 0, 0))
		hotbar_buttons[i].add_theme_stylebox_override("pressed", slot)
		_slot_keys[i].add_theme_stylebox_override("normal", _flat_style(Badge.GOLD if active else Color("#abc2d9"), 5, Color.TRANSPARENT, 0, 5, 1))

	if lbl_carried_item != null:
		lbl_carried_item.text = carried_lbl if carried_id != "" else ("HUD_PHONE" if active_idx == 1 else "HUD_HAND")
	if lbl_item_hint != null:
		match carried_id:
			"parcel": lbl_item_hint.text = "HUD_PARCEL_HINT"
			"food_bag": lbl_item_hint.text = "HUD_BAG_HINT"
			"bucket": lbl_item_hint.text = "HUD_BUCKET_HINT"
			"broom": lbl_item_hint.text = "HUD_BROOM_HINT"
			"trash": lbl_item_hint.text = "HUD_TRASH_HINT"
			"": lbl_item_hint.text = "HUD_PHONE_HINT" if active_idx == 1 else "HUD_HAND_HINT"
			_: lbl_item_hint.text = "HUD_ITEM_HINT"


func _refresh_settings_ui() -> void:
	_syncing_ui = true
	var sens: float = _p_float("mouse_sensitivity", 0.0028)
	if sld_sensitivity != null:
		sld_sensitivity.value = sens
	if lbl_sensitivity_val != null:
		lbl_sensitivity_val.text = "%.4f" % sens

	var cam_mode: int = _p_int("camera_mode", 1)
	for b: Button in menu_cam_buttons:
		var m_val: int = int(b.get_meta("cam_mode", 0))
		_style_button(b, cam_mode == m_val, Color("#38bdf8"))

	if chk_menu_greenbound != null:
		chk_menu_greenbound.button_pressed = _p_bool("greenbound_fp_mode", true)

	if chk_menu_bones != null:
		var bones_vis: bool = false
		if player != null:
			var v_rig: Variant = player.get("rig")
			if v_rig != null and v_rig is Node:
				var vb: Variant = (v_rig as Node).get("debug_bones_visible")
				if vb != null:
					bones_vis = bool(vb)
		chk_menu_bones.button_pressed = bones_vis

	if btn_menu_model_swap != null:
		var ck: String = _p_str("current_char_key", "ian")
		btn_menu_model_swap.text = "Model Ian: PBR -> Đổi Shaded" if ck == "ian" else "Model Ian: Shaded -> Đổi PBR"
		if ck == "ian_v2":
			btn_menu_model_swap.text = "Ian V2 → Về bản gốc"
	_syncing_ui = false


func _refresh_dev_drawer_highlights() -> void:
	var preview_id: String = ""
	if player != null:
		var v_rig: Variant = player.get("rig")
		if v_rig != null and v_rig is Node:
			var vp: Variant = (v_rig as Node).get("preview_anim_id")
			if vp != null:
				preview_id = str(vp)

	for key: Variant in dev_group_buttons.keys():
		var gid: String = str(key)
		var b: Button = dev_group_buttons[key] as Button
		_style_button(b, active_anim_group == gid, Color("#38bdf8"))

	for key: Variant in dev_anim_buttons.keys():
		var aid: String = str(key)
		var b: Button = dev_anim_buttons[key] as Button
		_style_button(b, preview_id == aid, Color("#22c55e"))

	if btn_dev_stop_preview != null:
		_style_button(btn_dev_stop_preview, preview_id == "", Color("#38bdf8"))


func _rebuild_fast_pin_list() -> void:
	if fast_pin_box == null:
		return
	var landmarks: Array[Dictionary] = _get_world_landmarks()
	if full_map_ctrl.harbor or full_map_ctrl.port:
		var southern: Array[Dictionary] = []
		var northern: Array[Dictionary] = []
		for item in landmarks:
			if (item.type == "port" if full_map_ctrl.port else item.pos.z > 30. and item.type != "port"):
				southern.append(item)
			else:
				northern.append(item)
		landmarks = southern + northern
	var sig: String = TranslationServer.get_locale()
	for lm: Dictionary in landmarks:
		sig += str(lm.get("id", "")) + "|"
	if sig == _last_pin_signature and not fast_pin_buttons.is_empty():
		_refresh_fast_pin_highlights()
		return
	_last_pin_signature = sig

	for c: Node in fast_pin_box.get_children():
		c.queue_free()
	fast_pin_buttons.clear()

	var ppos: Vector3 = _get_player_pos()
	for lm: Dictionary in landmarks:
		var lid: String = str(lm.get("id", ""))
		var lname := tr(str(lm.get("name", "Địa điểm")))
		var ltype: String = str(lm.get("type", ""))
		var v_pos: Variant = lm.get("pos", Vector3.ZERO)
		var lpos: Vector3 = v_pos if v_pos is Vector3 else Vector3.ZERO
		var v_col: Variant = lm.get("color", Color("#38bdf8"))
		var lcol: Color = v_col if v_col is Color else Color("#38bdf8")

		var dist_m: int = _pin_metres(ppos,lpos)
		var icon_txt: String = _landmark_emoji(ltype, lid)
		var b := _make_button("%s %s  (%dm)" % [icon_txt, lname, dist_m], 11, 32)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta("wp_pos", lpos)
		b.set_meta("wp_name", lname)
		b.set_meta("wp_color", lcol)
		b.pressed.connect(func() -> void:
			_set_waypoint_safe(lpos, lname)
		)
		fast_pin_box.add_child(b)
		fast_pin_buttons[lid if lid != "" else lname] = b

	_refresh_fast_pin_highlights()


func _refresh_fast_pin_highlights() -> void:
	var wp_pos: Vector3 = _get_active_waypoint()
	var ppos: Vector3 = _get_player_pos()
	for key: Variant in fast_pin_buttons.keys():
		var b: Button = fast_pin_buttons[key] as Button
		if not is_instance_valid(b):
			continue
		var v_pos: Variant = b.get_meta("wp_pos", Vector3.ZERO)
		var lpos: Vector3 = v_pos if v_pos is Vector3 else Vector3.ZERO
		var v_col: Variant = b.get_meta("wp_color", Color("#38bdf8"))
		var lcol: Color = v_col if v_col is Color else Color("#38bdf8")
		var is_pinned: bool = Vector2(wp_pos.x - lpos.x, wp_pos.z - lpos.z).length() < 1.8
		var dist_m: int = _pin_metres(ppos,lpos)
		var base_txt: String = b.text
		var paren_idx: int = base_txt.rfind(" (")
		if paren_idx > 0:
			base_txt = base_txt.substr(0, paren_idx)
		b.text = "%s (%dm)" % [base_txt, dist_m]
		if not b.has_meta("map_pinned") or bool(b.get_meta("map_pinned")) != is_pinned:
			b.set_meta("map_pinned", is_pinned)
			_style_map_button(b, lcol.darkened(0.40), is_pinned)


func _landmark_emoji(ltype: String, lid: String) -> String:
	var key: String = (ltype + " " + lid).to_lower()
	if key.contains("apt") or key.contains("home") or key.contains("apartment"):
		return "🏠"
	if key.contains("ship") or key.contains("parcel"):
		return "📦"
	if key.contains("mart") or key.contains("shop"):
		return "🛒"
	if key.contains("food") or key.contains("diner") or key.contains("pho"):
		return "🍜"
	if key.contains("coffee") or key.contains("cafe"):
		return "☕"
	if key.contains("trash"):
		return "🗑️"
	if key.contains("ware") or key.contains("job"):
		return "🏭"
	return "📍"


# ==============================================================================
# Shared Street-Smart GPS Path & Crisp Vector Blip Helpers (for Radar & Full Map)
# ==============================================================================
func _gate_route(start: Vector2, end: Vector2, west: bool) -> PackedVector2Array:
	var gate := Quay.WEST if west else Quay.EAST
	var pts := PackedVector2Array([start])
	var left := start.x < 0.
	if start.y < 20.:
		# Reach the tree walk via the two north/south pedestrian crossings.
		var lane := -31.9 if start.x < -20. else (-5.8 if left else 5.8)
		if start.y < -5.:
			pts.append(Vector2(start.x,-6))
			pts.append(Vector2(lane,-6))
		elif start.y < 11.:
			pts.append(Vector2(start.x,5.95))
			pts.append(Vector2(lane,5.95))
		elif absf(start.x) > 20. and not left:
			lane = 23.
		pts.append(Vector2(lane,21.75))
	if west != left:
		var curb := 4.72 if left else -4.72
		pts.append(Vector2(-curb,22.5))
		pts.append(Vector2(curb,22.5))
	if west:
		if start.y < 23. or absf(start.x+25.) > 3.:
			pts.append(Vector2(-25,22.65))
	elif start.y < 23. or absf(start.x-25.) > 3.:
		pts.append(Vector2(21.9,21.1))
		pts.append(Vector2(23.25,24.6))
	pts.append(Vector2(gate.x,28))
	pts.append_array(Quay.route(gate,end))
	return pts


func _pin_metres(from: Vector3, to: Vector3) -> int:
	var start := Vector2(from.x,from.z)
	var end := Vector2(to.x,to.z)
	if start.y > 30 or end.y > 30 or EastPort.contains(start) or EastPort.contains(end):
		return roundi(_distance(build_gps_route_world(start,end)))
	return roundi(start.distance_to(end))


func _distance(points: PackedVector2Array) -> float:
	var metres := 0.
	for i in range(1,points.size()):
		metres += points[i-1].distance_to(points[i])
	return metres


func build_gps_route_world(start_xz: Vector2, end_xz: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	if EastPort.contains(start_xz):
		if EastPort.contains(end_xz):
			return EastPort.route(start_xz,end_xz)
		pts = build_gps_route_world(end_xz,start_xz)
		pts.reverse()
		return pts
	if EastPort.contains(end_xz):
		var entry := Vector2(32,4.7)
		if start_xz.y > 30.:
			entry = Vector2(26,42)
			pts = Quay.route(start_xz,entry)
		else:
			pts = EastPort.approach(start_xz)
		pts.append_array(EastPort.route(entry,end_xz).slice(1))
		return pts
	var start_b := start_xz.y > 30.0
	var end_b := end_xz.y > 30.0
	if start_b and end_b:
		return Quay.route(start_xz,end_xz)
	if start_b:
		pts = build_gps_route_world(end_xz,start_xz)
		pts.reverse()
		return pts
	if end_b:
		var east := _gate_route(start_xz,end_xz,false)
		var west := _gate_route(start_xz,end_xz,true)
		return west if _distance(west) < _distance(east) else east
	pts.append(start_xz)
	var direct_dist: float = start_xz.distance_to(end_xz)
	if direct_dist > 13.0:
		var cross_x: bool = (start_xz.x * end_xz.x < -9.0)
		var cross_z: bool = (start_xz.y * end_xz.y < -9.0)
		if cross_x and cross_z:
			var opt_a: float = absf(start_xz.x) + absf(end_xz.y)
			var opt_b: float = absf(start_xz.y) + absf(end_xz.x)
			if opt_a <= opt_b:
				pts.append(Vector2(0.0, start_xz.y))
				pts.append(Vector2(0.0, end_xz.y))
			else:
				pts.append(Vector2(start_xz.x, 0.0))
				pts.append(Vector2(end_xz.x, 0.0))
		elif cross_x and absf(start_xz.y - end_xz.y) > 5.0:
			pts.append(Vector2(0.0, start_xz.y))
			pts.append(Vector2(0.0, end_xz.y))
		elif cross_z and absf(start_xz.x - end_xz.x) > 5.0:
			pts.append(Vector2(start_xz.x, 0.0))
			pts.append(Vector2(end_xz.x, 0.0))
	pts.append(end_xz)
	return pts


func draw_dashed_polyline(canvas: Control, pts: PackedVector2Array, col: Color, width: float, dash_len: float, gap_len: float, phase: float) -> void:
	if pts.size() < 2:
		return
	var cycle: float = dash_len + gap_len
	var carry: float = fposmod(-phase, cycle)
	for seg_i: int in range(pts.size() - 1):
		var a: Vector2 = pts[seg_i]
		var b: Vector2 = pts[seg_i + 1]
		var seg_vec: Vector2 = b - a
		var seg_len: float = seg_vec.length()
		if seg_len < 0.5:
			continue
		var dir: Vector2 = seg_vec / seg_len
		var dist: float = 0.0
		while dist < seg_len:
			var cycle_pos: float = fposmod(carry + dist, cycle)
			if cycle_pos < dash_len:
				var draw_rem: float = minf(dash_len - cycle_pos, seg_len - dist)
				canvas.draw_line(a + dir * dist, a + dir * (dist + draw_rem), col, width, true)
				dist += draw_rem
			else:
				dist += minf(cycle - cycle_pos, seg_len - dist)
		carry = fposmod(carry + seg_len, cycle)


func draw_vector_blip(canvas: Control, center: Vector2, radius: float, col: Color, ltype: String, lid: String, pulse_t: float, is_target: bool) -> void:
	var key: String = (ltype + " " + lid).to_lower()
	var is_home: bool = key.contains("apt") or key.contains("home") or key.contains("apartment")

	if is_home or is_target:
		var pulse_frac: float = fposmod(pulse_t * 0.95, 1.0)
		var ring_r: float = radius + 1.5 + pulse_frac * (radius * 1.45)
		var ring_col: Color = Color("#fbbf24") if is_home else col
		ring_col.a = (1.0 - pulse_frac) * 0.85
		canvas.draw_arc(center, ring_r, 0.0, TAU, 24, ring_col, 1.6, true)

	canvas.draw_circle(center + Vector2(0.0, 0.8), radius + 1.3, Color(0.0, 0.0, 0.0, 0.72))
	canvas.draw_circle(center, radius + 0.8, Color("#0a0f17"))
	canvas.draw_circle(center, radius, col)
	canvas.draw_arc(center, radius, 0.0, TAU, 20, Color(1.0, 1.0, 1.0, 0.82 if is_home or is_target else 0.45), 1.1, true)

	var ink: Color = Color("#0b1018")
	var s: float = radius * 0.56
	if is_home:
		var roof := PackedVector2Array([
			center + Vector2(0.0, -s * 1.05),
			center + Vector2(s * 1.05, -s * 0.05),
			center + Vector2(-s * 1.05, -s * 0.05),
		])
		canvas.draw_colored_polygon(roof, ink)
		canvas.draw_rect(Rect2(center + Vector2(-s * 0.72, -s * 0.05), Vector2(s * 1.44, s * 0.95)), ink)
		canvas.draw_rect(Rect2(center + Vector2(-s * 0.22, s * 0.30), Vector2(s * 0.44, s * 0.60)), col)
	elif key.contains("ship") or key.contains("parcel"):
		canvas.draw_rect(Rect2(center - Vector2(s * 0.82, s * 0.72), Vector2(s * 1.64, s * 1.44)), ink)
		canvas.draw_line(center + Vector2(-s * 0.82, -s * 0.10), center + Vector2(s * 0.82, -s * 0.10), col, 1.3, true)
		canvas.draw_line(center + Vector2(0.0, -s * 0.72), center + Vector2(0.0, s * 0.72), col, 1.3, true)
	elif key.contains("mart") or key.contains("shop"):
		canvas.draw_rect(Rect2(center + Vector2(-s * 0.75, -s * 0.28), Vector2(s * 1.50, s * 1.12)), ink)
		canvas.draw_arc(center + Vector2(0.0, -s * 0.28), s * 0.42, PI, TAU, 10, ink, 1.4, true)
	elif key.contains("food") or key.contains("diner") or key.contains("pho"):
		canvas.draw_arc(center + Vector2(0.0, s * 0.08), s * 0.82, 0.0, PI, 14, ink, s * 0.65, true)
		canvas.draw_line(center + Vector2(-s * 0.85, s * 0.05), center + Vector2(s * 0.85, s * 0.05), ink, 1.5, true)
		canvas.draw_line(center + Vector2(-s * 0.35, -s * 0.72), center + Vector2(s * 0.72, -s * 0.22), ink, 1.3, true)
	elif key.contains("coffee") or key.contains("cafe"):
		canvas.draw_rect(Rect2(center + Vector2(-s * 0.65, -s * 0.35), Vector2(s * 1.15, s * 1.05)), ink)
		canvas.draw_arc(center + Vector2(s * 0.50, s * 0.15), s * 0.32, -PI * 0.5, PI * 0.5, 10, ink, 1.3, true)
	elif key.contains("trash"):
		canvas.draw_line(center + Vector2(-s * 0.80, -s * 0.55), center + Vector2(s * 0.80, -s * 0.55), ink, 1.5, true)
		canvas.draw_rect(Rect2(center + Vector2(-s * 0.58, -s * 0.35), Vector2(s * 1.16, s * 1.15)), ink)
	elif key.contains("ware") or key.contains("job"):
		var wh := PackedVector2Array([
			center + Vector2(-s * 0.85, s * 0.75),
			center + Vector2(-s * 0.85, -s * 0.45),
			center + Vector2(-s * 0.05, 0.0),
			center + Vector2(-s * 0.05, -s * 0.45),
			center + Vector2(s * 0.85, 0.0),
			center + Vector2(s * 0.85, s * 0.75),
		])
		canvas.draw_colored_polygon(wh, ink)
	else:
		var dm := PackedVector2Array([
			center + Vector2(0.0, -s * 0.9),
			center + Vector2(s * 0.9, 0.0),
			center + Vector2(0.0, s * 0.9),
			center + Vector2(-s * 0.9, 0.0),
		])
		canvas.draw_colored_polygon(dm, ink)


# ==============================================================================
# Inner Classes: Crosshair, Android Wallpaper, Punch-Hole Camera,
#                VibeMusic Album Art, Compact Radar, Full Map
# ==============================================================================
class CarryIcon:
	extends Control

	const CELLS := {"fist":0, "phone":1, "broom":2, "parcel":3, "box":3, "bucket":4, "food_bag":5}
	const EXTRA := preload("res://game/assets/ui/tools.png")
	const TOOLS := {
		"trash": 0, "trash_bag": 0, "mug": 1, "scanner": 2, "pen": 3,
		"can": 4, "brick": 5, "screwdriver": 6, "plate": 7, "bowl": 8,
	}
	var kind := "empty"

	func _init() -> void:
		texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var cell: int = CELLS.get(kind, TOOLS.get(kind, -1))
		if cell < 0:
			var center := size * .5 + Vector2(4, 0)
			for axis in [Vector2.RIGHT, Vector2.DOWN]:
				draw_line(center - axis * 8, center + axis * 8, Color("#8395ab"), 2, true)
			return
		var sheet: Texture2D = EXTRA if TOOLS.has(kind) else ActionPrompt.ITEMS
		var edge := sheet.get_width() / 3.0
		var source := Rect2(cell % 3 * edge, floori(cell / 3.) * edge, edge, edge)
		var side := minf(size.y - 4, size.x - 16)
		var origin := ((size - Vector2.ONE * side) * .5 + Vector2(5, 0)).round()
		draw_texture_rect_region(sheet, Rect2(origin, Vector2.ONE * side), source)


class CrosshairControl:
	extends Control

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		draw_circle(c, 3.2, Color(0.0, 0.0, 0.0, 0.55))
		draw_circle(c, 1.9, Color(1.0, 1.0, 1.0, 0.92))


class PunchHoleCameraControl:
	extends Control

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		draw_circle(c, 6.2, Color("#04060a"))
		draw_arc(c, 6.2, 0.0, TAU, 20, Color(0.22, 0.30, 0.42, 0.80), 1.1, true)
		draw_circle(c, 3.2, Color("#0f1c30"))
		draw_circle(c + Vector2(-1.4, -1.4), 1.2, Color(0.55, 0.82, 1.0, 0.75))


class AlbumArtControl:
	extends Control

	const COVERS := [preload("res://game/assets/ui/covers/slay_the_bells.webp"), preload("res://game/assets/ui/covers/steady_flame.webp")]

	var anim_time: float = 0.0
	var is_playing: bool = false
	var track_idx: int = 0

	func _draw() -> void:
		if size.x <= 1.0 or size.y <= 1.0:
			return
		if track_idx >= 0 and track_idx < COVERS.size():
			var cover: Texture2D = COVERS[track_idx]
			var fit := minf(size.x / cover.get_width(), size.y / cover.get_height())
			var extent := cover.get_size() * fit
			draw_texture_rect(cover, Rect2((size - extent) / 2.0, extent), false)
			return
		var palettes: Array[Array] = [
			[Color("#3b0764"), Color("#7e22ce"), Color("#ec4899")],
			[Color("#451a03"), Color("#c2410c"), Color("#fbbf24")],
			[Color("#0f172a"), Color("#312e81"), Color("#06b6d4")],
		]
		var pal: Array = palettes[track_idx % palettes.size()]
		var c0: Color = pal[0] as Color
		var c1: Color = pal[1] as Color
		var c2: Color = pal[2] as Color

		var bands: int = 16
		for i: int in range(bands):
			var t: float = float(i) / float(bands)
			var col: Color = c0.lerp(c1, t * 2.0) if t < 0.5 else c1.lerp(c2, (t - 0.5) * 2.0)
			draw_rect(Rect2(0.0, t * size.y, size.x, (size.y / float(bands)) + 1.0), col)

		var center: Vector2 = Vector2(size.x * 0.5, size.y * 0.48)
		var disc_r: float = minf(size.x, size.y) * 0.34
		# Outer glow + vinyl disc
		draw_circle(center, disc_r + 8.0, Color(c2.r, c2.g, c2.b, 0.25))
		draw_circle(center, disc_r, Color("#0b0f18"))
		draw_arc(center, disc_r * 0.78, 0.0, TAU, 36, Color(1, 1, 1, 0.12), 1.0, true)
		draw_arc(center, disc_r * 0.58, 0.0, TAU, 32, Color(1, 1, 1, 0.10), 1.0, true)
		# Rotating highlight notch
		var ang: float = anim_time * 2.2 if is_playing else 0.6
		draw_arc(center, disc_r * 0.68, ang, ang + 0.85, 12, Color(1, 1, 1, 0.35), 2.0, true)
		draw_circle(center, disc_r * 0.34, c2)
		draw_circle(center, 4.5, Color("#0b0f18"))

		# Live animated EQ bars at bottom of album art
		var bar_count: int = 18
		var bar_w: float = (size.x - 36.0) / float(bar_count)
		for b: int in range(bar_count):
			var wave: float = (0.35 + 0.65 * absf(sin(anim_time * 4.5 + float(b) * 0.65))) if is_playing else 0.18
			var bh: float = 4.0 + wave * 20.0
			var bx: float = 18.0 + float(b) * bar_w
			draw_rect(Rect2(bx + 1.5, size.y - bh - 6.0, maxf(2.0, bar_w - 3.5), bh), Color(1.0, 1.0, 1.0, 0.72))


# ==============================================================================
# Inner Class: Super-Compact Bottom-Left Circular Rotating Minimap Radar (132px)
# ==============================================================================
class MinimapRadarControl:
	extends Control

	var hud: GtaDistrictHUD
	var pulse_time: float = 0.0
	const PIXELS_PER_METER: float = 2.35

	func _world_to_radar(wx: float, wz: float, ppos: Vector3, cos_y: float, sin_y: float, center: Vector2) -> Vector2:
		var dx: float = wx - ppos.x
		var dz: float = wz - ppos.z
		var rx: float = (dx * cos_y - dz * sin_y) * PIXELS_PER_METER
		var ry: float = (dx * sin_y + dz * cos_y) * PIXELS_PER_METER
		return center + Vector2(rx, ry)

	func _draw_world_rect(cx: float, cz: float, w: float, d: float, col: Color, ppos: Vector3, cos_y: float, sin_y: float, center: Vector2, border_col: Color = Color(0, 0, 0, 0)) -> void:
		var hw: float = w * 0.5
		var hd: float = d * 0.5
		var poly := PackedVector2Array([
			_world_to_radar(cx - hw, cz - hd, ppos, cos_y, sin_y, center),
			_world_to_radar(cx + hw, cz - hd, ppos, cos_y, sin_y, center),
			_world_to_radar(cx + hw, cz + hd, ppos, cos_y, sin_y, center),
			_world_to_radar(cx - hw, cz + hd, ppos, cos_y, sin_y, center),
		])
		draw_colored_polygon(poly, col)
		if border_col.a > 0.0:
			poly.append(poly[0])
			draw_polyline(poly, border_col, 1.0, true)

	func _draw() -> void:
		if hud == null:
			return
		var rect := Rect2(Vector2.ZERO, size)
		var center: Vector2 = size * 0.5
		var radius: float = minf(size.x, size.y) * 0.5
		var ppos: Vector3 = hud._get_player_pos()
		var pyaw: float = hud._get_player_yaw()
		var cos_y: float = cos(pyaw)
		var sin_y: float = sin(pyaw)

		# The compass rotates with the player. Keep the map geometry in world XZ
		# so the two plazas, crosswalks and harbor align with the pause atlas.
		draw_circle(center, radius, Color("#285447"))
		_draw_world_rect(0, 0, 72, 60, Color("#517964"), ppos, cos_y, sin_y, center)
		if ppos.z > -9:
			_draw_world_rect(0,100,240,140,Color("#217986"),ppos,cos_y,sin_y,center)
			var shore := PackedVector2Array()
			for p in Quay.outline():
				shore.append(_world_to_radar(p.x,p.y,ppos,cos_y,sin_y,center))
			draw_colored_polygon(shore,Color("#cfa477"))
			shore.append(shore[0])
			draw_polyline(shore,Color("#ffdfaa"),1.3,true)
			for line in Quay.PATHS:
				var trail_b := PackedVector2Array()
				for p in line:
					trail_b.append(_world_to_radar(p.x,p.y,ppos,cos_y,sin_y,center))
				draw_polyline(trail_b,Color("#fbeac7"),2.5,true)
			for p in [Quay.FONT,Quay.STAND]:
				draw_circle(_world_to_radar(p.x,p.y,ppos,cos_y,sin_y,center),6.5,Color("#277d79"))

		if ppos.x > 5. and ppos.y > -10.:
			var origin := _world_to_radar(0,0,ppos,cos_y,sin_y,center)
			var basis := Transform2D(pyaw,Vector2.ZERO).scaled(Vector2.ONE*PIXELS_PER_METER)
			basis.origin = origin
			_draw_world_rect(142,0,212,180,Color("#217986"),ppos,cos_y,sin_y,center)
			EastPort.chart(self,basis,PIXELS_PER_METER)
		for square in [DistrictAWorld.HOUSING_COURT, DistrictAWorld.CLOCK_PLAZA]:
			var pos := _world_to_radar(square.x, square.z, ppos, cos_y, sin_y, center)
			var ring := PIXELS_PER_METER * (5.12 if square == DistrictAWorld.CLOCK_PLAZA else 3.8)
			draw_circle(pos, ring, Color("#ffe5b7"), true, -1, true)
			draw_circle(pos, ring - 2.5, Color("#a26748"), false, 1.3, true)

		# Tree walk to the market gate.
		var trail := PackedVector2Array()
		for pt in [Vector2(-24,-20), Vector2(-32,-12), Vector2(-32,15), Vector2(-30,22), Vector2(-24,23), Vector2(21,22), Vector2(25,22), Vector2(25,30)]:
			trail.append(_world_to_radar(pt.x, pt.y, ppos, cos_y, sin_y, center))
		draw_polyline(trail, Color("#e8c699"), 3.2, true)
		for x in [-28, -22, -16, -8, 8, 17]:
			var tree := _world_to_radar(x, 24.6, ppos, cos_y, sin_y, center)
			draw_circle(tree, 3, Color("#214938"), true, -1, true)
			draw_circle(tree - Vector2.ONE, 2.1, Color("#a4cc78"), true, -1, true)

		for width in [10.0, 8.2]:
			var road := Color("#25394a") if width < 9 else Color("#ebd1a0")
			_draw_world_rect(0, 0, width, 56, road, ppos, cos_y, sin_y, center)
			_draw_world_rect(0, 0, 72, width, road, ppos, cos_y, sin_y, center)
		var intersection := _world_to_radar(0, 0, ppos, cos_y, sin_y, center)
		for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
			var limit := 36. if axis == Vector2.RIGHT else 28.
			for sign_x in [-1., 1.]:
				var start: Vector2 = intersection + (axis * sign_x * PIXELS_PER_METER).rotated(pyaw) * 6.
				var end: Vector2 = intersection + (axis * sign_x * PIXELS_PER_METER).rotated(pyaw) * limit
				draw_dashed_line(start, end, Color("#eabc70"), 1., 5.)
				var crossing: Vector2 = intersection + (axis * sign_x * PIXELS_PER_METER).rotated(pyaw) * 5.25
				var edge := axis.orthogonal().rotated(pyaw) * 6.
				draw_dashed_line(crossing - edge, crossing + edge, Color("#fff0d1"), 3., 1.5)

		# 4. Building Footprints
		var buildings: Array[Dictionary] = hud._get_world_buildings()
		for b: Dictionary in buildings:
			var v_bpos: Variant = b.get("pos", Vector2.ZERO)
			var bpos: Vector2 = v_bpos if v_bpos is Vector2 else Vector2.ZERO
			var v_bsize: Variant = b.get("size", Vector2(8.0, 6.0))
			var bsize: Vector2 = v_bsize if v_bsize is Vector2 else Vector2(8.0, 6.0)
			var blbl: String = str(b.get("label", ""))
			var is_apt: bool = blbl.to_upper().contains("TRỌ") or blbl.to_upper().contains("APT")
			var roof: Color = b.get("color", Color("#708493"))
			var trim := Color("#ffd271") if is_apt else Color("#fbe8c4")
			_draw_world_rect(bpos.x, bpos.y, bsize.x, bsize.y, roof.darkened(.27), ppos, cos_y, sin_y, center, Color("#193945"))
			_draw_world_rect(bpos.x, bpos.y - .38, bsize.x - 1., bsize.y - 1.5, roof.lerp(trim, .24), ppos, cos_y, sin_y, center, trim)

		# 5. Animated Street-Aware GPS Route Line
		var wp_pos: Vector3 = hud._get_active_waypoint()
		var route_w: PackedVector2Array = hud.build_gps_route_world(Vector2(ppos.x, ppos.z), Vector2(wp_pos.x, wp_pos.z))
		var route_px := PackedVector2Array()
		for rpt: Vector2 in route_w:
			route_px.append(_world_to_radar(rpt.x, rpt.y, ppos, cos_y, sin_y, center))
		if route_px.size() > 1:
			draw_polyline(route_px, Color("#122c37"), 5., true)
			draw_polyline(route_px, Color("#27ac96"), 3., true)
			hud.draw_dashed_polyline(self, route_px, Color("#a2ffe0"), 2., 5., 4., pulse_time * 14.)

		# 6. Live NPC Dots
		var npcs: Array[Dictionary] = hud._get_world_npcs()
		for npc: Dictionary in npcs:
			var v_npos: Variant = npc.get("pos", Vector3.ZERO)
			var npos: Vector3 = v_npos if v_npos is Vector3 else Vector3.ZERO
			var v_ncol: Variant = npc.get("color", Color("#6ee7b7"))
			var ncol: Color = v_ncol if v_ncol is Color else Color("#6ee7b7")
			var np_px: Vector2 = _world_to_radar(npos.x, npos.z, ppos, cos_y, sin_y, center)
			if rect.grow(6.0).has_point(np_px):
				draw_circle(np_px, 3.2, Color("#0a0f17"))
				draw_circle(np_px, 2.1, ncol)

		# 7. Landmark Blips
		var landmarks: Array[Dictionary] = hud._get_world_landmarks()
		var wp_clamped_drawn: bool = false
		var target := _world_to_radar(wp_pos.x, wp_pos.z, ppos, cos_y, sin_y, center)
		var near_north := center.direction_to(target).dot(Vector2(sin_y, -cos_y)) > .96
		var pin_radius := radius - (24. if near_north else 10.)
		for lm: Dictionary in landmarks:
			var v_lpos: Variant = lm.get("pos", Vector3.ZERO)
			var lpos: Vector3 = v_lpos if v_lpos is Vector3 else Vector3.ZERO
			var v_lcol: Variant = lm.get("color", Color("#38bdf8"))
			var lcol: Color = v_lcol if v_lcol is Color else Color("#38bdf8")
			var ltype: String = str(lm.get("type", ""))
			var lid: String = str(lm.get("id", ""))
			var lp_px: Vector2 = _world_to_radar(lpos.x, lpos.z, ppos, cos_y, sin_y, center)
			var is_wp: bool = Vector2(wp_pos.x - lpos.x, wp_pos.z - lpos.z).length() < 1.8
			if is_wp:
				lp_px = _clamp_to_circle(lp_px, center, pin_radius)
				wp_clamped_drawn = true
			if lp_px.distance_to(center) <= radius + 3.0:
				hud.draw_vector_blip(self, lp_px, 6.1 if is_wp else 5.2, lcol, ltype, lid, pulse_time, is_wp)

		if not wp_clamped_drawn:
			var wp_px: Vector2 = _clamp_to_circle(target, center, pin_radius)
			hud.draw_vector_blip(self, wp_px, 6.1, Color("#59e3be"), "custom", "custom", pulse_time, true)

		# Heading and brass compass ring. The face stays legible over roofs and sea.
		var ink := Color("#121b2b")
		var gold := Color("#ffcf65")
		var tip := center + Vector2(0, -8)
		var arrow := PackedVector2Array([tip, center + Vector2(6,6), center + Vector2(0,3), center + Vector2(-6,6)])
		draw_colored_polygon(arrow, gold)
		arrow.append(tip)
		draw_polyline(arrow, ink, 2., true)
		draw_circle(center, radius - 2., ink, false, 4., true)
		draw_circle(center, radius - 1.5, Color("#dcb978"), false, 1.5, true)
		for i in 12:
			var dial := Vector2.UP.rotated(pyaw + TAU * i / 12.)
			draw_line(center + dial * (radius - 3.), center + dial * (radius - (7. if i % 3 == 0 else 5.)), gold, 1.4, true)
		var north_dir := Vector2(sin_y, -cos_y)
		var north_pos := center + north_dir * (radius - 8.)
		draw_circle(north_pos, 8., ink, true, -1., true)
		draw_circle(north_pos, 6.8, gold, true, -1., true)
		if hud.font_bold != null:
			draw_string(hud.font_bold, north_pos + Vector2(-7, 3.5), "N", HORIZONTAL_ALIGNMENT_CENTER, 14, 10, ink)

	func _clamp_to_circle(pt: Vector2, center: Vector2, max_r: float) -> Vector2:
		var d: Vector2 = pt - center
		var len_d: float = d.length()
		if len_d <= max_r or len_d < 0.001:
			return pt
		return center + (d / len_d) * max_r


# ==============================================================================
# Inner Class: Full-Screen Interactive District A Map (Clickable GPS Pinning!)
# ==============================================================================
class FullMapCanvas:
	extends Control

	const LABELED_BUILDINGS := ["apt_a", "mina_mart", "coffee", "tech247", "warehouse", "diner"]

	var hud: GtaDistrictHUD
	var pulse_time: float = 0.0
	var hover_px: Vector2 = Vector2(-1000.0, -1000.0)
	var hovered_landmark: Dictionary = {}

	var harbor := false
	var port := false

	func _get_scale() -> float:
		var extent := Vector2(93,55) if harbor else Vector2(88,100)
		if port:
			extent = Vector2(144,102)
		return minf((size.x-38.)/extent.x,(size.y-44.)/extent.y)

	func _center() -> Vector2:
		if port:
			return Vector2(96,0)
		return Vector2(-4,43.5) if harbor else Vector2(-4,19)

	func _world_to_map(wx: float, wz: float) -> Vector2:
		return size*.5 + (Vector2(wx,wz)-_center())*_get_scale()

	func _map_to_world(px: Vector2) -> Vector2:
		var d := (px-size*.5)/_get_scale()+_center()
		if port:
			EastPort.prepare_chart()
			return EastPort.graph.get_closest_position_in_segment(d)
		if d.y > 30:
			return Quay.snap(d)
		return Vector2(clampf(d.x,-35.,35.),clampf(d.y,-28.,28.))

	func _gui_input(event: InputEvent) -> void:
		if hud == null:
			return
		if event is InputEventMouseMotion:
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			hover_px = mm.position
			_update_hover()
			queue_redraw()
		elif event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				hover_px = mb.position
				_update_hover()
				if not hovered_landmark.is_empty():
					var v_lpos: Variant = hovered_landmark.get("pos", Vector3.ZERO)
					var lpos: Vector3 = v_lpos if v_lpos is Vector3 else Vector3.ZERO
					var lname := tr(str(hovered_landmark.get("name", "Địa điểm")))
					hud._set_waypoint_safe(lpos, lname)
				else:
					var w_xz: Vector2 = _map_to_world(mb.position)
					var wp_pos := Vector3(w_xz.x, 0.14, w_xz.y)
					hud._set_waypoint_safe(wp_pos, "Điểm ghim (%.0f, %.0f)" % [w_xz.x, w_xz.y])
				queue_redraw()
				accept_event()

	func _update_hover() -> void:
		hovered_landmark = {}
		if hud == null:
			return
		var best_d: float = 13.0
		var landmarks: Array[Dictionary] = hud._get_world_landmarks()
		for lm: Dictionary in landmarks:
			if (lm.get("type") == "port") != port:
				continue
			var v_pos: Variant = lm.get("pos", Vector3.ZERO)
			var lpos: Vector3 = v_pos if v_pos is Vector3 else Vector3.ZERO
			var lp: Vector2 = _world_to_map(lpos.x, lpos.z)
			var d: float = lp.distance_to(hover_px)
			if d < best_d:
				best_d = d
				hovered_landmark = lm
		if hud.lbl_map_hover_info != null:
			if not hovered_landmark.is_empty():
				hud.lbl_map_hover_info.text = "Ghim GPS · %s" % tr(str(hovered_landmark.get("name", "")))
			elif Rect2(Vector2.ZERO, size).has_point(hover_px):
				var w_xz: Vector2 = _map_to_world(hover_px)
				hud.lbl_map_hover_info.text = "Ghim GPS · %.0f m, %.0f m" % [w_xz.x, w_xz.y]
			else:
				hud.lbl_map_hover_info.text = "Chọn vị trí để ghim GPS"

	func reset_hover() -> void:
		hover_px = Vector2(-1000.0, -1000.0)
		_update_hover()
		queue_redraw()

	func _draw() -> void:
		if hud == null:
			return
		var rect := Rect2(Vector2.ZERO, size)
		if port:
			draw_rect(rect,Color("#83c6c8"))
			var basis := Transform2D.IDENTITY.scaled(Vector2.ONE*_get_scale())
			basis.origin = _world_to_map(0,0)
			EastPort.chart(self,basis,_get_scale())
			_draw_exit_badge(_world_to_map(32,-8),"A · Cầu Sắt",MAP_ROUTE)
			_draw_exit_badge(_world_to_map(40,35),"B · Chartwell",MAP_ROUTE)
		else:
			_draw_margins()
			_draw_waterfront()
			_draw_district_names()
			_draw_neighborhoods()
			_draw_streets()
			_draw_tree_walk()
			for building: Dictionary in hud._get_world_buildings():
				_draw_building(building)

		var ppos: Vector3 = hud._get_player_pos()
		var wp_pos: Vector3 = hud._get_active_waypoint()
		var route_w: PackedVector2Array = hud.build_gps_route_world(Vector2(ppos.x, ppos.z), Vector2(wp_pos.x, wp_pos.z))
		var route_px := PackedVector2Array()
		for rpt: Vector2 in route_w:
			route_px.append(_world_to_map(rpt.x, rpt.y))
		if route_px.size() >= 2:
			draw_polyline(route_px, MAP_PAPER, 7.5, true)
			hud.draw_dashed_polyline(self, route_px, MAP_ROUTE, 3.8, 9.0, 4.0, pulse_time * 19.0)

		var npcs: Array[Dictionary] = hud._get_world_npcs()
		for npc: Dictionary in npcs:
			var v_npos: Variant = npc.get("pos", Vector3.ZERO)
			var npos: Vector3 = v_npos if v_npos is Vector3 else Vector3.ZERO
			var nname: String = str(npc.get("name", "NPC"))
			var np_px: Vector2 = _world_to_map(npos.x, npos.z)
			draw_circle(np_px, 5.5, MAP_PAPER, true, -1.0, true)
			draw_circle(np_px, 3.8, MAP_NEIGHBOR, true, -1.0, true)
			if hud.font_semibold != null and np_px.distance_to(hover_px) < 10.:
				var nsz: Vector2 = hud.font_semibold.get_string_size(nname, HORIZONTAL_ALIGNMENT_LEFT, -1, 9)
				var tag_pos: Vector2 = np_px + Vector2(-nsz.x - 10.0, -7.0)
				if npos.z > 0.0:
					tag_pos = np_px + Vector2(8.0, -7.0)
				var tag_rect := Rect2(tag_pos - Vector2(3.0, 1.0), Vector2(nsz.x + 6.0, 13.0))
				draw_rect(tag_rect, Color("#f9f4e7"))
				draw_string(hud.font_semibold, tag_pos + Vector2(0.0, 9.0), nname, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, MAP_NEIGHBOR)

		var landmarks: Array[Dictionary] = hud._get_world_landmarks()
		var wp_matched: bool = false
		for lm: Dictionary in landmarks:
			var v_lpos: Variant = lm.get("pos", Vector3.ZERO)
			var lpos: Vector3 = v_lpos if v_lpos is Vector3 else Vector3.ZERO
			var v_lcol: Variant = lm.get("color", Color("#38bdf8"))
			var lcol: Color = v_lcol if v_lcol is Color else Color("#38bdf8")
			var ltype: String = str(lm.get("type", ""))
			var lid: String = str(lm.get("id", ""))
			var lshort := tr(str(lm.get("short", lm.get("name", ""))))
			if (ltype == "port") != port:
				continue
			var lp_px: Vector2 = _world_to_map(lpos.x, lpos.z)
			var is_wp: bool = Vector2(wp_pos.x - lpos.x, wp_pos.z - lpos.z).length() < 1.8
			var is_hov: bool = (not hovered_landmark.is_empty() and str(hovered_landmark.get("id", "")) == lid and str(hovered_landmark.get("name", "")) == str(lm.get("name", "")))
			if is_wp:
				wp_matched = true
			var rad: float = 10. if (is_wp or is_hov) else (8. if harbor else 6.7)
			hud.draw_vector_blip(self, lp_px, rad, lcol.lerp(MAP_PAPER, 0.29), ltype, lid, pulse_time, is_wp or is_hov)
			if lshort != "" and (is_hov or lid not in LABELED_BUILDINGS) and hud.font_semibold != null:
				var ts: Vector2 = hud.font_semibold.get_string_size(lshort, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
				var label_y := -rad - 20.0 if lid == "rental_bike" else rad + 4.0
				var pill := Rect2(lp_px + Vector2(-ts.x * 0.5 - 5.0, label_y), Vector2(ts.x + 10.0, 16.0))
				if lid in ["barry","garden","trash","jetty"]:
					pill.position = lp_px - Vector2(ts.x+23.,8.)
				elif lid == "street_board":
					pill.position = lp_px + Vector2(13.,-12.)
				elif lid in ["casino","quay","clock_plaza"]:
					pill.position = lp_px + Vector2(13.,-8.)
				elif lid == "hall":
					pill.position.y = lp_px.y-30.
				elif lid == "courtyard":
					pill.position = lp_px - Vector2(ts.x+23.,8.)
				if not rect.has_point(lp_px):
					continue
				pill.position.x = clampf(pill.position.x,4.,size.x-pill.size.x-4.)
				draw_rect(pill, MAP_ROUTE if is_wp else MAP_PAPER)
				draw_rect(pill, MAP_ROUTE if is_hov else lcol.darkened(0.25), false, 1.0)
				draw_string(hud.font_semibold, pill.position + Vector2(5.0, 12.0), lshort, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MAP_PAPER if is_wp else MAP_INK)

		if not wp_matched:
			hud.draw_vector_blip(self, _world_to_map(wp_pos.x, wp_pos.z), 10.0, Color("#88bada"), "custom", "custom", pulse_time, true)
		for route: Dictionary in hud._get_district_routes():
			if harbor or port or (route["active"] and route["key"] != "C"):
				continue
			var route_pos: Vector3 = DistrictAWorld.PORT_APPROACH if route["key"] == "C" else route["pos"]
			var map_point := _world_to_map(route_pos.x, route_pos.z)
			map_point.x = clampf(map_point.x, 62.0, size.x - 62.0)
			map_point.y = clampf(map_point.y, 13.0, size.y - 13.0)
			_draw_exit_badge(map_point, "%s · %s" % [route["key"], route["access"]], ATLAS_DISTRICT_COLORS.get(route["key"], MAP_ROUTE))

		var pl_px: Vector2 = _world_to_map(ppos.x, ppos.z)
		var pyaw: float = hud._get_player_yaw()
		var fwd := Vector2(-sin(pyaw), -cos(pyaw))
		var right := Vector2(cos(pyaw), -sin(pyaw))
		var cone := PackedVector2Array([
			pl_px,
			pl_px + fwd * 30.0 - right * 16.0,
			pl_px + fwd * 34.0,
			pl_px + fwd * 30.0 + right * 16.0,
		])
		draw_colored_polygon(cone, Color(0.28, 0.62, 0.83, 0.24))
		draw_circle(pl_px, 12.0, MAP_INK, true, -1.0, true)
		draw_arc(pl_px, 12.0, 0.0, TAU, 28, MAP_PAPER, 2.0, true)
		var p_arrow := PackedVector2Array([
			pl_px + fwd * 10.0,
			pl_px - fwd * 6.5 + right * 6.5,
			pl_px - fwd * 3.0,
			pl_px - fwd * 6.5 - right * 6.5,
		])
		draw_colored_polygon(p_arrow, MAP_PAPER)

		if rect.has_point(hover_px) and hovered_landmark.is_empty():
			draw_arc(hover_px, 7.0, 0.0, TAU, 20, MAP_ROUTE, 1.6, true)
			for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
				draw_line(hover_px + direction * 6.0, hover_px + direction * 11.0, MAP_ROUTE, 1.6, true)

		_draw_orientation()

	func _draw_margins() -> void:
		# Topographic wash on the inland side. No extra streets or pins here.
		var sc := _get_scale()
		var land := Rect2(0,0,size.x,_world_to_map(0,30).y)
		draw_rect(land,Color("#e6e5ca"))
		for side in [-1,1]:
			var shore_x := _world_to_map(37*side,0).x
			var limit := 0. if side < 0 else size.x
			for i in 4:
				var ridge := PackedVector2Array([Vector2(limit,0)])
				for j in range(35):
					var z := j/34.
					var run := 4.+i*4.+2.*cos(z*9.+.41*i)+1.2*sin(z*17.+i)
					ridge.append(Vector2(shore_x+side*run*sc,z*land.end.y))
				ridge.append(Vector2(limit,land.end.y))
				if (limit-shore_x)*side > sc*(9.+4.*i):
					draw_colored_polygon(ridge,Color(.32,.56,.38,.077))
					draw_polyline(ridge.slice(1,-1),Color(.37,.56,.38,.23),1.,true)

	func _draw_district_names() -> void:
		if harbor:
			return
		# Place the district names in the margin rather than over the shops.
		var left := _world_to_map(-44,0).x
		if left > 113.:
			for zone in [["A","PHỐ TRỌ", -9.,Color("#865038")],["B","BẾN CẢNG", 42.,Color("#105466")]]:
				var p := Vector2(left*.5,_world_to_map(0,zone[2]).y)
				draw_circle(p+Vector2(0,-21),13.5,zone[3],true,-1,true)
				draw_string(hud.font_black,p+Vector2(-12,-16),zone[0],HORIZONTAL_ALIGNMENT_CENTER,24,14,MAP_PAPER)
				draw_string(hud.font_black,p+Vector2(-58,9),zone[1],HORIZONTAL_ALIGNMENT_CENTER,116,14,zone[3])
				draw_line(p+Vector2(-27,16),p+Vector2(27,16),zone[3],1.,true)

	func _chart_point(p: Vector2) -> Vector2:
		return _world_to_map(p.x,p.y)

	func _draw_waterfront() -> void:
		var sc := _get_scale()
		var horizon := _world_to_map(0,30).y
		var water := Rect2(0,horizon,size.x,size.y-horizon)
		draw_rect(water,Color("#67b9bb"))
		# Depth bands, fine waves and two rows of shallows follow the same
		# coastline as the rail colliders. Keep the navigable path on top.
		var coast := PackedVector2Array()
		for p in Quay.outline():
			coast.append(_chart_point(p))
		var edge := coast.slice(0,Quay.COAST.size())
		edge.insert(0,coast[-1])
		for band in [[5.8,Color("#80c7c6")],[3.4,Color("#98d6ce")],[1.1,Color("#bce2cf")]]:
			var width: float = band[0]*sc
			for i in range(1,edge.size()):
				draw_line(edge[i-1],edge[i],band[1],2.*width,true)
				draw_circle(edge[i-1],width,band[1],true,-1,true)
		for j in range(1,ceili(water.size.y/19.)):
			for i in range(ceili(size.x/44.)):
				var start := Vector2(i*44+fmod(31*j,43),horizon+j*19+sin(17*i+j)*4)
				draw_line(start,start+Vector2(7+4*sin(i+j),0),Color(1.,1.,.96,.36),1.2,true)
		draw_colored_polygon(coast,Color("#ebce9f"))
		draw_polyline(edge,Color("#96734c"),2.7,true)
		draw_polyline(edge,Color("#fff0d1"),1.2,true)
		# Boardwalk timbers on the western T-head and at the old landing.
		for run in [Rect2(-37,53,4,11),Rect2(-39,64,10,4),Rect2(18,40,16,4)]:
			var planks := Rect2(_chart_point(run.position),run.size*sc)
			draw_rect(planks,Color("#c29366"))
			for i in range(1,ceili(run.size.y*1.5)):
				var a := planks.position+Vector2(0,i*sc/1.5)
				draw_line(a,a+Vector2(planks.size.x,0),Color("#efc08c"),1.,true)
		for pt in [Vector2(-29,57),Vector2(-14,56),Vector2(-41,60),Vector2(24,48),Vector2(-22,51)]:
			var c := _chart_point(pt)
			var mast: bool = pt in [Vector2(-29,57),Vector2(-14,56),Vector2(-41,60)]
			draw_colored_polygon(PackedVector2Array([c+Vector2(-7,0),c+Vector2(8,0),c+Vector2(4,3),c+Vector2(-4,3)]),Color("#216176"))
			if mast:
				draw_colored_polygon(PackedVector2Array([c+Vector2(-5,-1),c+Vector2(1,-1),c+Vector2(1,-10)]),Color("#fff5dc"))
				draw_colored_polygon(PackedVector2Array([c+Vector2(2,-8),c+Vector2(2,-1),c+Vector2(6,-1)]),Color("#c65640"))
		for line in Quay.PATHS:
			var path := PackedVector2Array()
			for p in line:
				path.append(_chart_point(p))
			draw_polyline(path,Color("#bd9367"),1.5*sc,true)
			draw_polyline(path,Color("#fff2d7"),1.23*sc,true)
		for p in Quay.PALMS:
			draw_circle(_chart_point(p),sc*.86,Color("#3f7250"),true,-1,true)
			draw_circle(_chart_point(p)-Vector2.ONE,sc*.57,Color("#9bba61"),true,-1,true)
		for p in [Quay.FONT,Quay.STAND]:
			var c := _chart_point(p)
			draw_circle(c,sc*3.42,Color("#fcf1cf"),true,-1,true)
			draw_circle(c,sc*2.88,Color("#236965"),true,-1,true)
			draw_circle(c,sc*2.32,Color("#72c6ce") if p==Quay.FONT else Color("#47a293"),true,-1,true)
			for i in 8:
				draw_line(c,c+Vector2.from_angle(i*PI/4)*2.35*sc,Color("#fff2cc"),1.,true)
		if hud.font_bold:
			var at := _chart_point(Vector2(3,64))
			draw_string(hud.font_bold,at-Vector2(73,0),"M A R G I N   B A Y",HORIZONTAL_ALIGNMENT_CENTER,146,13,Color("#22596b"))
			if harbor:
				for gate in [Quay.WEST,Quay.EAST]:
					var label := "ĐƯỜNG CÂY" if gate.x < 0 else "CHỢ ĐÊM"
					draw_string(hud.font_bold,_chart_point(gate)-Vector2(115,20),label,HORIZONTAL_ALIGNMENT_RIGHT,99,11,MAP_INK)

	func _draw_neighborhoods() -> void:
		var blocks := [
			[Rect2(-35.0, -27.0, 31.0, 23.0), "PHỐ TRỌ", Color("#ecc1a0"), Color("#9f5942"), false, false],
			[Rect2(4.0, -27.0, 31.0, 23.0), "DÃY CỬA HIỆU", Color("#b8d8c6"), Color("#35765c"), true, false],
			[Rect2(-35.0, 4.0, 31.0, 23.0), "", Color("#e7bece"), Color("#8e4a66"), false, true],
			[Rect2(4.0, 4.0, 31.0, 23.0), "SÂN VIỆC", Color("#e9d29a"), Color("#856232"), true, false],
		]
		var scale := _get_scale()
		for block: Array in blocks:
			var lot: Rect2 = block[0]
			var name: String = block[1]
			var ground: Color = block[2]
			var ink: Color = block[3]
			var bounds := Rect2(_world_to_map(lot.position.x, lot.position.y), lot.size * scale).grow(-3.0)
			var corner := minf(bounds.size.x*.16,19.)
			var outline := PackedVector2Array([
				bounds.position + Vector2(corner, 0.0), Vector2(bounds.end.x - corner, bounds.position.y),
				Vector2(bounds.end.x, bounds.position.y + corner), bounds.end - Vector2(0.0, corner),
				bounds.end - Vector2(corner, 0.0), Vector2(bounds.position.x + corner, bounds.end.y),
				Vector2(bounds.position.x, bounds.end.y - corner), bounds.position + Vector2(0.0, corner),
			])
			draw_colored_polygon(outline, ground)
			outline.append(outline[0])
			draw_polyline(outline, ink.lerp(ground, 0.48), 1.2, true)
			if hud.font_bold != null and name != "" and not harbor:
				var label_width := hud.font_bold.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
				var x := bounds.end.x - label_width - 11.0 if block[4] else bounds.position.x + 11.0
				var y := bounds.end.y - 9.0 if block[5] else bounds.position.y + 18.0
				draw_string(hud.font_bold, Vector2(x, y), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)

	func _draw_streets() -> void:
		var scale := _get_scale()
		var road_ns := Rect2(_world_to_map(-4.0, -28.0), Vector2(8.0 * scale, 56.0 * scale))
		var road_ew := Rect2(_world_to_map(-36.0, -4.0), Vector2(72.0 * scale, 8.0 * scale))
		for road in [road_ns, road_ew]:
			draw_rect(road.grow(2.0), Color("#c8b696"))
		for road in [road_ns, road_ew]:
			draw_rect(road, Color("#576575"))
		var lane := Color("#f2c882")
		for sign in [-1.0, 1.0]:
			for distance in [8.0, 14.0, 20.0, 26.0, 32.0]:
				if distance < 28.0:
					draw_line(_world_to_map(0.0, (distance - 1.3) * sign), _world_to_map(0.0, (distance + 1.3) * sign), lane, 1.8, true)
				draw_line(_world_to_map((distance - 1.3) * sign, 0.0), _world_to_map((distance + 1.3) * sign, 0.0), lane, 1.8, true)
			for stripe in range(-2, 3):
				var offset := float(stripe) * 1.13
				draw_rect(Rect2(_world_to_map(sign * 5.4 - 0.55, offset - 0.15), Vector2(1.1, 0.3) * scale), MAP_PAPER)
				draw_rect(Rect2(_world_to_map(offset - 0.15, sign * 5.4 - 0.55), Vector2(0.3, 1.1) * scale), MAP_PAPER)

	func _draw_tree_walk() -> void:
		var scale := _get_scale()
		var court := _world_to_map(-24.0, -20.0)
		draw_circle(court, 3.8 * scale, MAP_PAPER, true, -1.0, true)
		draw_arc(court, 3.8 * scale, 0.0, TAU, 36, Color("#b67454"), 1.2, true)
		draw_circle(court, 2.9 * scale, Color("#e3ae86"), false, 1.4, true)
		var walk_parts := [
			[Vector2(-26.2, -17.4), Vector2(-30.7, -12.9), Vector2(-32.0, -7.3), Vector2(-31.9, -4.72)],
			[Vector2(-31.9, 4.72), Vector2(-32.1, 14.8), Vector2(-30.4, 21.5), Vector2(-24.4, 23.3), Vector2(-6.7, 22.5), Vector2(-4.72, 22.5)],
			[Vector2(4.72, 22.5), Vector2(10.6, 22.5), Vector2(18.5, 21.9), Vector2(21.9, 21.55)],
			[Vector2(25, 25.5), Quay.EAST],
			[Vector2(-25,22.9), Quay.WEST],
		]
		for part: Array in walk_parts:
			var points := PackedVector2Array()
			for point: Vector2 in part:
				points.append(_world_to_map(point.x, point.y))
			draw_polyline(points, Color("#a88160"), 1.52 * scale, true)
			draw_polyline(points, Color("#fff2d7"), 1.28 * scale, true)
		for tree: Vector2 in [Vector2(-28.2, 23.8), Vector2(-22.2, 24.8), Vector2(-15.8, 24.7), Vector2(-8.3, 24.25), Vector2(8.15, 24.1), Vector2(16.8, 24.1)]:
			var pos := _world_to_map(tree.x, tree.y)
			draw_circle(pos, scale * 0.57, Color("#507954"), true, -1.0, true)
			draw_circle(pos + Vector2(-1.0, -1.0), scale * 0.31, Color("#91b678"), true, -1.0, true)
		var plaza := _world_to_map(DistrictAWorld.CLOCK_PLAZA.x, DistrictAWorld.CLOCK_PLAZA.z)
		draw_circle(plaza, 5.12 * scale, MAP_PAPER, true, -1.0, true)
		draw_arc(plaza, 4.8 * scale, 0.0, TAU, 48, Color("#306863"), 1.4, true)
		for arc in DistrictAWorld.CLOCK_BEDS:
			draw_arc(plaza, (arc.w - 0.46) * scale, deg_to_rad(arc.x), deg_to_rad(arc.y), 12,
					Color("#507954"), 0.9 * scale, true)

	func _draw_building(building: Dictionary) -> void:
		var pos: Vector2 = building.get("pos", Vector2.ZERO)
		var footprint: Vector2 = building.get("size", Vector2(8.0, 6.0))
		var label := str(building.get("label", ""))
		var is_home := label.to_upper().contains("TRỌ") or label.to_upper().contains("APT")
		var accent: Color = MAP_HOME if is_home else building.get("color", MAP_ROUTE)
		var corner := pos - footprint * 0.5
		var bounds := Rect2(_world_to_map(corner.x, corner.y), footprint * _get_scale())
		draw_rect(Rect2(bounds.position + Vector2(2.0, 4.0), bounds.size), Color(0.20, 0.20, 0.22, 0.23))
		draw_rect(bounds, accent.lerp(MAP_PAPER, 0.23 if is_home else 0.39))
		draw_rect(Rect2(bounds.position, Vector2(bounds.size.x, 5.0)), accent.lightened(0.30))
		draw_rect(bounds, accent.darkened(0.23), false, 1.6)
		if pos == Vector2(0,35):
			for i in range(1,7):
				var rib := bounds.position+Vector2(0, i*bounds.size.y/7.)
				draw_line(rib,rib+Vector2(bounds.size.x,0),Color("#398780"),1.2,true)
			draw_rect(Rect2(bounds.position+Vector2(.40*bounds.size.x,1.),Vector2(.20*bounds.size.x,bounds.size.y-2.)),Color("#246b68"))
			for i in 3:
				var w := bounds.size.x/3.
				for j in 9:
					var tint: Color = [Color("#cb5446"),Color("#328969"),Color("#4086bc")][i]
					draw_rect(Rect2(bounds.position+Vector2(i*w+j*w/9.,bounds.size.y-4.),Vector2(w/9.,6.)),tint if j%2==0 else MAP_PAPER)
		if label != "" and hud.font_bold != null and bounds.get_center().y>10.:
			var width := hud.font_bold.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			var plate := Rect2(bounds.get_center() - Vector2(width * 0.5 + 5.0, 8.0), Vector2(width + 10.0, 17.0))
			if pos.x < 0 and pos.y > 0:
				plate.position.x += -10 if pos.x < -20 else 10
			draw_rect(plate, MAP_PAPER)
			draw_string(hud.font_bold, plate.position + Vector2(5.0, 12.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MAP_INK)

	func _draw_orientation() -> void:
		var compass := Vector2(24.0, 25.0)
		draw_circle(compass, 16.0, MAP_PAPER, true, -1.0, true)
		draw_arc(compass, 16.0, 0.0, TAU, 28, MAP_INK, 1.3, true)
		draw_colored_polygon(PackedVector2Array([compass + Vector2(0, -10), compass + Vector2(5, 1), compass + Vector2(-5, 1)]), MAP_HOME)
		if hud.font_bold != null:
			draw_string(hud.font_bold, compass + Vector2(-4.0, 10.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MAP_INK)
			var start := Vector2(18.0, size.y - 12.0)
			var end := start + Vector2(10.0 * _get_scale(), 0.0)
			draw_line(start, end, MAP_INK, 1.2, true)
			for tick in [start, end]:
				draw_line(tick - Vector2(0.0, 3.0), tick + Vector2(0.0, 3.0), MAP_INK, 1.2, true)
			draw_string(hud.font_bold, end + Vector2(6.0, 4.0), "10 m", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MAP_INK)

	func _draw_exit_badge(pos: Vector2, txt: String, accent: Color) -> void:
		if hud == null or hud.font_bold == null:
			return
		var sz: Vector2 = hud.font_bold.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
		var r := Rect2(pos - Vector2(sz.x * 0.5 + 7.0, 9.0), Vector2(sz.x + 14.0, 18.0))
		draw_rect(r, accent)
		draw_rect(r, MAP_PAPER, false, 1.0)
		draw_string(hud.font_bold, r.position + Vector2(7, 12), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, MAP_PAPER)
