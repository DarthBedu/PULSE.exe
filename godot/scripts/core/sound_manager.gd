extends Node

## Global Sound Effects & Chiptune Manager for PULSE
var sfx_enabled: bool = true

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
const POOL_SIZE: int = 8
var _current_player: int = 0

var _sfx_bus: int = -1
var _duck_until_ms: int = 0
var _duck_cur_db: float = 0.0
var _last_tick_us: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Own "SFX" bus so the announcer (on Master) can stay loud while effects drop.
	_sfx_bus = AudioServer.get_bus_index("SFX")
	if _sfx_bus < 0:
		AudioServer.add_bus()
		_sfx_bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_sfx_bus, "SFX")
		AudioServer.set_bus_send(_sfx_bus, "Master")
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
	var base_db: float = linear_to_db(maxf(0.0001, BattleTuning.get_f("sfx_volume")))
	if BattleTuning.get_f("sfx_volume") <= 0.001:
		base_db = -80.0
	AudioServer.set_bus_volume_db(_sfx_bus, base_db + _duck_cur_db)

func play_sfx(sfx_key: String, pitch_scale: float = 1.0, volume_db: float = 0.0) -> void:
	if not sfx_enabled or not STREAMS.has(sfx_key):
		return

	var player = _players[_current_player]
	_current_player = (_current_player + 1) % POOL_SIZE

	player.stream = STREAMS[sfx_key]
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
	play_sfx("chirp", randf_range(1.35, 1.48), -5.0)

func play_agent_chirp() -> void:
	play_sfx("chirp", randf_range(0.92, 1.02), -4.0)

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
	play_sfx("confirm", 1.25, -4.0)

func play_cancel() -> void:
	play_sfx("hit", 1.2, -6.0)

func play_barrier() -> void:
	play_sfx("charge_shot", 1.6, 1.0)
	play_sfx("chirp", 1.8, -4.0)

func play_parry() -> void:
	play_sfx("victory", 1.6, 2.0)
	play_sfx("charge_shot", 1.9, 1.0)

func play_parry_cue() -> void:
	play_sfx("chirp", 2.15, -3.0)
	play_sfx("confirm", 1.85, -5.0)

func play_charged() -> void:
	play_charge_shot()

func play_hurt() -> void:
	play_sfx("hit", 0.85, 2.0)

func play_step() -> void:
	play_sfx("chirp", 1.9, -12.0)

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
		play_sfx("chirp", 1.5, -2.0)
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
