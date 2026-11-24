extends Control
class_name SectorNavController

## Cyberspace Net Sector Navigator: allows jumping to any sector & viewing best Buster Ranks
signal sector_selected(wave_index: int)

@onready var modal_panel: PanelContainer = get_node_or_null("PanelContainer")
@onready var close_btn: Button = get_node_or_null("PanelContainer/Margin/VBox/HeaderHBox/CloseBtn")
@onready var sector_list: VBoxContainer = get_node_or_null("PanelContainer/Margin/VBox/Scroll/SectorList")

const SECTORS = [
	{
		"id": "task",
		"name": "SECTOR 1: TASK SECTOR",
		"subtitle": "Daily Task Nodes & Guided Calibration",
		"enemies": "Adware (60 HP), Trojan (65 HP)",
		"primary_virus": "trojan",
		"target_wave": 0,
		"color": Color(0.15, 0.9, 0.8)
	},
	{
		"id": "body",
		"name": "SECTOR 2: BODY SECTOR",
		"subtitle": "Hardware Sensors & Thermal Core",
		"enemies": "Boss MOTHBALL (340 HP)",
		"primary_virus": "mothball",
		"target_wave": 2,
		"color": Color(1.0, 0.75, 0.2)
	},
	{
		"id": "memory",
		"name": "SECTOR 3: MEMORY SECTOR",
		"subtitle": "Partition Archive & Void Singularity",
		"enemies": "Boss LACUNA (420 HP) + Blotch",
		"primary_virus": "lacuna",
		"target_wave": 3,
		"color": Color(0.75, 0.5, 1.0)
	},
	{
		"id": "undernet",
		"name": "SECTOR 4: UNDERNET SECTOR",
		"subtitle": "Shadow Depths beyond Firewall",
		"enemies": "Boss NIGHTJAR (380 HP)",
		"primary_virus": "nightjar",
		"target_wave": 4,
		"color": Color(1.0, 0.35, 0.5)
	},
	{
		"id": "core",
		"name": "SECTOR 5: DEEP CORE",
		"subtitle": "Epicenter: Backlog Titan Showdown",
		"enemies": "Final Boss UNDONE (480 HP)",
		"primary_virus": "undone",
		"target_wave": 5,
		"color": Color(1.3, 1.1, 0.3)
	}
]

func _ready() -> void:
	visible = false
	if close_btn:
		close_btn.pressed.connect(close)
	Global.theme_changed.connect(_apply_theme)
	_apply_theme(Global.theme_id)

func _apply_theme(_theme_id: String) -> void:
	if not modal_panel:
		return
	var th = Global.get_current_theme()
	var pri = th.get("primary", Color(0.1, 0.75, 0.85))
	var bg = th.get("bg", Color(0.04, 0.06, 0.1))
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg.lerp(Color(0.01, 0.02, 0.05), 0.3)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = pri
	sb.set_corner_radius_all(10)
	sb.shadow_color = pri.lerp(Color.BLACK, 0.7)
	sb.shadow_size = 10
	modal_panel.add_theme_stylebox_override("panel", sb)

func open() -> void:
	SoundManager.play_confirm()
	visible = true
	_apply_theme(Global.theme_id)
	_render_sectors()

func close() -> void:
	SoundManager.play_confirm()
	visible = false

func _render_sectors() -> void:
	if not sector_list:
		return
	for c in sector_list.get_children():
		c.queue_free()

	for sec in SECTORS:
		var card = PanelContainer.new()
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.08, 0.14, 0.95)
		sb.border_width_left = 4
		sb.border_color = sec["color"]
		sb.set_corner_radius_all(6)
		card.add_theme_stylebox_override("panel", sb)

		var margin = MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 12)
		margin.add_theme_constant_override("margin_top", 8)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_bottom", 8)

		var hbox = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)

		var info_vbox = VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vbox.add_theme_constant_override("separation", 2)

		var name_label = Label.new()
		name_label.text = sec["name"]
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_label.add_theme_color_override("font_color", sec["color"])
		name_label.add_theme_font_size_override("font_size", 13)
		info_vbox.add_child(name_label)

		var sub_label = Label.new()
		sub_label.text = sec["subtitle"]
		sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_label.add_theme_color_override("font_color", Color(0.75, 0.82, 0.9))
		sub_label.add_theme_font_size_override("font_size", 11)
		info_vbox.add_child(sub_label)

		var enemy_label = Label.new()
		var badge := VirusDatabase.format_weakness_badge(str(sec.get("primary_virus", "")))
		enemy_label.text = ("👾 %s  [%s]" % [sec["enemies"], badge]) if badge != "" else ("👾 %s" % sec["enemies"])
		enemy_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		enemy_label.add_theme_color_override("font_color", Color(0.55, 0.65, 0.75))
		enemy_label.add_theme_font_size_override("font_size", 11)
		info_vbox.add_child(enemy_label)

		var tw: int = int(sec["target_wave"])
		var best_rank = Global.wave_records.get(str(tw), Global.wave_records.get(tw, "--"))
		var rank_box = HBoxContainer.new()
		rank_box.add_theme_constant_override("separation", 4)
		var rank_hdr = Label.new()
		rank_hdr.text = "RECORD:"
		rank_hdr.add_theme_font_size_override("font_size", 10)
		rank_hdr.add_theme_color_override("font_color", Color(0.5, 0.6, 0.7))
		rank_box.add_child(rank_hdr)

		var rank_badge = Label.new()
		rank_badge.text = "[ RANK %s ]" % str(best_rank)
		rank_badge.add_theme_font_size_override("font_size", 11)
		if best_rank == "S":
			rank_badge.add_theme_color_override("font_color", Color(1.5, 1.3, 0.3))
		elif best_rank == "9":
			rank_badge.add_theme_color_override("font_color", Color(0.3, 1.2, 1.4))
		elif best_rank == "7":
			rank_badge.add_theme_color_override("font_color", Color(0.3, 1.2, 0.6))
		elif best_rank == "5":
			rank_badge.add_theme_color_override("font_color", Color(1.2, 0.8, 0.3))
		else:
			rank_badge.add_theme_color_override("font_color", Color(0.6, 0.65, 0.7))
		rank_box.add_child(rank_badge)
		info_vbox.add_child(rank_box)

		hbox.add_child(info_vbox)

		var jack_btn = Button.new()
		jack_btn.text = "⚡ PORT IN"
		jack_btn.custom_minimum_size = Vector2(90, 44)
		jack_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		jack_btn.add_theme_font_size_override("font_size", 12)
		_style_jack_button(jack_btn, sec["color"])
		jack_btn.pressed.connect(func():
			_on_jack_in(sec["target_wave"])
		)
		hbox.add_child(jack_btn)

		margin.add_child(hbox)
		card.add_child(margin)
		sector_list.add_child(card)

func _style_jack_button(btn: Button, accent: Color) -> void:
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.16, 0.25, 0.95)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = accent
	sb.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("normal", sb)

	var hsb = StyleBoxFlat.new()
	hsb.bg_color = accent.lerp(Color.BLACK, 0.5)
	hsb.border_width_left = 1
	hsb.border_width_top = 1
	hsb.border_width_right = 1
	hsb.border_width_bottom = 1
	hsb.border_color = Color.WHITE
	hsb.set_corner_radius_all(4)
	btn.add_theme_stylebox_override("hover", hsb)
	btn.add_theme_stylebox_override("pressed", hsb)
	btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))

func _on_jack_in(target_wave: int) -> void:
	SoundManager.play_confirm()
	close()
	sector_selected.emit(target_wave)
