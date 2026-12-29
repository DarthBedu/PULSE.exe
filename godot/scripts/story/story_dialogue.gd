extends Control
class_name StoryDialogueController

signal story_completed(chapter_id: int)
signal sequence_completed(seq_id: String)

@onready var modal_panel: PanelContainer = %PanelContainer
@onready var dialogue_box: PanelContainer = %DialogueBox
@onready var _npc_portrait: CharacterPortrait = %NpcPortrait
@onready var _agent_portrait: CharacterPortrait = %AgentPortrait
@onready var name_label: Label = %SpeakerName
@onready var text_label: RichTextLabel = %DialogueText
@onready var next_button: Button = %NextBtn
@onready var close_button: Button = %CloseBtn
@onready var emotion_label: Label = %EmotionLabel

var _portrait: CharacterPortrait = null
var _has_npc_in_seq: bool = false
var _has_agent_in_seq: bool = false
var _last_npc_who: String = ""
var _active_bust_side: String = "none"

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const FONT_BODY: Font = preload("res://assets/fonts/Barlow-Medium.ttf")

var current_chapter: int = 1
var dialogue_lines: Array = []
var line_index: int = 0
var is_typing: bool = false
var typewriter_tween: Tween = null
var current_full_text: String = ""
var _line_gen: int = 0
var _active_seq_id: String = ""
var _waiting_for_choice: bool = false
var _choice_box: VBoxContainer = null
var _note_panel: PanelContainer = null
var _note_lbl: Label = null
var _active_choices: Array = []

# Story chapters and sequences are stored in DialogueManager (`godot/scripts/core/dialogue_manager.gd`).

func _ready() -> void:
	visible = false
	_portrait = _npc_portrait
	if dialogue_box:
		dialogue_box.set_meta("tk_skip", true)
		dialogue_box.set_meta("modal_opaque", true)
	if close_button:
		close_button.set_meta("tk_skip", true)
	if next_button:
		next_button.set_meta("tk_skip", true)
	if text_label:
		var vsb: VScrollBar = text_label.get_v_scroll_bar()
		if vsb:
			vsb.custom_minimum_size = Vector2(3.0, 0.0)
			vsb.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_ensure_extra_ui()
	if next_button:
		next_button.pressed.connect(_advance_or_complete)
	if close_button:
		close_button.pressed.connect(close)
	if dialogue_box:
		dialogue_box.gui_input.connect(func(ev: InputEvent):
			if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed):
				_advance_or_complete()
		)
	Global.theme_changed.connect(_apply_theme)
	_apply_theme(Global.theme_id)

func _ensure_extra_ui() -> void:
	if dialogue_box == null:
		return
	var vbox := dialogue_box.get_node_or_null("Margin/VBox") as VBoxContainer
	if vbox == null:
		return
	var btn_row := vbox.get_node_or_null("BtnRow") as Node
	var insert_idx: int = btn_row.get_index() if btn_row != null else vbox.get_child_count()

	if _note_panel == null:
		_note_panel = PanelContainer.new()
		_note_panel.name = "SystemNotePanel"
		_note_panel.visible = false
		_note_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var nsb := StyleBoxFlat.new()
		nsb.bg_color = Color(0.08, 0.09, 0.14, 0.94)
		nsb.border_color = Color(0.85, 0.62, 0.28, 0.72)
		nsb.set_border_width_all(1)
		nsb.set_corner_radius_all(5)
		nsb.content_margin_left = 8.0
		nsb.content_margin_right = 8.0
		nsb.content_margin_top = 4.0
		nsb.content_margin_bottom = 4.0
		_note_panel.add_theme_stylebox_override("panel", nsb)
		_note_lbl = Label.new()
		_note_lbl.name = "SystemNoteLbl"
		_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_note_lbl.add_theme_font_override("font", FONT_MONO)
		_note_lbl.add_theme_font_size_override("font_size", 13)
		_note_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.48, 0.95))
		_note_panel.add_child(_note_lbl)
		vbox.add_child(_note_panel)
		vbox.move_child(_note_panel, insert_idx)
		insert_idx += 1

	if _choice_box == null:
		_choice_box = VBoxContainer.new()
		_choice_box.name = "ChoiceBox"
		_choice_box.visible = false
		_choice_box.add_theme_constant_override("separation", 6)
		vbox.add_child(_choice_box)
		vbox.move_child(_choice_box, insert_idx)

func _apply_theme(_theme_id: String) -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.25, 0.85, 0.95))
	var bg: Color = th.get("bg", Color(0.04, 0.05, 0.1))

	if dialogue_box:
		var dsb := StyleBoxFlat.new()
		dsb.bg_color = bg.lerp(Color(0.02, 0.03, 0.06), 0.35)
		dsb.bg_color.a = 0.96
		dsb.border_color = pri.lerp(Color.WHITE, 0.12)
		dsb.set_border_width_all(2)
		dsb.set_corner_radius_all(6)
		dsb.shadow_color = Color(0.01, 0.02, 0.05, 0.78)
		dsb.shadow_size = 12
		dialogue_box.add_theme_stylebox_override("panel", dsb)

	if close_button:
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.09, 0.10, 0.14, 0.96)
		csb.border_color = Color(0.45, 0.52, 0.64, 0.75)
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(4)
		var chsb := csb.duplicate() as StyleBoxFlat
		chsb.bg_color = Color(0.16, 0.18, 0.24, 0.98)
		chsb.border_color = Color(0.75, 0.82, 0.94, 0.95)
		close_button.add_theme_stylebox_override("normal", csb)
		close_button.add_theme_stylebox_override("hover", chsb)
		close_button.add_theme_stylebox_override("pressed", chsb)
		close_button.add_theme_stylebox_override("focus", chsb)

	if next_button:
		var nsb := StyleBoxFlat.new()
		nsb.bg_color = pri.darkened(0.68)
		nsb.bg_color.a = 0.96
		nsb.border_color = pri.lerp(Color.WHITE, 0.15)
		nsb.set_border_width_all(1)
		nsb.set_corner_radius_all(4)
		var nhsb := nsb.duplicate() as StyleBoxFlat
		nhsb.bg_color = pri.darkened(0.48)
		nhsb.bg_color.a = 0.98
		nhsb.border_color = Color.WHITE
		next_button.add_theme_stylebox_override("normal", nsb)
		next_button.add_theme_stylebox_override("hover", nhsb)
		next_button.add_theme_stylebox_override("pressed", nhsb)
		next_button.add_theme_stylebox_override("focus", nhsb)

func play_chapter(chapter_id: int) -> void:
	_active_seq_id = ""
	current_chapter = chapter_id
	line_index = 0
	var ch: Dictionary = DialogueManager.get_chapter(chapter_id)
	dialogue_lines = ch.get("lines", [])
	if dialogue_lines.is_empty():
		return
	_prepare_busts_for_sequence(dialogue_lines)
	visible = true
	SoundManager.play_confirm()
	_show_current_line()

func _advance_or_complete() -> void:
	if is_typing:
		# Immediately finish typing current line
		DialogueManager.skip_typewriter(text_label)
		is_typing = false
		_stop_all_talking()
		SoundManager.play_confirm()
		if not _active_choices.is_empty():
			_show_choices(_active_choices)
		return

	if _waiting_for_choice:
		return

	line_index += 1
	if line_index < dialogue_lines.size():
		_show_current_line()
	else:
		_close_story()

func _hide_choices() -> void:
	_waiting_for_choice = false
	if _choice_box != null:
		_choice_box.visible = false
		for ch in _choice_box.get_children():
			ch.queue_free()
	if next_button != null:
		next_button.visible = true

func _show_choices(choices: Array) -> void:
	_ensure_extra_ui()
	if _choice_box == null or choices.is_empty():
		return
	for ch in _choice_box.get_children():
		ch.queue_free()
	_waiting_for_choice = true
	if next_button != null:
		next_button.visible = false
	for raw_c in choices:
		if not (raw_c is Dictionary):
			continue
		var cdict: Dictionary = raw_c as Dictionary
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0.0, 48.0)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.text = "▸ " + DialogueManager.format_text(str(cdict.get("label", "...")))
		btn.add_theme_font_override("font", FONT_BODY)
		btn.add_theme_font_size_override("font_size", 14)
		btn.add_theme_color_override("font_color", Color(0.96, 0.94, 0.92, 1.0))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 0.88, 0.56, 1.0))
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.11, 0.12, 0.18, 0.96)
		csb.border_color = Color(0.85, 0.64, 0.30, 0.78)
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(6)
		csb.content_margin_left = 10.0
		csb.content_margin_right = 10.0
		csb.content_margin_top = 6.0
		csb.content_margin_bottom = 6.0
		var hsb := csb.duplicate() as StyleBoxFlat
		hsb.bg_color = Color(0.17, 0.18, 0.25, 0.98)
		hsb.border_color = Color(1.0, 0.82, 0.44, 0.95)
		btn.add_theme_stylebox_override("normal", csb)
		btn.add_theme_stylebox_override("hover", hsb)
		btn.add_theme_stylebox_override("pressed", hsb)
		btn.pressed.connect(_pick_choice.bind(cdict))
		_choice_box.add_child(btn)
	_choice_box.visible = true

func _pick_choice(choice_dict: Dictionary) -> void:
	SoundManager.play_select()
	if choice_dict.has("flag_set"):
		Global.p2[str(choice_dict["flag_set"])] = true
	_active_choices = []
	_hide_choices()
	var raw_reply = choice_dict.get("reply", [])
	if raw_reply is Array:
		var reply_arr: Array = raw_reply as Array
		for i in range(reply_arr.size()):
			dialogue_lines.insert(line_index + 1 + i, reply_arr[i])
	line_index += 1
	if line_index < dialogue_lines.size():
		_show_current_line()
	else:
		_close_story()

func _prepare_busts_for_sequence(lines: Array) -> void:
	_has_npc_in_seq = false
	_has_agent_in_seq = false
	_last_npc_who = ""
	_active_bust_side = "none"
	var first_npc: String = ""
	for raw_l in lines:
		if not (raw_l is Dictionary):
			continue
		var ld: Dictionary = raw_l as Dictionary
		if bool(ld.get("no_portrait", false)):
			continue
		var rw: String = str(ld.get("who", ""))
		if rw in ["IRIS.EXE", "AGENT"]:
			_has_agent_in_seq = true
		elif rw == "IRIS":
			_has_npc_in_seq = true
			if first_npc == "":
				first_npc = rw
		else:
			var info: Dictionary = CharacterManager.get_npc_portrait_info(rw)
			if not info.is_empty() and info.get("texture", null) != null:
				_has_npc_in_seq = true
				if first_npc == "":
					first_npc = rw

	if _npc_portrait:
		_npc_portrait.visible = _has_npc_in_seq
		_npc_portrait.stop_talking()
		if _has_npc_in_seq and first_npc != "":
			_last_npc_who = first_npc
			_npc_portrait.set_frame_visible(false)
			if first_npc == "IRIS":
				_npc_portrait.set_iris("neutral", false)
				_npc_portrait.set_flip_h(true)
			else:
				var fi: Dictionary = CharacterManager.get_npc_portrait_info(first_npc)
				_npc_portrait.set_custom_texture(fi["texture"] as Texture2D, fi["accent"] as Color, fi.get("talk_sheet", null) as Texture2D, false)
				_npc_portrait.set_flip_h(not bool(fi.get("faces_right", false)))
		_snap_bust_state(_npc_portrait, false)

	if _agent_portrait:
		# Show listening Agent bust on the right whenever an NPC/IRIS or Agent appears in sequence
		var show_agent: bool = _has_agent_in_seq or _has_npc_in_seq
		_agent_portrait.visible = show_agent
		_agent_portrait.stop_talking()
		if show_agent:
			_agent_portrait.set_frame_visible(false)
			_agent_portrait.set_active_agent("neutral", false)
			_agent_portrait.set_flip_h(false)
		_snap_bust_state(_agent_portrait, false)

func _snap_bust_state(p: CharacterPortrait, active: bool) -> void:
	if p == null:
		return
	p.pivot_offset = Vector2(p.custom_minimum_size.x * 0.5, p.custom_minimum_size.y)
	p.scale = Vector2(1.12, 1.12) if active else Vector2(0.84, 0.84)
	p.modulate = Color.WHITE if active else Color(0.45, 0.48, 0.56, 0.92)

func _focus_bust(p: CharacterPortrait, active: bool) -> void:
	if p == null or not p.visible:
		return
	p.pivot_offset = Vector2(p.custom_minimum_size.x * 0.5, p.custom_minimum_size.y)
	var target_scale := Vector2(1.12, 1.12) if active else Vector2(0.84, 0.84)
	var target_mod := Color.WHITE if active else Color(0.45, 0.48, 0.56, 0.92)
	var tw := p.create_tween().set_parallel(true)
	tw.tween_property(p, "scale", target_scale, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate", target_mod, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _stop_all_talking() -> void:
	if _npc_portrait:
		_npc_portrait.stop_talking()
	if _agent_portrait:
		_agent_portrait.stop_talking()

func play_sequence(seq_id: String, lines: Array) -> void:
	_active_seq_id = seq_id
	current_chapter = 1
	dialogue_lines = lines
	line_index = 0
	_prepare_busts_for_sequence(lines)
	visible = true
	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.18)
	_show_current_line()

static func _dm_lines(id: String) -> Array:
	var ml := Engine.get_main_loop() as SceneTree
	if ml and ml.root:
		var dm := ml.root.get_node_or_null("DialogueManager")
		if dm and dm.has_method("get_lines"):
			return dm.get_lines(id)
	return []

static func get_ch1_2_debrief_lines() -> Array:
	return _dm_lines("ch1_2_debrief")

static func get_ch1_2_backdoor_lines() -> Array:
	return _dm_lines("ch1_2_backdoor")

static func get_ch1_2_worm_lines() -> Array:
	return _dm_lines("ch1_2_worm")

static func get_ch1_3_agent_intro_lines() -> Array:
	return _dm_lines("ch1_3_agent_intro")

static func get_ch1_3_loadout_explain_lines() -> Array:
	return _dm_lines("ch1_3_loadout_explain")

static func get_ch1_3_loadout_corrupted_lines() -> Array:
	return _dm_lines("ch1_3_loadout_corrupted")

static func get_ch1_3_post_worm_lines() -> Array:
	return _dm_lines("ch1_3_post_worm")

static func get_ch1_4_levelup_gate_lines() -> Array:
	return _dm_lines("ch1_4_levelup_gate")

static func get_ch1_5_trial_lines() -> Array:
	return _dm_lines("ch1_5_trial")

func _show_current_line() -> void:
	if line_index >= dialogue_lines.size():
		return
	_line_gen += 1
	var gen := _line_gen
	_active_choices = []
	_hide_choices()
	SoundManager.stop_voice()
	var line_info: Dictionary = dialogue_lines[line_index] as Dictionary
	var raw_who := str(line_info["who"])
	var speaker := raw_who
	if raw_who in ["IRIS.EXE", "AGENT"]:
		speaker = Global.shown_agent_name()
	elif raw_who == "IRIS":
		speaker = "IRIS"
	elif raw_who in ["OPERATOR", "{OPERATOR}"]:
		speaker = Global.shown_operator_name().to_upper() if Global.operator_name != "" else "OPERATOR"
	elif raw_who in ["PET SYSTEM", "SYSTEM"]:
		speaker = "PULSE // SYSTEM"
	var face: String = str(line_info.get("face", "neutral"))
	var raw_text := ""
	if line_info.has("by_agent") and line_info["by_agent"] is Dictionary:
		var ba: Dictionary = line_info["by_agent"]
		raw_text = str(ba.get(Global.get_character_id(), ba.get("default", "")))
	else:
		raw_text = str(line_info["text"])
	var text: String = DialogueManager.format_text(raw_text)

	name_label.text = speaker
	var use_iris_expr: bool = (raw_who == "IRIS")
	var use_char_expr: bool = (raw_who in ["IRIS.EXE", "AGENT"])
	var explicit_hide: bool = bool(line_info.get("no_portrait", false))
	var npc_info: Dictionary = {}
	if not explicit_hide and not use_iris_expr and not use_char_expr:
		npc_info = CharacterManager.get_npc_portrait_info(raw_who)
	var use_npc_portrait: bool = (not npc_info.is_empty()) and (npc_info.get("texture", null) != null)
	var hide_portrait: bool = explicit_hide or (not use_iris_expr and not use_char_expr and not use_npc_portrait)

	if emotion_label:
		emotion_label.visible = not hide_portrait
		if use_npc_portrait:
			var nacc: Color = npc_info["accent"] as Color
			name_label.modulate = nacc
			emotion_label.text = "[ %s ]" % str(npc_info.get("role", ""))
			emotion_label.modulate = nacc.lerp(Color.WHITE, 0.25)
		else:
			emotion_label.text = "[ %s ]" % face.to_upper()
			if raw_who == "LACUNA" or raw_who == "???":
				name_label.modulate = Color(1.0, 0.3, 0.7)
				emotion_label.modulate = Color(1.0, 0.3, 0.7)
			elif raw_who in ["PET SYSTEM", "SYSTEM", "NEWSBOARD"]:
				name_label.modulate = Color(1.0, 0.85, 0.3)
				emotion_label.modulate = Color(1.0, 0.85, 0.3)
			else:
				name_label.modulate = Color(0.45, 0.88, 0.86)
				emotion_label.modulate = Color(0.45, 0.88, 0.86)

	var active_portrait_for_type: CharacterPortrait = null
	if use_char_expr:
		_active_bust_side = "right"
		if _agent_portrait:
			_agent_portrait.visible = true
			_agent_portrait.set_frame_visible(false)
			_agent_portrait.play_chirp = true
			_agent_portrait.set_active_agent(face, true)
			_agent_portrait.set_flip_h(false)
			_focus_bust(_agent_portrait, true)
			active_portrait_for_type = _agent_portrait
		if _npc_portrait and _npc_portrait.visible:
			_npc_portrait.stop_talking()
			_focus_bust(_npc_portrait, false)
	elif use_iris_expr:
		_active_bust_side = "left"
		_last_npc_who = "IRIS"
		if _npc_portrait:
			_npc_portrait.visible = true
			_npc_portrait.set_frame_visible(false)
			_npc_portrait.play_chirp = true
			_npc_portrait.set_iris(face, true)
			_npc_portrait.set_flip_h(true)
			_focus_bust(_npc_portrait, true)
			active_portrait_for_type = _npc_portrait
		if _agent_portrait and _agent_portrait.visible:
			_agent_portrait.stop_talking()
			_focus_bust(_agent_portrait, false)
	elif use_npc_portrait:
		_active_bust_side = "left"
		_last_npc_who = raw_who
		if _npc_portrait:
			_npc_portrait.visible = true
			_npc_portrait.set_frame_visible(not bool(npc_info.get("is_portrait", false)))
			_npc_portrait.play_chirp = false
			_npc_portrait.set_custom_texture(npc_info["texture"] as Texture2D, npc_info["accent"] as Color, npc_info.get("talk_sheet", null) as Texture2D, true)
			_npc_portrait.set_flip_h(not bool(npc_info.get("faces_right", false)))
			_focus_bust(_npc_portrait, true)
			active_portrait_for_type = _npc_portrait
		if _agent_portrait and _agent_portrait.visible:
			_agent_portrait.stop_talking()
			_focus_bust(_agent_portrait, false)
	else:
		_active_bust_side = "none"
		_stop_all_talking()
		if _npc_portrait and _npc_portrait.visible:
			_focus_bust(_npc_portrait, false)
		if _agent_portrait and _agent_portrait.visible:
			_focus_bust(_agent_portrait, false)

	# Optional compact system/reward footer pill
	if _note_panel != null and _note_lbl != null:
		var note_txt: String = str(line_info.get("reward_hint", line_info.get("system_note", "")))
		if note_txt != "":
			_note_lbl.text = DialogueManager.format_text(note_txt)
			_note_panel.visible = true
		else:
			_note_panel.visible = false

	# Store optional operator reply choices to reveal right after typing finishes
	if line_info.has("choices") and line_info["choices"] is Array:
		var raw_ch: Array = line_info["choices"] as Array
		if not raw_ch.is_empty():
			_active_choices = raw_ch.duplicate(true)

	if next_button:
		next_button.text = ("FINISH ✓" if line_index == dialogue_lines.size() - 1 else "NEXT ▸ (%d/%d)" % [line_index + 1, dialogue_lines.size()])

	if text_label:
		var vsb: VScrollBar = text_label.get_v_scroll_bar()
		if vsb:
			vsb.modulate.a = 0.55 if vsb.max_value > vsb.page + 2.0 else 0.0

	# Typewriter + mood-synced chirp via DialogueManager
	current_full_text = text
	is_typing = true
	DialogueManager.type_text(text_label, text, {
		"speaker": raw_who,
		"mood": str(face),
		"scene_speed": str(line_info.get("speed", "story")),
		"portrait": active_portrait_for_type,
		"on_finished": func():
			if gen != _line_gen:
				return
			is_typing = false
			_stop_all_talking()
			if text_label:
				var sb_end: VScrollBar = text_label.get_v_scroll_bar()
				if sb_end:
					sb_end.modulate.a = 0.55 if sb_end.max_value > sb_end.page + 2.0 else 0.0
			if not _active_choices.is_empty():
				_show_choices(_active_choices)
	})

func close() -> void:
	_line_gen += 1
	_active_choices = []
	_hide_choices()
	if _note_panel != null:
		_note_panel.visible = false
	DialogueManager.stop_typewriter(text_label)
	is_typing = false
	SoundManager.stop_voice()
	_stop_all_talking()
	_close_story()

func _close_story() -> void:
	SoundManager.play_confirm()
	visible = false
	if _active_seq_id != "":
		var done_id := _active_seq_id
		_active_seq_id = ""
		sequence_completed.emit(done_id)
	else:
		story_completed.emit(current_chapter)
