extends Control

## Interactive IRIS Spotlight Pause Tutorial Overlay for Tensor Grid battles.
## Dims the background with a crisp 4-rect cutout around the target button or tile,
## shows IRIS's portrait + explanation, and only advances when the player taps the target.

signal step_target_tapped(step_id: String)

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")

var _current_step_id: String = ""
var _target_rect: Rect2 = Rect2()
var _pointer_label: String = "TAP HERE"
var _accent: Color = Color(0.25, 0.90, 1.0)
var _step_title: String = ""
var _confirm_text: String = "ENGAGE"
var _lines: Array = []
var _line_idx: int = 0
var _pulse_t: float = 0.0
var _wrong_tap_timer: float = 0.0
var _hint_hide_timer: float = 0.0

@onready var _card: PanelContainer = get_node_or_null("%IrisTutorialCard")
@onready var _portrait: CharacterPortrait = get_node_or_null("%Portrait")
@onready var _header_lbl: Label = get_node_or_null("%HeaderLbl")
@onready var _step_badge: Label = get_node_or_null("%StepBadge")
@onready var _body_lbl: RichTextLabel = get_node_or_null("%BodyLbl")
@onready var _hint_lbl: Label = get_node_or_null("%HintLbl")
@onready var _continue_lbl: Label = get_node_or_null("%ContinueLbl")
@onready var _confirm_btn: Button = get_node_or_null("%ConfirmBtn")

var _card_sb: StyleBoxFlat = null

func _ready() -> void:
	visible = false
	if _card:
		_card.set_meta("tk_skip", true)
		var base := _card.get_theme_stylebox("panel") as StyleBoxFlat
		if base:
			_card_sb = base.duplicate() as StyleBoxFlat
			_card.add_theme_stylebox_override("panel", _card_sb)
	if _confirm_btn:
		_confirm_btn.pressed.connect(func():
			if not visible or _current_step_id == "":
				return
			SoundManager.play_confirm()
			var sid := _current_step_id
			step_target_tapped.emit(sid)
		)
	resized.connect(_position_card)

func _is_on_final_line() -> bool:
	return _lines.is_empty() or _line_idx >= _lines.size() - 1

func _apply_current_line() -> void:
	var line: Dictionary = _lines[_line_idx] if (_line_idx >= 0 and _line_idx < _lines.size()) else {"speaker": "iris", "text": ""}
	var speaker := str(line.get("speaker", "iris"))
	var face := str(line.get("face", "neutral"))
	var speaker_name := "IRIS"
	var accent_col := _accent
	if speaker == "agent":
		speaker_name = Global.shown_agent_name().to_upper()
		accent_col = CharacterManager.get_accent("active")
		if _portrait:
			_portrait.set_active_agent(face, true)
			_portrait.set_frame_accent(accent_col)
	else:
		if _portrait:
			_portrait.set_iris(face, true)
			_portrait.set_frame_accent(accent_col)

	_wrong_tap_timer = 0.0
	_hint_hide_timer = 0.0
	if _hint_lbl:
		_hint_lbl.visible = false
	if _header_lbl:
		_header_lbl.text = "%s // %s" % [speaker_name, _step_title]
		_header_lbl.add_theme_color_override("font_color", accent_col)
	if _body_lbl:
		_body_lbl.text = DialogueManager.highlight_keywords(str(line.get("text", "")))
	if _card_sb:
		_card_sb.border_color = accent_col

	var on_final := _is_on_final_line()
	if _continue_lbl:
		_continue_lbl.visible = not on_final
	var has_target := (_target_rect.size.x > 1.0 and _target_rect.size.y > 1.0)
	if _confirm_btn:
		_confirm_btn.visible = on_final and (not has_target)
		_confirm_btn.text = _confirm_text

	_position_card()
	call_deferred("_position_card")
	queue_redraw()

func show_step(config: Dictionary) -> void:
	_current_step_id = str(config.get("id", ""))
	var s_idx := int(config.get("step_index", 1))
	var s_tot := int(config.get("step_total", 1))
	_step_title = str(config.get("title", "TENSOR GUIDE"))
	_target_rect = config.get("target_rect", Rect2())
	_pointer_label = str(config.get("pointer_label", "TAP HERE"))
	_accent = config.get("accent", Color(0.25, 0.90, 1.0))
	_confirm_text = str(config.get("confirm_text", "ENGAGE"))

	if config.has("lines") and config["lines"] is Array and not (config["lines"] as Array).is_empty():
		_lines = (config["lines"] as Array).duplicate()
	else:
		_lines = [{"speaker": "iris", "text": str(config.get("body", ""))}]
	_line_idx = 0

	if _step_badge:
		_step_badge.text = "%d / %d" % [s_idx, s_tot]

	visible = true
	_apply_current_line()

func update_target_rect(rect: Rect2) -> void:
	_target_rect = rect
	if visible:
		_position_card()
		queue_redraw()

func hide_overlay() -> void:
	visible = false
	_current_step_id = ""
	_target_rect = Rect2()
	_wrong_tap_timer = 0.0
	_hint_hide_timer = 0.0
	if _portrait:
		_portrait.stop_talking()

func cancel() -> void:
	hide_overlay()

func _position_card() -> void:
	if _card == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var margin_x := 14.0
	var card_w := clampf(size.x - margin_x * 2.0, 260.0, 520.0)
	_card.size.x = card_w
	_card.reset_size()
	var card_h := maxf(_card.size.y, _card.get_combined_minimum_size().y)
	var x := (size.x - card_w) * 0.5
	var y := (size.y - card_h) * 0.5
	var has_target := (_target_rect.size.x > 1.0 and _target_rect.size.y > 1.0)
	if has_target:
		if _target_rect.get_center().y >= size.y * 0.50:
			y = clampf(_target_rect.position.y - card_h - 46.0, 68.0, size.y * 0.44)
		else:
			y = clampf(_target_rect.end.y + 46.0, size.y * 0.52, size.y - card_h - 18.0)
	_card.position = Vector2(x, y)

func _process(delta: float) -> void:
	if not visible:
		return
	_pulse_t += delta
	if _wrong_tap_timer > 0.0:
		_wrong_tap_timer = maxf(0.0, _wrong_tap_timer - delta)
	if _hint_hide_timer > 0.0:
		_hint_hide_timer = maxf(0.0, _hint_hide_timer - delta)
		if _hint_hide_timer <= 0.0 and _hint_lbl:
			_hint_lbl.visible = false
	queue_redraw()

func _draw() -> void:
	if not visible:
		return
	var dim_col := Color(0.01, 0.03, 0.07, 0.78)
	var has_target := _is_on_final_line() and (_target_rect.size.x > 1.0 and _target_rect.size.y > 1.0)
	if not has_target:
		draw_rect(Rect2(Vector2.ZERO, size), dim_col, true)
		return

	var r := _target_rect.grow(6.0).intersection(Rect2(Vector2.ZERO, size))
	# 4-rect spotlight cutout
	if r.position.y > 0.0:
		draw_rect(Rect2(0.0, 0.0, size.x, r.position.y), dim_col, true)
	if r.end.y < size.y:
		draw_rect(Rect2(0.0, r.end.y, size.x, size.y - r.end.y), dim_col, true)
	if r.position.x > 0.0:
		draw_rect(Rect2(0.0, r.position.y, r.position.x, r.size.y), dim_col, true)
	if r.end.x < size.x:
		draw_rect(Rect2(r.end.x, r.position.y, size.x - r.end.x, r.size.y), dim_col, true)

	var pulse := sin(_pulse_t * 6.0) * 0.5 + 0.5
	var border_col := Color(1.0, 0.42, 0.25) if _wrong_tap_timer > 0.0 else _accent
	var glow_col := Color(border_col.r, border_col.g, border_col.b, 0.25 + pulse * 0.30)
	draw_rect(r.grow(3.0), glow_col, false, 6.0)
	draw_rect(r, border_col, false, 3.0)

	# Bouncing pointer arrow + pill label
	var bounce := sin(_pulse_t * 7.5) * 5.0
	var cx := clampf(r.get_center().x, 60.0, size.x - 60.0)
	var above := r.position.y > 90.0
	if above:
		var tip_y := r.position.y - 8.0 + bounce
		var pts := PackedVector2Array([
			Vector2(cx, tip_y),
			Vector2(cx - 10.0, tip_y - 14.0),
			Vector2(cx + 10.0, tip_y - 14.0)
		])
		draw_colored_polygon(pts, border_col)
		if _pointer_label != "":
			var lbl_pos := Vector2(cx - 42.0, tip_y - 22.0)
			draw_string(FONT_MONO, lbl_pos, _pointer_label, HORIZONTAL_ALIGNMENT_CENTER, 84.0, 12, Color.WHITE)
	else:
		var tip_y := r.end.y + 8.0 - bounce
		var pts := PackedVector2Array([
			Vector2(cx, tip_y),
			Vector2(cx - 10.0, tip_y + 14.0),
			Vector2(cx + 10.0, tip_y + 14.0)
		])
		draw_colored_polygon(pts, border_col)
		if _pointer_label != "":
			var lbl_pos := Vector2(cx - 42.0, tip_y + 30.0)
			draw_string(FONT_MONO, lbl_pos, _pointer_label, HORIZONTAL_ALIGNMENT_CENTER, 84.0, 12, Color.WHITE)

func _gui_input(event: InputEvent) -> void:
	if not visible or _current_step_id == "":
		return
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return

	var is_tap := false
	var tap_pos := Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		is_tap = true
		tap_pos = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		is_tap = true
		tap_pos = event.position

	if not is_tap:
		return

	accept_event()
	if not _is_on_final_line():
		SoundManager.play_select()
		_line_idx += 1
		_apply_current_line()
		return

	var has_target := (_target_rect.size.x > 1.0 and _target_rect.size.y > 1.0)
	if not has_target:
		return

	if _target_rect.grow(10.0).has_point(tap_pos):
		SoundManager.play_confirm()
		var sid := _current_step_id
		step_target_tapped.emit(sid)
	else:
		SoundManager.play_prompt_not_ready()
		_wrong_tap_timer = 0.35
		_hint_hide_timer = 1.4
		if _hint_lbl:
			_hint_lbl.visible = true
		queue_redraw()
