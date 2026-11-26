extends Control
class_name SettingsController

signal settings_closed
signal replay_setup_requested
signal debug_overlay_toggled(enabled: bool)
signal theme_workbench_requested   # the style picker lives in the Theme Workbench; Settings only links to it

const CONTENT_PATH: String = "CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox"
# Top to bottom. Updates first (used most), then style, then sound, then the rest.
const SECTION_ORDER: Array[String] = [
	"UpdateHdr", "UpdateInfoVBox", "HSepUpdate",
	"ThemeHdr", "ThemeRow", "ThemeGrid", "HSep2",
	"AudioHdr", "SfxToggle", "VolHBox", "ChirpToggle", "HSep1",
	"LifeHdr", "EncountersToggle", "BatterySaverToggle", "DebugOverlayToggle", "HSep3",
	"SetupHdr", "ReplaySetupBtn",
]

var theme_row_btn: Button = null

## Set by the host. When valid, the settings screen is a page: open() calls this instead of sliding a sheet up.
var open_as_page: Callable = Callable()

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

# 8 Stylized Theme Buttons
@onready var btn_hyper_pop: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeHyperPop")
@onready var btn_acid_rave: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeAcidRave")
@onready var btn_synthwave: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeSynthwave")
@onready var btn_neo_pet: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeNeoPet")
@onready var btn_tactical: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeTactical")
@onready var btn_eva: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeEva")
@onready var btn_one_bit: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeOneBit")
@onready var btn_void: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeVoid")

# Legacy compatibility accessors
@onready var btn_cyan: Button = btn_neo_pet if btn_neo_pet else get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeCyan")
@onready var btn_crimson: Button = btn_eva if btn_eva else get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeCrimson")
@onready var btn_undernet: Button = btn_synthwave if btn_synthwave else get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeUndernet")
@onready var btn_gold: Button = btn_hyper_pop if btn_hyper_pop else get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/ThemeGrid/ThemeGold")

# In-App Firmware & APK Update Elements
@onready var installed_ver_label: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/UpdateInfoVBox/VersionHBox/InstalledVerLabel")
@onready var server_host_label: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/UpdateInfoVBox/VersionHBox/ServerHostLabel")
@onready var check_update_btn: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/UpdateInfoVBox/CheckUpdateBtn")
@onready var update_status_label: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/UpdateInfoVBox/UpdateStatusLabel")
@onready var update_notes_label: Label = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/UpdateInfoVBox/UpdateNotesLabel")
@onready var update_action_btn: Button = get_node_or_null("CenterContainer/PanelContainer/Margin/VBox/Scroll/ContentVBox/UpdateInfoVBox/UpdateActionBtn")
@onready var update_http_req: HTTPRequest = get_node_or_null("UpdateHttpRequest")

var _pending_apk_url: String = ""

func _ready() -> void:
	visible = false
	if close_btn:
		close_btn.pressed.connect(close)
	SheetKit.dock_bottom(self, true, 56.0, Callable(self, "close"))   # tall bottom sheet; tap the dark strip to close
	_build_theme_row_and_order()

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

	# 8 Stylized Theme Button Bindings
	var th_btns = [btn_hyper_pop, btn_acid_rave, btn_synthwave, btn_neo_pet, btn_tactical, btn_eva, btn_one_bit, btn_void]
	for b in th_btns:
		if b and Global.font_tech:
			b.add_theme_font_override("font", Global.font_tech)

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

	if check_update_btn and Global.font_tech:
		check_update_btn.add_theme_font_override("font", Global.font_tech)
	if update_action_btn and Global.font_tech:
		update_action_btn.add_theme_font_override("font", Global.font_tech)
	if installed_ver_label and Global.font_mono:
		installed_ver_label.add_theme_font_override("font", Global.font_mono)
	if server_host_label and Global.font_mono:
		server_host_label.add_theme_font_override("font", Global.font_mono)

	if replay_setup_btn:
		replay_setup_btn.pressed.connect(func():
			SoundManager.play_confirm()
			close()
			replay_setup_requested.emit()
		)
		var _rst := Button.new()
		_rst.text = "RESET GAME"
		_rst.custom_minimum_size = Vector2(0, 72)
		_rst.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55))
		var _rsb := StyleBoxFlat.new()
		_rsb.bg_color = Color(0.18, 0.04, 0.06, 1.0)
		_rsb.border_color = Color(1.0, 0.3, 0.35, 1.0)
		_rsb.set_border_width_all(2)
		_rsb.set_corner_radius_all(8)
		_rst.add_theme_stylebox_override("normal", _rsb)
		_rst.pressed.connect(_ask_reset_game)
		replay_setup_btn.get_parent().add_child(_rst)

	# Setup Update HTTP Client and Actions
	if update_http_req:
		update_http_req.request_completed.connect(_on_update_request_completed)
	else:
		update_http_req = HTTPRequest.new()
		update_http_req.timeout = 10.0
		add_child(update_http_req)
		update_http_req.request_completed.connect(_on_update_request_completed)

	if check_update_btn:
		check_update_btn.pressed.connect(_on_check_update_pressed)

	if update_action_btn:
		update_action_btn.pressed.connect(_on_update_action_pressed)

	_refresh_version_display()

func _build_theme_row_and_order() -> void:
	var content: Control = get_node_or_null(CONTENT_PATH) as Control
	if content == null:
		return
	# One row replaces the 8 style buttons (the Theme Workbench is the one place to pick a style).
	var grid: Control = content.get_node_or_null("ThemeGrid") as Control
	if grid:
		grid.visible = false
	theme_row_btn = Button.new()
	theme_row_btn.name = "ThemeRow"
	theme_row_btn.custom_minimum_size = Vector2(0.0, 56.0)
	theme_row_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	theme_row_btn.add_theme_font_size_override("font_size", 15)
	if Global.font_tech:
		theme_row_btn.add_theme_font_override("font", Global.font_tech)
	theme_row_btn.pressed.connect(func():
		SoundManager.play_confirm()
		close()
		theme_workbench_requested.emit()
	)
	content.add_child(theme_row_btn)
	Global.theme_changed.connect(func(_id: String = ""): _refresh_theme_row())
	_refresh_theme_row()
	# Reorder the sections.
	var i: int = 0
	for nm in SECTION_ORDER:
		var n: Node = content.get_node_or_null(nm)
		if n:
			content.move_child(n, i)
			i += 1
	_build_subtabs(content)

# ---- Sub-tabs: GENERAL, BATTLE, AUDIO, STYLE ----
const SUBTAB_GROUPS: Dictionary = {
	"GENERAL": ["UpdateHdr", "UpdateInfoVBox", "HSepUpdate", "LifeHdr", "BatterySaverToggle", "DebugOverlayToggle", "HSep3", "SetupHdr", "ReplaySetupBtn"],
	"BATTLE": ["BattleHdr", "TipsToggle", "TipsNote", "EncountersToggle"],
	"AUDIO": ["AudioHdr", "SfxToggle", "VolHBox", "ChirpToggle", "HSep1"],
	"STYLE": ["ThemeHdr", "ThemeRow", "HSep2"],
}
var _subtab_btns: Dictionary = {}
var _subtab_content: Control = null
var tips_toggle: CheckBox = null

func _build_subtabs(content: Control) -> void:
	_subtab_content = content
	# New BATTLE section: tips on/off.
	var hdr_src: Label = content.get_node_or_null("AudioHdr") as Label
	var battle_hdr := Label.new()
	battle_hdr.name = "BattleHdr"
	battle_hdr.text = "BATTLE"
	if hdr_src:
		battle_hdr.label_settings = hdr_src.label_settings
		for k in ["font_size", "font_color"]:
			if hdr_src.has_theme_font_size_override("font_size") and k == "font_size":
				battle_hdr.add_theme_font_size_override("font_size", hdr_src.get_theme_font_size("font_size"))
			if hdr_src.has_theme_color_override("font_color") and k == "font_color":
				battle_hdr.add_theme_color_override("font_color", hdr_src.get_theme_color("font_color"))
		if hdr_src.has_theme_font_override("font"):
			battle_hdr.add_theme_font_override("font", hdr_src.get_theme_font("font"))
	content.add_child(battle_hdr)
	tips_toggle = CheckBox.new()
	tips_toggle.name = "TipsToggle"
	tips_toggle.text = "Battle tips near the agent"
	tips_toggle.custom_minimum_size = Vector2(0.0, 56.0)
	if sfx_toggle:
		tips_toggle.theme_type_variation = sfx_toggle.theme_type_variation
		if sfx_toggle.has_theme_font_size_override("font_size"):
			tips_toggle.add_theme_font_size_override("font_size", sfx_toggle.get_theme_font_size("font_size"))
		if sfx_toggle.has_theme_font_override("font"):
			tips_toggle.add_theme_font_override("font", sfx_toggle.get_theme_font("font"))
	tips_toggle.button_pressed = Global.battle_tips_enabled
	tips_toggle.toggled.connect(func(val):
		Global.battle_tips_enabled = val
		SoundManager.play_confirm()
		SaveManager.save_game()
	)
	content.add_child(tips_toggle)
	var note := Label.new()
	note.name = "TipsNote"
	note.text = "Shows a short hint (like PARRY IT) beside the agent while an attack is coming. The parry ring always shows."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 13)
	note.modulate = Color(1, 1, 1, 0.65)
	content.add_child(note)
	content.move_child(battle_hdr, 0)
	content.move_child(tips_toggle, 1)
	content.move_child(note, 2)
	# Tab row above the scroll area.
	var vbox: Control = content.get_parent().get_parent() as Control   # Scroll -> VBox
	var scroll: Node = content.get_parent()
	var row := HBoxContainer.new()
	row.name = "SubTabRow"
	row.add_theme_constant_override("separation", 6)
	var grp := ButtonGroup.new()
	for nm in ["GENERAL", "BATTLE", "AUDIO", "STYLE"]:
		var b := Button.new()
		b.text = nm
		b.toggle_mode = true
		b.button_group = grp
		b.custom_minimum_size = Vector2(0.0, 52.0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 15)
		if Global.font_tech:
			b.add_theme_font_override("font", Global.font_tech)
		b.pressed.connect(func():
			SoundManager.play_confirm()
			_show_subtab(nm)
		)
		row.add_child(b)
		_subtab_btns[nm] = b
	vbox.add_child(row)
	vbox.move_child(row, scroll.get_index())
	_show_subtab("GENERAL")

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
	if _subtab_btns.has(name_):
		(_subtab_btns[name_] as Button).set_pressed_no_signal(true)
	var sc := _subtab_content.get_parent() as ScrollContainer
	if sc:
		sc.scroll_vertical = 0

func _refresh_theme_row() -> void:
	if theme_row_btn == null:
		return
	var th: Dictionary = Global.get_current_theme()
	theme_row_btn.text = "  STYLE:  %s     CHANGE  >" % str(th.get("name", Global.theme_id)).to_upper()

func _refresh_version_display() -> void:
	if installed_ver_label:
		installed_ver_label.text = "Current: v%s (Build %d)" % [Global.APP_VERSION_NAME, Global.APP_VERSION_CODE]
	if server_host_label:
		var clean_host = Global.get_update_server_url().replace("http://", "").replace("https://", "")
		server_host_label.text = clean_host
		# The private server address is for the developer only.
		server_host_label.visible = OS.is_debug_build()

func _on_check_update_pressed() -> void:
	SoundManager.play_confirm()
	if not update_http_req:
		return
	if check_update_btn:
		check_update_btn.disabled = true
		check_update_btn.text = "⏳ CHECKING SERVER..."
	if update_status_label:
		update_status_label.text = ("Querying %s/appversion.json..." % Global.get_update_server_url()) if OS.is_debug_build() else "Checking for a new version..."
	if update_notes_label:
		update_notes_label.visible = false
	if update_action_btn:
		update_action_btn.visible = false

	var manifest_url = Global.get_update_server_url() + "/appversion.json"
	var err = update_http_req.request(manifest_url)
	if err != OK:
		if check_update_btn:
			check_update_btn.disabled = false
			check_update_btn.text = "🔍 CHECK FOR UPDATES"
		if update_status_label:
			update_status_label.text = "⚠️ Network error (%d): Could not reach update host." % err

func _on_update_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if check_update_btn:
		check_update_btn.disabled = false
		check_update_btn.text = "🔍 CHECK FOR UPDATES"

	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		if update_status_label:
			if OS.is_debug_build():
				update_status_label.text = "⚠️ Server unreachable (%d / HTTP %d).\nCheck Tailscale connection to 100.93.198.40." % [result, response_code]
			else:
				update_status_label.text = "⚠️ Could not reach the update server. Please try again later."
		return

	var json = JSON.new()
	var parse_err = json.parse(body.get_string_from_utf8())
	if parse_err != OK or not (json.data is Dictionary):
		if update_status_label:
			update_status_label.text = "⚠️ Invalid response payload from update server."
		return

	var manifest: Dictionary = json.data
	var remote_code = int(manifest.get("versionCode", 0))
	var remote_name = str(manifest.get("versionName", "1.0"))
	var notes = str(manifest.get("notes", "")).strip_edges()
	var apk_rel = str(manifest.get("apkUrl", "/download/pulse_tensorgrid.apk"))
	var size_bytes = int(manifest.get("size", 0))
	var size_mb = float(size_bytes) / (1024.0 * 1024.0)

	var base_url = Global.get_update_server_url()
	if apk_rel.begins_with("http://") or apk_rel.begins_with("https://"):
		_pending_apk_url = apk_rel
	else:
		_pending_apk_url = base_url + (apk_rel if apk_rel.begins_with("/") else "/" + apk_rel)

	if remote_code > Global.APP_VERSION_CODE:
		SoundManager.play_advance()
		if update_status_label:
			update_status_label.text = "✨ NEW UPDATE AVAILABLE!\nVersion %s (Build %d) • %.1f MB" % [remote_name, remote_code, size_mb]
		if update_notes_label and notes != "":
			update_notes_label.text = "Changelog:\n" + notes
			update_notes_label.visible = true
		if update_action_btn:
			update_action_btn.text = "📥 DOWNLOAD & INSTALL v%s" % remote_name
			update_action_btn.visible = true
	else:
		if update_status_label:
			update_status_label.text = "✅ PULSE is up to date! (v%s • Build %d)" % [Global.APP_VERSION_NAME, Global.APP_VERSION_CODE]
		if update_notes_label:
			update_notes_label.visible = false
		if update_action_btn:
			update_action_btn.visible = false

func _on_update_action_pressed() -> void:
	SoundManager.play_confirm()
	if _pending_apk_url == "":
		return
	if update_status_label:
		update_status_label.text = "Opening browser / APK package installer:\n%s" % _pending_apk_url
	OS.shell_open(_pending_apk_url)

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
	
	# Legacy aliases normalization for selection highlight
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
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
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
	_refresh_version_display()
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
	var bd := get_node_or_null("Backdrop")
	if bd:
		bd.visible = false
	if close_btn:
		close_btn.visible = false
	var center := get_node_or_null("CenterContainer") as Control
	if panel_container and center:
		center.remove_child(panel_container)
		add_child(panel_container)
		move_child(panel_container, 0)
		panel_container.custom_minimum_size = Vector2.ZERO
		panel_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		panel_container.offset_left = 0.0
		panel_container.offset_top = 0.0
		panel_container.offset_right = 0.0
		panel_container.offset_bottom = 0.0
		panel_container.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	if center:
		center.visible = false

## ---- Reset game (with confirmation) ----
var _reset_layer: CanvasLayer = null

func _ask_reset_game() -> void:
	SoundManager.play_select()
	if _reset_layer and is_instance_valid(_reset_layer):
		_reset_layer.queue_free()
	_reset_layer = CanvasLayer.new()
	_reset_layer.layer = 120
	add_child(_reset_layer)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_reset_layer.add_child(dim)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reset_layer.add_child(cc)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(900, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.03, 0.05, 0.98)
	sb.border_color = Color(1.0, 0.3, 0.35)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", sb)
	cc.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "RESET GAME?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
	vb.add_child(title)

	var msg := Label.new()
	msg.text = "This erases your level, tokens, chips, names and look. You will start again from the intro.\nThe AI model stays.\n\nThis cannot be undone."
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.add_theme_font_size_override("font_size", 30)
	vb.add_child(msg)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	vb.add_child(row)

	var cancel := Button.new()
	cancel.text = "CANCEL"
	cancel.custom_minimum_size = Vector2(0, 90)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.add_theme_font_size_override("font_size", 32)
	cancel.pressed.connect(func():
		SoundManager.play_cancel()
		_reset_layer.queue_free()
		_reset_layer = null
	)
	row.add_child(cancel)

	var ok := Button.new()
	ok.text = "YES, RESET"
	ok.custom_minimum_size = Vector2(0, 90)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.add_theme_font_size_override("font_size", 32)
	ok.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55))
	ok.pressed.connect(_do_reset_game.bind(msg, row, title))
	row.add_child(ok)

func _do_reset_game(msg: Label, row: HBoxContainer, title: Label) -> void:
	SoundManager.play_confirm()
	row.visible = false
	title.text = "GAME RESET"
	msg.text = "Done. The app will close now.\nOpen it again to start fresh."
	SaveManager.wipe_progress()
	await get_tree().create_timer(2.2).timeout
	get_tree().quit()
