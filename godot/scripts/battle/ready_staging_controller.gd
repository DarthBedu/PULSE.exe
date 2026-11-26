extends Control
class_name ReadyStagingController

## Pre-Port In Tactical Staging & Loadout Check Modal
signal port_in_confirmed(sector_idx: int, wave_idx: int, sector_name: String)
signal edit_folder_requested
signal canceled

@onready var modal_panel: PanelContainer = $CenterContainer/PanelContainer
@onready var sector_title_label: Label = $CenterContainer/PanelContainer/Margin/VBox/HeaderHBox/SectorTitleLabel
@onready var threat_label: Label = $CenterContainer/PanelContainer/Margin/VBox/ThreatInfo/ThreatLabel
@onready var enemies_label: Label = $CenterContainer/PanelContainer/Margin/VBox/ThreatInfo/EnemiesLabel
@onready var drops_label: Label = $CenterContainer/PanelContainer/Margin/VBox/ThreatInfo/DropsLabel

@onready var folder_name_label: Label = $CenterContainer/PanelContainer/Margin/VBox/FolderCard/VBox/HBox/FolderNameLabel
@onready var chips_container: HBoxContainer = $CenterContainer/PanelContainer/Margin/VBox/FolderCard/VBox/ChipsContainer
@onready var combo_label: Label = $CenterContainer/PanelContainer/Margin/VBox/FolderCard/VBox/ComboLabel
@onready var edit_folder_btn: Button = $CenterContainer/PanelContainer/Margin/VBox/FolderCard/VBox/HBox/EditFolderBtn

@onready var cancel_btn: Button = $CenterContainer/PanelContainer/Margin/VBox/ButtonsHBox/CancelBtn
@onready var port_in_btn: Button = $CenterContainer/PanelContainer/Margin/VBox/ButtonsHBox/PortInBtn

var target_sector_idx: int = 0
var target_wave_idx: int = 0
var target_sector_name: String = "Task Sector"
var current_config: Dictionary = {}
var _is_closing: bool = false

func open(config: Dictionary) -> void:
	current_config = config
	var sec_name = str(config.get("name", "Task Sector"))
	var tokens = int(config.get("tokens", 40))
	var threat = "BOSS" if config.get("boss", false) else "NORMAL"
	var enemies = config.get("enemies", [])
	var desc := _format_enemy_summary(enemies)
	open_staging(0, 0, sec_name, desc, threat, tokens)

func _format_enemy_summary(enemies: Array) -> String:
	if enemies.is_empty():
		return "Standard Sector Viruses"
	var counts: Dictionary = {}
	var order: Array[String] = []
	for entry in enemies:
		var vid := ""
		if entry is Array and entry.size() > 0:
			vid = str(entry[0])
		elif entry is Dictionary:
			vid = str(entry.get("id", entry.get("name", "")))
		else:
			vid = str(entry)
		if vid == "":
			continue
		var label := vid.to_upper()
		if VirusDatabase.TYPES.has(vid):
			label = str(VirusDatabase.TYPES[vid].get("name", vid)).to_upper()
		var badge := VirusDatabase.format_weakness_badge(vid)
		if badge != "":
			label = "%s [%s]" % [label, badge]
		if not counts.has(label):
			counts[label] = 0
			order.append(label)
		counts[label] += 1
	var parts: Array[String] = []
	for label in order:
		var c: int = int(counts[label])
		parts.append("%s x%d" % [label, c] if c > 1 else label)
	return ", ".join(parts) if not parts.is_empty() else "Standard Sector Viruses"


func _ready() -> void:
	visible = false
	SheetKit.dock_bottom(self)   # bottom sheet: PORT IN and CANCEL are under the thumb
	if cancel_btn:
		cancel_btn.pressed.connect(_on_cancel_pressed)
		_style_secondary_btn(cancel_btn)
	if port_in_btn:
		port_in_btn.pressed.connect(_on_port_in_pressed)
		_style_primary_btn(port_in_btn)
	if edit_folder_btn:
		edit_folder_btn.pressed.connect(_on_edit_folder_pressed)
		_style_secondary_btn(edit_folder_btn)
	Global.theme_changed.connect(_apply_theme)
	_apply_theme(Global.theme_id)

func _apply_theme(_theme_id: String = "") -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.25, 0.8, 1.0))
	var bg: Color = th.get("bg", Color(0.04, 0.07, 0.14))
	if modal_panel:
		var sb := ThemeKit.unwrap(modal_panel.get_theme_stylebox("panel"))
		if sb is StyleBoxFlat:
			var dup := sb.duplicate() as StyleBoxFlat
			dup.bg_color = bg.lerp(Color(0.01, 0.02, 0.05), 0.35)
			dup.border_color = pri
			modal_panel.add_theme_stylebox_override("panel", dup)
	if sector_title_label:
		sector_title_label.add_theme_color_override("font_color", pri)

func open_staging(sector_idx: int, wave_idx: int, sector_name: String, enemies_desc: String = "", threat_level: String = "NORMAL", token_est: int = 40) -> void:
	_is_closing = false
	_apply_theme(Global.theme_id)
	if cancel_btn: cancel_btn.disabled = false
	if port_in_btn: port_in_btn.disabled = false
	if edit_folder_btn: edit_folder_btn.disabled = false

	target_sector_idx = sector_idx
	target_wave_idx = wave_idx
	target_sector_name = sector_name

	if sector_title_label:
		sector_title_label.text = "READY TO PORT IN // %s" % sector_name.to_upper()   # the header Icon already shows ⚡ (was shown twice)
	if threat_label:
		threat_label.text = "THREAT: %s" % threat_level
		threat_label.modulate = Color(1.0, 0.4, 0.4) if threat_level == "BOSS" else Color(0.3, 1.2, 0.8)
	if enemies_label:
		enemies_label.text = "👾 %s" % (enemies_desc if not enemies_desc.is_empty() else "Standard Sector Viruses")
	if drops_label:
		if token_est <= 0:
			drops_label.text = "🧪 SANDBOX MODE (NO REWARDS)"
		else:
			drops_label.text = "🪙 REWARD: ~%d Tokens + MEMORY SCRAP" % token_est

	_render_deck_preview()

	visible = true
	modulate.a = 0.0
	SoundManager.play_confirm()

	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.18)
	if modal_panel:
		var psz := modal_panel.size if modal_panel.size.x > 0.0 and modal_panel.size.y > 0.0 else modal_panel.get_combined_minimum_size()
		modal_panel.pivot_offset = psz * 0.5
		modal_panel.scale = Vector2(0.9, 0.9)
		tween.tween_property(modal_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _render_deck_preview() -> void:
	var active_lo: Dictionary = Global.get_active_loadout()
	var lo_name: String = str(active_lo.get("name", "Active Loadout"))
	var hand_preview: Array = Global.get_active_loadout_prompts().slice(0, 5)
	if hand_preview.is_empty():
		hand_preview = ["Cannon", "QuickShot", "Spread", "Sword", "Barrier"]

	if folder_name_label:
		folder_name_label.text = "LOADOUT: %s (%d CHIPS)" % [Global.shown_loadout_name(lo_name).to_upper(), hand_preview.size()]

	if chips_container:
		for c in chips_container.get_children():
			c.queue_free()

		var tags_found: Array[String] = []
		var norm_names: Array[String] = []

		for chip_entry in hand_preview:
			var chip_id: String = str(chip_entry["name"]) if chip_entry is Dictionary else str(chip_entry)
			var pinfo: Dictionary = PromptData.get_prompt(chip_id)
			var display_name: String = str(pinfo.get("name", chip_id))
			var tag: String = PromptData.tag_of(chip_id)
			if tag == "":
				tag = "Strike"
			norm_names.append(chip_id)
			tags_found.append(tag)

			var chip_panel = PanelContainer.new()
			var csb = StyleBoxFlat.new()
			csb.bg_color = Color(0.08, 0.12, 0.2, 0.95)
			csb.border_width_left = 1
			csb.border_width_top = 1
			csb.border_width_right = 1
			csb.border_width_bottom = 1
			csb.border_color = PromptData.TAG_COLORS.get(tag, Color(0.3, 0.8, 1.0, 0.7))
			csb.set_corner_radius_all(4)
			chip_panel.add_theme_stylebox_override("panel", csb)

			var margin = MarginContainer.new()
			margin.add_theme_constant_override("margin_left", 6)
			margin.add_theme_constant_override("margin_right", 6)
			margin.add_theme_constant_override("margin_top", 4)
			margin.add_theme_constant_override("margin_bottom", 4)

			var vbox = VBoxContainer.new()
			vbox.add_theme_constant_override("separation", 2)

			var cname = Label.new()
			cname.text = display_name
			cname.add_theme_font_size_override("font_size", 11)
			cname.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
			vbox.add_child(cname)

			var ctag = Label.new()
			ctag.text = "[%s]" % tag.to_upper()
			ctag.add_theme_font_size_override("font_size", 10)
			ctag.add_theme_color_override("font_color", PromptData.TAG_COLORS.get(tag, Color(1.2, 1.1, 0.4)))
			vbox.add_child(ctag)

			margin.add_child(vbox)
			chip_panel.add_child(margin)
			chips_container.add_child(chip_panel)

		if combo_label:
			var pa: Dictionary = ProgramAdvanceEngine.check_head_stack(norm_names)
			if not pa.is_empty():
				combo_label.text = "★ SUPER COMBO READY: %s!" % str(pa.get("title", "COMBO"))
				combo_label.modulate = Color(1.0, 0.90, 0.25)
			else:
				var combo_text := ""
				for i in range(tags_found.size() - 1):
					var t1 := tags_found[i]
					var t2 := tags_found[i + 1]
					if t1 == "Boost" and t2 == "Strike":
						combo_text = "⚡ COMBO READY: BOOST > STRIKE (+50% DMG)"
						break
					elif t1 == "Disrupt" and t2 == "Strike":
						combo_text = "⚡ COMBO READY: DISRUPT > STRIKE (+30% DMG + STUN)"
						break
					elif t1 == "Guard" and t2 == "Patch":
						combo_text = "⚡ COMBO READY: GUARD > PATCH (+25 HP)"
						break
				if combo_text != "":
					combo_label.text = combo_text
					combo_label.modulate = Color(0.4, 1.3, 0.8)
				else:
					combo_label.text = "TIP: Some chips are stronger in a row. In battle, tap MY CHIPS to change the order."
					combo_label.modulate = Color(0.7, 0.8, 0.9)

func close() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.15)
	await tween.finished
	visible = false

func _on_cancel_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	if cancel_btn: cancel_btn.disabled = true
	if port_in_btn: port_in_btn.disabled = true
	if edit_folder_btn: edit_folder_btn.disabled = true
	SoundManager.play_confirm()
	close()
	canceled.emit()

func _on_port_in_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	if cancel_btn: cancel_btn.disabled = true
	if port_in_btn: port_in_btn.disabled = true
	if edit_folder_btn: edit_folder_btn.disabled = true
	SoundManager.play_advance()
	close()
	port_in_confirmed.emit(target_sector_idx, target_wave_idx, target_sector_name)

func _on_edit_folder_pressed() -> void:
	if _is_closing:
		return
	_is_closing = true
	if cancel_btn: cancel_btn.disabled = true
	if port_in_btn: port_in_btn.disabled = true
	if edit_folder_btn: edit_folder_btn.disabled = true
	SoundManager.play_confirm()
	close()
	edit_folder_requested.emit()

func _style_primary_btn(btn: Button) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.4, 0.65, 0.95)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.3, 0.9, 1.0)
	sb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", sb)

	var hsb = sb.duplicate()
	hsb.bg_color = Color(0.18, 0.55, 0.85, 0.95)
	hsb.border_color = Color.WHITE
	btn.add_theme_stylebox_override("hover", hsb)
	btn.add_theme_stylebox_override("pressed", hsb)

func _style_secondary_btn(btn: Button) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.12, 0.9)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.4, 0.5, 0.6)
	sb.set_corner_radius_all(6)
	btn.add_theme_stylebox_override("normal", sb)
