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
@onready var options_container: HFlowContainer = $CustomizationCard/Margin/VBox/OptionsContainer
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
const IRIS_TEX = preload("res://assets/sprites/agent/iris/iris_px_south.png")
const BN_ASSETS = preload("res://assets/sprites/bn_assets.png")

# Old outfit ids from before the f_/m_ split (same as character_creation.gd)
const LEGACY_OUTFITS := ["combat", "hoodie", "coat"]

# Short button labels for parts.json face/hair ids (outfits use the manifest label)
const FACE_LABELS := {
	"base": "Classic", "bright": "Bright", "sharp": "Sharp",
	"male": "Cool", "male_bright": "Bright", "male_sharp": "Sharp"
}
const HAIR_LABELS := {
	"base": "Short", "male_short": "Short", "long": "Long",
	"ponytail": "Ponytail", "spiky": "Spiky", "buzz": "Buzz"
}

# Tap-label pickers on the customization card
const PICKER_TITLES := {"face": "FACE", "hair": "HAIR", "outfit": "OUTFIT", "color": "COLOUR"}
const PICKER_ROW_H := 52.0
const PICKER_ROW_GAP := 4.0
const PICKER_LIST_MAX_H := 200.0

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
	PORT_IN_PROMPT,
	AGE_PARENT_NOTE,   # extra line after "12 or under" (added at the end so the other values do not move)
	SKIP_NOTE   # parent / privacy note shown by SKIP SETUP when the age was not asked yet
}

var current_step: Step = Step.INTRODUCTION_LINES
var INTRODUCTION_sub_step: int = 0
var is_typing: bool = false
var typewriter_tween: Tween
var breath_tween: Tween

## Fixed dialogue box height. Tall enough for two rows of answer buttons, so the box does not
## jump up and down between steps (it was 240 and grew to about 295 for the interest question).
const DIALOG_H := 300.0

const DEFAULT_OP_NAME := "Player"
const DEFAULT_AGENT_NAME := "Nova"
var op_name: String = DEFAULT_OP_NAME
var ag_name: String = DEFAULT_AGENT_NAME

var current_body: String = "base"
var current_outfit: String = "f_combat"
var current_face: String = "bright"
var current_hair: String = "spiky"
var current_hair_color_id: String = "midnight"
var current_persona: String = "Friendly"
var _last_look: Dictionary = {}

## The age choices. "unknown" = not asked (SKIP SETUP); it is treated like the youngest group.
const AGE_YOUNG := "12 or under"
const AGE_UNKNOWN := "unknown"
var _skip_in_progress: bool = false
var _persona_picked: bool = false

var answers: Dictionary = {
	"age": "unknown",
	"gender": "♂",
	"interest": "Gaming",
	"persona": "Friendly"
}

var iris_portrait: ImageTexture
var agent_portrait: Texture2D
var agent_full_comp: Texture2D

var active_custom_tab: String = "gender"
var _open_picker: String = ""  # category whose list is open ("" = none). Only one at a time.
var _rebuild_queued: bool = false
var _last_advance_ms: int = 0
var _port_in_pulse_tween: Tween = null

const INTRODUCTION_SCRIPT: Array[String] = [
	"Hello there...",
	"You can see me? Then this app should be ready.",
	"I am [color=#ffd700]IRIS[/color], the first assistant program created.",
	"I can see that this is not your first boot in this app.",
	"Anyway, we need an [color=#ffd700]Agent[/color] partner to help run your day.",
	"Let's wake your Agent up now. Before that, what should I call you? Pick a nickname - don't use your real name."
]

func _ready() -> void:
	dialogue_box.custom_minimum_size.y = DIALOG_H
	_style_panels()
	_create_iris_portrait()
	_connect_controls()
	if has_node("Background"):
		$Background.gui_input.connect(_on_surface_gui_input)
	dialogue_box.gui_input.connect(_on_surface_gui_input)
	resized.connect(_position_elements)
	_position_elements()
	if get_tree().current_scene == self:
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
	# While a name is typed, park the panel high on the screen. Some phones (e.g. Samsung
	# keyboards with a toolbar row) report a keyboard height that is too small, which left
	# the panel behind the keyboard. A fixed high spot is always above any keyboard.
	if input_hbox.visible:
		var safe_bottom: float = -(vp_h * 0.58)   # panel bottom edge at 42% of the screen height
		target_bottom = safe_bottom
	
	dialogue_box.offset_bottom = lerpf(dialogue_box.offset_bottom, target_bottom, delta * 15.0)
	dialogue_box.offset_top = dialogue_box.offset_bottom - DIALOG_H

func _position_elements() -> void:
	var vp_size = get_viewport_rect().size
	var cx = vp_size.x * 0.5
	# Position IRIS grounded comfortably right above the dialogue box
	var dbox_top = vp_size.y - 36.0 - DIALOG_H
	# Tall phones left a big empty area above IRIS. Scale the 128 px frame (figure is about 95 px tall:
	# head 45 px above and shoes 50 px below the frame centre) by whole steps so she fills more of the
	# free space. Her shoes stay just above the dialogue box.
	var s: float = clampf(floor((dbox_top - 130.0) / 95.0), 2.5, 4.0)
	var k: float = s / 2.5   # the spotlight and floor were drawn for scale 2.5
	var cy = dbox_top - 10.0 - 50.0 * s
	var feet_y = cy + 38.0 * s   # floor line, same place on her legs as before
	
	stage_sprite.position = Vector2(cx, cy)
	stage_sprite.scale = Vector2(s, s)
	
	spotlight.position = Vector2(cx - 150 * k, cy - 200 * k)
	spotlight.size = Vector2(300, 270) * k
	stasis_beam.position = Vector2(cx - 75 * k, cy - 160 * k)
	stasis_beam.size = Vector2(150, 220) * k
	stasis_floor.position = Vector2(cx - 110 * k, feet_y - 4)
	stasis_floor.size = Vector2(220 * k, 4)
	floor_rings.position = Vector2(cx - 130 * k, feet_y)
	floor_rings.size = Vector2(260 * k, 2)
	binary_particles.position = Vector2(cx, feet_y + 30)

func start_onboarding() -> void:
	visible = true
	modulate.a = 1.0
	current_step = Step.INTRODUCTION_LINES
	INTRODUCTION_sub_step = 0
	_last_look = {}
	_last_advance_ms = 0
	_skip_in_progress = false
	_persona_picked = false
	answers["age"] = AGE_UNKNOWN   # a replayed setup asks again
	skip_btn.visible = true
	is_typing = false
	if typewriter_tween:
		typewriter_tween.kill()
		typewriter_tween = null
	if _port_in_pulse_tween:
		_port_in_pulse_tween.kill()
		_port_in_pulse_tween = null
	
	_position_elements()
	
	# Old placeholder names (Lan, Mega, IRIS.EXE) count as "not chosen yet".
	# IRIS.EXE is the guide's own name, so the Agent must never default to it.
	var _old_defaults := ["", "Lan", "Mega", "IRIS.EXE"]
	op_name = DEFAULT_OP_NAME if Global.operator_name in _old_defaults else Global.operator_name
	ag_name = DEFAULT_AGENT_NAME if Global.agent_name in _old_defaults else Global.agent_name

	tech_womb.visible = true
	custom_card.visible = false
	intermission_banner.visible = false
	intermission_banner.modulate.a = 1.0
	input_hbox.visible = false
	name_input.text = ""
	choice_container.visible = false
	action_prompt_btn.visible = false
	action_prompt_btn.disabled = false
	port_in_action_btn.visible = false
	port_in_action_btn.disabled = false
	port_in_action_btn.modulate = Color.WHITE
	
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

func _on_surface_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	var is_tap := false
	if event is InputEventScreenTouch and event.pressed:
		is_tap = true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		is_tap = true
	if not is_tap:
		return
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_advance_ms < 160:
		return
	_last_advance_ms = now_ms
	get_viewport().set_input_as_handled()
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
				_show_input("Pick a nickname - don't use your real name", op_name)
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
		Step.AGE_PARENT_NOTE:
			current_step = Step.Q_INTERESTS
			_ask_interests()
		Step.SKIP_NOTE:
			_finish_quick_start()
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
				_persona_picked = true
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
	if not input_hbox.visible:
		return   # the keyboard Done key and CONFIRM can both fire for one name
	SoundManager.play_confirm()
	var val = name_input.text.strip_edges()
	input_hbox.visible = false
	name_input.release_focus()
	DisplayServer.virtual_keyboard_hide()
	
	if current_step == Step.NAME_OP:
		op_name = val if val != "" else "User"
		Global.operator_name = op_name
		Global.player_name = op_name
		current_step = Step.NAME_OP_ACK
		_show_speaker("iris")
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
	var raw: Dictionary = look_dict.duplicate()
	var out_id := str(raw.get("outfit", ""))
	if out_id in LEGACY_OUTFITS:
		raw["outfit"] = ("m_" if str(raw.get("body", "base")) == "male" else "f_") + out_id
	_last_look = AgentLookCompositor.normalize(raw)
	current_body = str(_last_look.get("body", current_body))
	current_outfit = str(_last_look.get("outfit", current_outfit))
	current_face = str(_last_look.get("face", current_face))
	current_hair = str(_last_look.get("hair", current_hair))
	current_hair_color_id = str(_last_look.get("hairColor", current_hair_color_id))

	_update_composite_avatar()

	current_step = Step.LOOK_AGENT_HELLO
	header_tag.text = "PULSE PROTOCOL // THE EMERGENCE"
	_start_breathing(stage_sprite)
	_show_speaker("agent")
	speaker_name.text = ag_name.to_upper()
	speaker_role.text = "[YOUR AGENT]"
	portrait_rect.texture = agent_portrait
	_type_line("Is this me? I can see my hands now, [color=#ffd700]%s[/color]!" % op_name)

## The old tab row is hidden. A tab call now just opens that category's list
## (or closes all lists for "gender").
func _switch_custom_tab(tab_name: String) -> void:
	active_custom_tab = tab_name
	_open_picker = "" if tab_name == "gender" else tab_name
	_queue_rebuild()

## Tap label pressed: open this category's list and close any other one.
## Tapping the label of the open list closes it.
func _toggle_picker(cat: String) -> void:
	SoundManager.play_advance()
	active_custom_tab = cat
	_open_picker = "" if _open_picker == cat else cat
	_queue_rebuild()

## Rebuild after the current input event is done (never free the pressed button mid-signal).
func _queue_rebuild() -> void:
	if _rebuild_queued:
		return
	_rebuild_queued = true
	_rebuild_customizer.call_deferred()

## Card content: GENDER buttons, one tap label per category (2 x 2), then the open list.
func _rebuild_customizer() -> void:
	_rebuild_queued = false
	for child in options_container.get_children():
		options_container.remove_child(child)
		child.queue_free()

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	options_container.add_child(box)

	# GENDER stays as two big buttons
	var g_row := HBoxContainer.new()
	g_row.add_theme_constant_override("separation", 6)
	var g_lbl := Label.new()
	g_lbl.text = "GENDER"
	g_lbl.custom_minimum_size = Vector2(80, 52)
	g_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	g_lbl.add_theme_font_size_override("font_size", 14)
	g_row.add_child(g_lbl)
	for g in [{"id": "base", "sym": "♀"}, {"id": "male", "sym": "♂"}]:
		var b := Button.new()
		b.text = g["sym"]
		b.custom_minimum_size = Vector2(70, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 20)
		_style_pill(b, current_body == g["id"])
		var gid: String = g["id"]
		b.pressed.connect(func(): _on_gender_picked(gid))
		g_row.add_child(b)
	box.add_child(g_row)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	for cat in ["face", "hair", "outfit", "color"]:
		grid.add_child(_make_picker_label(cat))
	box.add_child(grid)

	if _open_picker != "":
		box.add_child(_make_picker_list(_open_picker))

## Gender sets the body and resets face, outfit and hair to that body's defaults.
func _on_gender_picked(gid: String) -> void:
	current_body = gid
	if gid == "male":
		current_face = "male"
		current_outfit = "male_suit"
		current_hair = "buzz"
	else:
		current_face = "bright"
		current_outfit = "f_combat"
		current_hair = "spiky"
	SoundManager.play_confirm()
	active_custom_tab = "gender"
	_open_picker = ""
	_update_composite_avatar()
	_queue_rebuild()

## One tappable label, e.g. "OUTFIT: Office Skirt  v".
func _make_picker_label(cat: String) -> Button:
	var b := Button.new()
	var arrow := "^" if _open_picker == cat else "v"
	b.text = "%s: %s  %s" % [str(PICKER_TITLES.get(cat, cat.to_upper())), _current_choice_label(cat), arrow]
	b.custom_minimum_size = Vector2(120, 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Safety only: a very long name trims with "..." instead of pushing the card off screen.
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_size_override("font_size", 14)
	if cat == "color":
		for c in _choices_for("color"):
			if str(c["id"]) == current_hair_color_id:
				b.icon = _color_chip(c["chip"])
				break
	_style_pill(b, _open_picker == cat)
	b.pressed.connect(func(): _toggle_picker(cat))
	return b

## Full-width list of every option in the category, 52 tall rows, current one highlighted.
func _make_picker_list(cat: String) -> ScrollContainer:
	var choices := _choices_for(cat)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", PICKER_ROW_GAP)
	scroll.add_child(rows)
	var cur := _current_id(cat)
	var sel_idx := -1
	for i in choices.size():
		var c: Dictionary = choices[i]
		var cid := str(c["id"])
		var b := Button.new()
		b.text = str(c["label"])
		b.custom_minimum_size = Vector2(0, PICKER_ROW_H)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 14)
		if c.has("chip"):
			b.icon = _color_chip(c["chip"])
		_style_pill(b, cid == cur)
		if cid == cur:
			sel_idx = i
		b.pressed.connect(func(): _on_option_picked(cat, cid))
		rows.add_child(b)
	var n := choices.size()
	var full_h := n * PICKER_ROW_H + maxf(0.0, n - 1.0) * PICKER_ROW_GAP
	scroll.custom_minimum_size = Vector2(0, minf(PICKER_LIST_MAX_H, full_h))
	if sel_idx > 0:
		_scroll_to_row(scroll, sel_idx)
	return scroll

## Bring the current option into view once the list has its size (one frame later).
func _scroll_to_row(scroll: ScrollContainer, idx: int) -> void:
	await get_tree().process_frame
	if is_instance_valid(scroll):
		scroll.scroll_vertical = int(maxf(0.0, idx * (PICKER_ROW_H + PICKER_ROW_GAP) - PICKER_ROW_H))

func _on_option_picked(cat: String, pid: String) -> void:
	if cat == "color":
		current_hair_color_id = pid
	else:
		set("current_" + cat, pid)
	SoundManager.play_confirm()
	active_custom_tab = cat
	_open_picker = ""
	_update_composite_avatar()
	_queue_rebuild()

func _current_id(cat: String) -> String:
	if cat == "color":
		return current_hair_color_id
	return str(get("current_" + cat))

func _current_choice_label(cat: String) -> String:
	var cur := _current_id(cat)
	for c in _choices_for(cat):
		if str(c["id"]) == cur:
			return str(c["label"])
	return cur

## Options for one category, built from parts.json for the current body
## (same idea as _add_part_options in character_creation.gd). PixelLab pl_* parts stay hidden.
## Each entry is {id, label}; colours also carry "chip" (the swatch colour).
func _choices_for(cat: String) -> Array:
	var out: Array = []
	if cat == "color":
		for entry in AgentLookCompositor.list_for("hairColor"):
			if not (entry is Dictionary):
				continue
			var cid := str(entry.get("id", ""))
			if cid == "":
				continue
			out.append({"id": cid, "label": str(entry.get("label", cid)), "chip": _swatch_color(entry)})
		return out
	for part in AgentLookCompositor.list_for(cat, current_body):
		if not (part is Dictionary):
			continue
		var pid := str(part.get("id", ""))
		if pid == "" or pid.begins_with("pl_"):
			continue
		var label := str(part.get("label", pid))
		if cat == "face":
			label = str(FACE_LABELS.get(pid, label))
		elif cat == "hair":
			label = str(HAIR_LABELS.get(pid, label))
		out.append({"id": pid, "label": label})
	return out

## Small colour chip for the COLOUR label and list rows (thin light edge so dark colours show).
func _color_chip(col: Color) -> ImageTexture:
	var img := Image.create_empty(18, 18, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.85, 0.95, 1.0, 0.9))
	img.fill_rect(Rect2i(1, 1, 16, 16), col)
	return ImageTexture.create_from_image(img)

## The first colour of the entry's first ramp (ramps run light to dark).
func _swatch_color(entry: Dictionary) -> Color:
	var ramps: Dictionary = entry.get("ramps", {})
	for k in ramps.keys():
		var arr: Array = ramps[k]
		if not arr.is_empty():
			return Color.from_string(str(arr[0]), Color.GRAY)
	return Color.GRAY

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
	_show_choices([AGE_YOUNG, "13 - 17", "18+"], func(choice):
		answers["age"] = choice
		# Gender is already chosen in the look creator. Do not ask again (the old
		# second question overwrote the look). Record it from the chosen body.
		answers["gender"] = "♂" if current_body == "male" else "♀"
		if choice == AGE_YOUNG:
			# Short privacy / parent note for young players, then carry on as normal.
			current_step = Step.AGE_PARENT_NOTE
			_show_speaker("iris")
			_type_line("Thanks! Please play with a [color=#ffd700]parent or guardian[/color] nearby. Never type your full name, address, school or passwords here.")
			return
		current_step = Step.Q_INTERESTS
		_ask_interests()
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
		btn.custom_minimum_size = Vector2(120, 52)
		btn.add_theme_font_size_override("font_size", 14)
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
	if _port_in_pulse_tween:
		_port_in_pulse_tween.kill()
	_port_in_pulse_tween = create_tween().set_loops()
	_port_in_pulse_tween.tween_property(port_in_action_btn, "modulate", Color(1.3, 1.3, 1.8), 0.5)
	_port_in_pulse_tween.tween_property(port_in_action_btn, "modulate", Color.WHITE, 0.5)

func _on_port_in_action_pressed() -> void:
	SoundManager.play_port_in()
	port_in_action_btn.disabled = true
	
	Global.operator_name = op_name
	Global.player_name = op_name
	Global.agent_name = ag_name
	Global.persona_name = ag_name
	
	var final_look: Dictionary = _current_look().duplicate()
	final_look["persona"] = current_persona
	Global.hero_look = final_look
	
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
	if not visible or not is_typing or not is_instance_valid(self) or not Global.chirp_enabled:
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
	var look := _current_look()
	agent_full_comp = AgentLookCompositor.compose_full_body(look)
	agent_portrait = AgentLookCompositor.compose_bust_portrait(look, "normal")

	if current_step >= Step.LOOK_CUSTOMIZATION:
		stage_sprite.texture = agent_full_comp
		if speaker_name.text.find(ag_name.to_upper()) != -1:
			portrait_rect.texture = agent_portrait

## Look from the choices on this screen; _last_look only fills the keys not chosen here
## (skin, eyes, outfitColor, persona ...).
func _current_look() -> Dictionary:
	var raw: Dictionary = _last_look.duplicate()
	raw.erase("hair_color")
	raw["body"] = current_body
	raw["outfit"] = current_outfit
	raw["face"] = current_face
	raw["hair"] = current_hair
	raw["hairColor"] = current_hair_color_id
	if not raw.has("persona"):
		raw["persona"] = current_persona
	return AgentLookCompositor.normalize(raw)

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
	# Build the pickers each time the card is shown, with every list closed.
	custom_card.visibility_changed.connect(func():
		if custom_card.visible:
			_open_picker = ""
			_queue_rebuild()
	)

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
## SKIP SETUP: fill in only what was not done yet. Names already typed and a look already
## chosen are kept. The age is stored as "unknown" (never a made-up age).
func debug_quick_start() -> void:
	_capture_typed_name()
	if op_name.strip_edges() == "":
		op_name = DEFAULT_OP_NAME
	if ag_name.strip_edges() == "":
		ag_name = DEFAULT_AGENT_NAME
	if _last_look.is_empty():
		# No look picked yet: make a random one (same as before).
		current_body = "male" if randf() > 0.5 else "base"
		current_outfit = "m_combat" if current_body == "male" else "f_combat"
		current_face = "bright"
		current_hair = "spiky"
		var hair_cols: Array = AgentLookCompositor.list_for("hairColor")
		if not hair_cols.is_empty():
			current_hair_color_id = str(hair_cols.pick_random().get("id", "midnight"))
	if not _persona_picked:
		current_persona = "Brave"
	var age := str(answers.get("age", AGE_UNKNOWN))
	if not (age in [AGE_YOUNG, "13 - 17", "18+"]):
		age = AGE_UNKNOWN
	answers = {
		"age": age,
		"gender": "♂" if current_body == "male" else "♀",
		"interest": str(answers.get("interest", "Gaming")),
		"persona": current_persona
	}
	_on_port_in_action_pressed()

func _on_skip_pressed() -> void:
	if _skip_in_progress or port_in_action_btn.disabled:
		return
	SoundManager.play_confirm()
	_skip_in_progress = true
	_capture_typed_name()
	var age := str(answers.get("age", AGE_UNKNOWN))
	if age in [AGE_YOUNG, "13 - 17", "18+"] or current_step == Step.AGE_PARENT_NOTE:
		_finish_quick_start()   # age known, or the note is already on screen
		return
	# Age not asked yet ("unknown"): show the same parent / privacy note as for "12 or under" first.
	# Clear the screen so only the note shows; one more tap finishes the skip.
	skip_btn.visible = false
	input_hbox.visible = false
	name_input.release_focus()
	DisplayServer.virtual_keyboard_hide()
	choice_container.visible = false
	action_prompt_btn.visible = false
	port_in_action_btn.visible = false
	custom_card.visible = false
	current_step = Step.SKIP_NOTE
	_show_speaker("iris")
	_type_line("Skipping setup. Please play with a [color=#ffd700]parent or guardian[/color] nearby. Never type your full name, address, school or passwords here.")

func _finish_quick_start() -> void:
	debug_quick_start()

## A name still in the text box (typed, but CONFIRM not pressed yet) counts as typed.
func _capture_typed_name() -> void:
	if not input_hbox.visible:
		return
	var typed := name_input.text.strip_edges()
	if typed == "":
		return
	if current_step == Step.NAME_OP:
		op_name = typed
	elif current_step == Step.NAME_AGENT:
		ag_name = typed
