class_name SoundManager
extends Node

const AUDIO_DIR := "res://game/assets/audio/"

const SFX_FILES := {
	"step_concrete_1": "step_concrete_1.wav",
	"step_concrete_2": "step_concrete_2.wav",
	"step_wood_1": "step_wood_1.wav",
	"step_wood_2": "step_wood_2.wav",
	"jump": "jump.wav",
	"land": "land.wav",
	"ui_click": "ui_click.wav",
	"ui_open": "ui_open.wav",
	"sms_notify": "sms_notify.wav",
	"cash_register": "cash_register.wav",
	"scan_beep": "scan_beep.wav",
	"broom_sweep": "broom_sweep.wav",
	"wc_flush": "wc_flush.wav",
	"eat_crunch": "eat_crunch.wav",
	"drink_gulp": "drink_gulp.wav",
	"box_drop": "box_drop.wav",
	"box_unbox": "box_unbox.wav",
	"door_chime": "door_chime.wav",
	"blip_mina": "blip_mina.wav",
	"blip_npc1": "blip_npc1.wav",
	"blip_npc2": "blip_npc2.wav",
}

const LOOP_FILES := {
	"water_pour_loop": "water_pour_loop.wav",
	"pee_stream_loop": "pee_stream_loop.wav",
	"moto_engine_loop": "moto_engine_loop.wav",
	"city_ambient_loop": "city_ambient_loop.wav",
	"rain_loop": "rain_loop.wav",
}

const MUSIC_TRACKS := [
	{"id": "slay_the_bells", "file": "slay_the_bells.ogg", "title": "Slay the Bells", "artist": "VibeMusic"},
	{"id": "steady_flame", "file": "steady_flame.ogg", "title": "Steady Flame", "artist": "VibeMusic"},
	{"id": "music_night_drive", "title": "Neon Night Drive", "artist": "Synth City"},
]

const SFX_POOL_SIZE := 12
const BLIP_POOL_SIZE := 3
const BLIP_MIN_INTERVAL_MS := 42
const MUSIC_HEADROOM_DB := -4.0

static var _instance: SoundManager = null

var _initialized: bool = false
var _sfx_streams: Dictionary = {}
var _loop_streams: Dictionary = {}
var _music_streams: Dictionary = {}

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_idx: int = 0

var _blip_pool: Array[AudioStreamPlayer] = []
var _blip_pool_idx: int = 0
var _blip_cooldown_until_ms: int = 0

var _rain_player: AudioStreamPlayer
var _ambient_player: AudioStreamPlayer
var _water_player: AudioStreamPlayer
var _pee_player: AudioStreamPlayer
var _moto_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer

var _rain_target_active: bool = false
var _rain_target_db: float = -11.0
var _ambient_target_active: bool = false
var _water_target_active: bool = false
var _pee_target_active: bool = false
var _moto_target_active: bool = false
var _moto_target_pitch: float = 0.86
var _muted: bool = false

var _current_track_idx: int = 0
var _music_volume_linear: float = 0.72
var _music_started: bool = false
var _music_pending_play: bool = false


static func get_or_create(tree_root: Node) -> SoundManager:
	if is_instance_valid(_instance):
		return _instance

	var parent: Node = tree_root
	if tree_root != null and tree_root.get_tree() != null and tree_root.get_tree().root != null:
		parent = tree_root.get_tree().root
		var existing := parent.get_node_or_null("SoundManager")
		if existing is SoundManager:
			_instance = existing
			return _instance

	var sm := SoundManager.new()
	sm.name = "SoundManager"
	_instance = sm

	if parent != null:
		if parent.is_node_ready():
			parent.add_child(sm)
		else:
			parent.add_child.call_deferred(sm)

	return sm


func _ready() -> void:
	if _instance == null:
		_instance = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_initialized()
	if _music_pending_play:
		_music_pending_play = false
		play_music(_current_track_idx)


func _process(delta: float) -> void:
	if not _initialized:
		_ensure_initialized()

	_update_loop_fade(_rain_player, _rain_target_active, _rain_target_db, delta, 2.5)
	_update_loop_fade(_ambient_player, _ambient_target_active, -13.0, delta, 2.4)
	_update_loop_fade(_water_player, _water_target_active, -10.0, delta, 8.0)
	_update_loop_fade(_pee_player, _pee_target_active, -10.5, delta, 10.0)
	_update_loop_fade(_moto_player, _moto_target_active, -14.5, delta, 6.0)

	if _moto_player != null and _moto_player.playing:
		_moto_player.pitch_scale = lerpf(
			_moto_player.pitch_scale,
			_moto_target_pitch,
			clampf(delta * 8.0, 0.0, 1.0)
		)


func play_sfx(sfx_name: String, volume_db := -4.0, pitch := 1.0) -> void:
	_ensure_initialized()
	if not is_inside_tree():
		return
	var resolved_key := _resolve_sfx_key(sfx_name)
	var stream: AudioStream = _sfx_streams.get(resolved_key, null)
	if stream == null or _sfx_pool.is_empty():
		return
	var player := _sfx_pool[_sfx_pool_idx]
	_sfx_pool_idx = (_sfx_pool_idx + 1) % _sfx_pool.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = maxf(0.25, pitch)
	player.play()


func play_npc_blip(char_key: String) -> void:
	_ensure_initialized()
	if not is_inside_tree() or _blip_pool.is_empty():
		return

	var now_ms := Time.get_ticks_msec()
	if now_ms < _blip_cooldown_until_ms:
		return
	_blip_cooldown_until_ms = now_ms + BLIP_MIN_INTERVAL_MS

	var blip_key := _resolve_blip_key(char_key)
	var stream: AudioStream = _sfx_streams.get(blip_key, null)
	if stream == null:
		return

	var player := _blip_pool[_blip_pool_idx]
	_blip_pool_idx = (_blip_pool_idx + 1) % _blip_pool.size()
	player.stream = stream
	player.volume_db = -6.5
	player.pitch_scale = randf_range(0.94, 1.08)
	player.play()


func play_voice(voice_key: String, _world_pos := Vector3.ZERO) -> void:
	# Clean fallback: redirects any legacy voice calls to warm indie dialogue blips (no robotic TTS).
	play_npc_blip(voice_key)


func set_weather_rain(raining: bool, volume_db := -11.0) -> void:
	_ensure_initialized()
	_rain_target_active = raining
	_rain_target_db = volume_db
	if raining and is_inside_tree() and _rain_player != null and not _rain_player.playing and _rain_player.stream != null:
		_rain_player.volume_db = -42.0
		_rain_player.play()


func set_city_ambient(enabled: bool) -> void:
	_ensure_initialized()
	_ambient_target_active = enabled
	if enabled and is_inside_tree() and _ambient_player != null and not _ambient_player.playing and _ambient_player.stream != null:
		_ambient_player.volume_db = -45.0
		_ambient_player.play()


func set_water_pour(active: bool) -> void:
	_ensure_initialized()
	_water_target_active = active
	if active and is_inside_tree() and _water_player != null and not _water_player.playing and _water_player.stream != null:
		_water_player.volume_db = -38.0
		_water_player.play()


func set_pee_stream(active: bool) -> void:
	_ensure_initialized()
	_pee_target_active = active
	if active and is_inside_tree() and _pee_player != null and not _pee_player.playing and _pee_player.stream != null:
		_pee_player.volume_db = -38.0
		_pee_player.play()


func set_motorbike_audio(active: bool, speed_norm: float) -> void:
	_ensure_initialized()
	_moto_target_active = active
	var clamped := clampf(speed_norm, 0.0, 1.0)
	_moto_target_pitch = lerpf(0.86, 1.52, clamped)
	if active and is_inside_tree() and _moto_player != null and not _moto_player.playing and _moto_player.stream != null:
		_moto_player.volume_db = -36.0
		_moto_player.pitch_scale = _moto_target_pitch
		_moto_player.play()


func play_music(track_idx: int) -> void:
	_ensure_initialized()
	if MUSIC_TRACKS.is_empty():
		return
	_current_track_idx = posmod(track_idx, MUSIC_TRACKS.size())
	var track_id := String(MUSIC_TRACKS[_current_track_idx]["id"])
	var stream: AudioStream = _music_streams.get(track_id, null)
	if stream == null or _music_player == null:
		return

	_music_started = true
	if not is_inside_tree():
		_music_pending_play = true
		return

	_music_player.stream = stream
	_music_player.stream_paused = false
	_apply_music_volume()
	_music_player.play()


func toggle_music_pause() -> void:
	_ensure_initialized()
	if _music_player == null:
		return
	if not _music_started or not _music_player.playing:
		play_music(_current_track_idx)
		return
	_music_player.stream_paused = not _music_player.stream_paused


func next_music() -> void:
	if MUSIC_TRACKS.is_empty():
		return
	play_music(_current_track_idx + 1)


func prev_music() -> void:
	if MUSIC_TRACKS.is_empty():
		return
	play_music(_current_track_idx - 1)


func stop_music() -> void:
	_music_pending_play = false
	_music_started = false
	if _music_player != null:
		_music_player.stream_paused = false
		_music_player.stop()


func set_music_volume(linear_0_to_1: float) -> void:
	_music_volume_linear = clampf(linear_0_to_1, 0.0, 1.0)
	_apply_music_volume()


func get_music_volume() -> float:
	return _music_volume_linear


func is_music_playing() -> bool:
	return _music_player != null and _music_player.playing and not _music_player.stream_paused


func get_current_track_index() -> int:
	return _current_track_idx


func get_current_track_info() -> Dictionary:
	if MUSIC_TRACKS.is_empty():
		return {}
	var idx := posmod(_current_track_idx, MUSIC_TRACKS.size())
	return MUSIC_TRACKS[idx].duplicate()


func set_muted(muted: bool) -> void:
	_muted = muted
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, muted)


func is_muted() -> bool:
	return _muted


func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_preload_all_streams()
	_setup_players()


func _preload_all_streams() -> void:
	for key in SFX_FILES:
		var path := AUDIO_DIR + String(SFX_FILES[key])
		if ResourceLoader.exists(path):
			_sfx_streams[key] = load(path)
	for key in LOOP_FILES:
		var path := AUDIO_DIR + String(LOOP_FILES[key])
		if ResourceLoader.exists(path):
			var stream := load(path)
			_configure_wav_loop(stream)
			_loop_streams[key] = stream
	for entry in MUSIC_TRACKS:
		var track_id := String(entry["id"])
		var path := AUDIO_DIR + str(entry.get("file", track_id + ".wav"))
		if ResourceLoader.exists(path):
			var stream := load(path)
			_configure_wav_loop(stream)
			if stream is AudioStreamOggVorbis:
				stream.loop = true
			_music_streams[track_id] = stream


func _configure_wav_loop(stream: Resource) -> void:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		if wav.mix_rate > 0:
			wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))


func _setup_players() -> void:
	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		add_child(p)
		_sfx_pool.append(p)

	for i in range(BLIP_POOL_SIZE):
		var bp := AudioStreamPlayer.new()
		bp.name = "BlipPlayer_%d" % i
		add_child(bp)
		_blip_pool.append(bp)

	_rain_player = _create_loop_player("RainLoopPlayer", "rain_loop")
	_ambient_player = _create_loop_player("CityAmbientPlayer", "city_ambient_loop")
	_water_player = _create_loop_player("WaterPourPlayer", "water_pour_loop")
	_pee_player = _create_loop_player("PeeStreamPlayer", "pee_stream_loop")
	_moto_player = _create_loop_player("MotoEnginePlayer", "moto_engine_loop")

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	add_child(_music_player)
	_apply_music_volume()


func _create_loop_player(node_name: String, loop_key: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = node_name
	p.stream = _loop_streams.get(loop_key, null)
	p.volume_db = -45.0
	add_child(p)
	return p


func _apply_music_volume() -> void:
	if _music_player == null:
		return
	if _music_volume_linear <= 0.001:
		_music_player.volume_db = -80.0
	else:
		_music_player.volume_db = linear_to_db(_music_volume_linear) + MUSIC_HEADROOM_DB


func _update_loop_fade(player: AudioStreamPlayer, active: bool, target_db: float, delta: float, speed: float) -> void:
	if player == null or player.stream == null:
		return
	if active and not player.playing and is_inside_tree():
		player.volume_db = -44.0
		player.play()
	var goal_db := target_db if active else -48.0
	player.volume_db = lerpf(player.volume_db, goal_db, clampf(delta * speed, 0.0, 1.0))
	if not active and player.playing and player.volume_db <= -44.0:
		player.stop()


func _resolve_sfx_key(sfx_name: String) -> String:
	if sfx_name == "step_concrete":
		return "step_concrete_1" if randi() % 2 == 0 else "step_concrete_2"
	if sfx_name == "step_wood":
		return "step_wood_1" if randi() % 2 == 0 else "step_wood_2"
	return sfx_name


func _resolve_blip_key(char_key: String) -> String:
	var k := char_key.to_lower()
	if k == "blip_mina" or k == "blip_npc1" or k == "blip_npc2":
		return k
	if k.contains("mina"):
		return "blip_mina"
	if k.contains("npc2") or k.contains("chef") or k.contains("pho") or k.contains("diner") or k.contains("ian") or k.contains("ledger"):
		return "blip_npc2"
	if k.contains("npc1") or k.contains("coffee") or k.contains("barista") or k.contains("tech") or k.contains("clerk") or k.contains("hype"):
		return "blip_npc1"
	return "blip_npc1"
