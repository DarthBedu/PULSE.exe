extends Control
class_name AvatarController

## Cyber-PET Avatar View with Blinking, Lip-Sync, and Emotion Expressions
@onready var portrait_sprite: Sprite2D = $PortraitSprite
@onready var emotion_label: Label = $EmotionLabel
@onready var mood_aura: ColorRect = get_node_or_null("MoodAura")
@onready var tap_btn: Button = get_node_or_null("TapButton")
@onready var sync_label: Label = get_node_or_null("StatusStrip/SyncLabel")
@onready var mood_tag: Label = get_node_or_null("StatusStrip/MoodTag")
@onready var core_label: Label = get_node_or_null("StatusStrip/CoreLabel")
@onready var battery_label: Label = get_node_or_null("StatusStrip/BatteryLabel")

var current_emotion: String = "neutral"
var is_speaking: bool = false
var mouth_timer: float = 0.0
var blink_timer: float = 0.0
var next_blink_time: float = 3.5
var base_scale: Vector2 = Vector2(0.48, 0.48)
var base_pos: Vector2 = Vector2(240, 160)

# Emotion regions in pulse_portrait.png [x, y, w, h]
const EMOTIONS = {
	"neutral": Rect2(520, 2520, 440, 560),
	"happy": Rect2(40, 2520, 440, 560),
	"think": Rect2(1480, 1690, 440, 560),
	"sad": Rect2(520, 1690, 440, 560),
	"smug": Rect2(1000, 2520, 440, 560),
	"surprised": Rect2(1000, 112, 440, 520),
	"angry": Rect2(1000, 1690, 440, 520)
}

var breath_time: float = 0.0

const CUTE_RESPONSES = [
	"(Smiling warmly) I'm right here with you, Lan! Sync rate is rising!",
	"(Giggles) That tickles, Operator! All cyber sectors reporting 100% nominal!",
	"(Playful wink) Ready whenever you are, Lan. Ready to check our To-Do list or Port In?",
	"(Nods happily) Core temperature 36.5°C, battery 98%. We're in peak condition!",
	"(Smiles proudly) Thanks for checking in on your PET, Operator!"
]

func _ready() -> void:
	if portrait_sprite:
		base_scale = portrait_sprite.scale
		base_pos = portrait_sprite.position
	set_emotion("neutral")
	PulseBridge.chat_chunk_received.connect(_on_speech_chunk)
	PulseBridge.chat_completed.connect(_on_speech_end)

	if tap_btn:
		tap_btn.pressed.connect(_on_avatar_tapped)

	Global.pet_sync_changed.connect(func(_s): _update_status_display())
	Global.pet_mood_changed.connect(func(_m): _update_status_display())
	_update_status_display()

func _on_avatar_tapped() -> void:
	SoundManager.play_confirm()
	Global.boost_sync(1.5)
	set_emotion("happy")

	if portrait_sprite:
		var hop = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		hop.tween_property(portrait_sprite, "position:y", base_pos.y - 12.0, 0.12)
		hop.tween_property(portrait_sprite, "position:y", base_pos.y, 0.15)

	# Deliver cute spoken response into chat console
	var resp = CUTE_RESPONSES[randi() % CUTE_RESPONSES.size()]
	var chat = get_tree().root.find_child("ChatConsole", true, false)
	if chat and chat.has_method("add_message"):
		chat.add_message("IRIS.EXE", resp)

func _update_status_display() -> void:
	if sync_label:
		sync_label.text = "[ SYNC: %.1f%% ]" % Global.sync_rate
	if mood_tag:
		mood_tag.text = "[ MOOD: %s ]" % Global.mood_name.to_upper()
	if core_label:
		core_label.text = "[ CORE: %.1f°C ]" % Global.core_temp
	if battery_label:
		battery_label.text = "[ PWR: %d%% ]" % Global.battery_pct

	if mood_aura:
		match Global.mood_name:
			"happy":
				mood_aura.color = Color(1.0, 0.85, 0.2, 0.28)
			"angry":
				mood_aura.color = Color(1.0, 0.2, 0.3, 0.28)
			"sad":
				mood_aura.color = Color(0.2, 0.4, 0.9, 0.25)
			"smug":
				mood_aura.color = Color(0.9, 0.3, 0.8, 0.25)
			_:
				mood_aura.color = Color(0.1, 0.7, 0.85, 0.18)

func set_emotion(emotion: String) -> void:
	current_emotion = emotion
	Global.mood_name = emotion
	if EMOTIONS.has(emotion) and portrait_sprite:
		portrait_sprite.region_rect = EMOTIONS[emotion]
	if emotion_label:
		emotion_label.text = "[ " + emotion.to_upper() + " ]"
	_update_status_display()

func _process(delta: float) -> void:
	breath_time += delta

	# Procedural breathing micro-motion
	if portrait_sprite and not is_speaking:
		var breath = sin(breath_time * 1.8) * 0.008
		portrait_sprite.scale = Vector2(base_scale.x * (1.0 - breath * 0.5), base_scale.y * (1.0 + breath))
		portrait_sprite.rotation = sin(breath_time * 0.9) * 0.015

	# Procedural Eye Blinking
	blink_timer += delta
	if blink_timer >= next_blink_time:
		blink_timer = 0.0
		next_blink_time = randf_range(2.5, 6.0)
		_trigger_blink()

	# Lip-sync flap during speech
	if is_speaking and portrait_sprite:
		mouth_timer += delta
		if mouth_timer >= 0.12:
			mouth_timer = 0.0
			portrait_sprite.scale.y = base_scale.y * 0.95 if portrait_sprite.scale.y >= base_scale.y * 0.99 else base_scale.y

func _trigger_blink() -> void:
	if not portrait_sprite:
		return
	var tween = create_tween()
	tween.tween_property(portrait_sprite, "scale:y", base_scale.y * 0.05, 0.06)
	tween.tween_property(portrait_sprite, "scale:y", base_scale.y, 0.06)

func _on_speech_chunk(_chunk: String) -> void:
	is_speaking = true

func _on_speech_end(_full_text: String) -> void:
	is_speaking = false
	if portrait_sprite:
		# Satisfied nod animation on speech finish
		var tween = create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(portrait_sprite, "position:y", portrait_sprite.position.y + 4.0, 0.1)
		tween.tween_property(portrait_sprite, "position:y", portrait_sprite.position.y, 0.15)
		portrait_sprite.scale = base_scale
