extends RefCounted
class_name HudPhase4Helper

## Lazy-bound helper owning Phase 4 BattleHUD UI additions:
## - ⚡ PULSE OVERDRIVE emergency button (spends 1 banked Desk Compute Charge)
## - Hold-to-view Tile Tooltip overlay
## - Pause Card Agent Playstyle Card + Practice Room live Agent switcher

var _hud: Control = null
var _overdrive_btn: Button = null
var _swap_trial_btn: Button = null
var _tooltip_panel: PanelContainer = null
var _tooltip_title: Label = null
var _tooltip_desc: Label = null
var _tooltip_sb: StyleBoxFlat = null
var _pause_agent_card: PanelContainer = null
var _pause_tabs_row: HBoxContainer = null
var _pause_tab_btns: Dictionary = {}
var _pause_agent_body: Label = null
var _pause_switch_btn: Button = null
var _preview_cid: String = ""

func _init(hud: Control = null) -> void:
	_hud = hud

func ensure_top_bar_buttons() -> void:
	if _hud == null:
		return
	var top_hbox: HBoxContainer = _hud.get_node_or_null("RootVBox/TopBar/HBox") as HBoxContainer
	if top_hbox == null:
		return
	if _overdrive_btn == null:
		_overdrive_btn = Button.new()
		_overdrive_btn.name = "OverdriveBtn"
		_overdrive_btn.custom_minimum_size = Vector2(168, 48)
		_overdrive_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_overdrive_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_overdrive_btn.focus_mode = Control.FOCUS_NONE
		_overdrive_btn.add_theme_font_size_override("font_size", 12)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.14, 0.14, 0.22, 0.96)
		sb.set_border_width_all(2)
		sb.border_color = Color(0.941, 0.678, 0.302)
		sb.set_corner_radius_all(8)
		_overdrive_btn.add_theme_stylebox_override("normal", sb)
		var sb_p := sb.duplicate() as StyleBoxFlat
		sb_p.bg_color = Color(0.24, 0.22, 0.34, 0.98)
		_overdrive_btn.add_theme_stylebox_override("pressed", sb_p)
		_overdrive_btn.pressed.connect(_on_overdrive_pressed)
		var root_vb: Node = _hud.get_node_or_null("RootVBox")
		var controls: Node = _hud.get_node_or_null("RootVBox/Controls")
		if root_vb != null and controls != null:
			var od_row := HBoxContainer.new()
			od_row.name = "OverdriveThumbRow"
			od_row.alignment = BoxContainer.ALIGNMENT_CENTER
			od_row.add_child(_overdrive_btn)
			root_vb.add_child(od_row)
			root_vb.move_child(od_row, controls.get_index())
		else:
			top_hbox.add_child(_overdrive_btn)
	if _swap_trial_btn == null:
		_swap_trial_btn = Button.new()
		_swap_trial_btn.name = "SwapTrialBtn"
		_swap_trial_btn.text = "⇄ AGENT"
		_swap_trial_btn.custom_minimum_size = Vector2(64, 40)
		_swap_trial_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_swap_trial_btn.add_theme_font_size_override("font_size", 11)
		var ssb := StyleBoxFlat.new()
		ssb.bg_color = Color(0.08, 0.18, 0.26, 0.96)
		ssb.set_border_width_all(2)
		ssb.border_color = Color(0.32, 0.95, 1.0)
		ssb.set_corner_radius_all(6)
		_swap_trial_btn.add_theme_stylebox_override("normal", ssb)
		_swap_trial_btn.pressed.connect(func():
			if _hud != null and _hud.has_signal("pause_requested"):
				_hud.pause_requested.emit()
		)
		_swap_trial_btn.visible = false
		top_hbox.add_child(_swap_trial_btn)

func get_overdrive_btn() -> Button:
	return _overdrive_btn

func trigger_overdrive() -> void:
	_on_overdrive_pressed()

func _on_overdrive_pressed() -> void:
	if _hud == null:
		return
	var arena: Node3D = _hud.arena_3d as Node3D
	if arena == null:
		return
	if arena.trigger_pulse_overdrive():
		_hud._refresh_hand_ui()
		update_overdrive_btn()
	else:
		SoundManager.play_cancel()

func update_overdrive_btn() -> void:
	if _hud == null:
		return
	ensure_top_bar_buttons()
	var cfg: Dictionary = _hud.current_battle_config
	var is_trial: bool = bool(cfg.get("is_agent_trial", false))
	if _swap_trial_btn:
		_swap_trial_btn.visible = is_trial
	if _overdrive_btn == null:
		return
	var hide_od: bool = bool(_hud._no_chips_mode) or bool(_hud.is_ch1_tutorial_battle()) or is_trial
	_overdrive_btn.visible = not hide_od
	if hide_od:
		return
	var charges: int = int(Global.p2.get("charges", 1))
	_overdrive_btn.text = "⚡ OVERDRIVE (%d)" % charges
	_overdrive_btn.disabled = (charges <= 0)
	var od_parent: Control = _overdrive_btn.get_parent() as Control
	if od_parent != null and od_parent.name == "OverdriveThumbRow":
		od_parent.visible = not hide_od
	var arena: Node3D = _hud.arena_3d as Node3D
	var needs_help: bool = (arena != null) and (float(arena.compute_pct) < 99.0 or float(arena.prompt_lock_timer) > 0.0 or bool(arena.dismissed_debuff_active))
	if charges > 0 and needs_help:
		var pulse: float = 0.85 + 0.15 * sin(float(Time.get_ticks_msec()) * 0.012)
		_overdrive_btn.modulate = Color(1.15 * pulse, 1.08 * pulse, 0.72)
	elif charges > 0:
		_overdrive_btn.modulate = Color(0.85, 0.95, 1.0, 0.92)
	else:
		_overdrive_btn.modulate = Color(0.55, 0.60, 0.70, 0.65)

func _ensure_tooltip_panel() -> void:
	if _tooltip_panel != null or _hud == null:
		return
	var vp_cont: Control = _hud.vp_cont as Control
	if vp_cont == null:
		return
	_tooltip_panel = PanelContainer.new()
	_tooltip_panel.name = "TileTooltipOverlay"
	_tooltip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_panel.visible = false
	_tooltip_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tooltip_panel.offset_left = -150.0
	_tooltip_panel.offset_right = 150.0
	_tooltip_panel.offset_top = 12.0
	_tooltip_panel.offset_bottom = 74.0
	_tooltip_sb = StyleBoxFlat.new()
	_tooltip_sb.bg_color = Color(0.02, 0.05, 0.12, 0.94)
	_tooltip_sb.set_border_width_all(2)
	_tooltip_sb.border_color = Color(0.35, 0.95, 1.0)
	_tooltip_sb.set_corner_radius_all(8)
	_tooltip_sb.set_content_margin_all(10)
	_tooltip_panel.add_theme_stylebox_override("panel", _tooltip_sb)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 2)
	_tooltip_title = Label.new()
	_tooltip_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tooltip_title.add_theme_font_size_override("font_size", 13)
	vb.add_child(_tooltip_title)
	_tooltip_desc = Label.new()
	_tooltip_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tooltip_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_desc.add_theme_font_size_override("font_size", 11)
	_tooltip_desc.modulate = Color(0.88, 0.94, 1.0)
	vb.add_child(_tooltip_desc)
	_tooltip_panel.add_child(vb)
	vp_cont.add_child(_tooltip_panel)

func show_tile_tooltip_at(vp_pos: Vector2) -> bool:
	if _hud == null:
		return false
	var arena: Node3D = _hud.arena_3d as Node3D
	if arena == null:
		return false
	var rc: Vector2i = arena.screen_to_grid(vp_pos)
	if rc.x < 0 or rc.y < 0:
		hide_tile_tooltip()
		return false
	var panels: Array = arena.panel_nodes
	if rc.x >= panels.size() or rc.y >= panels[rc.x].size():
		hide_tile_tooltip()
		return false
	var st: String = str(panels[rc.x][rc.y].get("state", "normal"))
	var info: Dictionary = ArenaGridTiles.get_tile_tooltip(st)
	var col: Color = info.get("color", Color(0.45, 0.85, 1.0)) as Color
	var side: String = "ENEMY SIDE" if rc.x >= int(arena.enemy_min_row) else "YOUR SIDE"
	_ensure_tooltip_panel()
	if _tooltip_panel == null:
		return false
	_tooltip_sb.border_color = col
	_tooltip_title.text = "%s  ·  %s" % [str(info.get("title", "TILE")), side]
	_tooltip_title.add_theme_color_override("font_color", col)
	_tooltip_desc.text = str(info.get("desc", ""))
	_tooltip_panel.visible = true
	return true

func hide_tile_tooltip() -> void:
	if _tooltip_panel != null:
		_tooltip_panel.visible = false

func _ensure_pause_agent_card() -> void:
	if _pause_agent_card != null or _hud == null:
		return
	var vb: VBoxContainer = _hud.get_node_or_null("PauseOverlay/Center/PauseCard/Margin/VBox") as VBoxContainer
	if vb == null:
		return
	_pause_agent_card = PanelContainer.new()
	_pause_agent_card.name = "PauseAgentCard"
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.10, 0.20, 0.96)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.32, 0.86, 1.0, 0.80)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(10)
	_pause_agent_card.add_theme_stylebox_override("panel", sb)

	var card_vb := VBoxContainer.new()
	card_vb.add_theme_constant_override("separation", 6)

	_pause_tabs_row = HBoxContainer.new()
	_pause_tabs_row.add_theme_constant_override("separation", 6)
	_pause_tab_btns.clear()
	for cid in AgentRoster.get_ids():
		var b := Button.new()
		b.text = cid.to_upper()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 32)
		b.add_theme_font_size_override("font_size", 11)
		var picked: String = cid
		b.pressed.connect(func():
			_preview_cid = picked
			SoundManager.play_select()
			_refresh_pause_agent_card()
		)
		_pause_tabs_row.add_child(b)
		_pause_tab_btns[cid] = b
	card_vb.add_child(_pause_tabs_row)

	_pause_agent_body = Label.new()
	_pause_agent_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_agent_body.add_theme_font_size_override("font_size", 11)
	_pause_agent_body.modulate = Color(0.88, 0.95, 1.0)
	card_vb.add_child(_pause_agent_body)

	_pause_switch_btn = Button.new()
	_pause_switch_btn.custom_minimum_size = Vector2(0, 34)
	_pause_switch_btn.add_theme_font_size_override("font_size", 12)
	_pause_switch_btn.pressed.connect(_on_pause_switch_agent)
	card_vb.add_child(_pause_switch_btn)

	_pause_agent_card.add_child(card_vb)
	vb.add_child(_pause_agent_card)
	var resume_btn: Node = _hud.get_node_or_null("PauseOverlay/Center/PauseCard/Margin/VBox/ResumeBtn")
	if resume_btn != null:
		vb.move_child(_pause_agent_card, resume_btn.get_index())

func sync_pause_agent_panel() -> void:
	if _hud == null:
		return
	_ensure_pause_agent_card()
	if _pause_agent_card == null:
		return
	_preview_cid = Global.get_character_id()
	_refresh_pause_agent_card()
	var retreat_btn: Button = _hud.btn_pause_retreat as Button
	var is_trial: bool = bool(_hud.current_battle_config.get("is_agent_trial", false))
	if retreat_btn != null and is_trial:
		retreat_btn.text = "✓ LOCK IN & CONTINUE"
		retreat_btn.visible = true
		retreat_btn.disabled = false
	elif retreat_btn != null and not bool(_hud.is_ch1_tutorial_battle()):
		retreat_btn.text = "← RETREAT TO PET"

func _refresh_pause_agent_card() -> void:
	if _pause_agent_card == null or _hud == null:
		return
	var is_trial: bool = bool(_hud.current_battle_config.get("is_agent_trial", false))
	var cid: String = _preview_cid if is_trial else Global.get_character_id()
	var card: Dictionary = AgentRoster.get_playstyle_card(cid)
	var acc: Color = AgentRoster.get_accent_for(cid)
	if _pause_tabs_row:
		_pause_tabs_row.visible = is_trial
	for k in _pause_tab_btns.keys():
		var btn: Button = _pause_tab_btns[k] as Button
		var active: bool = (str(k) == cid)
		btn.modulate = acc.lightened(0.25) if active else Color(0.68, 0.74, 0.84)
	if _pause_agent_body:
		_pause_agent_body.text = "%s  [%s]\nBasic: %s\nUlt: %s\nPassive: %s\nGrid Trait: %s" % [
			str(card.get("name", cid.to_upper())),
			str(card.get("role", "")),
			str(card.get("basic", "")),
			str(card.get("ult", "")),
			str(card.get("passive", "")),
			str(card.get("trait", ""))
		]
	if _pause_switch_btn:
		_pause_switch_btn.visible = is_trial
		if is_trial:
			var is_cur: bool = (cid == Global.get_character_id())
			_pause_switch_btn.disabled = is_cur
			_pause_switch_btn.text = "✓ ACTIVE AGENT" if is_cur else "⇄ SWITCH TO %s" % str(card.get("name", cid.to_upper()))
			_pause_switch_btn.modulate = Color(0.55, 0.95, 0.85) if is_cur else acc.lightened(0.3)

func _on_pause_switch_agent() -> void:
	if _hud == null or _preview_cid == "":
		return
	var old_cid: String = Global.get_character_id()
	var old_name: String = Global.shown_agent_name()
	if old_cid == _preview_cid:
		return
	Global.set_character_id(_preview_cid)
	SaveManager.save_game()
	var arena: Node3D = _hud.arena_3d as Node3D
	if arena != null:
		arena.refresh_hero_model()
	_hud._prune_depleted_hand_and_refill()
	_hud._refresh_hand_ui()
	SoundManager.play_advance()
	UIManager.show_toast("◈ PROPER DISMISSAL: %s safely archived. Active: %s" % [old_name, Global.shown_agent_name()], 3.5)
	_refresh_pause_agent_card()
