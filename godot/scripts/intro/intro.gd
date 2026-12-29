extends Control
class_name IntroCutscene

## Standalone 3D Cinematic Intro Cutscene (6-panel 3D Lore Diorama + 2.5D Iris Chamber).
## Uses Intro3DStage (SubViewport) + CharacterPortrait via CharacterManager.

signal intro_finished
signal intro_skipped

const PRE_INTRO_SHEET: Texture2D = preload("res://assets/sprites/scenes/pre_intro.png")
const PRE_INTRO_PANEL_W: float = 160.0
const PRE_INTRO_PANEL_H: float = 180.0

enum Phase { LORE_PROLOGUE, IRIS_INTRO, DONE }

@onready var background: ColorRect = %Background
@onready var stage_3d_container: SubViewportContainer = %Stage3DContainer
@onready var stage_3d_viewport: SubViewport = %Stage3DViewport
@onready var stage_3d: Node3D = %Intro3DStage

@onready var prologue_frame: Control = %PrologueFrame
@onready var prologue_env_fx: PrologueEnvFX = %PrologueEnvFX
@onready var prologue_fx_rect: ColorRect = %PrologueFX
@onready var prologue_bottom_fade: TextureRect = %PrologueBottomFade
@onready var prologue_dim: ColorRect = %PrologueDim

@onready var letterbox_top: ColorRect = %LetterboxTop
@onready var letterbox_bottom: ColorRect = %LetterboxBottom
@onready var header_tag: Label = %HeaderTag
@onready var skip_btn: Button = %SkipButton
@onready var prologue_dots: HBoxContainer = %PrologueDots

@onready var dialogue_box: PanelContainer = %DialogueBox
@onready var portrait_box: PanelContainer = %PortraitBox
@onready var portrait: CharacterPortrait = %CharacterPortrait
@onready var speaker_name: Label = %SpeakerName
@onready var speaker_role: Label = %SpeakerRole
@onready var dialogue_text: RichTextLabel = %DialogueText
@onready var tap_hint: Label = %TapHint

var _phase: Phase = Phase.LORE_PROLOGUE
var _step_idx: int = 0
var _is_typing: bool = false
var _is_transitioning: bool = false
var _last_advance_ms: int = 0
var _flow_gen: int = 0
var _panels_cache: Dictionary = {}
var _dot_nodes: Array[Panel] = []
var _fx_mat: ShaderMaterial = null

var _prologue_tween: Tween = null
var _fx_tween: Tween = null
var _shake_tween: Tween = null
var _tap_hint_tween: Tween = null


func _ready() -> void:
	_fx_mat = prologue_fx_rect.material as ShaderMaterial
	_collect_dots()

	prologue_env_fx.lightning_flash.connect(_on_lightning_flash)
	skip_btn.pressed.connect(_on_skip_pressed)
	background.gui_input.connect(_on_surface_gui_input)
	dialogue_box.gui_input.connect(_on_surface_gui_input)
	resized.connect(_position_elements)
	_position_elements()

	if get_tree().current_scene == self:
		start_intro()


func start_intro() -> void:
	_flow_gen += 1
	_phase = Phase.LORE_PROLOGUE
	_step_idx = 0
	_is_typing = false
	_is_transitioning = false
	_last_advance_ms = Time.get_ticks_msec() + 350
	visible = true
	modulate.a = 1.0

	_kill_tweens()
	DialogueManager.stop_typewriter(dialogue_text)
	prologue_env_fx.clear_all()
	_reset_fx_uniforms()
	stage_3d.reset_all()

	var gfx := Global.get_graphics_profile()
	stage_3d_viewport.scaling_3d_scale = float(gfx.get("render_scale", 1.0))
	stage_3d_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	prologue_frame.visible = true
	prologue_frame.position = Vector2.ZERO
	prologue_dim.visible = true
	prologue_dim.color = Color(0, 0, 0, 1)
	prologue_dots.visible = true
	portrait_box.visible = false

	letterbox_top.offset_bottom = 28.0
	letterbox_bottom.offset_top = -18.0
	_position_elements()

	SoundManager.start_intro_bgm()
	_play_prologue_step(0)


func _collect_dots() -> void:
	_dot_nodes.clear()
	for ch in prologue_dots.get_children():
		if ch is Panel:
			var dot := ch as Panel
			var sb := dot.get_theme_stylebox("panel")
			if sb is StyleBoxFlat:
				dot.add_theme_stylebox_override("panel", sb.duplicate())
			_dot_nodes.append(dot)


func _position_elements() -> void:
	var vp := get_viewport_rect().size
	var dbox_h := 260.0
	var dbox_top := vp.y - 32.0 - dbox_h
	var art_h := maxf(240.0, dbox_top + 64.0)

	stage_3d_container.position = Vector2.ZERO
	stage_3d_container.size = Vector2(vp.x, art_h)

	prologue_frame.position = Vector2.ZERO
	prologue_frame.size = Vector2(vp.x, art_h)
	prologue_env_fx.position = Vector2.ZERO
	prologue_env_fx.size = Vector2(vp.x, art_h)
	prologue_fx_rect.position = Vector2.ZERO
	prologue_fx_rect.size = Vector2(vp.x, art_h)

	var fade_h := minf(200.0, art_h * 0.42)
	prologue_bottom_fade.position = Vector2(0.0, art_h - fade_h)
	prologue_bottom_fade.size = Vector2(vp.x, fade_h)

	prologue_dots.position = Vector2(0.0, dbox_top - 16.0)
	prologue_dots.size = Vector2(vp.x, 10.0)


func _get_panel_tex(panel_idx: int) -> Texture2D:
	if _panels_cache.has(panel_idx):
		return _panels_cache[panel_idx]
	var at := AtlasTexture.new()
	at.atlas = PRE_INTRO_SHEET
	at.region = Rect2(float(panel_idx) * PRE_INTRO_PANEL_W, 0.0, PRE_INTRO_PANEL_W, PRE_INTRO_PANEL_H)
	_panels_cache[panel_idx] = at
	return at


func _play_prologue_step(idx: int) -> void:
	var lines := DialogueManager.get_lines("intro_prologue")
	var entry: Dictionary = lines[idx]
	header_tag.text = str(entry["tag"])
	header_tag.modulate.a = 0.2
	create_tween().tween_property(header_tag, "modulate:a", 1.0, 0.25)

	speaker_name.text = "SYSTEM ARCHIVE"
	speaker_name.add_theme_color_override("font_color", Color(0.55, 0.85, 1.0))
	speaker_role.text = "[NET 2.0 HISTORICAL LOG]"
	portrait_box.visible = false
	_update_dots(idx)

	var panel_idx: int = int(entry.get("panel", idx))
	var next_tex := _get_panel_tex(panel_idx)
	var target_dark := float(entry.get("darkness", 0.35))
	var line_text := str(entry["text"])
	var spk := str(entry.get("speaker", "iris"))
	var md := str(entry.get("mood", "prologue"))
	var spd := str(entry.get("speed", "prologue"))
	var gen := _flow_gen

	if _prologue_tween and _prologue_tween.is_valid():
		_prologue_tween.kill()
	if _fx_tween and _fx_tween.is_valid():
		_fx_tween.kill()
	_reset_fx_uniforms()

	if idx == 0:
		prologue_dim.color = Color(0, 0, 0, 1)
		stage_3d.set_prologue_panel(panel_idx, next_tex, false)
		prologue_env_fx.clear_all()
		_type_line(line_text, spk, md, spd, false)
		_prologue_tween = create_tween()
		_prologue_tween.tween_property(prologue_dim, "color:a", target_dark, 1.20).set_trans(Tween.TRANS_SINE)
		return

	DialogueManager.stop_typewriter(dialogue_text)
	dialogue_text.text = ""
	_set_tap_hint_visible(false)
	_is_typing = false
	_is_transitioning = (idx >= 2)

	match idx:
		1:
			stage_3d.set_prologue_panel(panel_idx, next_tex, true)
			prologue_env_fx.clear_all()
			_type_line(line_text, spk, md, spd, false)
			_prologue_tween = create_tween()
			_prologue_tween.tween_property(prologue_dim, "color:a", target_dark, 0.75)
		2:
			SoundManager.play_sfx("impact_heavy", 0.55, -6.0)
			stage_3d.shake_camera(0.95, 0.30)
			_shake_prologue(5.0, 0.30)
			_fx_mat.set_shader_parameter("glitch_amount", 0.85)
			_fx_mat.set_shader_parameter("aberration", 0.035)
			_fx_mat.set_shader_parameter("flash_color", Color(1.0, 0.15, 0.25, 1.0))
			_fx_mat.set_shader_parameter("flash_amount", 0.45)
			_prologue_tween = create_tween()
			_prologue_tween.tween_interval(0.14)
			_prologue_tween.tween_callback(func():
				if gen != _flow_gen: return
				stage_3d.set_prologue_panel(panel_idx, next_tex, false)
				prologue_dim.color.a = target_dark
				prologue_env_fx.clear_all()
				_type_line(line_text, spk, md, spd, false)
			)
			_fx_tween = create_tween().set_parallel(true)
			_fx_tween.tween_interval(0.14)
			_fx_tween.chain().tween_method(func(v: float): _fx_mat.set_shader_parameter("glitch_amount", v), 0.85, 0.07, 0.45)
			_fx_tween.tween_method(func(v: float): _fx_mat.set_shader_parameter("aberration", v), 0.035, 0.004, 0.45)
			_fx_tween.tween_method(func(v: float): _fx_mat.set_shader_parameter("flash_amount", v), 0.45, 0.0, 0.35)
		3:
			_prologue_tween = create_tween()
			_prologue_tween.tween_property(prologue_dim, "color:a", 1.0, 0.10)
			_prologue_tween.tween_property(prologue_dim, "color:a", 0.55, 0.07)
			_prologue_tween.tween_property(prologue_dim, "color:a", 1.0, 0.22)
			_prologue_tween.tween_callback(func():
				if gen != _flow_gen: return
				stage_3d.set_prologue_panel(panel_idx, next_tex, false)
				prologue_env_fx.set_panel(panel_idx)
				_type_line(line_text, spk, md, spd, false)
			)
			_prologue_tween.tween_property(prologue_dim, "color:a", target_dark, 0.85).set_trans(Tween.TRANS_SINE)
			_prologue_tween.tween_interval(0.55)
			_prologue_tween.tween_callback(func():
				if gen == _flow_gen:
					prologue_env_fx.trigger_lightning_now()
			)
		4:
			SoundManager.play_sfx("charge_shot", 1.35, -7.0)
			stage_3d.trigger_arc_flash_3d()
			_shake_prologue(3.5, 0.22)
			_fx_mat.set_shader_parameter("flash_color", Color(0.72, 0.96, 1.0, 1.0))
			_prologue_tween = create_tween()
			_prologue_tween.tween_method(func(v: float): _fx_mat.set_shader_parameter("flash_amount", v), 0.0, 0.92, 0.14)
			_prologue_tween.tween_callback(func():
				if gen != _flow_gen: return
				stage_3d.set_prologue_panel(panel_idx, next_tex, false)
				prologue_env_fx.clear_all()
				prologue_dim.color.a = target_dark
				_type_line(line_text, spk, md, spd, false)
			)
			_prologue_tween.tween_method(func(v: float): _fx_mat.set_shader_parameter("flash_amount", v), 0.92, 0.0, 0.65).set_trans(Tween.TRANS_SINE)
		_:
			_prologue_tween = create_tween()
			_prologue_tween.tween_property(prologue_dim, "color:a", 1.0, 0.45)
			_prologue_tween.tween_interval(0.18)
			_prologue_tween.tween_callback(func():
				if gen != _flow_gen: return
				stage_3d.set_prologue_panel(panel_idx, next_tex, false)
				prologue_env_fx.clear_all()
				_type_line(line_text, spk, md, spd, false)
			)
			_prologue_tween.tween_property(prologue_dim, "color:a", target_dark, 0.80)


func _begin_iris_intro() -> void:
	_flow_gen += 1
	_kill_tweens()
	DialogueManager.stop_typewriter(dialogue_text)
	if dialogue_text:
		dialogue_text.text = ""
	_phase = Phase.IRIS_INTRO
	_step_idx = 0
	prologue_env_fx.clear_all()
	prologue_frame.visible = false
	prologue_dim.visible = false
	prologue_dots.visible = false

	var lb_tw := create_tween().set_parallel(true)
	lb_tw.tween_property(letterbox_top, "offset_bottom", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	lb_tw.tween_property(letterbox_bottom, "offset_top", 0.0, 0.35).set_trans(Tween.TRANS_SINE)

	header_tag.text = "PULSE PROTOCOL // FIRST AGENT LINK"
	SoundManager.play_advance()
	stage_3d.begin_iris_stage()

	portrait_box.visible = true
	speaker_name.text = "IRIS"
	speaker_name.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	speaker_role.text = "[YOUR GUIDE · PULSE-01]"

	var lines := DialogueManager.get_lines("intro_iris")
	if not lines.is_empty():
		var first: Dictionary = lines[0]
		_type_line(str(first.get("text", "")), "iris", str(first.get("mood", "happy")), str(first.get("speed", "intro")), true)


func _type_line(text_content: String, speaker: String, mood: String, scene_speed: String, use_portrait: bool) -> void:
	_is_transitioning = false
	_is_typing = true
	_set_tap_hint_visible(false)
	if use_portrait:
		portrait.set_iris(mood, true)
	DialogueManager.type_text(dialogue_text, text_content, {
		"speaker": speaker,
		"mood": mood,
		"scene_speed": scene_speed,
		"portrait": portrait if use_portrait else null,
		"on_finished": func():
			_is_typing = false
			_set_tap_hint_visible(true)
	})


func _on_surface_gui_input(event: InputEvent) -> void:
	if not visible or _phase == Phase.DONE:
		return
	var is_tap: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if not is_tap:
		return
	var now_ms := Time.get_ticks_msec()
	if now_ms - _last_advance_ms < 160:
		return
	_last_advance_ms = now_ms
	get_viewport().set_input_as_handled()

	if _is_transitioning:
		return

	if _is_typing:
		DialogueManager.skip_typewriter(dialogue_text)
		_is_typing = false
		_set_tap_hint_visible(true)
		return

	_step_idx += 1
	if _phase == Phase.LORE_PROLOGUE:
		var lines := DialogueManager.get_lines("intro_prologue")
		if _step_idx < lines.size():
			_play_prologue_step(_step_idx)
		else:
			_begin_iris_intro()
	elif _phase == Phase.IRIS_INTRO:
		var lines := DialogueManager.get_lines("intro_iris")
		if _step_idx < lines.size():
			var entry: Dictionary = lines[_step_idx]
			var mood := str(entry.get("mood", "neutral"))
			stage_3d.set_iris_beat(_step_idx)
			_type_line(str(entry.get("text", "")), "iris", mood, str(entry.get("speed", "intro")), true)
		else:
			_finish_intro(false)


func _on_skip_pressed() -> void:
	if _phase == Phase.DONE:
		return
	SoundManager.play_confirm()
	_finish_intro(true)


func _finish_intro(skipped: bool) -> void:
	_phase = Phase.DONE
	_flow_gen += 1
	_kill_tweens()
	DialogueManager.stop_typewriter(dialogue_text)
	prologue_env_fx.clear_all()
	stage_3d.reset_all()
	stage_3d_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

	if get_tree().current_scene == self:
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.25)
		tw.finished.connect(func():
			get_tree().change_scene_to_file("res://scenes/onboarding/character_creator.tscn")
		)
	else:
		if skipped:
			intro_skipped.emit()
		else:
			intro_finished.emit()


func _update_dots(active_idx: int) -> void:
	var accent := Color(0.0, 0.90, 1.0, 1.0)
	if active_idx == 1:
		accent = Color(1.0, 0.84, 0.0, 1.0)
	elif active_idx == 2 or active_idx == 3:
		accent = Color(1.0, 0.16, 0.28, 1.0)
	for i in _dot_nodes.size():
		var dot := _dot_nodes[i]
		var sb := dot.get_theme_stylebox("panel") as StyleBoxFlat
		if i == active_idx:
			dot.custom_minimum_size = Vector2(18, 6)
			if sb: sb.bg_color = accent
		else:
			dot.custom_minimum_size = Vector2(6, 6)
			if sb: sb.bg_color = Color(accent.r, accent.g, accent.b, 0.28)


func _on_lightning_flash(intensity: float, color: Color, shake_px: float) -> void:
	stage_3d.trigger_lightning_3d(intensity, color)
	if _fx_mat:
		_fx_mat.set_shader_parameter("flash_color", color)
		if _fx_tween and _fx_tween.is_valid():
			_fx_tween.kill()
		_fx_tween = create_tween()
		_fx_tween.tween_method(func(v: float): _fx_mat.set_shader_parameter("flash_amount", v), intensity * 0.75, 0.0, 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if shake_px > 0.0:
		_shake_prologue(shake_px, 0.18)


func _shake_prologue(amount: float, duration: float) -> void:
	if _shake_tween and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_tween = create_tween()
	var steps := 6
	var step_dt := duration / float(steps)
	for s in steps:
		var decay := 1.0 - (float(s) / float(steps))
		var off := Vector2(randf_range(-amount, amount), randf_range(-amount, amount)) * decay
		_shake_tween.tween_property(prologue_frame, "position", off, step_dt)
	_shake_tween.tween_property(prologue_frame, "position", Vector2.ZERO, 0.02)


func _set_tap_hint_visible(show_hint: bool) -> void:
	if _tap_hint_tween and _tap_hint_tween.is_valid():
		_tap_hint_tween.kill()
		_tap_hint_tween = null
	tap_hint.visible = show_hint
	if show_hint:
		tap_hint.modulate.a = 1.0
		_tap_hint_tween = create_tween().set_loops()
		_tap_hint_tween.tween_property(tap_hint, "modulate:a", 0.45, 0.75).set_trans(Tween.TRANS_SINE)
		_tap_hint_tween.tween_property(tap_hint, "modulate:a", 1.0, 0.75).set_trans(Tween.TRANS_SINE)
	else:
		tap_hint.modulate.a = 1.0


func _reset_fx_uniforms() -> void:
	if _fx_mat:
		_fx_mat.set_shader_parameter("glitch_amount", 0.0)
		_fx_mat.set_shader_parameter("aberration", 0.0)
		_fx_mat.set_shader_parameter("flash_amount", 0.0)
		_fx_mat.set_shader_parameter("tint_strength", 0.0)


func _kill_tweens() -> void:
	for tw in [_prologue_tween, _fx_tween, _shake_tween, _tap_hint_tween]:
		if tw and tw.is_valid():
			tw.kill()
