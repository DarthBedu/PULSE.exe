extends Control
class_name CharacterCreator

## Pokemon-Style Continuous Cyber-PET Onboarding & The Trojan Incident
signal customization_completed(config: Dictionary, op_name: String, ag_name: String)
signal port_in_tutorial_requested
signal open_agent_creator_requested

# UI Node References
@onready var tech_womb: Control = $TechWomb
@onready var binary_particles: CPUParticles2D = $TechWomb/BinaryParticles
@onready var spotlight: ColorRect = $TechWomb/Spotlight
@onready var stasis_beam: ColorRect = $TechWomb/StasisBeam
@onready var stasis_floor: ColorRect = $TechWomb/StasisFloor
@onready var floor_rings: ColorRect = $TechWomb/FloorRings
@onready var stage_sprite: Sprite2D = $TechWomb/StageSprite
@onready var header_tag: Label = $HeaderTag

# Customization Card (Non-scrolling tabbed card)
@onready var custom_card: PanelContainer = $CustomizationCard
@onready var tab_gender: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabGender
@onready var tab_face: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabFace
@onready var tab_hair: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabHair
@onready var tab_color: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabColor
@onready var tab_outfit: Button = $CustomizationCard/Margin/VBox/CategoryTabs/TabOutfit
@onready var options_container: HBoxContainer = $CustomizationCard/Margin/VBox/OptionsContainer
@onready var confirm_look_btn: Button = $CustomizationCard/Margin/VBox/ConfirmLookBtn

# Dialogue & Interactive Controls
@onready var dialogue_box: PanelContainer = $DialogueBox
@onready var portrait_box: PanelContainer = $DialogueBox/Margin/VBox/SpeakerRow/PortraitBox
@onready var portrait_rect: TextureRect = $DialogueBox/Margin/VBox/SpeakerRow/PortraitBox/PortraitRect
@onready var speaker_name: Label = $DialogueBox/Margin/VBox/SpeakerRow/SpeakerInfo/SpeakerName
@onready var speaker_role: Label = $DialogueBox/Margin/VBox/SpeakerRow/SpeakerInfo/SpeakerRole
@onready var dialogue_text: RichTextLabel = $DialogueBox/Margin/VBox/DialogueText
@onready var input_hbox: HBoxContainer = $DialogueBox/Margin/VBox/InputHBox
@onready var name_input: LineEdit = $DialogueBox/Margin/VBox/InputHBox/NameInput
@onready var input_confirm_btn: Button = $DialogueBox/Margin/VBox/InputHBox/InputConfirmBtn
@onready var choice_container: HFlowContainer = $DialogueBox/Margin/VBox/ChoiceContainer
@onready var action_prompt_btn: Button = $DialogueBox/Margin/VBox/ActionPromptBtn
@onready var port_in_action_btn: Button = $DialogueBox/Margin/VBox/PortInActionBtn
@onready var tap_hint: Label = $DialogueBox/Margin/VBox/FooterHBox/TapHint

# Intermission & Skip
@onready var intermission_banner: PanelContainer = $IntermissionBanner
@onready var skip_btn: Button = $SkipButton

# Preloaded Assets
const IRIS_TEX = preload("res://assets/sprites/iris_px_south.png")
const BN_ASSETS = preload("res://assets/sprites/bn_assets.png")

# Visual Swatch Palette (no text)
const PALETTE_COLORS = [
	Color(0.0, 0.9, 1.0),   # Cyan
	Color(1.0, 0.85, 0.2),  # Gold
	Color(1.0, 0.25, 0.55), # Magenta
	Color(0.2, 0.95, 0.45), # Green
	Color(0.9, 0.92, 0.98), # Platinum
	Color(0.2, 0.22, 0.28)  # Obsidian
]

# State Variables
enum Step {
	INTRODUCTION_LINES,
	NAME_OP,
	NAME_OP_ACK,
	NAME_AGENT,
	NAME_AGENT_ACK,
	LOOK_CUSTOMIZATION,
	LOOK_AGENT_HELLO,
	LOOK_IRIS_ACK,
	Q_AGE,
	Q_GENDER,
	Q_INTERESTS,
	Q_PERSONA_EXPLAIN,
	Q_PERSONA_CHOOSE,
	PERSONA_ACK,
	FIRST_INTERACTION,
	ASK_NEWS,
	NEWS_BLOCKED,
	NEWS_BLOCKED_MSG,
	NEWS_BLOCKED_IRIS,
	TROJAN_INTERMISSION,
	PORT_IN_PROMPT
}

var current_step: Step = Step.INTRODUCTION_LINES
var INTRODUCTION_sub_step: int = 0
var is_typing: bool = false
var typewriter_tween: Tween
var breath_tween: Tween

var op_name: String = "Lan"
var ag_name: String = "Mega"

var current_body: String = "base"
var current_outfit: String = "combat"
var current_face: String = "bright"
var current_hair: String = "spiky"
var current_hair_color: Color = Color(0.0, 0.9, 1.0)
var current_persona: String = "Friendly"

var answers: Dictionary = {
	"age": "13 - 17",
	"gender": "♂",
	"interest": "Gaming",
	"persona": "Friendly"
}

var iris_portrait: ImageTexture
var agent_portrait: ImageTexture
var agent_full_comp: ImageTexture

var active_custom_tab: String = "gender"

const INTRODUCTION_SCRIPT: Array[String] = [
	"Hello there...",
	"You can see me? Then this app should be ready.",
	"I am [color=#ffd700]IRIS[/color], the first assistant program created.",
	"I can see that this is not your first boot in this app.",
	"Anyway, we need an [color=#ffd700]Agent[/color] partner to help run your day.",
	"Let's wake your Agent up now. Before that, what should I call you?"
]

func _ready() -> void:
	_style_panels()
	_create_iris_portrait()
	_connect_controls()
	resized.connect(_position_elements)
	_position_elements()
	start_onboarding()

func start_creator() -> void:
	start_onboarding()

func _process(delta: float) -> void:
	if not visible:
		return
	
	# Smoothly shift dialogue box above on-screen keyboard
	var win_h = DisplayServer.window_get_size().y
	var vp_h = get_viewport_rect().size.y
	var scale_factor = (vp_h / float(win_h)) if win_h > 0 else 1.0
	var k_raw = float(DisplayServer.virtual_keyboard_get_height())
	var k_height = k_raw * scale_factor
	
	var target_bottom = -36.0
	if k_height > 60.0 or (input_hbox.visible and name_input.has_focus()):
		target_bottom = -maxf(k_height + 20.0, 260.0)
	
	dialogue_box.offset_bottom = lerpf(dialogue_box.offset_bottom, target_bottom, delta * 15.0)
	dialogue_box.offset_top = dialogue_box.offset_bottom - 240.0

func _position_elements() -> void:
	var vp_size = get_viewport_rect().size
	var cx = vp_size.x * 0.5
	# Position IRIS grounded comfortably right above the dialogue box
	var dbox_top = vp_size.y - 280.0
	var feet_y = dbox_top - 36.0
	var cy = feet_y - 95.0
	
	stage_sprite.position = Vector2(cx, cy)
	stage_sprite.scale = Vector2(2.5, 2.5)
	
	spotlight.position = Vector2(cx - 150, cy - 200)
	stasis_beam.position = Vector2(cx - 75, cy - 160)
	stasis_floor.position = Vector2(cx - 110, feet_y - 4)
	floor_rings.position = Vector2(cx - 130, feet_y)
	binary_particles.position = Vector2(cx, feet_y + 30)

func start_onboarding() -> void:
	visible = true
	modulate.a = 1.0
	current_step = Step.INTRODUCTION_LINES
	INTRODUCTION_sub_step = 0
	
	_position_elements()
	
	op_name = Global.operator_name if Global.operator_name != "" else "Lan"
	ag_name = Global.agent_name if Global.agent_name != "" else "Mega"

	tech_womb.visible = true
	custom_card.visible = false
	intermission_banner.visible = false
	input_hbox.visible = false
	choice_container.visible = false
	action_prompt_btn.visible = false
	port_in_action_btn.visible = false
	
	header_tag.text = "PULSE PROTOCOL // THE INTRODUCTION"
	spotlight.modulate.a = 0.8
	stasis_beam.modulate.a = 0.1
	stage_sprite.texture = IRIS_TEX
	stage_sprite.modulate = Color.WHITE
	
	_position_elements()
	_start_breathing(stage_sprite)
	_update_composite_avatar()
	_show_speaker("iris")
	_type_line(INTRODUCTION_SCRIPT[0])

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_touch_advance()
	elif event is InputEventScreenTouch and event.pressed:
		_on_touch_advance()

func _on_touch_advance() -> void:
	if custom_card.visible or input_hbox.visible or choice_container.visible or action_prompt_btn.visible or port_in_action_btn.visible:
		return
	if is_typing:
		if typewriter_tween: typewriter_tween.kill()
		is_typing = false
		dialogue_text.visible_ratio = 1.0
		tap_hint.visible = true
		SoundManager.play_advance()
	else:
		_progress_flow()

func _progress_flow() -> void:
	match current_step:
		Step.INTRODUCTION_LINES:
			INTRODUCTION_sub_step += 1
			if INTRODUCTION_sub_step < INTRODUCTION_SCRIPT.size() - 1:
				_type_line(INTRODUCTION_SCRIPT[INTRODUCTION_sub_step])
			else:
				current_step = Step.NAME_OP
				_type_line(INTRODUCTION_SCRIPT[INTRODUCTION_SCRIPT.size() - 1])
				_show_input("What is your name?", op_name)
		Step.NAME_OP_ACK:
			current_step = Step.NAME_AGENT
			_show_speaker("iris")
			_type_line("Now, what will you name your [color=#ffd700]Agent[/color] partner?")
			_show_input("Agent's name...", ag_name)
		Step.NAME_AGENT_ACK:
			_enter_tech_womb()
		Step.LOOK_AGENT_HELLO:
			current_step = Step.LOOK_IRIS_ACK
			_show_speaker("iris")
			_type_line("Looking sharp, [color=#ffd700]%s[/color]! Now, answer a few quick questions." % ag_name)
		Step.LOOK_IRIS_ACK:
			current_step = Step.Q_AGE
			_ask_age()
		Step.Q_PERSONA_EXPLAIN:
			current_step = Step.Q_PERSONA_CHOOSE
			_show_speaker("iris")
			_type_line("Choose [color=#ffd700]%s[/color]'s personality:" % ag_name)
			_show_choices([
				"Friendly",
				"Brave",
				"Clever",
				"Calm"
			], func(choice):
				current_persona = choice
				answers["persona"] = current_persona
				current_step = Step.PERSONA_ACK
				_show_speaker("iris")
				_type_line("Saved! That is who [color=#ffd700]%s[/color] is. Ready to test?" % ag_name)
			)
		Step.PERSONA_ACK:
			current_step = Step.FIRST_INTERACTION
			_show_speaker("agent")
			_type_line("Hello, [color=#ffd700]%s[/color]! I'm [color=#00e5ff]%s[/color]. Ready to help you!" % [op_name, ag_name])
		Step.FIRST_INTERACTION:
			current_step = Step.ASK_NEWS
			_show_speaker("iris")
			_type_line("Let's test [color=#00e5ff]%s[/color]'s connection. Ask about today's news." % ag_name)
			_show_action_button("ASK %s: \"WHAT'S THE NEWS TODAY?\"" % ag_name.to_upper())
		Step.NEWS_BLOCKED:
			current_step = Step.NEWS_BLOCKED_MSG
			_show_speaker("agent")
			_type_line("I couldn't reach the net. Something is blocking my connection.")
		Step.NEWS_BLOCKED_MSG:
			current_step = Step.NEWS_BLOCKED_IRIS
			_show_speaker("iris")
			_type_line("I can feel it too. It's a [color=#ff2040]TROJAN[/color]!")
		Step.NEWS_BLOCKED_IRIS:
			_trigger_trojan_intermission()

func _show_input(placeholder: String, default_text: String) -> void:
	tap_hint.visible = false
	input_hbox.visible = true
	name_input.placeholder_text = placeholder
	name_input.text = default_text
	name_input.grab_focus()

func _on_input_confirmed() -> void:
	SoundManager.play_confirm()
	var val = name_input.text.strip_edges()
	input_hbox.visible = false
	
	if current_step == Step.NAME_OP:
		op_name = val if val != "" else "User"
		Global.operator_name = op_name
		Global.player_name = op_name
		current_step = Step.NAME_OP_ACK
		_show_speaker("Iris")
		_type_line("[color=#ffd700]%s[/color]. Good. I'll save that in your profile." % op_name)
	elif current_step == Step.NAME_AGENT:
		ag_name = val if val != "" else "Agent"
		Global.agent_name = ag_name
		Global.persona_name = ag_name
		current_step = Step.NAME_AGENT_ACK
		_show_speaker("iris")
		_type_line("[color=#ffd700]%s[/color]. I like it! %s is waking up now." % [ag_name, ag_name])


## watch here for agent creation
func _enter_tech_womb() -> void:
	current_step = Step.LOOK_CUSTOMIZATION
	header_tag.text = "INITIALIZING AGENT MATRIX..."
	SoundManager.play_advance()

	var tw = create_tween()
	tw.tween_property(stasis_beam, "modulate:a", 0.7, 0.4)
	tw.tween_property(binary_particles, "speed_scale", 2.0, 0.4)
	
	tw.finished.connect(func():
		open_agent_creator_requested.emit()
	)

func resume_after_customization(look_dict: Dictionary) -> void:
	current_body = look_dict.get("body", current_body)
	current_outfit = look_dict.get("outfit", current_outfit)
	current_face = look_dict.get("face", current_face)
	current_hair = look_dict.get("hair", current_hair)
	var hex_col = look_dict.get("hair_color", "#00e5ff")
	current_hair_color = Color.from_string(hex_col, Color(0.0, 0.9, 1.0))
	
	_update_composite_avatar()
	
	current_step = Step.LOOK_AGENT_HELLO
	header_tag.text = "PULSE PROTOCOL // THE EMERGENCE"
	_start_breathing(stage_sprite)
	_show_speaker("agent")
	speaker_name.text = ag_name.to_upper()
	speaker_role.text = "[YOUR AGENT]"
	portrait_rect.texture = agent_portrait
	_type_line("Is this me? I can see my hands now, [color=#ffd700]%s[/color]!" % op_name)

func _switch_custom_tab(tab_name: String) -> void:
	active_custom_tab = tab_name
	var tabs_map = {
		"gender": tab_gender,
		"face": tab_face,
		"hair": tab_hair,
		"color": tab_color,
		"outfit": tab_outfit
	}
	for k in tabs_map.keys():
		var btn = tabs_map[k]
		if k == tab_name:
			btn.modulate = Color(0.2, 0.95, 1.0)
		else:
			btn.modulate = Color(0.7, 0.7, 0.7)
	
	for child in options_container.get_children():
		child.queue_free()
	
	match tab_name:
		"gender":
			# Big ♂ and ♀ symbols (Requirement 6)
			for g in [{"id": "base", "sym": "♀"}, {"id": "male", "sym": "♂"}]:
				var b = Button.new()
				b.text = g["sym"]
				b.custom_minimum_size = Vector2(70, 44)
				b.add_theme_font_size_override("font_size", 20)
				_style_pill(b, current_body == g["id"])
				var gid = g["id"]
				b.pressed.connect(func():
					current_body = gid
					if gid == "male":
						current_face = "male"
						current_outfit = "male_suit"
						current_hair = "buzz"
					else:
						current_face = "bright"
						current_outfit = "combat"
						current_hair = "spiky"
					SoundManager.play_confirm()
					_update_composite_avatar()
					_switch_custom_tab("gender")
				)
				options_container.add_child(b)
		"face":
			# Clean plain text, no emojis (Requirements 7 & 8)
			for f in [{"id": "bright", "label": "Bright"}, {"id": "sharp", "label": "Sharp"}, {"id": "base", "label": "Classic"}, {"id": "male", "label": "Cool"}]:
				var b = Button.new()
				b.text = f["label"]
				b.custom_minimum_size = Vector2(65, 38)
				b.add_theme_font_size_override("font_size", 11)
				_style_pill(b, current_face == f["id"])
				var fid = f["id"]
				b.pressed.connect(func():
					current_face = fid
					SoundManager.play_confirm()
					_update_composite_avatar()
					_switch_custom_tab("face")
				)
				options_container.add_child(b)
		"hair":
			# Clean plain text, no emojis
			for h in [{"id": "spiky", "label": "Spiky"}, {"id": "long", "label": "Long"}, {"id": "ponytail", "label": "Ponytail"}, {"id": "base", "label": "Short"}, {"id": "buzz", "label": "Buzz"}]:
				var b = Button.new()
				b.text = h["label"]
				b.custom_minimum_size = Vector2(60, 38)
				b.add_theme_font_size_override("font_size", 10)
				_style_pill(b, current_hair == h["id"])
				var hid = h["id"]
				b.pressed.connect(func():
					current_hair = hid
					SoundManager.play_confirm()
					_update_composite_avatar()
					_switch_custom_tab("hair")
				)
				options_container.add_child(b)
		"color":
			# Visual color swatches (no text! Requirement 5)
			for c_col in PALETTE_COLORS:
				var swatch = Button.new()
				swatch.custom_minimum_size = Vector2(40, 40)
				var sb = StyleBoxFlat.new()
				sb.bg_color = c_col
				sb.set_corner_radius_all(6)
				if current_hair_color == c_col:
					sb.border_width_left = 3
					sb.border_width_top = 3
					sb.border_width_right = 3
					sb.border_width_bottom = 3
					sb.border_color = Color.WHITE
				swatch.add_theme_stylebox_override("normal", sb)
				swatch.add_theme_stylebox_override("hover", sb)
				swatch.add_theme_stylebox_override("pressed", sb)
				var col_val = c_col
				swatch.pressed.connect(func():
					current_hair_color = col_val
					SoundManager.play_confirm()
					_update_composite_avatar()
					_switch_custom_tab("color")
				)
				options_container.add_child(swatch)
		"outfit":
			# Clean plain text, no emojis
			for o in [{"id": "combat", "label": "Combat"}, {"id": "hoodie", "label": "Hoodie"}, {"id": "coat", "label": "Coat"}, {"id": "male_suit", "label": "Suit"}, {"id": "base", "label": "Casual"}]:
				var b = Button.new()
				b.text = o["label"]
				b.custom_minimum_size = Vector2(60, 38)
				b.add_theme_font_size_override("font_size", 10)
				_style_pill(b, current_outfit == o["id"])
				var oid = o["id"]
				b.pressed.connect(func():
					current_outfit = oid
					SoundManager.play_confirm()
					_update_composite_avatar()
					_switch_custom_tab("outfit")
				)
				options_container.add_child(b)

func _on_confirm_look_pressed() -> void:
	SoundManager.play_confirm()
	custom_card.visible = false
	
	var tw = create_tween()
	tw.tween_property(stasis_beam, "modulate:a", 1.0, 0.25)
	tw.tween_property(stage_sprite, "modulate", Color(2.0, 2.0, 2.5), 0.25)
	tw.tween_property(stage_sprite, "modulate", Color.WHITE, 0.3)
	tw.tween_property(stasis_beam, "modulate:a", 0.35, 0.3)

	tw.finished.connect(func():
		current_step = Step.LOOK_AGENT_HELLO
		_show_speaker("agent")
		_type_line("Is this me? I can see my hands now, [color=#ffd700]%s[/color]!" % op_name)
	)

func _ask_age() -> void:
	_show_speaker("iris")
	_type_line("How old are you, [color=#ffd700]%s[/color]?" % op_name)
	_show_choices(["Under 12", "13 - 17", "18+"], func(choice):
		answers["age"] = choice
		current_step = Step.Q_GENDER
		_ask_gender()
	)

func _ask_gender() -> void:
	_show_speaker("iris")
	_type_line("Boy or girl?")
	_show_choices(["♂", "♀"], func(choice):
		answers["gender"] = choice
		current_body = "male" if choice == "♂" else "base"
		current_step = Step.Q_INTERESTS
		_ask_interests()
	)

func _ask_interests() -> void:
	_show_speaker("iris")
	_type_line("What do you like to do?")
	_show_choices(["Gaming", "Art & Drawing", "Science & Tech", "Sports", "Music"], func(choice):
		answers["interest"] = choice
		current_step = Step.Q_PERSONA_EXPLAIN
		_ask_persona()
	)

func _ask_persona() -> void:
	current_step = Step.Q_PERSONA_EXPLAIN
	_show_speaker("iris")
	_type_line("Now let's choose [color=#ffd700]%s[/color]'s personality. This shapes how your Agent talks and acts." % ag_name)

func _show_choices(choices: Array, on_select: Callable) -> void:
	tap_hint.visible = false
	choice_container.visible = true
	for child in choice_container.get_children():
		child.queue_free()
		
	for c in choices:
		var btn = Button.new()
		btn.text = c
		btn.custom_minimum_size = Vector2(80, 36)
		btn.add_theme_font_size_override("font_size", 12)
		_style_pill(btn, false)
		btn.pressed.connect(func():
			SoundManager.play_confirm()
			choice_container.visible = false
			on_select.call(c)
		)
		choice_container.add_child(btn)

func _show_action_button(text: String) -> void:
	tap_hint.visible = false
	action_prompt_btn.visible = true
	action_prompt_btn.text = text

func _on_action_prompt_pressed() -> void:
	SoundManager.play_confirm()
	action_prompt_btn.visible = false
	current_step = Step.NEWS_BLOCKED
	
	_show_speaker("agent")
	_type_line("...")

func _trigger_trojan_intermission() -> void:
	current_step = Step.TROJAN_INTERMISSION
	SoundManager.play_trojan_alarm()
	
	var bg_tw = create_tween().set_loops(3)
	bg_tw.tween_property($Background, "color", Color(0.12, 0.02, 0.03, 1), 0.15)
	bg_tw.tween_property($Background, "color", Color(0.012, 0.02, 0.04, 1), 0.15)
	
	intermission_banner.visible = true
	intermission_banner.position.x = -520.0
	
	var banner_tw = create_tween()
	banner_tw.tween_property(intermission_banner, "position:x", 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	banner_tw.finished.connect(func():
		_show_speaker("iris")
		_type_line("We need to eradicate it. Maybe that Trojan is blocking our connection.")
		
		get_tree().create_timer(1.2).timeout.connect(func():
			current_step = Step.PORT_IN_PROMPT
			header_tag.text = "TENSOR GRID TUTORIAL READY"
			port_in_action_btn.text = "ENTER TENSOR GRID TUTORIAL >>"
			port_in_action_btn.visible = true
			_pulse_port_in_button()
		)
	)

func _pulse_port_in_button() -> void:
	var tw = create_tween().set_loops()
	tw.tween_property(port_in_action_btn, "modulate", Color(1.3, 1.3, 1.8), 0.5)
	tw.tween_property(port_in_action_btn, "modulate", Color.WHITE, 0.5)

func _on_port_in_action_pressed() -> void:
	SoundManager.play_port_in()
	port_in_action_btn.disabled = true
	
	Global.operator_name = op_name
	Global.player_name = op_name
	Global.agent_name = ag_name
	Global.persona_name = ag_name
	
	var hex_hair = "#%02x%02x%02x" % [
		int(current_hair_color.r * 255),
		int(current_hair_color.g * 255),
		int(current_hair_color.b * 255)
	]
	
	Global.hero_look = {
		"body": current_body,
		"outfit": current_outfit,
		"face": current_face,
		"hair": current_hair,
		"hair_color": hex_hair,
		"persona": current_persona
	}
	
	Global.intro_answers = answers.duplicate(true)
	Global.setup_done = true
	SaveManager.save_game()
	Global.setup_completed.emit()
	
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.35)
	tw.finished.connect(func():
		visible = false
		port_in_tutorial_requested.emit()
	)

func _type_line(text_content: String) -> void:
	dialogue_text.text = text_content
	dialogue_text.visible_characters = 0
	is_typing = true
	tap_hint.visible = false
	
	if typewriter_tween: typewriter_tween.kill()
	var total = dialogue_text.get_total_character_count()
	var duration = clamp(total * 0.024, 0.4, 2.0)
	
	typewriter_tween = create_tween()
	typewriter_tween.tween_property(dialogue_text, "visible_ratio", 1.0, duration)
	
	_chirp_loop(total)
	
	typewriter_tween.finished.connect(func():
		is_typing = false
		dialogue_text.visible_ratio = 1.0
		if not input_hbox.visible and not choice_container.visible and not action_prompt_btn.visible and not port_in_action_btn.visible:
			tap_hint.visible = true
	)

func _chirp_loop(total: int) -> void:
	if not is_typing or not is_instance_valid(self):
		return
	if dialogue_text.visible_characters < total:
		if speaker_name.text.find("IRIS") != -1:
			SoundManager.play_iris_chirp()
		else:
			SoundManager.play_agent_chirp()
		get_tree().create_timer(0.08).timeout.connect(func():
			_chirp_loop(total)
		)

func _show_speaker(who: String) -> void:
	if who == "iris":
		speaker_name.text = "IRIS"
		speaker_name.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		speaker_role.text = "[1ST PULSE PERSONA]"
		portrait_rect.texture = iris_portrait
	elif who == "agent":
		speaker_name.text = ag_name.to_upper()
		speaker_name.add_theme_color_override("font_color", Color(0.2, 0.9, 1.0))
		speaker_role.text = "[YOUR AGENT]"
		portrait_rect.texture = agent_portrait

func _create_iris_portrait() -> void:
	var img = IRIS_TEX.get_image()
	if img:
		var port = img.get_region(Rect2i(36, 14, 56, 56))
		iris_portrait = ImageTexture.create_from_image(port)

func _update_composite_avatar() -> void:
	var b_tex = _get_part_texture("res://assets/sprites/creator/body_%s.png" % current_body)
	var o_tex = _get_part_texture("res://assets/sprites/creator/outfit_%s.png" % current_outfit)
	var f_tex = _get_part_texture("res://assets/sprites/creator/face_%s.png" % current_face)
	var h_tex = _get_part_texture("res://assets/sprites/creator/hair_%s.png" % current_hair)
	
	var img = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	
	for tex in [b_tex, o_tex, f_tex]:
		if tex is Texture2D:
			var p_img = tex.get_image()
			if p_img:
				if p_img.get_format() != Image.FORMAT_RGBA8: p_img.convert(Image.FORMAT_RGBA8)
				img.blend_rect(p_img, Rect2i(0, 0, 128, 128), Vector2i.ZERO)
				
	if h_tex is Texture2D:
		var h_img = h_tex.get_image()
		if h_img:
			if h_img.get_format() != Image.FORMAT_RGBA8: h_img.convert(Image.FORMAT_RGBA8)
			var hw = h_img.get_width()
			var hh = h_img.get_height()
			for py in range(hh):
				for px in range(hw):
					var col = h_img.get_pixel(px, py)
					if col.a > 0.05:
						var lum = (col.r * 0.299 + col.g * 0.587 + col.b * 0.114)
						var tinted = current_hair_color * (lum * 1.35)
						tinted.a = col.a
						h_img.set_pixel(px, py, tinted)
			img.blend_rect(h_img, Rect2i(0, 0, hw, hh), Vector2i.ZERO)
			
	agent_full_comp = ImageTexture.create_from_image(img)
	
	var port_img = img.get_region(Rect2i(36, 14, 56, 56))
	agent_portrait = ImageTexture.create_from_image(port_img)
	
	if current_step >= Step.LOOK_CUSTOMIZATION:
		stage_sprite.texture = agent_full_comp
		if speaker_name.text.find(ag_name.to_upper()) != -1:
			portrait_rect.texture = agent_portrait

func _get_part_texture(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res = load(res_path)
		if res is Texture2D: return res
	var global_path = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(global_path):
		var img = Image.load_from_file(global_path)
		if img: return ImageTexture.create_from_image(img)
	return null

func _start_breathing(node: CanvasItem) -> void:
	if breath_tween: breath_tween.kill()
	var base_y = node.position.y
	breath_tween = create_tween().set_loops()
	breath_tween.tween_property(node, "position:y", base_y - 3.0, 1.4).set_trans(Tween.TRANS_SINE)
	breath_tween.tween_property(node, "position:y", base_y + 3.0, 1.4).set_trans(Tween.TRANS_SINE)

func _connect_controls() -> void:
	input_confirm_btn.pressed.connect(_on_input_confirmed)
	name_input.text_submitted.connect(func(_t): _on_input_confirmed())
	confirm_look_btn.pressed.connect(_on_confirm_look_pressed)
	action_prompt_btn.pressed.connect(_on_action_prompt_pressed)
	port_in_action_btn.pressed.connect(_on_port_in_action_pressed)
	skip_btn.pressed.connect(_on_skip_pressed)
	
	tab_gender.pressed.connect(func(): _switch_custom_tab("gender"))
	tab_face.pressed.connect(func(): _switch_custom_tab("face"))
	tab_hair.pressed.connect(func(): _switch_custom_tab("hair"))
	tab_color.pressed.connect(func(): _switch_custom_tab("color"))
	tab_outfit.pressed.connect(func(): _switch_custom_tab("outfit"))

func _style_pill(btn: Button, is_selected: bool) -> void:
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(6)
	if is_selected:
		sb.bg_color = Color(0.12, 0.48, 0.8, 0.95)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(0.4, 0.95, 1.0)
		btn.add_theme_color_override("font_color", Color.WHITE)
	else:
		sb.bg_color = Color(0.04, 0.08, 0.15, 0.9)
		sb.border_width_left = 1
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(0.18, 0.32, 0.5, 0.7)
		btn.add_theme_color_override("font_color", Color(0.7, 0.85, 0.95))
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)

func _style_panels() -> void:
	var d_sb = StyleBoxFlat.new()
	d_sb.bg_color = Color(0.02, 0.05, 0.11, 0.96)
	d_sb.border_width_left = 2
	d_sb.border_width_top = 2
	d_sb.border_width_right = 2
	d_sb.border_width_bottom = 2
	d_sb.border_color = Color(0.2, 0.85, 1.0, 0.85)
	d_sb.set_corner_radius_all(10)
	d_sb.shadow_color = Color(0.0, 0.4, 0.7, 0.3)
	d_sb.shadow_size = 14
	dialogue_box.add_theme_stylebox_override("panel", d_sb)

	var p_sb = StyleBoxFlat.new()
	p_sb.bg_color = Color(0.03, 0.09, 0.16, 0.92)
	p_sb.border_width_left = 1
	p_sb.border_width_top = 1
	p_sb.border_width_right = 1
	p_sb.border_width_bottom = 1
	p_sb.border_color = Color(0.3, 0.9, 1.0, 0.75)
	p_sb.set_corner_radius_all(6)
	portrait_box.add_theme_stylebox_override("panel", p_sb)

	var c_sb = StyleBoxFlat.new()
	c_sb.bg_color = Color(0.03, 0.07, 0.14, 0.95)
	c_sb.border_width_left = 1
	c_sb.border_width_top = 1
	c_sb.border_width_right = 1
	c_sb.border_width_bottom = 2
	c_sb.border_color = Color(0.2, 0.6, 0.9, 0.9)
	c_sb.set_corner_radius_all(8)
	custom_card.add_theme_stylebox_override("panel", c_sb)

	var b_sb = StyleBoxFlat.new()
	b_sb.bg_color = Color(0.18, 0.02, 0.04, 0.96)
	b_sb.border_width_left = 2
	b_sb.border_width_top = 2
	b_sb.border_width_right = 2
	b_sb.border_width_bottom = 2
	b_sb.border_color = Color(1.0, 0.2, 0.35, 1.0)
	b_sb.set_corner_radius_all(8)
	intermission_banner.add_theme_stylebox_override("panel", b_sb)

# Requirement 12: Debug Quick-Start / Random Character creation
func debug_quick_start() -> void:
	op_name = "Lan"
	ag_name = "Mega"
	current_body = "male" if randf() > 0.5 else "base"
	current_outfit = "combat"
	current_face = "bright"
	current_hair = "spiky"
	current_hair_color = PALETTE_COLORS.pick_random()
	current_persona = "Brave"
	answers = {
		"age": "13 - 17",
		"gender": "♂" if current_body == "male" else "♀",
		"interest": "Gaming",
		"persona": "Brave"
	}
	_on_port_in_action_pressed()

func _on_skip_pressed() -> void:
	SoundManager.play_confirm()
	debug_quick_start()
