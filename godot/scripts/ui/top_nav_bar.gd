extends Panel
class_name TopNavBar

## Sleek 48px Game Top Status Header & Theme Dial (Exact match to stylized-theme-mockup.html)

signal tab_selected(tab_index: int)
signal help_requested
signal open_stats_requested
signal settings_requested
signal token_guide_requested

@onready var op_label: Label = %OpLabel
@onready var status_sub: Label = %StatusSub
@onready var _token_badge: PanelContainer = get_node_or_null("HBox/RightCluster/TokenBadge")
@onready var token_label: Label = %TokenVal
@onready var _token_icon: TextureRect = get_node_or_null("%TokenIcon")
@onready var _settings_btn: Button = %SettingsBtn
@onready var _avatar_frame: PanelContainer = %AvatarFrame
@onready var _avatar_portrait: CharacterPortrait = %AvatarPortrait
@onready var _lvl_badge: Label = %LevelUpBadge

var active_tab_index: int = 0
var _lvl_pulse_tw: Tween = null

func _ready() -> void:
	if Global.font_tech:
		if op_label: op_label.add_theme_font_override("font", Global.font_tech)
		if status_sub: status_sub.add_theme_font_override("font", Global.font_tech)
	if Global.font_mono:
		if token_label: token_label.add_theme_font_override("font", Global.font_mono)
		if _settings_btn: _settings_btn.add_theme_font_override("font", Global.font_mono)

	if _settings_btn:
		_settings_btn.set_meta("tk_skip", true)
		_settings_btn.set_meta("ui_floor_skip_size", true)
		_settings_btn.custom_minimum_size = Vector2(52.0, 44.0)
		_settings_btn.pressed.connect(func():
			SoundManager.play_select()
			settings_requested.emit()
		)

	if _avatar_frame:
		_avatar_frame.gui_input.connect(func(ev: InputEvent):
			if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed):
				if Global.has_method("is_stats_tab_unlocked") and not Global.is_stats_tab_unlocked():
					SoundManager.play_cancel()
					UIManager.show_toast("⊘ Agent Stats unlock at Level %d (Subchapter 1.4)." % Global.STORY_GATE_LEVEL)
					return
				SoundManager.play_select()
				open_stats_requested.emit()
		)

	if _token_badge:
		_token_badge.mouse_filter = Control.MOUSE_FILTER_STOP
		_token_badge.gui_input.connect(func(ev: InputEvent):
			if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed):
				SoundManager.play_select()
				token_guide_requested.emit()
		)

	Global.stats_changed.connect(_on_stats_changed)
	Global.level_up.connect(func(_lvl, _g): _update_level_up_highlight())
	if LevelManager and LevelManager.has_signal("stats_allocated"):
		LevelManager.stats_allocated.connect(func(_k, _v): _update_level_up_highlight())
	Global.compute_charge_changed.connect(_on_charges_changed)
	Global.pet_sync_changed.connect(_on_sync_changed)
	Global.pet_hp_changed.connect(func(_cur, _mx): _update_all_stats())
	Global.theme_changed.connect(_apply_theme)
	Global.character_changed.connect(func(_cid: String): _update_all_stats())
	Global.setup_completed.connect(_update_all_stats)

	_update_all_stats()
	call_deferred("_update_all_stats")
	_apply_theme(Global.theme_id)

func _apply_theme(_theme_id: String = "") -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.941, 0.678, 0.302))
	var acc: Color = th.get("accent", Color(0.239, 0.722, 0.690))
	var bg: Color = th.get("bg", Color(0.118, 0.122, 0.176))
	var text_col: Color = th.get("text", Color(0.929, 0.902, 0.851))

	var base := ThemeKit.unwrap(get_theme_stylebox("panel"))
	if base is StyleBoxFlat:
		var sb := base.duplicate() as StyleBoxFlat
		sb.bg_color = bg.darkened(0.12)
		sb.border_color = Color(0.29, 0.28, 0.40, 0.95) if str(Global.theme_id) == "warm_dusk" else pri.lerp(Color.WHITE, 0.15)
		sb.border_width_bottom = 2
		add_theme_stylebox_override("panel", sb)

	if op_label:
		op_label.add_theme_color_override("font_color", text_col)
	if status_sub:
		status_sub.add_theme_color_override("font_color", acc if str(Global.theme_id) == "warm_dusk" else pri)
	if token_label:
		token_label.add_theme_color_override("font_color", pri)
	if _token_icon:
		_token_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_token_icon.texture = PulsePixelIcons.get_icon("token", pri)

	_apply_normal_avatar_frame_style()
	_update_level_up_highlight()
	_update_settings_btn_style()

func _update_settings_btn_style() -> void:
	if _settings_btn == null:
		return
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.941, 0.678, 0.302))
	var surface: Color = th.get("surface", Color(0.157, 0.165, 0.231))
	var text_col: Color = th.get("text", Color(0.929, 0.902, 0.851))
	var active: bool = (active_tab_index == int(Global.Tab.SETTINGS))
	var sb := StyleBoxFlat.new()
	sb.bg_color = surface.lerp(pri, 0.22) if active else surface
	sb.set_border_width_all(1)
	sb.border_color = pri if active else Color(0.32, 0.31, 0.44, 0.92)
	sb.set_corner_radius_all(6)
	_settings_btn.add_theme_stylebox_override("normal", sb)
	_settings_btn.add_theme_stylebox_override("hover", sb)
	_settings_btn.add_theme_stylebox_override("pressed", sb)
	_settings_btn.add_theme_stylebox_override("focus", sb)
	_settings_btn.add_theme_color_override("font_color", pri if active else text_col)
	_settings_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_settings_btn.text = ""
	_settings_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settings_btn.icon = PulsePixelIcons.get_icon("settings", pri if active else text_col)

func _apply_normal_avatar_frame_style() -> void:
	if _avatar_frame == null:
		return
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.2, 0.85, 1.0))
	var base := ThemeKit.unwrap(_avatar_frame.get_theme_stylebox("panel"))
	if base is StyleBoxFlat:
		var af_sb := base.duplicate() as StyleBoxFlat
		af_sb.bg_color = Color.BLACK
		af_sb.set_border_width_all(1)
		af_sb.border_color = pri
		af_sb.set_corner_radius_all(4)
		af_sb.shadow_size = 0
		_avatar_frame.add_theme_stylebox_override("panel", af_sb)

func _update_level_up_highlight() -> void:
	if _avatar_frame == null:
		return
	var unlocked: bool = Global.is_stats_tab_unlocked() if Global.has_method("is_stats_tab_unlocked") else true
	var pts: int = Global.get_stat_points_available() if unlocked else 0
	if pts > 0:
		var base := ThemeKit.unwrap(_avatar_frame.get_theme_stylebox("panel"))
		var glow_sb: StyleBoxFlat = (base.duplicate() as StyleBoxFlat) if base is StyleBoxFlat else StyleBoxFlat.new()
		glow_sb.bg_color = Color(0.10, 0.08, 0.02, 1.0)
		glow_sb.set_border_width_all(2)
		glow_sb.border_color = Color(1.0, 0.85, 0.22)
		glow_sb.set_corner_radius_all(5)
		glow_sb.shadow_color = Color(1.0, 0.80, 0.15, 0.65)
		glow_sb.shadow_size = 6
		_avatar_frame.add_theme_stylebox_override("panel", glow_sb)
		if _lvl_badge:
			_lvl_badge.text = "▲%d" % pts
			_lvl_badge.visible = true
		if _lvl_pulse_tw == null or not _lvl_pulse_tw.is_valid():
			_lvl_pulse_tw = create_tween().set_loops()
			_lvl_pulse_tw.tween_property(_avatar_frame, "modulate:a", 0.72, 0.55).set_trans(Tween.TRANS_SINE)
			_lvl_pulse_tw.tween_property(_avatar_frame, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	else:
		if _lvl_pulse_tw and _lvl_pulse_tw.is_valid():
			_lvl_pulse_tw.kill()
			_lvl_pulse_tw = null
		_avatar_frame.modulate.a = 1.0
		if _lvl_badge:
			_lvl_badge.visible = false
		_apply_normal_avatar_frame_style()

func get_avatar_frame() -> Control:
	return _avatar_frame

func get_token_pill() -> Control:
	return _token_badge

func _update_token_badge_hint() -> void:
	if _token_badge == null:
		return
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.941, 0.678, 0.302))
	var afford: bool = TokenEconomyService.has_affordable_action()
	var base := ThemeKit.unwrap(_token_badge.get_theme_stylebox("panel"))
	if base is StyleBoxFlat:
		var sb: StyleBoxFlat = (base as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.border_color = pri if afford else Color(1.0, 1.0, 1.0, 0.18)
		sb.set_border_width_all(1)
		_token_badge.add_theme_stylebox_override("panel", sb)
	if token_label:
		token_label.text = ("%d•" % Global.tokens) if afford else ("%d" % Global.tokens)

func _update_all_stats() -> void:
	if _avatar_portrait:
		_avatar_portrait.set_active_agent("neutral", false)
	var agent_txt: String = Global.shown_agent_name()
	var ch_num: int = StoryManager.get_chapter() if StoryManager != null else 1
	if op_label:
		op_label.text = "%s  ·  CH %d" % [agent_txt.to_upper(), ch_num]
	if status_sub:
		status_sub.text = _format_status_sub()
	_update_token_badge_hint()
	_update_level_up_highlight()

func _on_stats_changed(_hp: int, _max_hp: int, tokens: int, _exp_pts: int) -> void:
	if status_sub:
		status_sub.text = _format_status_sub()
	_update_token_badge_hint()
	_update_level_up_highlight()

func _on_charges_changed(_charges: int) -> void:
	pass

func _on_sync_changed(_sync_val: float) -> void:
	if status_sub:
		status_sub.text = _format_status_sub()

func set_active_tab(idx: int) -> void:
	active_tab_index = idx
	_update_settings_btn_style()

func _format_status_sub() -> String:
	var sync_i := int(Global.sync_rate)
	var sync_tag := "%d%%⚡" % sync_i if Global.sync_rate >= 80.0 else ("%d%%" % sync_i)
	if not Global.can_afford_port_in():
		return "LV %d · ▲ EN %d/%d · SYNC %s" % [Global.level, Global.pet_hp, Global.max_hp, sync_tag]
	return "LV %d · EN %d/%d · SYNC %s" % [Global.level, Global.pet_hp, Global.max_hp, sync_tag]
