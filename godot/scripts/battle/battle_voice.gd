extends RefCounted
class_name BattleVoice

## Announcer voice lines for Tensor Grid ("SLOW DOWN", "CANNON", "HEAL", a landed parry...).
## Files live in res://assets/audio/voice/<key>.wav (made by voice_test/make_voice.py).
## Volume comes from BattleTuning "voice_volume" (0 = off).

const DIR: String = "res://assets/audio/voice/"
static var _cache: Dictionary = {}

static func _stream(key: String) -> AudioStream:
	if _cache.has(key):
		return _cache[key]
	var path := DIR + key + ".wav"
	var s: AudioStream = null
	if ResourceLoader.exists(path):
		s = load(path) as AudioStream
	_cache[key] = s
	return s

## Plays one line on a player owned by `host`. A new line cuts the previous one.
static func play(host: Node, key: String) -> void:
	if host == null or not is_instance_valid(host):
		return
	var vol: float = BattleTuning.get_f("voice_volume")
	if vol <= 0.001:
		return
	var s := _stream(key.to_lower())
	if s == null:
		return
	var p := host.get_node_or_null("BattleVoicePlayer") as AudioStreamPlayer
	if p == null:
		p = AudioStreamPlayer.new()
		p.name = "BattleVoicePlayer"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		p.bus = "Master"
		host.add_child(p)
	p.stream = s
	p.volume_db = linear_to_db(vol)
	p.pitch_scale = 1.0
	p.play()
	# Make room for the voice: sound effects drop until the line is nearly done.
	var sm: Node = host.get_node_or_null("/root/SoundManager")
	if sm and sm.has_method("duck"):
		sm.duck(maxf(0.3, s.get_length() - 0.05))
