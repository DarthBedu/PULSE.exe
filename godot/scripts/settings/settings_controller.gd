extends Control
class_name SettingsController

signal settings_closed
signal replay_setup_requested
signal switch_agent_requested
signal debug_overlay_toggled(enabled: bool)
signal theme_workbench_requested   # the style picker lives in the Theme Workbench; Settings only links to it

## Set by the host. When valid, the settings screen is a page: open() calls this instead of sliding a sheet up.
var open_as_page: Callable = Callable()

@onready var _backdrop: ColorRect = %Backdrop
@onready var _center_container: CenterContainer = %CenterContainer
@onready var panel_container: PanelContainer = %PanelContainer
@onready var close_btn: Button = %CloseBtn
@onready var replay_setup_btn: Button = %ReplaySetupBtn
@onready var reset_game_btn: Button = %ResetGameBtn

@onready var _scroll: ScrollContainer = %Scroll
@onready var _subtab_content: Control = %ContentVBox
@onready var theme_row_btn: Button = %ThemeRow
@onready var tips_toggle: CheckBox = %TipsToggle

@onready var sfx_toggle: CheckBox = %SfxToggle
@onready var vol_slider: HSlider = %VolSlider
@onready var vol_val_lbl: Label = %VolVal
@onready var chirp_toggle: CheckBox = %ChirpToggle
@onready var encounters_toggle: CheckBox = %EncountersToggle
@onready var battery_saver_toggle: CheckBox = %BatterySaverToggle
@onready var debug_overlay_toggle: CheckBox = %DebugOverlayToggle

@onready var _subtab_general: Button = %SubTabGeneral
@onready var _subtab_battle: Button = %SubTabBattle
@onready var _subtab_audio: Button = %SubTabAudio
@onready var _subtab_style: Button = %SubTabStyle

@onready var _gfx_lbl: Label = %GraphicsLabel
@onready var _gfx_auto_btn: Button = %GfxAutoBtn
@onready var _gfx_low_btn: Button = %GfxLowBtn
@onready var _gfx_med_btn: Button = %GfxMedBtn
@onready var _gfx_high_btn: Button = %GfxHighBtn

# 8 Stylized Theme Buttons (kept for legacy compatibility)
@onready var btn_hyper_pop: Button = %ThemeHyperPop
@onready var btn_acid_rave: Button = %ThemeAcidRave
@onready var btn_synthwave: Button = %ThemeSynthwave
@onready var btn_neo_pet: Button = %ThemeNeoPet
@onready var btn_tactical: Button = %ThemeTactical
@onready var btn_eva: Button = %ThemeEva
@onready var btn_one_bit: Button = %ThemeOneBit
@onready var btn_void: Button = %ThemeVoid

# Legacy compatibility accessors
@onready var btn_cyan: Button = btn_neo_pet
@onready var btn_crimson: Button = btn_eva
@onready var btn_undernet: Button = btn_synthwave
@onready var btn_gold: Button = btn_hyper_pop

# Reset confirmation modal
@onready var _reset_layer: CanvasLayer = %ResetConfirmLayer
@onready var _reset_title: Label = %ResetTitle
@onready var _reset_msg: Label = %ResetMsg
@onready var _reset_btn_row: HBoxContainer = %ResetBtnRow
@onready var _reset_cancel_btn: Button = %ResetCancelBtn
@onready var _reset_ok_btn: Button = %ResetOkBtn

const SUBTAB_GROUPS: Dictionary = {
	"GENERAL": ["LifeHdr", "BatterySaverToggle", "HapticsToggle", "GraphicsQualityBox", "DebugOverlayToggle", "HSep3", "SetupHdr", "ReplaySetupBtn", "ResetGameBtn"],
	"BATTLE": ["BattleHdr", "TipsToggle", "TipsNote", "BattleHelperToggle", "EncountersToggle", "SwapCombatToggle"],
	"AUDIO": ["AudioHdr", "BgmToggle", "BgmVolHBox", "SfxToggle", "VolHBox", "ChirpToggle", "HSep1"],
	"STYLE": ["ThemeHdr", "ThemeRow", "CalmBgToggle", "LargeTextToggle", "HSep2"],
}

var _subtab_btns: Dictionary = {}
var _gfx_btns: Dictionary = {}
var _swap_combat_toggle: CheckBox = null
var _battle_helper_toggle: CheckBox = null
var _calm_bg_toggle: CheckBox = null
var _large_text_toggle: CheckBox = null
var _haptics_toggle: CheckBox = null
var _bgm_toggle: CheckBox = null
var _bgm_vol_hbox: HBoxContainer = null
var _bgm_vol_slider: HSlider = null
var _bgm_vol_lbl: Label = null


func _ready() -> void:
	visible = false
	if close_btn:
		close_btn.pressed.connect(close)
	SheetKit.dock_bottom(self, true, 56.0, Callable(self, "close"))   # tall bottom sheet; tap the dark strip to close

	_subtab_btns = {
		"GENERAL": _subtab_general,
		"BATTLE": _subtab_battle,
		"AUDIO": _subtab_audio,
		"STYLE": _subtab_style,
	}
	for nm in _subtab_btns:
		var b: Button = _subtab_btns[nm]
		if b:
			b.pressed.connect(func():
				SoundManager.play_confirm()
				_show_subtab(nm)
			)

	if theme_row_btn:
		theme_row_btn.pressed.connect(func():
			SoundManager.play_confirm()
			close()
			theme_workbench_requested.emit()
		)
	if _subtab_content and _calm_bg_toggle == null:
		_calm_bg_toggle = CheckBox.new()
		_calm_bg_toggle.name = "CalmBgToggle"
		_calm_bg_toggle.custom_minimum_size = Vector2(0, 48)
		_calm_bg_toggle.text = " Calm Menu Background (Freeze Motion)"
		_calm_bg_toggle.button_pressed = bool(Global.calm_bg_enabled) if "calm_bg_enabled" in Global else false
		_calm_bg_toggle.toggled.connect(func(val: bool):
			SoundManager.play_confirm()
			if Global.has_method("set_calm_bg_enabled"):
				Global.set_calm_bg_enabled(val)
			else:
				Global.calm_bg_enabled = val
				SaveManager.save_game()
		)
		_subtab_content.add_child(_calm_bg_toggle)
		if theme_row_btn and theme_row_btn.get_parent() == _subtab_content:
			_subtab_content.move_child(_calm_bg_toggle, theme_row_btn.get_index() + 1)
	if _subtab_content and _large_text_toggle == null:
		_large_text_toggle = CheckBox.new()
		_large_text_toggle.name = "LargeTextToggle"
		_large_text_toggle.custom_minimum_size = Vector2(0, 48)
		_large_text_toggle.text = " Large Text Mode (+2px Easier Reading)"
		_large_text_toggle.button_pressed = bool(Global.large_text_enabled) if "large_text_enabled" in Global else false
		_large_text_toggle.toggled.connect(func(val: bool):
			SoundManager.play_confirm()
			if Global.has_method("set_large_text_enabled"):
				Global.set_large_text_enabled(val)
			else:
				Global.large_text_enabled = val
				SaveManager.save_game()
		)
		_subtab_content.add_child(_large_text_toggle)
		if _calm_bg_toggle and _calm_bg_toggle.get_parent() == _subtab_content:
			_subtab_content.move_child(_large_text_toggle, _calm_bg_toggle.get_index() + 1)
	Global.theme_changed.connect(func(_id: String = ""): _refresh_theme_row())
	_refresh_theme_row()

	if tips_toggle:
		tips_toggle.button_pressed = Global.battle_tips_enabled
		tips_toggle.toggled.connect(func(val):
			Global.battle_tips_enabled = val
			SoundManager.play_confirm()
			SaveManager.save_game()
		)

	if _subtab_content and _battle_helper_toggle == null:
		_battle_helper_toggle = CheckBox.new()
		_battle_helper_toggle.name = "BattleHelperToggle"
		_battle_helper_toggle.custom_minimum_size = Vector2(0, 44)
		_battle_helper_toggle.text = " Think-Mode Prompt Helper (AI Terms + Tips)"
		_battle_helper_toggle.button_pressed = Global.battle_helper_enabled
		_battle_helper_toggle.toggled.connect(func(val: bool):
			Global.battle_helper_enabled = val
			SoundManager.play_confirm()
			SaveManager.save_game()
		)
		_subtab_content.add_child(_battle_helper_toggle)
		if tips_toggle and tips_toggle.get_parent() == _subtab_content:
			_subtab_content.move_child(_battle_helper_toggle, tips_toggle.get_index() + 1)

	_show_subtab("GENERAL")

	if _subtab_content and _bgm_toggle == null:
		var insert_at: int = sfx_toggle.get_index() if (sfx_toggle and sfx_toggle.get_parent() == _subtab_content) else 0
		_bgm_toggle = CheckBox.new()
		_bgm_toggle.name = "BgmToggle"
		_bgm_toggle.custom_minimum_size = Vector2(0, 44)
		_bgm_toggle.text = " Background Music (BGM)"
		_bgm_toggle.button_pressed = SoundManager.is_bgm_enabled() if SoundManager.has_method("is_bgm_enabled") else true
		_bgm_toggle.toggled.connect(func(val: bool):
			if SoundManager.has_method("set_bgm_enabled"):
				SoundManager.set_bgm_enabled(val)
			SaveManager.save_game()
		)
		_subtab_content.add_child(_bgm_toggle)
		_subtab_content.move_child(_bgm_toggle, insert_at)

		_bgm_vol_hbox = HBoxContainer.new()
		_bgm_vol_hbox.name = "BgmVolHBox"
		_bgm_vol_hbox.add_theme_constant_override("separation", 8)
		var b_lbl := Label.new()
		b_lbl.text = "Music Vol:"
		b_lbl.add_theme_font_size_override("font_size", 13)
		_bgm_vol_hbox.add_child(b_lbl)
		_bgm_vol_slider = HSlider.new()
		_bgm_vol_slider.custom_minimum_size = Vector2(0, 44)
		_bgm_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_bgm_vol_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_bgm_vol_slider.min_value = 0.0
		_bgm_vol_slider.max_value = 1.0
		_bgm_vol_slider.step = 0.05
		var cur_bv: float = float(Global.get("bgm_volume")) if ("bgm_volume" in Global) else 0.85
		_bgm_vol_slider.value = cur_bv
		_bgm_vol_hbox.add_child(_bgm_vol_slider)
		_bgm_vol_lbl = Label.new()
		_bgm_vol_lbl.custom_minimum_size = Vector2(44, 0)
		_bgm_vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_bgm_vol_lbl.add_theme_font_size_override("font_size", 13)
		_bgm_vol_lbl.add_theme_color_override("font_color", Color(0.929, 0.902, 0.851, 1.0))
		_bgm_vol_lbl.text = "%d%%" % int(round(cur_bv * 100.0))
		_bgm_vol_hbox.add_child(_bgm_vol_lbl)
		_bgm_vol_slider.value_changed.connect(func(val: float):
			if "bgm_volume" in Global:
				Global.set("bgm_volume", val)
			if _bgm_vol_lbl:
				_bgm_vol_lbl.text = "%d%%" % int(round(val * 100.0))
			if SoundManager.has_method("apply_audio_settings"):
				SoundManager.apply_audio_settings()
			SaveManager.save_game()
		)
		_subtab_content.add_child(_bgm_vol_hbox)
		_subtab_content.move_child(_bgm_vol_hbox, insert_at + 1)

	if sfx_toggle:
		sfx_toggle.button_pressed = SoundManager.sfx_enabled
		sfx_toggle.toggled.connect(func(val):
			if SoundManager.has_method("set_sfx_enabled"):
				SoundManager.set_sfx_enabled(val)
			else:
				SoundManager.sfx_enabled = val
			if val:
				SoundManager.play_confirm()
			SaveManager.save_game()
		)

	if vol_slider:
		var sfx_lbl := vol_slider.get_parent().get_node_or_null("VolLbl") as Label
		if sfx_lbl:
			sfx_lbl.text = "SFX Vol:"
		vol_slider.value = Global.sfx_volume
		if vol_val_lbl:
			vol_val_lbl.text = "%d%%" % int(round(Global.sfx_volume * 100.0))
		vol_slider.value_changed.connect(func(val):
			Global.sfx_volume = val
			if vol_val_lbl:
				vol_val_lbl.text = "%d%%" % int(round(float(val) * 100.0))
			if SoundManager.has_method("apply_audio_settings"):
				SoundManager.apply_audio_settings()
			SaveManager.save_game()
		)

	if chirp_toggle:
		chirp_toggle.button_pressed = Global.chirp_enabled
		chirp_toggle.toggled.connect(func(val):
			Global.chirp_enabled = val
			SaveManager.save_game()
		)

	if encounters_toggle:
		encounters_toggle.button_pressed = Global.encounters_enabled
		encounters_toggle.toggled.connect(func(val):
			Global.encounters_enabled = val
			SaveManager.save_game()
		)

	if _subtab_content and _swap_combat_toggle == null:
		_swap_combat_toggle = CheckBox.new()
		_swap_combat_toggle.name = "SwapCombatToggle"
		_swap_combat_toggle.custom_minimum_size = Vector2(0, 44)
		_swap_combat_toggle.text = " Swap Combat Buttons (Parry & Shoot on Right)"
		_swap_combat_toggle.button_pressed = bool(Global.get("swap_combat_buttons"))
		_swap_combat_toggle.toggled.connect(func(val: bool):
			SoundManager.play_confirm()
			if Global.has_method("set_swap_combat_buttons"):
				Global.set_swap_combat_buttons(val)
			else:
				Global.set("swap_combat_buttons", val)
			SaveManager.save_game()
		)
		_subtab_content.add_child(_swap_combat_toggle)
		if encounters_toggle and encounters_toggle.get_parent() == _subtab_content:
			_subtab_content.move_child(_swap_combat_toggle, encounters_toggle.get_index() + 1)
		_show_subtab("GENERAL")

	if battery_saver_toggle:
		battery_saver_toggle.button_pressed = Global.battery_saver
		battery_saver_toggle.toggled.connect(func(val):
			Global.battery_saver = val
			OS.low_processor_usage_mode = val
			if Global.has_method("set_graphics_quality"):
				Global.set_graphics_quality(Global.graphics_quality)
			_refresh_graphics_row()
			SaveManager.save_game()
		)

	if _subtab_content and _haptics_toggle == null:
		_haptics_toggle = CheckBox.new()
		_haptics_toggle.name = "HapticsToggle"
		_haptics_toggle.custom_minimum_size = Vector2(0, 44)
		_haptics_toggle.text = " Vibration & Haptic Feedback"
		_haptics_toggle.button_pressed = bool(Global.get("haptics_enabled")) if ("haptics_enabled" in Global) else true
		_haptics_toggle.toggled.connect(func(val: bool):
			if "haptics_enabled" in Global:
				Global.set("haptics_enabled", val)
			SoundManager.play_confirm()
			if val and Global.has_method("haptic"):
				Global.haptic(18, 0.55)
			SaveManager.save_game()
		)
		_subtab_content.add_child(_haptics_toggle)
		if battery_saver_toggle and battery_saver_toggle.get_parent() == _subtab_content:
			_subtab_content.move_child(_haptics_toggle, battery_saver_toggle.get_index() + 1)
		_show_subtab("GENERAL")

	_gfx_btns = {
		"auto": _gfx_auto_btn,
		"low": _gfx_low_btn,
		"medium": _gfx_med_btn,
		"high": _gfx_high_btn,
	}
	for mode in _gfx_btns:
		var b: Button = _gfx_btns[mode]
		if b:
			b.pressed.connect(func():
				SoundManager.play_confirm()
				if Global.has_method("set_graphics_quality"):
					Global.set_graphics_quality(mode)
				_refresh_graphics_row()
				SaveManager.save_game()
			)
	_refresh_graphics_row()

	if debug_overlay_toggle:
		debug_overlay_toggle.toggled.connect(func(val):
			SoundManager.play_confirm()
			debug_overlay_toggled.emit(val)
		)

	# 8 Stylized Theme Button Bindings
	if btn_hyper_pop:
		btn_hyper_pop.pressed.connect(func(): _select_theme("hyper_pop"))
	if btn_acid_rave:
		btn_acid_rave.pressed.connect(func(): _select_theme("acid_rave"))
	if btn_synthwave:
		btn_synthwave.pressed.connect(func(): _select_theme("synthwave"))
	if btn_neo_pet:
		btn_neo_pet.pressed.connect(func(): _select_theme("neo_pet"))
	if btn_tactical:
		btn_tactical.pressed.connect(func(): _select_theme("tactical_rig"))
	if btn_eva:
		btn_eva.pressed.connect(func(): _select_theme("eva_mecha"))
	if btn_one_bit:
		btn_one_bit.pressed.connect(func(): _select_theme("one_bit"))
	if btn_void:
		btn_void.pressed.connect(func(): _select_theme("void_archive"))

	if replay_setup_btn:
		replay_setup_btn.pressed.connect(func():
			SoundManager.play_confirm()
			close()
			replay_setup_requested.emit()
		)
	if reset_game_btn:
		reset_game_btn.pressed.connect(_ask_reset_game)

	if _reset_cancel_btn:
		_reset_cancel_btn.pressed.connect(func():
			SoundManager.play_cancel()
			if _reset_layer:
				_reset_layer.visible = false
		)
	if _reset_ok_btn:
		_reset_ok_btn.pressed.connect(_do_reset_game)


func _show_subtab(name_: String) -> void:
	if _subtab_content == null:
		return
	var wanted: Array = SUBTAB_GROUPS.get(name_, [])
	for c in _subtab_content.get_children():
		if c.name == "ThemeGrid":
			continue
		if c is CanvasItem:
			(c as CanvasItem).visible = wanted.has(str(c.name))
			# Developer switch: only in debug builds, never for normal players.
			if str(c.name) == "DebugOverlayToggle" and not OS.is_debug_build():
				(c as CanvasItem).visible = false
	var order_names: Array[String] = ["GENERAL", "BATTLE", "AUDIO", "STYLE"]
	var tab_arr: Array = []
	var active_i: int = 0
	for i in range(order_names.size()):
		var nm_k: String = order_names[i]
		tab_arr.append(_subtab_btns.get(nm_k, null))
		if nm_k == name_:
			active_i = i
	PulseUiKit.style_segmented_tabs(tab_arr, active_i)
	if _subtab_btns.has(name_) and _subtab_btns[name_]:
		(_subtab_btns[name_] as Button).set_pressed_no_signal(true)
	if _scroll:
		_scroll.scroll_vertical = 0


func _refresh_theme_row() -> void:
	if theme_row_btn == null:
		return
	var th: Dictionary = Global.get_current_theme()
	theme_row_btn.text = "  STYLE:  %s     CHANGE  >" % str(th.get("name", Global.theme_id)).to_upper()


func _select_theme(theme_id: String) -> void:
	SoundManager.play_confirm()
	LoadingOverlay.run(self, "APPLYING THEME", func():
		Global.set_theme(theme_id)
		_update_theme_buttons()
		_update_modal_border())


func _update_modal_border() -> void:
	var th = Global.get_current_theme()
	var pri_col = th.get("primary", Color(0.2, 0.85, 1.0))
	if panel_container:
		var sb = ThemeKit.unwrap(panel_container.get_theme_stylebox("panel"))
		if sb and sb is StyleBoxFlat:
			sb.border_color = pri_col


func _update_theme_buttons() -> void:
	var cur = Global.theme_id
	var button_map = {
		"hyper_pop": btn_hyper_pop,
		"acid_rave": btn_acid_rave,
		"synthwave": btn_synthwave,
		"neo_pet": btn_neo_pet,
		"tactical_rig": btn_tactical,
		"eva_mecha": btn_eva,
		"one_bit": btn_one_bit,
		"void_archive": btn_void
	}

	var norm_cur = cur
	if cur == "cyan": norm_cur = "neo_pet"
	elif cur == "crimson": norm_cur = "eva_mecha"
	elif cur == "undernet": norm_cur = "synthwave"
	elif cur == "gold": norm_cur = "hyper_pop"

	for tid in button_map:
		var btn: Button = button_map[tid]
		if not btn: continue
		var is_active = (norm_cur == tid)
		var th_info: Dictionary = Global.THEMES.get(tid, {})
		var th_pri: Color = th_info.get("primary", Color(0.2, 0.85, 1.0))
		var th_bg: Color = th_info.get("bg", Color(0.06, 0.08, 0.14))

		var sb = StyleBoxFlat.new()
		sb.set_corner_radius_all(6)
		sb.set_border_width_all(2)
		if is_active:
			sb.bg_color = th_bg.lerp(Color(0.2, 0.3, 0.45), 0.5)
			sb.border_color = th_pri
			btn.modulate = Color(1.3, 1.3, 1.3)
		else:
			sb.bg_color = th_bg.lerp(Color(0.04, 0.06, 0.1), 0.7)
			sb.border_color = th_pri.darkened(0.5)
			btn.modulate = Color(0.85, 0.85, 0.85)
		btn.add_theme_stylebox_override("normal", sb)


func open() -> void:
	if open_as_page.is_valid():
		open_as_page.call()
		return
	SoundManager.play_confirm()
	if _bgm_toggle:
		_bgm_toggle.set_pressed_no_signal(SoundManager.is_bgm_enabled() if SoundManager.has_method("is_bgm_enabled") else true)
	if _bgm_vol_slider:
		var bv_now: float = float(Global.get("bgm_volume")) if ("bgm_volume" in Global) else 0.85
		_bgm_vol_slider.set_value_no_signal(bv_now)
		if _bgm_vol_lbl:
			_bgm_vol_lbl.text = "%d%%" % int(round(bv_now * 100.0))
	if sfx_toggle:
		sfx_toggle.set_pressed_no_signal(SoundManager.sfx_enabled)
	if vol_slider:
		vol_slider.set_value_no_signal(Global.sfx_volume)
	if vol_val_lbl:
		vol_val_lbl.text = "%d%%" % int(round(Global.sfx_volume * 100.0))
	if chirp_toggle:
		chirp_toggle.set_pressed_no_signal(Global.chirp_enabled)
	if encounters_toggle:
		encounters_toggle.set_pressed_no_signal(Global.encounters_enabled)
	if _swap_combat_toggle:
		_swap_combat_toggle.set_pressed_no_signal(bool(Global.get("swap_combat_buttons")))
	if _battle_helper_toggle:
		_battle_helper_toggle.set_pressed_no_signal(Global.battle_helper_enabled)
	if _calm_bg_toggle:
		_calm_bg_toggle.set_pressed_no_signal(bool(Global.calm_bg_enabled) if "calm_bg_enabled" in Global else false)
	if _large_text_toggle:
		_large_text_toggle.set_pressed_no_signal(bool(Global.large_text_enabled) if "large_text_enabled" in Global else false)
	if battery_saver_toggle:
		battery_saver_toggle.set_pressed_no_signal(Global.battery_saver)
	if _haptics_toggle:
		_haptics_toggle.set_pressed_no_signal(bool(Global.get("haptics_enabled")) if ("haptics_enabled" in Global) else true)
	_refresh_graphics_row()
	visible = true
	modulate.a = 0.0
	_refresh_theme_row()
	_update_theme_buttons()
	_update_modal_border()

	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	if panel_container:
		var psz := panel_container.size if panel_container.size.x > 0.0 and panel_container.size.y > 0.0 else panel_container.get_combined_minimum_size()
		panel_container.pivot_offset = Vector2(psz.x * 0.5, psz.y)   # grows up from the bottom edge
		panel_container.scale = Vector2(0.96, 0.96)
		tween.tween_property(panel_container, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh_graphics_row() -> void:
	var mode: String = str(Global.graphics_quality) if "graphics_quality" in Global else "auto"
	var eff: String = Global.get_effective_graphics_tier() if Global.has_method("get_effective_graphics_tier") else "medium"
	if is_instance_valid(_gfx_lbl):
		_gfx_lbl.text = "GRAPHICS QUALITY  [%s -> %s]" % [mode.to_upper(), eff.to_upper()]
	for k in _gfx_btns.keys():
		var b: Button = _gfx_btns[k]
		if is_instance_valid(b):
			b.modulate = Color(0.35, 0.95, 1.0, 1.0) if k == mode else Color(0.75, 0.78, 0.85, 0.85)


func set_debug_toggle_state(enabled: bool) -> void:
	if debug_overlay_toggle:
		debug_overlay_toggle.set_pressed_no_signal(enabled)


func close() -> void:
	if open_as_page.is_valid():
		return   # a page has no close: switch tabs instead
	SoundManager.play_confirm()
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.15)
	await tween.finished
	visible = false
	settings_closed.emit()


## Turns the settings sheet into a full page: no close button, no dark backdrop, the panel fills the tab area.
func make_page() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _backdrop:
		_backdrop.visible = false
	if close_btn:
		close_btn.visible = false
	if panel_container and _center_container:
		_center_container.remove_child(panel_container)
		add_child(panel_container)
		move_child(panel_container, 0)
		panel_container.custom_minimum_size = Vector2.ZERO
		panel_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		panel_container.offset_left = 0.0
		panel_container.offset_top = 0.0
		panel_container.offset_right = 0.0
		panel_container.offset_bottom = 0.0
		panel_container.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	if _center_container:
		_center_container.visible = false


func _ask_reset_game() -> void:
	SoundManager.play_select()
	if _reset_title:
		_reset_title.text = "RESET GAME?"
	if _reset_msg:
		_reset_msg.text = "This erases your level, tokens, chips, names and look. You will start again from the intro.\nThe AI model stays.\n\nThis cannot be undone."
	if _reset_btn_row:
		_reset_btn_row.visible = true
	if _reset_layer:
		_reset_layer.visible = true


func _do_reset_game() -> void:
	SoundManager.play_confirm()
	if _reset_btn_row:
		_reset_btn_row.visible = false
	if _reset_title:
		_reset_title.text = "GAME RESET"
	if _reset_msg:
		_reset_msg.text = "Done. The app will close now.\nOpen it again to start fresh."
	SaveManager.wipe_progress()
	await get_tree().create_timer(2.2).timeout
	get_tree().quit()
