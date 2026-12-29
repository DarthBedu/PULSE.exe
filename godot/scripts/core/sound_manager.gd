extends Node

## Global Sound Effects & Chiptune Manager for PULSE
var sfx_enabled: bool = true
var bgm_enabled: bool = true

func is_bgm_enabled() -> bool:
	if not bgm_enabled:
		return false
	if "bgm_enabled" in Global:
		return bool(Global.get("bgm_enabled"))
	return true

func get_bgm_volume() -> float:
	if "bgm_volume" in Global:
		return clampf(float(Global.get("bgm_volume")), 0.0, 1.0)
	return 0.85

func get_sfx_volume() -> float:
	if "sfx_volume" in Global:
		return clampf(float(Global.get("sfx_volume")), 0.0, 1.0)
	return 1.0

func apply_audio_settings() -> void:
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, 0.0)
	if _sfx_bus >= 0:
		var eff_sfx: float = get_sfx_volume() * BattleTuning.get_f("sfx_volume")
		var sfx_db: float = -80.0 if (not sfx_enabled or eff_sfx <= 0.001) else (linear_to_db(maxf(0.0001, eff_sfx)) + _duck_cur_db)
		AudioServer.set_bus_volume_db(_sfx_bus, sfx_db)
	if _bgm_bus >= 0:
		var bv: float = get_bgm_volume()
		var bgm_db: float = -80.0 if (not is_bgm_enabled() or bv <= 0.001) else (linear_to_db(maxf(0.0001, bv)) + _duck_cur_db + _bgm_cue_duck_db)
		AudioServer.set_bus_volume_db(_bgm_bus, bgm_db)

func set_bgm_enabled(val: bool) -> void:
	bgm_enabled = val
	if "bgm_enabled" in Global:
		Global.set("bgm_enabled", val)
	if not val:
		stop_battle_bgm(0.15)
		stop_intro_bgm(0.15)
		stop_net_bgm(0.15)
	else:
		if BattleManager.is_in_battle():
			start_battle_bgm()
		elif _net_bgm_district != "":
			start_net_bgm(_net_bgm_district)
		else:
			start_hub_bgm()
	apply_audio_settings()

func set_sfx_enabled(val: bool) -> void:
	sfx_enabled = val
	apply_audio_settings()

const STREAMS = {
	"shoot": preload("res://assets/audio/sfx_shoot.wav"),
	"charge_shot": preload("res://assets/audio/sfx_charge_shot.wav"),
	"sword": preload("res://assets/audio/sfx_sword.wav"),
	"hit": preload("res://assets/audio/sfx_hit.wav"),
	"explode": preload("res://assets/audio/sfx_explode.wav"),
	"chirp": preload("res://assets/audio/sfx_chirp.wav"),
	"confirm": preload("res://assets/audio/sfx_confirm.wav"),
	"victory": preload("res://assets/audio/sfx_victory.wav"),
	"impact_heavy": preload("res://assets/audio/sfx_impact_heavy.wav"),
	"impact_light": preload("res://assets/audio/sfx_impact_light.wav")
}

var _players: Array[AudioStreamPlayer] = []
var _voice_players: Array[AudioStreamPlayer] = []

## Stops any voice chirp that is still playing (dialogue skip, line change).
func stop_voice() -> void:
	for vp in _voice_players:
		if is_instance_valid(vp):
			vp.stop()
	_voice_players.clear()
const POOL_SIZE: int = 8
var _current_player: int = 0

var _sfx_bus: int = -1
var _bgm_bus: int = -1
var _bgm_lpf: AudioEffectLowPassFilter = null
var _bgm_players: Dictionary = {}
var _bgm_active: bool = false
var _bgm_master_db: float = -6.5
var _bgm_fade_alpha: float = 0.0
var _bgm_fade_target: float = 0.0
var _bgm_fade_speed: float = 2.0
var _bgm_hype_target: float = 0.0
var _bgm_hype_cur: float = 0.0
var _bgm_break_cur: float = 0.0
var _bgm_break_timer: float = 0.0
var _bgm_hype_boost_timer: float = 0.0
var _bgm_cue_duck_db: float = 0.0
var _bgm_cue_duck_target: float = 0.0
var _bgm_cue_duck_until_ms: int = 0
var _bgm_filter_hz_cur: float = 20000.0
var _bgm_filter_cue_hz: float = 20000.0
var _bgm_filter_cue_until_ms: int = 0
var _bgm_muffled: bool = false
var _bgm_urgent: bool = false
var _bgm_pitch_cur: float = 1.0
var _intro_bgm_player: AudioStreamPlayer = null
var _intro_bgm_active: bool = false
var _intro_bgm_fade: float = 0.0
var _intro_bgm_target: float = 0.0
var _intro_bgm_speed: float = 1.5
var _intro_bgm_master_db: float = -10.5
var _net_bgm_player: AudioStreamPlayer = null
var _net_bgm_active: bool = false
var _net_bgm_district: String = ""
var _net_bgm_fade: float = 0.0
var _net_bgm_target: float = 0.0
var _net_bgm_speed: float = 1.6
var _net_bgm_master_db: float = -11.5
var _net_bgm_cache: Dictionary = {}
var _duck_until_ms: int = 0
var _duck_cur_db: float = 0.0
var _last_tick_us: int = 0
var _last_step_ms: int = -1000

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Own "SFX" bus so the announcer (on Master) can stay loud while effects drop.
	_sfx_bus = AudioServer.get_bus_index("SFX")
	if _sfx_bus < 0:
		AudioServer.add_bus()
		_sfx_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_sfx_bus, "SFX")
		AudioServer.set_bus_send(_sfx_bus, "Master")
	# Own "BGM" bus with real-time LowPassFilter for reactive combat music.
	_bgm_bus = AudioServer.get_bus_index("BGM")
	if _bgm_bus < 0:
		AudioServer.add_bus()
		_bgm_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bgm_bus, "BGM")
		AudioServer.set_bus_send(_bgm_bus, "Master")
	_bgm_lpf = AudioEffectLowPassFilter.new()
	_bgm_lpf.cutoff_hz = 20000.0
	_bgm_lpf.resonance = 0.55
	AudioServer.add_bus_effect(_bgm_bus, _bgm_lpf)
	for stem in ["base", "hype", "break"]:
		var bp = AudioStreamPlayer.new()
		bp.name = "BgmStem_%s" % stem
		bp.bus = "BGM"
		bp.volume_db = -80.0
		add_child(bp)
		_bgm_players[stem] = bp
	_intro_bgm_player = AudioStreamPlayer.new()
	_intro_bgm_player.name = "IntroBgmPlayer"
	_intro_bgm_player.bus = "BGM"
	_intro_bgm_player.volume_db = -80.0
	add_child(_intro_bgm_player)
	_net_bgm_player = AudioStreamPlayer.new()
	_net_bgm_player.name = "NetBgmPlayer"
	_net_bgm_player.bus = "BGM"
	_net_bgm_player.volume_db = -80.0
	add_child(_net_bgm_player)
	_last_tick_us = Time.get_ticks_usec()
	for i in range(POOL_SIZE):
		var p = AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		p.bus = "SFX"
		add_child(p)
		_players.append(p)

## Drop all sound effects for a moment (used while the announcer talks).
func duck(hold_sec: float = 1.0) -> void:
	_duck_until_ms = maxi(_duck_until_ms, Time.get_ticks_msec() + int(hold_sec * 1000.0))

## Runs on real time, so slow-mo does not stretch the fade.
func _process(_delta: float) -> void:
	if _sfx_bus < 0:
		return
	var now_us: int = Time.get_ticks_usec()
	var dt: float = float(now_us - _last_tick_us) / 1000000.0
	_last_tick_us = now_us
	var target: float = BattleTuning.get_f("duck_db") if Time.get_ticks_msec() < _duck_until_ms else 0.0
	# Fast drop, slower recovery.
	var speed: float = 200.0 if target < _duck_cur_db else 90.0   # quick drop, quick recovery
	_duck_cur_db = move_toward(_duck_cur_db, target, speed * dt)
	apply_audio_settings()
	_update_battle_bgm(dt)
	_update_intro_bgm(dt)
	_update_net_bgm(dt)

func _load_bgm_stem(stem: String) -> AudioStreamWAV:
	var path := "res://assets/audio/bgm_battle_%s.wav" % stem
	var wav: AudioStreamWAV = null
	if ResourceLoader.exists(path):
		wav = load(path) as AudioStreamWAV
	if wav == null:
		var abs_p := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_p):
			wav = AudioStreamWAV.load_from_file(abs_p)
	if wav != null:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
	return wav

## Start synchronized 3-stem reactive battle music (138 BPM, E minor).
func start_battle_bgm() -> void:
	stop_intro_bgm(0.25)
	stop_net_bgm(0.25)
	if not is_bgm_enabled():
		return
	for stem in ["base", "hype", "break"]:
		var p: AudioStreamPlayer = _bgm_players.get(stem, null)
		if p == null:
			continue
		if p.stream == null:
			p.stream = _load_bgm_stem(stem)
		if p.stream != null:
			p.pitch_scale = 1.0
			p.volume_db = -80.0
			p.play(0.0)
	_bgm_active = true
	_bgm_fade_alpha = 0.0
	_bgm_fade_target = 1.0
	_bgm_fade_speed = 1.8
	_bgm_hype_cur = 0.0
	_bgm_hype_target = 0.0
	_bgm_break_cur = 0.0
	_bgm_break_timer = 0.0
	_bgm_hype_boost_timer = 0.0
	_bgm_muffled = false
	_bgm_urgent = false
	_bgm_pitch_cur = 1.0
	_bgm_filter_hz_cur = 20000.0
	_bgm_filter_cue_hz = 20000.0
	_bgm_cue_duck_db = 0.0

## Smoothly fade out and stop the battle music.
func stop_battle_bgm(fade_sec: float = 0.65) -> void:
	_bgm_fade_target = 0.0
	_bgm_fade_speed = 1.0 / maxf(0.05, fade_sec)

## Continuous combat state update from BattleHUD (Prompt ready, Charge, Low HP, Pause/Lock).
func set_bgm_state(hype_level: float, urgent: bool, muffled: bool) -> void:
	_bgm_hype_target = clampf(hype_level, 0.0, 1.0)
	_bgm_urgent = urgent
	_bgm_muffled = muffled

## Sculpt the live music mix in response to a sound cue (sidechain duck, stem surge, filter focus).
func react_bgm_cue(duck_db: float = -3.0, hold_sec: float = 0.16, hype_sec: float = 0.0, break_sec: float = 0.0, filter_hz: float = 20000.0, filter_sec: float = 0.0) -> void:
	if not _bgm_active:
		return
	var now_ms: int = Time.get_ticks_msec()
	if duck_db < 0.0:
		_bgm_cue_duck_target = minf(_bgm_cue_duck_target, duck_db)
		_bgm_cue_duck_until_ms = maxi(_bgm_cue_duck_until_ms, now_ms + int(hold_sec * 1000.0))
	if hype_sec > 0.0:
		_bgm_hype_boost_timer = maxf(_bgm_hype_boost_timer, hype_sec)
	if break_sec > 0.0:
		_bgm_break_timer = maxf(_bgm_break_timer, break_sec)
	if filter_sec > 0.0 and filter_hz < 19000.0:
		_bgm_filter_cue_hz = minf(_bgm_filter_cue_hz, filter_hz)
		_bgm_filter_cue_until_ms = maxi(_bgm_filter_cue_until_ms, now_ms + int(filter_sec * 1000.0))
	elif filter_hz >= 19500.0 and break_sec > 0.0:
		# Dramatic filter burst open on Parry / Break!
		_bgm_filter_cue_until_ms = 0
		_bgm_filter_cue_hz = 20000.0

func _update_battle_bgm(dt: float) -> void:
	if not _bgm_active:
		return
	_bgm_fade_alpha = move_toward(_bgm_fade_alpha, _bgm_fade_target, _bgm_fade_speed * dt)
	if _bgm_fade_alpha <= 0.001 and _bgm_fade_target <= 0.0:
		_bgm_active = false
		for p in _bgm_players.values():
			if is_instance_valid(p):
				p.stop()
		return

	var now_ms: int = Time.get_ticks_msec()
	if now_ms >= _bgm_cue_duck_until_ms:
		_bgm_cue_duck_target = 0.0
	var duck_spd: float = 65.0 if _bgm_cue_duck_target < _bgm_cue_duck_db else 18.0
	_bgm_cue_duck_db = move_toward(_bgm_cue_duck_db, _bgm_cue_duck_target, duck_spd * dt)

	if _bgm_hype_boost_timer > 0.0:
		_bgm_hype_boost_timer = maxf(0.0, _bgm_hype_boost_timer - dt)
	if _bgm_break_timer > 0.0:
		_bgm_break_timer = maxf(0.0, _bgm_break_timer - dt)

	var want_hype: float = maxf(_bgm_hype_target, 1.0 if (_bgm_hype_boost_timer > 0.0 or _bgm_break_timer > 0.0) else 0.0)
	var want_break: float = 1.0 if _bgm_break_timer > 0.0 else 0.0
	_bgm_hype_cur = move_toward(_bgm_hype_cur, want_hype, (3.2 if want_hype > _bgm_hype_cur else 0.9) * dt)
	_bgm_break_cur = move_toward(_bgm_break_cur, want_break, (5.0 if want_break > _bgm_break_cur else 1.1) * dt)

	var want_pitch: float = 1.045 if (_bgm_urgent or _bgm_break_timer > 0.0) else (1.02 if _bgm_hype_cur >= 0.92 else 1.0)
	_bgm_pitch_cur = move_toward(_bgm_pitch_cur, want_pitch, 0.25 * dt)

	var want_hz: float = 20000.0
	if _bgm_muffled:
		want_hz = 1150.0
	elif now_ms < _bgm_filter_cue_until_ms:
		want_hz = _bgm_filter_cue_hz
	else:
		_bgm_filter_cue_hz = 20000.0
	var hz_spd: float = 38000.0 if want_hz > _bgm_filter_hz_cur else 45000.0
	_bgm_filter_hz_cur = move_toward(_bgm_filter_hz_cur, want_hz, hz_spd * dt)
	if _bgm_lpf:
		_bgm_lpf.cutoff_hz = clampf(_bgm_filter_hz_cur, 600.0, 20000.0)

	apply_audio_settings()

	var fade_db: float = linear_to_db(maxf(0.0001, _bgm_fade_alpha))
	var p_base: AudioStreamPlayer = _bgm_players.get("base", null)
	var p_hype: AudioStreamPlayer = _bgm_players.get("hype", null)
	var p_break: AudioStreamPlayer = _bgm_players.get("break", null)
	if p_base:
		p_base.pitch_scale = _bgm_pitch_cur
		p_base.volume_db = _bgm_master_db + fade_db
	if p_hype:
		p_hype.pitch_scale = _bgm_pitch_cur
		p_hype.volume_db = (-80.0 if _bgm_hype_cur <= 0.005 else (_bgm_master_db - 5.5 + linear_to_db(_bgm_hype_cur) + fade_db))
	if p_break:
		p_break.pitch_scale = _bgm_pitch_cur
		p_break.volume_db = (-80.0 if _bgm_break_cur <= 0.005 else (_bgm_master_db - 2.0 + linear_to_db(_bgm_break_cur) + fade_db))

func _ensure_ambient_stream() -> void:
	if _intro_bgm_player == null or _intro_bgm_player.stream != null:
		return
	var path := "res://assets/audio/bgm_intro_ambient.wav"
	var wav: AudioStreamWAV = null
	if ResourceLoader.exists(path):
		wav = load(path) as AudioStreamWAV
	if wav == null:
		var abs_p := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_p):
			wav = AudioStreamWAV.load_from_file(abs_p)
	if wav != null:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
		_intro_bgm_player.stream = wav

## Start soft cyber ambient pad for the first-boot introduction.
func start_intro_bgm() -> void:
	if not is_bgm_enabled() or _intro_bgm_player == null:
		return
	stop_battle_bgm(0.25)
	_ensure_ambient_stream()
	_intro_bgm_master_db = -10.5
	_intro_bgm_player.pitch_scale = 1.0
	if _bgm_lpf:
		_bgm_lpf.cutoff_hz = 20000.0
	if _intro_bgm_player.stream != null and not _intro_bgm_player.playing:
		_intro_bgm_player.volume_db = -80.0
		_intro_bgm_player.play(0.0)
	_intro_bgm_active = true
	_intro_bgm_target = 1.0
	_intro_bgm_speed = 1.0

## Start softer low-passed ambient pad for the PET Desk & Hub menus.
func start_hub_bgm() -> void:
	if not is_bgm_enabled() or _intro_bgm_player == null or _bgm_active:
		return
	_ensure_ambient_stream()
	_intro_bgm_master_db = -15.5
	_intro_bgm_player.pitch_scale = 0.96
	if _bgm_lpf and not _bgm_active:
		_bgm_lpf.cutoff_hz = 6500.0
	if _intro_bgm_player.stream != null and not _intro_bgm_player.playing:
		_intro_bgm_player.volume_db = -80.0
		_intro_bgm_player.play(0.0)
	_intro_bgm_active = true
	_intro_bgm_target = 1.0
	_intro_bgm_speed = 0.85

func stop_hub_bgm(fade_sec: float = 0.5) -> void:
	stop_intro_bgm(fade_sec)

## Smoothly fade out and stop the intro ambient music.
func stop_intro_bgm(fade_sec: float = 0.5) -> void:
	_intro_bgm_target = 0.0
	_intro_bgm_speed = 1.0 / maxf(0.05, fade_sec)

func _update_intro_bgm(dt: float) -> void:
	if not _intro_bgm_active or _intro_bgm_player == null:
		return
	_intro_bgm_fade = move_toward(_intro_bgm_fade, _intro_bgm_target, _intro_bgm_speed * dt)
	if _intro_bgm_fade <= 0.001 and _intro_bgm_target <= 0.0:
		_intro_bgm_active = false
		_intro_bgm_player.stop()
		return
	if not _bgm_active:
		apply_audio_settings()
	_intro_bgm_player.volume_db = _intro_bgm_master_db + linear_to_db(maxf(0.0001, _intro_bgm_fade))

func _load_net_bgm_stream(district: String) -> AudioStreamWAV:
	var key := "home"
	match district:
		"quarantine", "dmz":
			key = "quarantine"
		"old_net":
			key = "archive"
		"undernet", "undercroft":
			key = "undernet"
	if _net_bgm_cache.has(key):
		return _net_bgm_cache[key]
	var path := "res://assets/audio/bgm_net_%s.wav" % key
	var wav: AudioStreamWAV = null
	if ResourceLoader.exists(path):
		wav = load(path) as AudioStreamWAV
	if wav == null:
		var abs_p := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_p):
			wav = AudioStreamWAV.load_from_file(abs_p)
	if wav != null:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(round(wav.get_length() * float(wav.mix_rate)))
		_net_bgm_cache[key] = wav
	return wav

## Start dedicated looping overworld music for a Net district:
## "net_2_0", "undernet", "undercroft", "quarantine", "dmz", "old_net".
func start_net_bgm(district: String = "net_2_0") -> void:
	_net_bgm_district = district
	if not is_bgm_enabled() or _net_bgm_player == null or _bgm_active:
		return
	stop_intro_bgm(0.35)
	var target_pitch: float = 1.0
	var target_hz: float = 18000.0
	match district:
		"undernet":
			target_pitch = 1.0
			target_hz = 14000.0
		"undercroft":
			target_pitch = 0.90
			target_hz = 3200.0
		"dmz":
			target_pitch = 1.06
			target_hz = 19500.0
	if _bgm_lpf and not _bgm_active:
		_bgm_lpf.cutoff_hz = target_hz
	if _net_bgm_active and _net_bgm_district == district and _net_bgm_player.playing:
		_net_bgm_player.pitch_scale = target_pitch
		_net_bgm_target = 1.0
		return
	var stream := _load_net_bgm_stream(district)
	if stream == null:
		return
	_net_bgm_player.stream = stream
	_net_bgm_player.pitch_scale = target_pitch
	_net_bgm_player.volume_db = -80.0
	_net_bgm_player.play(0.0)
	_net_bgm_active = true
	_net_bgm_fade = 0.0
	_net_bgm_target = 1.0
	_net_bgm_speed = 1.4

func stop_net_bgm(fade_sec: float = 0.45) -> void:
	_net_bgm_target = 0.0
	_net_bgm_speed = 1.0 / maxf(0.05, fade_sec)

func _update_net_bgm(dt: float) -> void:
	if not _net_bgm_active or _net_bgm_player == null:
		return
	_net_bgm_fade = move_toward(_net_bgm_fade, _net_bgm_target, _net_bgm_speed * dt)
	if _net_bgm_fade <= 0.001 and _net_bgm_target <= 0.0:
		_net_bgm_active = false
		_net_bgm_district = ""
		_net_bgm_player.stop()
		return
	if not _bgm_active:
		apply_audio_settings()
	_net_bgm_player.volume_db = _net_bgm_master_db + linear_to_db(maxf(0.0001, _net_bgm_fade))

var _dynamic_streams: Dictionary = {}

func _get_stream(sfx_key: String) -> AudioStream:
	if STREAMS.has(sfx_key):
		return STREAMS[sfx_key]
	if _dynamic_streams.has(sfx_key):
		return _dynamic_streams[sfx_key]
	var path := "res://assets/audio/sfx_%s.wav" % sfx_key
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path) as AudioStream
	if s == null:
		var abs_p := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_p):
			s = AudioStreamWAV.load_from_file(abs_p)
	if s != null:
		_dynamic_streams[sfx_key] = s
	return s

func play_sfx(sfx_key: String, pitch_scale: float = 1.0, volume_db: float = 0.0, suppress_voice_cutoff: bool = false) -> void:
	if not sfx_enabled:
		return
	var stream := _get_stream(sfx_key)
	if stream == null:
		return

	var is_voice := (not suppress_voice_cutoff) and sfx_key.begins_with("chirp")
	if is_voice:
		stop_voice()   # a new voice chirp cuts the previous one (no overlap after skipping dialogue)

	var player = _players[_current_player]
	_current_player = (_current_player + 1) % POOL_SIZE
	if is_voice:
		_voice_players.append(player)

	player.stream = stream
	player.pitch_scale = pitch_scale
	player.volume_db = volume_db
	player.play()

func play_shoot() -> void:
	play_sfx("shoot", randf_range(0.95, 1.05))

func play_charge_shot() -> void:
	play_sfx("charge_shot", randf_range(0.98, 1.02), 2.0)

func play_sword() -> void:
	play_sfx("sword", randf_range(0.95, 1.1))

## Big layered thump for an order landing (plays with the slow-mo zoom).
func play_impact_heavy() -> void:
	play_sfx("impact_heavy", randf_range(0.96, 1.04), 5.0)

## Short punch layered under every normal hit.
func play_impact_light() -> void:
	play_sfx("impact_light", randf_range(0.92, 1.08), 2.0)

func play_hit() -> void:
	play_sfx("hit", randf_range(0.9, 1.1))

func play_explode() -> void:
	play_sfx("explode", randf_range(0.9, 1.05), 1.0)

func play_chirp(pitch: float = 1.0) -> void:
	play_sfx("chirp", pitch * randf_range(0.95, 1.05), -6.0)

func play_iris_chirp() -> void:
	if _get_stream("chirp_iris") != null:
		play_sfx("chirp_iris", randf_range(0.97, 1.04), -2.5)
	else:
		play_sfx("chirp", randf_range(1.35, 1.48), -5.0)

func play_agent_chirp() -> void:
	var cid := Global.get_character_id()
	if cid == "irene":
		play_irene_chirp()
		return
	if cid == "sera":
		play_sera_chirp()
		return
	if cid == "rook":
		play_rook_chirp()
		return
	play_sfx("chirp", randf_range(0.92, 1.02), -4.0)

## Unified mood/character-synced voice chirp used by DialogueManager.
func play_voice_chirp(speaker: String, pitch_mult: float = 1.0, volume_offset_db: float = 0.0) -> void:
	var sp := speaker.strip_edges().to_lower()
	if sp == "iris":
		if _get_stream("chirp_iris") != null:
			play_sfx("chirp_iris", randf_range(0.97, 1.04) * pitch_mult, -2.5 + volume_offset_db)
		else:
			play_sfx("chirp", randf_range(1.35, 1.48) * pitch_mult, -5.0 + volume_offset_db)
		return
	if sp in ["archive", "system", "pet system", "system archive"]:
		play_sfx("chirp", randf_range(0.96, 1.04) * pitch_mult, -5.5 + volume_offset_db)
		return
	if sp in ["lacuna", "???"]:
		play_sfx("chirp", randf_range(0.60, 0.66) * pitch_mult, -3.5 + volume_offset_db)
		return
	if sp in ["kairo", "shop"]:
		play_sfx("chirp", randf_range(0.92, 1.00) * pitch_mult, -5.0 + volume_offset_db)
		return
	if sp == "noir":
		if _get_stream("chirp_noir") != null:
			play_sfx("chirp_noir", randf_range(0.95, 1.05) * pitch_mult, -2.5 + volume_offset_db)
		else:
			play_sfx("chirp", randf_range(0.68, 0.74) * pitch_mult, -4.0 + volume_offset_db)
		return
	if sp == "sentinel":
		if _get_stream("chirp_sentinel") != null:
			play_sfx("chirp_sentinel", randf_range(0.96, 1.04) * pitch_mult, -3.0 + volume_offset_db)
		else:
			play_sfx("chirp", randf_range(0.84, 0.90) * pitch_mult, -4.0 + volume_offset_db)
		return
	if sp == "hex":
		if _get_stream("chirp_hex") != null:
			play_sfx("chirp_hex", randf_range(0.96, 1.05) * pitch_mult, -3.0 + volume_offset_db)
		else:
			play_sfx("chirp", randf_range(1.18, 1.26) * pitch_mult, -4.5 + volume_offset_db)
		return
	var cid := Global.get_character_id() if sp in ["", "agent", "iris.exe"] else sp
	if cid == "irene":
		if _get_stream("chirp_irene") != null:
			play_sfx("chirp_irene", randf_range(0.96, 1.04) * pitch_mult, -3.0 + volume_offset_db)
		else:
			play_sfx("chirp", randf_range(0.78, 0.86) * pitch_mult, -3.0 + volume_offset_db)
	elif cid == "sera":
		if _get_stream("chirp_sera") != null:
			play_sfx("chirp_sera", randf_range(0.96, 1.05) * pitch_mult, -2.5 + volume_offset_db)
		else:
			play_sfx("chirp", randf_range(1.12, 1.22) * pitch_mult, -3.0 + volume_offset_db)
	elif cid == "rook":
		if _get_stream("chirp_rook") != null:
			play_sfx("chirp_rook", randf_range(0.95, 1.05) * pitch_mult, -2.0 + volume_offset_db)
		elif _get_stream("chirp_labu") != null:
			play_sfx("chirp_labu", randf_range(0.85, 0.95) * pitch_mult, -2.0 + volume_offset_db)
		else:
			play_sfx("chirp", randf_range(0.65, 0.75) * pitch_mult, -2.0 + volume_offset_db)
	else:
		play_sfx("chirp", randf_range(0.92, 1.02) * pitch_mult, -4.0 + volume_offset_db)

## Resolute stoic baritone synth chirp for Rook.
func play_rook_chirp() -> void:
	if _get_stream("chirp_rook") != null:
		play_sfx("chirp_rook", randf_range(0.95, 1.05), -2.0)
	elif _get_stream("chirp_labu") != null:
		play_sfx("chirp_labu", randf_range(0.85, 0.95), -2.0)
	else:
		play_sfx("chirp", randf_range(0.65, 0.75), -2.0)

## Original cyber-tactical Prompt cast SFX routed by tag/type.
func play_prompt_cast(prompt_tag: String = "Strike", prompt_type: String = "") -> void:
	var t_low := prompt_type.to_lower()
	var tag_low := prompt_tag.to_lower()
	if t_low in ["heal", "restore", "dawn", "defense"]:
		play_sfx("prompt_support", randf_range(0.97, 1.03), 0.5)
	elif t_low in ["freeze", "lantern", "jump"] or tag_low == "disrupt":
		play_sfx("prompt_disrupt", randf_range(0.96, 1.04), 0.5)
	else:
		play_sfx("prompt_strike", randf_range(0.96, 1.04), 1.0)
	react_bgm_cue(-2.0, 0.12, 1.4, 0.0)

## Original triple-lock + chord fanfare SFX for Program Advance (Super Combo) cast.
func play_pa_cast() -> void:
	play_sfx("pa_cast", randf_range(0.99, 1.02), 2.0)
	react_bgm_cue(-4.5, 0.22, 4.0, 2.5)

## Original capacitor rise + dual-harmonic chime when Charge reaches 100% for ANY agent.
func play_ult_ready() -> void:
	play_sfx("ult_ready", randf_range(0.98, 1.02), 1.0)
	react_bgm_cue(-2.0, 0.14, 2.2, 0.0)

## Original Irene Gunblazed cast & per-shot rail-pistol SFX.
func play_ult_irene_cast() -> void:
	play_sfx("ult_irene_cast", randf_range(0.98, 1.02), 2.0)
	react_bgm_cue(-5.0, 0.20, 4.0, 2.8, 20000.0, 0.0)

func play_ult_irene_shot(is_finisher: bool = false) -> void:
	if is_finisher:
		play_sfx("ult_irene_shot", 0.84, 3.0)
	else:
		play_sfx("ult_irene_shot", randf_range(0.94, 1.08), 1.0)

## Original Sera Checkmate! cast & monolith slam SFX.
func play_ult_sera_cast() -> void:
	play_sfx("ult_sera_cast", randf_range(0.98, 1.02), 1.5)
	react_bgm_cue(-4.5, 0.20, 3.5, 2.4)

func play_ult_sera_slam() -> void:
	play_sfx("ult_sera_slam", randf_range(0.98, 1.02), 3.0)
	react_bgm_cue(-6.5, 0.28, 4.5, 3.5, 20000.0, 0.0)

## Original Rook Bulwark Sweep cast & kinetic Aegis slam SFX.
func play_ult_rook_cast() -> void:
	play_sfx("ult_rook_cast", randf_range(0.98, 1.02), 2.0)
	react_bgm_cue(-4.5, 0.20, 3.5, 2.4)

func play_ult_rook_slam() -> void:
	play_sfx("ult_rook_slam", randf_range(0.98, 1.02), 3.5)
	react_bgm_cue(-6.5, 0.28, 4.5, 3.5, 20000.0, 0.0)

## Original razor flash-chime + sub-drop for Critical Hits.
func play_critical_hit() -> void:
	play_sfx("critical_hit", randf_range(0.98, 1.03), 2.5)
	react_bgm_cue(-5.5, 0.22, 3.5, 2.8, 20000.0, 0.0)

## Legacy aliases kept for backwards compatibility; all route to the new original Ultimate SFX.
func play_rook_bulwark_chirp() -> void:
	play_ult_rook_cast()

## Soft feminine harp / music-box synth chirp for Sera.
func play_sera_chirp() -> void:
	if _get_stream("chirp_sera") != null:
		play_sfx("chirp_sera", randf_range(0.96, 1.05), -2.5)
	else:
		play_sfx("chirp", randf_range(1.12, 1.22), -3.0)

func play_sera_checkmate_chirp() -> void:
	play_ult_sera_cast()

## Matured tsundere voice chirp for Irene (cool alto tone, crisp cadence).
func play_irene_chirp() -> void:
	if _get_stream("chirp_irene") != null:
		play_sfx("chirp_irene", randf_range(0.96, 1.04), -3.0)
	else:
		play_sfx("chirp", randf_range(0.78, 0.86), -3.0)

func play_irene_gunblazed_chirp() -> void:
	play_ult_irene_cast()

func play_trojan_alarm() -> void:
	play_sfx("hit", 1.4, 3.0)
	get_tree().create_timer(0.12).timeout.connect(func():
		play_sfx("explode", 1.7, 2.0)
	)
	get_tree().create_timer(0.24).timeout.connect(func():
		play_sfx("charge_shot", 1.8, 1.5)
	)

func play_confirm() -> void:
	play_sfx("confirm", 1.0, -2.0)

func play_select() -> void:
	play_sfx("confirm", randf_range(1.42, 1.50), -13.5)

func play_cancel() -> void:
	play_sfx("hit", 1.2, -6.0)

func play_barrier() -> void:
	play_sfx("charge_shot", 1.6, 1.0)
	play_sfx("chirp", 1.8, -4.0, true)

func play_parry() -> void:
	play_sfx("victory", 1.6, 2.0)
	play_sfx("charge_shot", 1.9, 1.0)
	react_bgm_cue(-5.5, 0.16, 2.5, 2.5, 20000.0, 0.0)

func play_parry_cue() -> void:
	play_sfx("chirp", 2.15, -3.0, true)
	play_sfx("confirm", 1.85, -5.0)
	react_bgm_cue(-3.5, 0.25, 0.0, 0.0, 2600.0, 0.32)

func play_charged() -> void:
	play_charge_shot()

func play_hurt() -> void:
	play_sfx("hit", 0.85, 2.0)

func play_step() -> void:
	if not sfx_enabled:
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _last_step_ms < 180:
		return
	_last_step_ms = now_ms
	play_sfx("step", randf_range(0.92, 1.08), -13.5, true)

func play_chip() -> void:
	play_sfx("confirm", 1.4, 0.0)

func play_danger() -> void:
	play_sfx("hit", 1.5, 1.0)

func play_defeat() -> void:
	play_sfx("hit", 0.7, 2.0)
	get_tree().create_timer(0.15).timeout.connect(func():
		play_sfx("explode", 0.75, 1.0)
	)

func play_heal() -> void:
	play_sfx("victory", 1.8, 0.0)

func play_laser() -> void:
	play_sfx("charge_shot", 1.4, 1.0)

func play_counter() -> void:
	play_parry()

func play_buzzer() -> void:
	play_sfx("hit", 0.6, 2.0)

## Distinct cyber double-buzz reject sound when a Prompt is tapped before Compute is ready (or while locked).
func play_prompt_not_ready() -> void:
	if _get_stream("prompt_denied") != null:
		play_sfx("prompt_denied", 1.0, 2.5)
	else:
		play_sfx("hit", 0.55, 3.0)
		get_tree().create_timer(0.11).timeout.connect(func():
			play_sfx("hit", 0.42, 3.0)
		)
	react_bgm_cue(-5.0, 0.22, 0.0, 0.0, 1400.0, 0.24)

## Crisp rising cyber chime the moment Compute reaches 50% and a Prompt unlocks.
func play_prompt_ready() -> void:
	if _get_stream("prompt_ready") != null:
		play_sfx("prompt_ready", 1.0, 0.5)
	else:
		play_sfx("confirm", 1.35, -1.0)
	react_bgm_cue(-2.5, 0.14, 1.8, 0.0)

## Radiant shimmer fanfare when a Program Advance Super Combo is armed & ready.
func play_pa_ready() -> void:
	if _get_stream("pa_ready") != null:
		play_sfx("pa_ready", 1.0, 1.5)
	else:
		play_advance()
	react_bgm_cue(-3.5, 0.18, 3.0, 1.4)

## Crystalline high-impact ping when exploiting an enemy Weakness (2x dmg).
func play_weak_hit() -> void:
	if _get_stream("weak_hit") != null:
		play_sfx("weak_hit", randf_range(0.97, 1.03), 2.0)
	else:
		play_sfx("confirm", 1.65, 2.0)
	react_bgm_cue(-3.5, 0.14, 2.0, 0.0)

## Hollow metallic TINK! when a basic shot bounces off enemy Armor.
func play_armor_clang() -> void:
	if _get_stream("armor_clang") != null:
		play_sfx("armor_clang", randf_range(0.95, 1.06), 1.5)
	else:
		play_sfx("hit", 1.85, -1.0)
	react_bgm_cue(-2.0, 0.10)

## Heavy metallic shatter crunch when enemy Armor breaks.
func play_armor_break() -> void:
	if _get_stream("armor_break") != null:
		play_sfx("armor_break", randf_range(0.96, 1.04), 3.0)
	else:
		play_sfx("explode", 1.25, 2.0)
	react_bgm_cue(-5.5, 0.18, 2.5, 1.8)

## Electric crackle + bass burst when detonating OVERLOAD / SHATTER / DETONATE / SHORT-CIRCUIT.
func play_reaction_burst() -> void:
	if _get_stream("reaction_burst") != null:
		play_sfx("reaction_burst", randf_range(0.97, 1.04), 2.5)
	else:
		play_sfx("charge_shot", 1.35, 2.5)
	react_bgm_cue(-5.0, 0.20, 3.5, 3.0)

## Dramatic shatter + power-down sweep when an enemy hits 100% SYSTEM BREAK.
func play_system_break() -> void:
	if _get_stream("system_break") != null:
		play_sfx("system_break", 1.0, 3.5)
	else:
		play_sfx("explode", 0.85, 3.0)
	react_bgm_cue(-5.5, 0.22, 6.2, 6.0, 20000.0, 0.0)

## Bright arcade chime when stepping onto a Data Drop or Overclock tile.
func play_tile_pickup() -> void:
	if _get_stream("tile_pickup") != null:
		play_sfx("tile_pickup", randf_range(0.98, 1.04), 1.0)
	else:
		play_sfx("confirm", 1.5, 0.0)
	react_bgm_cue(-2.0, 0.12, 2.2, 0.0)

## Subtle sonar blip when a tactical tile spawns on the player grid.
func play_tile_spawn() -> void:
	if _get_stream("tile_spawn") != null:
		play_sfx("tile_spawn", randf_range(0.96, 1.05), -2.5)
	else:
		play_sfx("chirp", 1.6, -6.0)

## Crisp rising radar alert chirp when an enemy starts telegraphing an attack.
func play_telegraph_warn() -> void:
	if _get_stream("telegraph_warn") != null:
		play_sfx("telegraph_warn", randf_range(0.96, 1.05), -1.0)
	else:
		play_sfx("chirp", 1.4, -4.0)
	react_bgm_cue(-3.0, 0.18, 0.0, 0.0, 3200.0, 0.25)

## Classic PET subtle double-beep warning when HP is critically low (< 25%).
func play_low_hp_beep() -> void:
	if _get_stream("low_hp_beep") != null:
		play_sfx("low_hp_beep", 1.0, -3.0)
	else:
		play_sfx("chirp", 1.85, -8.0)

func play_victory() -> void:
	play_sfx("victory", 1.0, 1.0)

func play_advance() -> void:
	play_sfx("confirm", 1.3, 2.0)
	get_tree().create_timer(0.12).timeout.connect(func():
		play_sfx("victory", 1.2, 3.0)
	)

func play_port_in() -> void:
	# Cyberspace Uplink Arpeggio
	play_sfx("confirm", 0.9, 0.0)
	get_tree().create_timer(0.08).timeout.connect(func():
		play_sfx("chirp", 1.5, -2.0, true)
	)
	get_tree().create_timer(0.16).timeout.connect(func():
		play_sfx("charge_shot", 1.8, 1.0)
	)
	get_tree().create_timer(0.26).timeout.connect(func():
		play_sfx("victory", 1.4, 2.0)
	)

func play_port_out() -> void:
	# Cyberspace Disconnect & Return Sweep
	play_sfx("victory", 1.3, 0.0)
	get_tree().create_timer(0.1).timeout.connect(func():
		play_sfx("charge_shot", 1.2, -2.0)
	)
	get_tree().create_timer(0.22).timeout.connect(func():
		play_sfx("confirm", 0.8, -4.0)
	)
