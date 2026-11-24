extends Control
class_name SettingsController

signal settings_closed
signal replay_setup_requested
signal debug_overlay_toggled(enabled: bool)

@onready var panel_container: PanelContainer = $CenterContainer/PanelContainer
@onready var close_btn: Button = $CenterContainer/PanelContainer/Margin/VBox/HeaderHBox/CloseBtn
@onready var replay_setup_btn: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ReplaySetupBtn")

@onready var sfx_toggle: CheckBox = $CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/SfxToggle
@onready var vol_slider: HSlider = $CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/VolHBox/VolSlider
@onready var vol_val_lbl: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/VolHBox/VolVal")
@onready var chirp_toggle: CheckBox = $CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ChirpToggle
@onready var encounters_toggle: CheckBox = $CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/EncountersToggle
@onready var battery_saver_toggle: CheckBox = $CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/BatterySaverToggle
@onready var debug_overlay_toggle: CheckBox = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/DebugOverlayToggle")

@onready var btn_cyan: Button = $CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeCyan
@onready var btn_crimson: Button = $CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeCrimson
@onready var btn_undernet: Button = $CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeUndernet
@onready var btn_gold: Button = $CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeGold

func _ready() -> void:
	visible = false
	if close_btn:
		close_btn.pressed.connect(close)

	if sfx_toggle:
		sfx_toggle.button_pressed = SoundManager.sfx_enabled
		sfx_toggle.toggled.connect(func(val):
			SoundManager.sfx_enabled = val
			if val: SoundManager.play_confirm()
			SaveManager.save_game()
		)

	if vol_slider:
		vol_slider.value = Global.sfx_volume
		if vol_val_lbl:
			vol_val_lbl.text = "%d%%" % int(round(Global.sfx_volume * 100.0))
		vol_slider.value_changed.connect(func(val):
			Global.sfx_volume = val
			if vol_val_lbl:
				vol_val_lbl.text = "%d%%" % int(round(float(val) * 100.0))
			var bus_idx = AudioServer.get_bus_index("Master")
			if bus_idx >= 0:
				AudioServer.set_bus_volume_db(bus_idx, linear_to_db(val) if val > 0.0 else -80.0)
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

	if battery_saver_toggle:
		battery_saver_toggle.button_pressed = Global.battery_saver
		battery_saver_toggle.toggled.connect(func(val):
			Global.battery_saver = val
			OS.low_processor_usage_mode = val
			SaveManager.save_game()
		)

	if debug_overlay_toggle:
		debug_overlay_toggle.toggled.connect(func(val):
			SoundManager.play_confirm()
			debug_overlay_toggled.emit(val)
		)

	if btn_cyan:
		btn_cyan.pressed.connect(func(): _select_theme("cyan"))
	if btn_crimson:
		btn_crimson.pressed.connect(func(): _select_theme("crimson"))
	if btn_undernet:
		btn_undernet.pressed.connect(func(): _select_theme("undernet"))
	if btn_gold:
		btn_gold.pressed.connect(func(): _select_theme("gold"))

	if replay_setup_btn:
		replay_setup_btn.pressed.connect(func():
			SoundManager.play_confirm()
			close()
			replay_setup_requested.emit()
		)

func _select_theme(theme_id: String) -> void:
	SoundManager.play_confirm()
	Global.set_theme(theme_id)
	_update_theme_buttons()
	_update_modal_border()

func _update_modal_border() -> void:
	var th = Global.get_current_theme()
	var pri_col = th.get("primary", Color(0.2, 0.85, 1.0))
	if panel_container:
		var sb = panel_container.get_theme_stylebox("panel")
		if sb and sb is StyleBoxFlat:
			sb.border_color = pri_col

func _update_theme_buttons() -> void:
	var cur = Global.theme_id
	var buttons = {
		"cyan": btn_cyan,
		"crimson": btn_crimson,
		"undernet": btn_undernet,
		"gold": btn_gold
	}
	for tid in buttons:
		var btn: Button = buttons[tid]
		if not btn: continue
		var is_active = (cur == tid)
		var sb = StyleBoxFlat.new()
		sb.set_corner_radius_all(6)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		if is_active:
			sb.bg_color = Color(0.12, 0.22, 0.35, 0.95)
			sb.border_color = Color(1.5, 1.3, 0.3)
			btn.modulate = Color(1.2, 1.2, 1.2)
		else:
			sb.bg_color = Color(0.06, 0.08, 0.14, 0.85)
			sb.border_color = Color(0.3, 0.4, 0.5)
			btn.modulate = Color.WHITE
		btn.add_theme_stylebox_override("normal", sb)

func open() -> void:
	SoundManager.play_confirm()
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
	if battery_saver_toggle:
		battery_saver_toggle.set_pressed_no_signal(Global.battery_saver)
	visible = true
	modulate.a = 0.0
	_update_theme_buttons()
	_update_modal_border()

	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.2)
	if panel_container:
		var psz := panel_container.size if panel_container.size.x > 0.0 and panel_container.size.y > 0.0 else panel_container.get_combined_minimum_size()
		panel_container.pivot_offset = psz * 0.5
		panel_container.scale = Vector2(0.9, 0.9)
		tween.tween_property(panel_container, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func set_debug_toggle_state(enabled: bool) -> void:
	if debug_overlay_toggle:
		debug_overlay_toggle.set_pressed_no_signal(enabled)

func close() -> void:
	SoundManager.play_confirm()
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.15)
	await tween.finished
	visible = false
	settings_closed.emit()
