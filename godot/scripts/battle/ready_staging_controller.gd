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

func open(config: Dictionary) -> void:
	current_config = config
	var sec_name = config.get("name", "Task Sector")
	var area = config.get("area", "task")
	var tokens = config.get("tokens", 40)
	var threat = "BOSS" if config.get("boss", false) else "NORMAL"
	var enemies = config.get("enemies", [])
	var desc = ""
	if enemies.size() > 0:
		desc = "%s x%d" % [enemies[0][0].to_upper(), enemies.size()]
	open_staging(0, 0, sec_name, desc, threat, tokens)


func _ready() -> void:
	visible = false
	if cancel_btn:
		cancel_btn.pressed.connect(_on_cancel_pressed)
		_style_secondary_btn(cancel_btn)
	if port_in_btn:
		port_in_btn.pressed.connect(_on_port_in_pressed)
		_style_primary_btn(port_in_btn)
	if edit_folder_btn:
		edit_folder_btn.pressed.connect(_on_edit_folder_pressed)
		_style_secondary_btn(edit_folder_btn)

func open_staging(sector_idx: int, wave_idx: int, sector_name: String, enemies_desc: String = "", threat_level: String = "NORMAL", token_est: int = 40) -> void:
	target_sector_idx = sector_idx
	target_wave_idx = wave_idx
	target_sector_name = sector_name

	if sector_title_label:
		sector_title_label.text = "⚡ READY FOR PORT IN // %s" % sector_name.to_upper()
	if threat_label:
		threat_label.text = "THREAT: %s" % threat_level
		threat_label.modulate = Color(1.0, 0.4, 0.4) if threat_level == "BOSS" else Color(0.3, 1.2, 0.8)
	if enemies_label:
		enemies_label.text = "👾 %s" % (enemies_desc if not enemies_desc.is_empty() else "Standard Sector Viruses")
	if drops_label:
		drops_label.text = "🪙 REWARD: ~%dz + MEMORY SCRAP" % token_est

	_render_deck_preview()

	visible = true
	modulate.a = 0.0
	SoundManager.play_confirm()

	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.18)
	if modal_panel:
		modal_panel.scale = Vector2(0.9, 0.9)
		tween.tween_property(modal_panel, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _render_deck_preview() -> void:
	if folder_name_label:
		folder_name_label.text = "ACTIVE FOLDER: FOLDER 1 (%d/30 PROMPTS)" % Global.folder.size()

	if chips_container:
		for c in chips_container.get_children():
			c.queue_free()

		var hand_preview = Global.folder.slice(0, 3)
		if hand_preview.is_empty():
			hand_preview = Global.default_deck.slice(0, 3)

		var tags_found: Array[String] = []

		for chip in hand_preview:
			var tag = chip.get("tag", Global.get_chip_tag(chip.get("name", "")))
			if not tags_found.has(tag):
				tags_found.append(tag)

			var chip_panel = PanelContainer.new()
			var csb = StyleBoxFlat.new()
			csb.bg_color = Color(0.08, 0.12, 0.2, 0.95)
			csb.border_width_left = 1
			csb.border_width_top = 1
			csb.border_width_right = 1
			csb.border_width_bottom = 1
			csb.border_color = Color(0.3, 0.8, 1.0, 0.7)
			csb.set_corner_radius_all(4)
			chip_panel.add_theme_stylebox_override("panel", csb)

			var margin = MarginContainer.new()
			margin.add_theme_constant_override("margin_left", 8)
			margin.add_theme_constant_override("margin_right", 8)
			margin.add_theme_constant_override("margin_top", 4)
			margin.add_theme_constant_override("margin_bottom", 4)

			var vbox = VBoxContainer.new()
			vbox.add_theme_constant_override("separation", 2)

			var cname = Label.new()
			cname.text = chip.get("name", "Prompt")
			cname.add_theme_font_size_override("font_size", 11)
			cname.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
			vbox.add_child(cname)

			var ctag = Label.new()
			ctag.text = "[%s]" % tag.to_upper()
			ctag.add_theme_font_size_override("font_size", 9)
			ctag.add_theme_color_override("font_color", Color(1.2, 1.1, 0.4))
			vbox.add_child(ctag)

			margin.add_child(vbox)
			chip_panel.add_child(margin)
			chips_container.add_child(chip_panel)

		if combo_label:
			if tags_found.has("Strike") and tags_found.has("Guard"):
				combo_label.text = "⚡ SYNERGY DETECTED: [Aegis Counter] Ready!"
				combo_label.modulate = Color(1.3, 1.2, 0.3)
			elif tags_found.has("Strike") and tags_found.has("Patch"):
				combo_label.text = "⚡ SYNERGY DETECTED: [Drain Spike] Ready!"
				combo_label.modulate = Color(0.4, 1.3, 0.8)
			else:
				combo_label.text = "PROMPT COMBOS: Balanced opening hand."
				combo_label.modulate = Color(0.7, 0.8, 0.9)

func close() -> void:
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.15)
	await tween.finished
	visible = false

func _on_cancel_pressed() -> void:
	SoundManager.play_confirm()
	close()
	canceled.emit()

func _on_port_in_pressed() -> void:
	SoundManager.play_advance()
	close()
	port_in_confirmed.emit(target_sector_idx, target_wave_idx, target_sector_name)

func _on_edit_folder_pressed() -> void:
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
