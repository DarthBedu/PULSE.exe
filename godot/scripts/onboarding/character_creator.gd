extends Control
class_name CharacterCreator

## Pokemon-Style Continuous Cyber-PET Onboarding & The Trojan Incident
signal customization_completed(config: Dictionary, op_name: String, ag_name: String)
signal port_in_tutorial_requested
signal open_agent_creator_requested

# UI Node References
@onready var _background: ColorRect = %Background
@onready var tech_womb: Control = %TechWomb
@onready var _womb_backdrop: ColorRect = %WombBackdrop
@onready var binary_particles: CPUParticles2D = %BinaryParticles
@onready var spotlight: ColorRect = %Spotlight
@onready var stasis_beam: ColorRect = %StasisBeam
@onready var stasis_floor: ColorRect = %StasisFloor
@onready var floor_rings: ColorRect = %FloorRings
@onready var stage_sprite: Sprite2D = %StageSprite
@onready var _alarm_vignette: ColorRect = %AlarmVignette
@onready var header_tag: Label = %HeaderTag

# Dialogue & Interactive Controls
@onready var dialogue_box: PanelContainer = %DialogueBox
@onready var portrait_box: PanelContainer = %PortraitBox
@onready var _dialogue_portrait: CharacterPortrait = %DialoguePortrait
@onready var speaker_name: Label = %SpeakerName
@onready var speaker_role: Label = %SpeakerRole
@onready var dialogue_text: RichTextLabel = %DialogueText
@onready var input_hbox: HBoxContainer = %InputHBox
@onready var name_input: LineEdit = %NameInput
@onready var input_confirm_btn: Button = %InputConfirmBtn
@onready var choice_container: HFlowContainer = %ChoiceContainer
@onready var action_prompt_btn: Button = %ActionPromptBtn
@onready var port_in_action_btn: Button = %PortInActionBtn
@onready var tap_hint: Label = %TapHint

# Intermission & Skip
@onready var intermission_banner: PanelContainer = %IntermissionBanner
@onready var skip_btn: Button = get_node_or_null("SkipButton")

# Preloaded Assets
const CHOICE_PILL_SCENE: PackedScene = preload("res://scenes/ui/components/modal_choice_pill.tscn")

# State Variables
enum Step {
	LORE_PROLOGUE,
	INTRODUCTION_LINES,
	LOOK_CUSTOMIZATION,
	NAME_OP,
	NAME_AGENT,
	Q_AGE,
	AGE_PARENT_NOTE,
	ASK_NEWS,
	NEWS_BLOCKED_MSG,
	NEWS_BLOCKED_IRIS,
	TROJAN_INTERMISSION,
	PORT_IN_PROMPT,
	SKIP_NOTE
}

var current_step: Step = Step.LORE_PROLOGUE
var INTRODUCTION_sub_step: int = 0
var is_typing: bool = false
var breath_tween: Tween

const DIALOG_H := 300.0

const DEFAULT_OP_NAME := "Player"
const DEFAULT_AGENT_NAME := "Nova"
var op_name: String = DEFAULT_OP_NAME
var ag_name: String = DEFAULT_AGENT_NAME

var selected_character_id: String = AgentRoster.DEFAULT_ID
var current_persona: String = "Friendly"
var _last_look: Dictionary = {}

const AGE_YOUNG := "12 or under"
const AGE_UNKNOWN := "unknown"
var _skip_in_progress: bool = false
var _persona_picked: bool = false
var _agent_emotion: String = "happy"

var answers: Dictionary = {
	"age": "unknown",
	"gender": "♀",
	"persona": "Fiery"
}

var agent_portrait: Texture2D
var agent_full_comp: Texture2D

var _last_advance_ms: int = 0
var _port_in_pulse_tween: Tween = null
var _flow_gen: int = 0
var _womb_tween: Tween = null
var _bounds_cache: Dictionary = {}
var _arrival_tween: Tween = null

var _tap_hint_tween: Tween = null
var _fx_tween: Tween = null
var _shake_tween: Tween = null
var _womb_backdrop_mat: ShaderMaterial = null
var _stage_holo_mat: ShaderMaterial = null
var _alarm_vignette_mat: ShaderMaterial = null
var _trojan_tween: Tween = null
var _portrait_pop_tween: Tween = null
var _last_speaker: String = ""

const PERSONA_LABELS: Dictionary = {
	"matured_tsundere": "Fiery",
	"tactical_strategist": "Clever",
	"steady_stoic": "Calm",
}

func _canon_name_for(cid: String) -> String:
	return str(AgentRoster.get_character(cid).get("name", "Irene"))

func _is_roster_canon_name(n: String) -> bool:
	var low := n.strip_edges().to_lower()
	for entry in AgentRoster.get_all():
		if str(entry.get("name", "")).to_lower() == low:
			return true
	return false

func _persona_for(cid: String) -> String:
	var raw := str(AgentRoster.get_character(cid).get("personality", ""))
	return str(PERSONA_LABELS.get(raw, "Friendly"))

var _iris_speaking: bool = false

func _ready() -> void:
	_connect_controls()
	if _background:
		_background.gui_input.connect(_on_surface_gui_input)
	dialogue_box.gui_input.connect(_on_surface_gui_input)
	resized.connect(_position_elements)
	if tech_womb:
		tech_womb.resized.connect(_position_elements)
	_position_elements()
	if get_tree().current_scene == self:
		start_onboarding()


func start_creator() -> void:
	start_at_agent_select()


func start_at_agent_select() -> void:
	visible = true
	modulate.a = 1.0
	_flow_gen += 1
	_last_look = {}
	_last_advance_ms = 0
	_skip_in_progress = false
	_persona_picked = false
	selected_character_id = Global.get_character_id()
	current_persona = _persona_for(selected_character_id)
	_agent_emotion = "happy"
	answers["age"] = AGE_UNKNOWN
	is_typing = false
	DialogueManager.stop_typewriter(dialogue_text)

	var _old_defaults := ["", "Lan", "Mega", "IRIS.EXE"]
	op_name = DEFAULT_OP_NAME if Global.operator_name in _old_defaults else Global.operator_name
	ag_name = "" if (Global.agent_name in _old_defaults or Global.agent_name == DEFAULT_AGENT_NAME) else Global.agent_name

	if _background:
		_background.color = Color(0.012, 0.02, 0.04, 0.78)

	dialogue_text.text = ""
	dialogue_box.visible = false
	stage_sprite.texture = null
	stage_sprite.visible = false
	header_tag.text = ""
	tech_womb.visible = false
	current_step = Step.LOOK_CUSTOMIZATION
	open_agent_creator_requested.emit()

func _process(delta: float) -> void:
	if not visible:
		return
	
	var win_h = DisplayServer.window_get_size().y
	var vp_h = get_viewport_rect().size.y
	var scale_factor = (vp_h / float(win_h)) if win_h > 0 else 1.0
	var k_raw := 0.0
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		k_raw = float(DisplayServer.virtual_keyboard_get_height())
	var k_height = k_raw * scale_factor
	
	var safe := SheetKit.safe_insets(self)
	var target_bottom = -(safe.w + 36.0)
	if k_height > 60.0 or (input_hbox.visible and name_input.has_focus()):
		target_bottom = -maxf(k_height + 20.0, 260.0)
	if input_hbox.visible:
		var desired_bottom: float = -(vp_h * 0.58)
		var min_top: float = safe.y + 72.0
		var highest_bottom: float = -(vp_h - (min_top + DIALOG_H))
		target_bottom = maxf(desired_bottom, highest_bottom)
	
	dialogue_box.offset_bottom = lerpf(dialogue_box.offset_bottom, target_bottom, delta * 15.0)
	dialogue_box.offset_top = dialogue_box.offset_bottom - DIALOG_H
	if tech_womb:
		var want_womb_a: float = 0.15 if input_hbox.visible else 1.0
		tech_womb.modulate.a = lerpf(tech_womb.modulate.a, want_womb_a, delta * 12.0)
		var want_3d_a: float = 0.25 if input_hbox.visible else 1.0

func _measure_sprite_bounds(tex: Texture2D) -> Vector3:
	if tex == null:
		return Vector3(100.0, 52.0, 0.0)
	var key := str(tex.resource_path)
	if key != "" and _bounds_cache.has(key):
		return _bounds_cache[key]
	var img := tex.get_image()
	if img == null or img.is_empty():
		return Vector3(100.0, 52.0, 0.0)
	if img.is_compressed():
		img.decompress()
	var used := img.get_used_rect()
	if used.size.y <= 0:
		return Vector3(100.0, 52.0, 0.0)
	var center_off_x := (float(used.position.x) + float(used.size.x) * 0.5) - float(tex.get_width()) * 0.5
	var res := Vector3(float(used.size.y), float(used.position.y + used.size.y) - float(tex.get_height()) * 0.5, center_off_x)
	if key != "":
		_bounds_cache[key] = res
	return res

func _position_elements() -> void:
	var vp_size := tech_womb.size if (tech_womb and tech_womb.size.x > 0.0 and tech_womb.size.y > 0.0) else get_viewport_rect().size
	var safe := SheetKit.safe_insets(self)
	if skip_btn:
		skip_btn.offset_top = safe.y + 10.0
		skip_btn.offset_bottom = safe.y + 62.0
		skip_btn.offset_right = -(16.0 + safe.z)
		skip_btn.offset_left = -(128.0 + safe.z)
	if header_tag:
		header_tag.offset_left = 16.0 + safe.x
		header_tag.offset_right = -(140.0 + safe.z)
		header_tag.offset_top = safe.y + 10.0
		header_tag.offset_bottom = safe.y + 62.0
	if intermission_banner:
		intermission_banner.offset_top = safe.y + 72.0
		intermission_banner.offset_bottom = safe.y + 152.0
		intermission_banner.offset_left = 16.0 + safe.x
		intermission_banner.offset_right = -(16.0 + safe.z)
	var cx = vp_size.x * 0.5
	var dbox_top = vp_size.y - (safe.w + 36.0) - DIALOG_H
	var stage_top: float = safe.y + 72.0
	var feet_y: float = dbox_top - 16.0
	var b: Vector3 = _measure_sprite_bounds(stage_sprite.texture)
	var vis_h := maxf(48.0, b.x)
	var feet_off := b.y
	var room := maxf(64.0, feet_y - stage_top - 14.0)
	var s: float = clampf(floorf((room / vis_h) * 4.0) / 4.0, 1.75, 3.5)
	var k: float = s / 2.5
	var cy: float = feet_y - feet_off * s
	var sprite_h: float = vis_h * s
	
	stage_sprite.centered = true
	stage_sprite.position = Vector2(cx - b.z * s, cy)
	stage_sprite.scale = Vector2(s, s)
	
	spotlight.position = Vector2(cx - 150 * k, feet_y - sprite_h - 48.0)
	spotlight.size = Vector2(300 * k, sprite_h + 64.0)
	stasis_beam.position = Vector2(cx - 80 * k, feet_y - sprite_h - 24.0)
	stasis_beam.size = Vector2(160 * k, sprite_h + 24.0)
	stasis_floor.size = Vector2(260.0 * k, 64.0 * k)
	stasis_floor.position = Vector2(cx - 130.0 * k, feet_y - 26.0 * k)
	stasis_floor.pivot_offset = stasis_floor.size * 0.5
	binary_particles.position = Vector2(cx, feet_y + 12.0)
	if visible and tech_womb.visible:
		_start_breathing(stage_sprite)

func start_onboarding() -> void:
	visible = true
	modulate.a = 1.0
	_flow_gen += 1
	current_step = Step.LORE_PROLOGUE
	_last_look = {}
	_last_advance_ms = 0
	_skip_in_progress = false
	_persona_picked = false
	selected_character_id = Global.get_character_id()
	current_persona = _persona_for(selected_character_id)
	_agent_emotion = "happy"
	answers["age"] = AGE_UNKNOWN
	is_typing = false
	DialogueManager.stop_typewriter(dialogue_text)
	if _womb_tween:
		_womb_tween.kill()
		_womb_tween = null
	if _port_in_pulse_tween:
		_port_in_pulse_tween.kill()
		_port_in_pulse_tween = null
	if _arrival_tween:
		_arrival_tween.kill()
		_arrival_tween = null
	if _fx_tween and _fx_tween.is_valid():
		_fx_tween.kill()
		_fx_tween = null
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
		_shake_tween = null
	if _trojan_tween and _trojan_tween.is_valid():
		_trojan_tween.kill()
		_trojan_tween = null
	if _womb_backdrop_mat:
		_womb_backdrop_mat.set_shader_parameter("alarm_mix", 0.0)
	if _stage_holo_mat:
		_stage_holo_mat.set_shader_parameter("reveal", 1.0)
		_stage_holo_mat.set_shader_parameter("holo_mix", 0.0)
		_stage_holo_mat.set_shader_parameter("jam_amount", 0.0)
	if _alarm_vignette:
		_alarm_vignette.visible = false
	if tech_womb:
		tech_womb.position = Vector2.ZERO
	_last_speaker = ""
	dialogue_box.visible = true
	stage_sprite.visible = true
	var safe := SheetKit.safe_insets(self)
	dialogue_box.offset_bottom = -(safe.w + 36.0)
	dialogue_box.offset_top = dialogue_box.offset_bottom - DIALOG_H
	
	_position_elements()
	
	var _old_defaults := ["", "Lan", "Mega", "IRIS.EXE"]
	op_name = DEFAULT_OP_NAME if Global.operator_name in _old_defaults else Global.operator_name
	ag_name = "" if (Global.agent_name in _old_defaults or Global.agent_name == DEFAULT_AGENT_NAME) else Global.agent_name

	intermission_banner.visible = false
	intermission_banner.modulate.a = 1.0
	intermission_banner.position.x = 0.0
	if _background:
		_background.color = Color(0.012, 0.02, 0.04, 1.0)
	binary_particles.speed_scale = 1.0
	SoundManager.start_intro_bgm()
	input_hbox.visible = false
	name_input.text = ""
	choice_container.visible = false
	action_prompt_btn.visible = false
	action_prompt_btn.disabled = false
	port_in_action_btn.visible = false
	port_in_action_btn.disabled = false
	port_in_action_btn.modulate = Color.WHITE

	# Start in the darkened Old Net / Net 2.0 map prologue
	tech_womb.visible = false

	call_deferred("_position_elements")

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
	if input_hbox.visible or choice_container.visible or action_prompt_btn.visible or port_in_action_btn.visible:
		return
	if is_typing:
		DialogueManager.skip_typewriter(dialogue_text)
		is_typing = false
		_set_tap_hint_visible(true)
	else:
		_progress_flow()

func _progress_flow() -> void:
	match current_step:
		Step.LORE_PROLOGUE, Step.INTRODUCTION_LINES:
			_enter_tech_womb()
		Step.AGE_PARENT_NOTE:
			_enter_ask_news()
		Step.SKIP_NOTE:
			_finish_quick_start()
		Step.NEWS_BLOCKED_MSG:
			current_step = Step.NEWS_BLOCKED_IRIS
			_show_speaker("iris")
			var b := DialogueManager.get_intro_beat("news_blocked_iris", op_name, ag_name)
			_type_line(str(b["text"]), str(b["speaker"]), str(b["mood"]), str(b["speed"]))
		Step.NEWS_BLOCKED_IRIS:
			_trigger_trojan_intermission()

func _sanitize_name(raw: String, fallback: String) -> String:
	var cleaned := raw.strip_edges().replace("[", "").replace("]", "")
	if cleaned.length() > 16:
		cleaned = cleaned.substr(0, 16)
	return cleaned if cleaned != "" else fallback

func _show_input(placeholder: String, default_text: String, prefill: bool = false) -> void:
	tap_hint.visible = false
	input_hbox.visible = true
	name_input.max_length = 16
	name_input.clear_button_enabled = true
	name_input.placeholder_text = placeholder
	if prefill:
		name_input.text = default_text
	else:
		name_input.text = "" if default_text in [DEFAULT_OP_NAME, DEFAULT_AGENT_NAME] else default_text
	name_input.grab_focus()

func _on_input_confirmed() -> void:
	if not input_hbox.visible:
		return
	SoundManager.play_confirm()
	input_hbox.visible = false
	name_input.release_focus()
	DisplayServer.virtual_keyboard_hide()
	
	if current_step == Step.NAME_OP:
		op_name = _sanitize_name(name_input.text, DEFAULT_OP_NAME)
		Global.operator_name = op_name
		Global.player_name = op_name
		current_step = Step.NAME_AGENT
		_show_speaker("iris")
		var b := DialogueManager.get_intro_beat("name_agent", op_name, ag_name)
		_type_line(str(b["text"]), str(b["speaker"]), str(b["mood"]), str(b["speed"]))
		_show_input("Keep %s or rename..." % _canon_name_for(selected_character_id), ag_name, true)
	elif current_step == Step.NAME_AGENT:
		ag_name = _sanitize_name(name_input.text, _canon_name_for(selected_character_id))
		Global.agent_name = ag_name
		Global.persona_name = ag_name
		current_step = Step.Q_AGE
		_ask_age()

func _enter_tech_womb() -> void:
	current_step = Step.LOOK_CUSTOMIZATION
	var gen := _flow_gen
	header_tag.text = "INITIALIZING AGENT MATRIX..."
	SoundManager.play_advance()

	if _womb_tween and _womb_tween.is_valid():
		_womb_tween.kill()
	_womb_tween = create_tween()
	_womb_tween.tween_property(stasis_beam, "modulate:a", 0.7, 0.4)
	_womb_tween.tween_property(binary_particles, "speed_scale", 2.0, 0.4)
	
	_womb_tween.finished.connect(func():
		if gen != _flow_gen or current_step != Step.LOOK_CUSTOMIZATION or not visible:
			return
		open_agent_creator_requested.emit()
	)

func resume_after_customization(look_dict: Dictionary) -> void:
	selected_character_id = AgentRoster.infer_id_from_legacy_look(look_dict)
	_last_look = look_dict.duplicate()
	_last_look["character_id"] = selected_character_id
	current_persona = _persona_for(selected_character_id)
	_persona_picked = true

	var canon := _canon_name_for(selected_character_id)
	if ag_name == "" or ag_name == DEFAULT_AGENT_NAME or _is_roster_canon_name(ag_name):
		ag_name = canon
	Global.agent_name = ag_name
	Global.persona_name = ag_name

	current_step = Step.NAME_OP
	dialogue_box.visible = true
	tech_womb.visible = false
	stage_sprite.visible = false
	var accent: Color = AgentRoster.get_character(selected_character_id).get("accent", Color(0.2, 0.85, 1.0))
	header_tag.text = "PULSE PROTOCOL // PARTNER LINK"
	_agent_emotion = "happy"
	_apply_stage_palette(false, accent)
	_update_composite_avatar()
	_start_breathing(stage_sprite)
	_show_speaker("agent")
	var greeting: String = DialogueManager.get_agent_greeting(selected_character_id, ag_name)
	_type_line(greeting, "agent", "happy", "intro")
	_show_input("Pick a nickname — no real name", op_name, false)

func _ask_age() -> void:
	_show_speaker("iris")
	var b := DialogueManager.get_intro_beat("ask_age", op_name, ag_name)
	_type_line(str(b["text"]), str(b["speaker"]), str(b["mood"]), str(b["speed"]))
	_show_choices([AGE_YOUNG, "13 - 17", "18+"], func(choice):
		answers["age"] = choice
		answers["gender"] = "♂" if selected_character_id == "rook" else "♀"
		answers["persona"] = current_persona
		if choice == AGE_YOUNG:
			current_step = Step.AGE_PARENT_NOTE
			_show_speaker("iris")
			var nb := DialogueManager.get_intro_beat("age_parent_note", op_name, ag_name)
			_type_line(str(nb["text"]), str(nb["speaker"]), str(nb["mood"]), str(nb["speed"]))
			return
		_enter_ask_news()
	)

func _enter_ask_news() -> void:
	current_step = Step.ASK_NEWS
	header_tag.text = "PULSE PROTOCOL // LINK TEST"
	_show_speaker("iris")
	var b := DialogueManager.get_intro_beat("ask_news", op_name, ag_name)
	_type_line(str(b["text"]), str(b["speaker"]), str(b["mood"]), str(b["speed"]))
	_show_action_button("ASK %s: \"WHAT'S THE NEWS TODAY?\"" % ag_name.to_upper())

func _show_choices(choices: Array, on_select: Callable) -> void:
	tap_hint.visible = false
	choice_container.visible = true
	for child in choice_container.get_children():
		choice_container.remove_child(child)
		child.queue_free()

	for c in choices:
		var btn := CHOICE_PILL_SCENE.instantiate()
		choice_container.add_child(btn)
		btn.call("setup", str(c))
		btn.connect("choice_picked", func(picked: String):
			SoundManager.play_confirm()
			choice_container.visible = false
			on_select.call(picked)
		)

func _show_action_button(text: String) -> void:
	tap_hint.visible = false
	action_prompt_btn.visible = true
	action_prompt_btn.text = text

func _on_action_prompt_pressed() -> void:
	SoundManager.play_confirm()
	action_prompt_btn.visible = false
	current_step = Step.NEWS_BLOCKED_MSG
	_agent_emotion = "surprised"
	_show_speaker("agent")
	var b := DialogueManager.get_intro_beat("news_blocked_agent", op_name, ag_name)
	_type_line(str(b["text"]), str(b["speaker"]), str(b["mood"]), str(b["speed"]))

func _trigger_trojan_intermission() -> void:
	current_step = Step.TROJAN_INTERMISSION
	var gen := _flow_gen
	SoundManager.play_trojan_alarm()
	_shake_node(tech_womb, 7.5, 0.45)

	_apply_stage_palette(false, Color(1.0, 0.14, 0.24))
	binary_particles.speed_scale = 2.6
	if _womb_backdrop_mat:
		_womb_backdrop_mat.set_shader_parameter("alarm_mix", 1.0)
	if _alarm_vignette and _alarm_vignette_mat:
		_alarm_vignette.visible = true
		_alarm_vignette_mat.set_shader_parameter("fx_color", Color(1.0, 0.12, 0.22, 1.0))
		_alarm_vignette_mat.set_shader_parameter("flash_intensity", 0.0)
		if _trojan_tween and _trojan_tween.is_valid():
			_trojan_tween.kill()
		_trojan_tween = create_tween().set_loops()
		_trojan_tween.tween_method(func(v: float): _alarm_vignette_mat.set_shader_parameter("vignette_intensity", v), 0.35, 0.78, 0.38).set_trans(Tween.TRANS_SINE)
		_trojan_tween.tween_method(func(v: float): _alarm_vignette_mat.set_shader_parameter("vignette_intensity", v), 0.78, 0.35, 0.38).set_trans(Tween.TRANS_SINE)
	if _stage_holo_mat:
		var jam_tw := create_tween()
		jam_tw.tween_method(func(v: float): _stage_holo_mat.set_shader_parameter("jam_amount", v), 0.85, 0.22, 0.45)

	var bg_tw = create_tween().set_loops(3)
	bg_tw.tween_property(_background, "color", Color(0.14, 0.02, 0.03, 0.88), 0.15)
	bg_tw.tween_property(_background, "color", Color(0.012, 0.02, 0.04, 0.78), 0.15)
	
	var safe := SheetKit.safe_insets(self)
	var vp_w := get_viewport_rect().size.x
	intermission_banner.visible = true
	intermission_banner.position.x = -(vp_w + 40.0)
	
	var banner_tw = create_tween()
	banner_tw.tween_property(intermission_banner, "position:x", 16.0 + safe.x, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	banner_tw.finished.connect(func():
		if gen != _flow_gen or current_step != Step.TROJAN_INTERMISSION or not visible:
			return
		_show_speaker("iris")
		var tb := DialogueManager.get_intro_beat("trojan_ready", op_name, ag_name)
		_type_line(str(tb["text"]), str(tb["speaker"]), str(tb["mood"]), str(tb["speed"]))
		
		get_tree().create_timer(0.8).timeout.connect(func():
			if gen != _flow_gen or current_step != Step.TROJAN_INTERMISSION or not visible:
				return
			current_step = Step.PORT_IN_PROMPT
			header_tag.text = "TENSOR GRID TUTORIAL READY"
			tap_hint.visible = false
			if skip_btn:
				skip_btn.visible = false
			port_in_action_btn.text = "PORT IN WITH %s >>" % ag_name.to_upper()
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
	SoundManager.stop_intro_bgm(0.45)
	SoundManager.play_port_in()
	port_in_action_btn.disabled = true
	
	Global.operator_name = op_name
	Global.player_name = op_name
	Global.agent_name = ag_name
	Global.persona_name = ag_name
	
	Global.set_character_id(selected_character_id)
	
	Global.intro_answers = answers.duplicate(true)
	Global.setup_done = true
	SaveManager.save_game()
	Global.setup_completed.emit()

	if _trojan_tween and _trojan_tween.is_valid():
		_trojan_tween.kill()
		_trojan_tween = null
	if _alarm_vignette and _alarm_vignette_mat:
		_alarm_vignette.visible = true
		_alarm_vignette_mat.set_shader_parameter("fx_color", Color(0.55, 0.96, 1.0, 1.0))
		_alarm_vignette_mat.set_shader_parameter("vignette_intensity", 0.0)
		var flash_tw := create_tween()
		flash_tw.tween_method(func(v: float): _alarm_vignette_mat.set_shader_parameter("flash_intensity", v), 0.0, 0.95, 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	if stage_sprite:
		var warp_tw := create_tween().set_parallel(true)
		warp_tw.tween_property(stage_sprite, "scale", Vector2(stage_sprite.scale.x * 0.65, stage_sprite.scale.y * 1.45), 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		warp_tw.tween_property(stage_sprite, "position:y", stage_sprite.position.y - 60.0, 0.30).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)

	var tw = create_tween()
	tw.tween_interval(0.18)
	tw.tween_property(self, "modulate:a", 0.0, 0.25)
	tw.finished.connect(func():
		visible = false
		port_in_tutorial_requested.emit()
	)

func _iris_mood_for(t: String) -> String:
	var low := t.to_lower()
	if "trojan" in low and "!" in t:
		return "surprised"
	if "first boot" in low or "blocking" in low or "eradicate" in low:
		return "worried"
	for w in ["you can see me", "i am [color", "good.", "i like it", "looking sharp", "saved!", "thanks!"]:
		if w in low:
			return "neutral"
	return "neutral"

func _type_line(text_content: String, speaker: String = "", mood: String = "", scene_speed: String = "") -> void:
	var spk := speaker if speaker != "" else ("iris" if current_step == Step.LORE_PROLOGUE else ("iris" if _iris_speaking else "agent"))
	var md := mood if mood != "" else ("prologue" if current_step == Step.LORE_PROLOGUE else "neutral")
	var spd := scene_speed if scene_speed != "" else ("prologue" if current_step == Step.LORE_PROLOGUE else "intro")
	is_typing = true
	_set_tap_hint_visible(false)
	var active_portrait = _dialogue_portrait if (_dialogue_portrait and (portrait_box == null or portrait_box.visible)) else null
	DialogueManager.type_text(dialogue_text, text_content, {
		"speaker": spk,
		"mood": md,
		"scene_speed": spd,
		"portrait": active_portrait,
		"on_finished": func():
			is_typing = false
			if not input_hbox.visible and not choice_container.visible and not action_prompt_btn.visible and not port_in_action_btn.visible:
				_set_tap_hint_visible(true)
	})

func _apply_stage_palette(warm_iris: bool, accent: Color = Color(0.2, 0.85, 1.0)) -> void:
	var col := Color(0.28, 0.88, 1.0) if warm_iris else accent
	if _womb_backdrop_mat:
		_womb_backdrop_mat.set_shader_parameter("accent_color", col)
		_womb_backdrop_mat.set_shader_parameter("alarm_mix", 0.0)
	if _stage_holo_mat:
		_stage_holo_mat.set_shader_parameter("scan_color", col)
	if warm_iris:
		if spotlight: spotlight.color = Color(0.08, 0.28, 0.42, 0.24)
		if stasis_beam: stasis_beam.color = Color(0.14, 0.55, 0.82, 0.20)
		if stasis_floor: stasis_floor.color = Color(0.28, 0.88, 1.0, 0.82)
		if floor_rings: floor_rings.color = Color(0.22, 0.72, 0.95, 0.55)
		if binary_particles: binary_particles.color = Color(0.32, 0.90, 1.0, 0.65)
	else:
		if spotlight: spotlight.color = Color(accent.r * 0.28, accent.g * 0.32, accent.b * 0.42, 0.36)
		if stasis_beam: stasis_beam.color = Color(accent.r * 0.35, accent.g * 0.55, accent.b * 0.85, 0.26)
		if stasis_floor: stasis_floor.color = Color(accent.r, accent.g, accent.b, 0.85)
		if floor_rings: floor_rings.color = Color(accent.r * 0.7, accent.g * 0.7, accent.b * 0.8, 0.55)
		if binary_particles: binary_particles.color = Color(accent.r, accent.g, accent.b, 0.7)

func _show_speaker(who: String) -> void:
	_iris_speaking = (who == "iris")
	if portrait_box:
		portrait_box.visible = true
		if who != _last_speaker:
			_last_speaker = who
			portrait_box.pivot_offset = portrait_box.size * 0.5
			portrait_box.scale = Vector2(0.88, 0.88)
			if _portrait_pop_tween and _portrait_pop_tween.is_valid():
				_portrait_pop_tween.kill()
			_portrait_pop_tween = create_tween()
			_portrait_pop_tween.tween_property(portrait_box, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var p_sb := ThemeKit.unwrap(portrait_box.get_theme_stylebox("panel")) as StyleBoxFlat
	if who == "iris":
		speaker_name.text = "IRIS"
		speaker_name.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		speaker_role.text = "[YOUR GUIDE · PULSE-01]"
		var iris_emo := "happy" if current_step == Step.INTRODUCTION_LINES else ("surprised" if current_step in [Step.NEWS_BLOCKED_IRIS, Step.TROJAN_INTERMISSION, Step.PORT_IN_PROMPT] else "neutral")
		if _dialogue_portrait:
			_dialogue_portrait.set_iris(iris_emo, is_typing)
		if p_sb:
			p_sb.border_color = Color(1.0, 0.82, 0.28, 0.88)
	elif who == "agent":
		speaker_name.text = ag_name.to_upper()
		speaker_name.add_theme_color_override("font_color", Color(0.2, 0.9, 1.0))
		speaker_role.text = "[YOUR AGENT]"
		if _dialogue_portrait:
			_dialogue_portrait.set_character(selected_character_id, _agent_emotion)
			if is_typing:
				_dialogue_portrait.talk()
		if p_sb:
			var acc: Color = CharacterManager.get_accent(selected_character_id)
			p_sb.border_color = Color(acc.r, acc.g, acc.b, 0.85)

func _update_composite_avatar() -> void:
	var cid := AgentRoster.resolve_id(selected_character_id)
	agent_full_comp = CharacterManager.get_model_texture(cid)
	agent_portrait = CharacterManager.get_portrait_texture(cid)

	if current_step >= Step.LOOK_CUSTOMIZATION:
		stage_sprite.texture = agent_full_comp
		_position_elements()
		if speaker_name.text.find(ag_name.to_upper()) != -1 and _dialogue_portrait:
			_dialogue_portrait.set_character(cid, "neutral")

func _start_breathing(node: CanvasItem) -> void:
	if node == null:
		return
	if breath_tween:
		breath_tween.kill()
	var base_y: float = node.position.y
	breath_tween = create_tween().set_loops()
	breath_tween.tween_property(node, "position:y", base_y - 3.0, 1.4).set_trans(Tween.TRANS_SINE)
	breath_tween.tween_property(node, "position:y", base_y + 3.0, 1.4).set_trans(Tween.TRANS_SINE)

func _current_look() -> Dictionary:
	var raw: Dictionary = _last_look.duplicate()
	raw["character_id"] = AgentRoster.resolve_id(selected_character_id)
	if not raw.has("persona"):
		raw["persona"] = current_persona
	return raw

func _connect_controls() -> void:
	input_confirm_btn.pressed.connect(_on_input_confirmed)
	name_input.text_submitted.connect(func(_t): _on_input_confirmed())
	action_prompt_btn.pressed.connect(_on_action_prompt_pressed)
	port_in_action_btn.pressed.connect(_on_port_in_action_pressed)

func debug_quick_start() -> void:
	_capture_typed_name()
	if _last_look.is_empty():
		var ids := AgentRoster.get_ids()
		if not ids.is_empty():
			selected_character_id = ids.pick_random()
	if op_name.strip_edges() == "":
		op_name = DEFAULT_OP_NAME
	if ag_name.strip_edges() == "" or ag_name == DEFAULT_AGENT_NAME:
		ag_name = _canon_name_for(selected_character_id)
	if not _persona_picked:
		current_persona = _persona_for(selected_character_id)
	var age := str(answers.get("age", AGE_UNKNOWN))
	if not (age in [AGE_YOUNG, "13 - 17", "18+"]):
		age = AGE_UNKNOWN
	answers = {
		"age": age,
		"gender": "♂" if selected_character_id == "rook" else "♀",
		"persona": current_persona
	}
	_on_port_in_action_pressed()

func _on_skip_pressed() -> void:
	if _skip_in_progress or port_in_action_btn.disabled:
		return
	SoundManager.play_confirm()
	_skip_in_progress = true
	_flow_gen += 1
	if _womb_tween and _womb_tween.is_valid():
		_womb_tween.kill()
		_womb_tween = null
	if _fx_tween and _fx_tween.is_valid():
		_fx_tween.kill()
		_fx_tween = null
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
		_shake_tween = null
	if _trojan_tween and _trojan_tween.is_valid():
		_trojan_tween.kill()
		_trojan_tween = null
	if _womb_backdrop_mat:
		_womb_backdrop_mat.set_shader_parameter("alarm_mix", 0.0)
	if _stage_holo_mat:
		_stage_holo_mat.set_shader_parameter("reveal", 1.0)
		_stage_holo_mat.set_shader_parameter("holo_mix", 0.0)
		_stage_holo_mat.set_shader_parameter("jam_amount", 0.0)
	if _alarm_vignette:
		_alarm_vignette.visible = false
	if tech_womb:
		tech_womb.position = Vector2.ZERO
	_last_speaker = ""
	_capture_typed_name()
	var age := str(answers.get("age", AGE_UNKNOWN))
	if age in [AGE_YOUNG, "13 - 17", "18+"] or current_step == Step.AGE_PARENT_NOTE:
		_finish_quick_start()
		return
	if skip_btn:
		skip_btn.visible = false
	input_hbox.visible = false
	name_input.release_focus()
	DisplayServer.virtual_keyboard_hide()
	choice_container.visible = false
	action_prompt_btn.visible = false
	port_in_action_btn.visible = false
	current_step = Step.SKIP_NOTE
	_show_speaker("iris")
	var sb := DialogueManager.get_intro_beat("skip_note", op_name, ag_name)
	_type_line(str(sb["text"]), str(sb["speaker"]), str(sb["mood"]), str(sb["speed"]))

func _finish_quick_start() -> void:
	debug_quick_start()

func _capture_typed_name() -> void:
	if not input_hbox.visible:
		return
	var typed := _sanitize_name(name_input.text, "")
	if typed == "":
		return
	if current_step == Step.NAME_OP:
		op_name = typed
	elif current_step == Step.NAME_AGENT:
		ag_name = typed

func _shake_node(target: Control, amount: float, duration: float) -> void:
	if not target:
		return
	var tw := create_tween()
	var steps := 7
	var step_dt := duration / float(steps)
	for s in steps:
		var decay := 1.0 - (float(s) / float(steps))
		var off := Vector2(randf_range(-amount, amount), randf_range(-amount, amount)) * decay
		tw.tween_property(target, "position", off, step_dt)
	tw.tween_property(target, "position", Vector2.ZERO, 0.02)


func _set_tap_hint_visible(show_hint: bool) -> void:
	if not tap_hint:
		return
	if _tap_hint_tween and _tap_hint_tween.is_valid():
		_tap_hint_tween.kill()
		_tap_hint_tween = null
	tap_hint.visible = show_hint
	if show_hint:
		tap_hint.modulate.a = 1.0
		_tap_hint_tween = create_tween().set_loops()
		_tap_hint_tween.tween_property(tap_hint, "modulate:a", 0.45, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_tap_hint_tween.tween_property(tap_hint, "modulate:a", 1.0, 0.75).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		tap_hint.modulate.a = 1.0
