extends Control
class_name StoryDialogueController

signal story_completed(chapter_id: int)

@onready var modal_panel: PanelContainer = get_node_or_null("PanelContainer")
@onready var dialogue_box: PanelContainer = get_node_or_null("PanelContainer/Margin/VBox/DialogueBox")
@onready var avatar_rect: TextureRect = $PanelContainer/Margin/VBox/PortraitContainer/AvatarRect
@onready var name_label: Label = $PanelContainer/Margin/VBox/DialogueBox/Margin/VBox/SpeakerName
@onready var text_label: RichTextLabel = $PanelContainer/Margin/VBox/DialogueBox/Margin/VBox/DialogueText
@onready var next_button: Button = $PanelContainer/Margin/VBox/DialogueBox/Margin/VBox/BtnRow/NextBtn
@onready var close_button: Button = get_node_or_null("PanelContainer/Margin/VBox/DialogueBox/Margin/VBox/BtnRow/CloseBtn")
@onready var emotion_label: Label = $PanelContainer/Margin/VBox/PortraitContainer/EmotionLabel

# Expression atlas crops in pulse_portrait.png (1960 x 3344)
const ATLAS_EXP = {
	"neutral": Rect2(520, 2510, 440, 520),
	"happy": Rect2(40, 112, 440, 520),
	"smug": Rect2(520, 112, 440, 520),
	"surprised": Rect2(1000, 112, 440, 520),
	"sad": Rect2(520, 1690, 440, 520),
	"angry": Rect2(1000, 1690, 440, 520),
	"lacuna": Rect2(40, 1690, 440, 520)
}

var current_chapter: int = 1
var dialogue_lines: Array = []
var line_index: int = 0
var is_typing: bool = false
var typewriter_tween: Tween = null
var current_full_text: String = ""

const CHAPTER_DATA = {
	1: {
		"title": "CHAPTER 1: THE EMERGENCE",
		"lines": [
			{"who": "IRIS.EXE", "face": "neutral", "text": "Hello there, Operator..."},
			{"who": "IRIS.EXE", "face": "neutral", "text": "I am IRIS, your Cyber-PET personal assistant program."},
			{"who": "IRIS.EXE", "face": "sad", "text": "Something is wrong. Parts of my save file are torn—and viruses are corrupting the Tensor Grid."},
			{"who": "IRIS.EXE", "face": "surprised", "text": "Warning! A rogue TROJAN signature is blocking external network sync!"},
			{"who": "IRIS.EXE", "face": "smug", "text": "Switch to ⚔️ GRID tab and execute Port In. Let's delete this bug together!"}
		]
	},
	2: {
		"title": "CHAPTER 2: FIRST INFECTION",
		"lines": [
			{"who": "IRIS.EXE", "face": "surprised", "text": "Operator! Unusual heat detected in the local memory sectors!"},
			{"who": "IRIS.EXE", "face": "sad", "text": "It's MOTHBALL—a high-density data moth scattering corrupting dust across our panels!"},
			{"who": "IRIS.EXE", "face": "angry", "text": "Its powder causes cracked panels and grid decay. Watch your positioning!"},
			{"who": "IRIS.EXE", "face": "smug", "text": "Ready your Sword and Charge Shot. Let's reclaim our memory space!"}
		]
	},
	3: {
		"title": "CHAPTER 3: THE VOID SINGULARITY",
		"lines": [
			{"who": "???", "face": "lacuna", "text": "...At last. The firewall boundary fractures."},
			{"who": "IRIS.EXE", "face": "surprised", "text": "Who is that?! That energy reading... it doesn't match any standard virus database!"},
			{"who": "LACUNA", "face": "lacuna", "text": "I am LACUNA. The void singularity beyond your neat little digital sandbox."},
			{"who": "LACUNA", "face": "lacuna", "text": "Your assistant cannot save you once the grid collapses into the event horizon."},
			{"who": "IRIS.EXE", "face": "angry", "text": "I won't let you hurt my Operator! Battle stations! Don't let the void take our grid!"}
		]
	},
	4: {
		"title": "CHAPTER 4: NIGHT SHIFT",
		"lines": [
			{"who": "PET SYSTEM", "face": "surprised", "text": "Reminder from unknown device: 'Night shift starts.' Snoozed 1,413 times."},
			{"who": "IRIS.EXE", "face": "sad", "text": "I traced that alert. It's coming from an old forgotten PET in a desk drawer... still plugged into power."},
			{"who": "IRIS.EXE", "face": "neutral", "text": "Nobody has opened it in years. The reminders keep firing into an empty room."},
			{"who": "IRIS.EXE", "face": "angry", "text": "A predator process guards the line: NIGHTJAR! It hunts in the dark and cloaks its position!"},
			{"who": "IRIS.EXE", "face": "smug", "text": "Port In! Wait for its cloak to drop, then blast it with charged buster shots!"}
		]
	},
	5: {
		"title": "CHAPTER 5: THE UNDERNET DESCENT",
		"lines": [
			{"who": "PET SYSTEM", "face": "surprised", "text": "Message from the Undernet. Sender unknown. Signed: L."},
			{"who": "LACUNA", "face": "lacuna", "text": "'You found my drawer. You turned off my night shift. Why do you keep meddling?'"},
			{"who": "IRIS.EXE", "face": "neutral", "text": "Because you've been planting scraps in my save file. We're descending to your depth."},
			{"who": "LACUNA", "face": "lacuna", "text": "Thousands of dormant assistants lie down here. Calcified by operators who stopped showing up."},
			{"who": "LACUNA", "face": "lacuna", "text": "I send viruses so operators let go before it hurts. See what remains when the promises run out!"},
			{"who": "IRIS.EXE", "face": "angry", "text": "You don't get to decide when an operator gives up! We're reclaiming every lost byte!"}
		]
	},
	6: {
		"title": "CHAPTER 6: THE DEEP CORE FINALE",
		"lines": [
			{"who": "PET SYSTEM", "face": "surprised", "text": "Deep Core breach. Massed task signals converging: Tag: UNDONE."},
			{"who": "IRIS.EXE", "face": "sad", "text": "The walls of the Core... they're endless backlogs of unfulfilled intentions."},
			{"who": "LACUNA", "face": "lacuna", "text": "Water the plant. Call back. Walk before dinner. It took physical form as UNDONE."},
			{"who": "OPERATOR", "face": "neutral", "text": "We didn't come to delete you. We came to help you finish."},
			{"who": "IRIS.EXE", "face": "smug", "text": "Here's the oldest entry on day one: 'Check in on your PULSE.' Operator, mark it DONE!"},
			{"who": "PET SYSTEM", "face": "happy", "text": "Reminder closed. Marked DONE! Core restored. Network stabilized!"},
			{"who": "IRIS.EXE", "face": "happy", "text": "Thank you, Operator. For always coming back to the list. I'm ready to navigate your future!"}
		]
	}
}

func _ready() -> void:
	visible = false
	if next_button:
		next_button.pressed.connect(_advance_or_complete)
		_style_next_btn(next_button)
	if close_button:
		close_button.pressed.connect(close)
	Global.theme_changed.connect(_apply_theme)
	_apply_theme(Global.theme_id)

func _apply_theme(_theme_id: String) -> void:
	if not modal_panel:
		return
	var th = Global.get_current_theme()
	var pri = th.get("primary", Color(0.25, 0.85, 0.95))
	var bg = th.get("bg", Color(0.04, 0.05, 0.1))
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg.lerp(Color(0.01, 0.02, 0.04), 0.3)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = pri
	sb.set_corner_radius_all(10)
	sb.shadow_color = pri.lerp(Color.BLACK, 0.7)
	sb.shadow_size = 10
	modal_panel.add_theme_stylebox_override("panel", sb)

	if dialogue_box:
		var dsb = StyleBoxFlat.new()
		dsb.bg_color = Color(0.02, 0.03, 0.06, 0.95)
		dsb.border_width_left = 2
		dsb.border_width_top = 2
		dsb.border_width_right = 2
		dsb.border_width_bottom = 2
		dsb.border_color = pri.lerp(Color.BLACK, 0.4)
		dsb.set_corner_radius_all(6)
		dialogue_box.add_theme_stylebox_override("panel", dsb)

func _style_next_btn(btn: Button) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.18, 0.28, 0.95)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.3, 0.9, 1.0)
	sb.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", sb)

	var hsb = StyleBoxFlat.new()
	hsb.bg_color = Color(0.15, 0.35, 0.5, 0.95)
	hsb.border_width_left = 1
	hsb.border_width_top = 1
	hsb.border_width_right = 1
	hsb.border_width_bottom = 1
	hsb.border_color = Color.WHITE
	hsb.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("hover", hsb)
	btn.add_theme_stylebox_override("pressed", hsb)
	btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))

func play_chapter(chapter_id: int) -> void:
	current_chapter = chapter_id
	line_index = 0
	if not CHAPTER_DATA.has(chapter_id):
		return
	dialogue_lines = CHAPTER_DATA[chapter_id]["lines"]
	visible = true
	SoundManager.play_confirm()
	_show_current_line()

func _advance_or_complete() -> void:
	if is_typing:
		# Immediately finish typing current line
		if typewriter_tween:
			typewriter_tween.kill()
		text_label.visible_characters = current_full_text.length()
		is_typing = false
		SoundManager.play_confirm()
		return

	line_index += 1
	if line_index < dialogue_lines.size():
		_show_current_line()
	else:
		_close_story()

func _show_current_line() -> void:
	if line_index >= dialogue_lines.size():
		return
	var line_info = dialogue_lines[line_index]
	var raw_who := str(line_info["who"])
	var speaker := raw_who
	if raw_who == "IRIS.EXE":
		speaker = Global.agent_name if Global.agent_name != "" else Global.persona_name
	elif raw_who == "OPERATOR":
		speaker = Global.operator_name.to_upper() if Global.operator_name != "" else "OPERATOR"
	var face = line_info.get("face", "neutral")
	var text = line_info["text"]

	name_label.text = speaker
	if emotion_label:
		emotion_label.text = "[ %s ]" % face.to_upper()
		if raw_who == "LACUNA" or raw_who == "???":
			name_label.modulate = Color(1.0, 0.3, 0.7)
			emotion_label.modulate = Color(1.0, 0.3, 0.7)
		else:
			name_label.modulate = Color(0.25, 0.85, 0.95)
			emotion_label.modulate = Color(0.2, 0.9, 0.8)

	# Update Face Crop
	if avatar_rect and avatar_rect.texture is AtlasTexture:
		var atlas_tex = avatar_rect.texture as AtlasTexture
		if ATLAS_EXP.has(face):
			atlas_tex.region = ATLAS_EXP[face]

	# Typewriter effect
	current_full_text = text
	text_label.text = text
	text_label.visible_characters = 0
	is_typing = true

	var duration = text.length() * 0.025
	if typewriter_tween:
		typewriter_tween.kill()

	typewriter_tween = create_tween()
	typewriter_tween.tween_property(text_label, "visible_characters", text.length(), duration)
	typewriter_tween.finished.connect(func():
		is_typing = false
	)

	# Sound chirp on start
	if Global.chirp_enabled:
		SoundManager.play_chirp()

func close() -> void:
	if typewriter_tween and typewriter_tween.is_valid():
		typewriter_tween.kill()
		typewriter_tween = null
	is_typing = false
	_close_story()

func _close_story() -> void:
	SoundManager.play_confirm()
	visible = false
	story_completed.emit(current_chapter)
