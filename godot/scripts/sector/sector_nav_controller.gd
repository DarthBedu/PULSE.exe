extends Control
class_name SectorNavController

## Cyberspace Net Sector Navigator: allows jumping to any sector & viewing best Buster Ranks
signal sector_selected(wave_index: int)

const SECTOR_CARD_SCENE: PackedScene = preload("res://scenes/ui/components/modal_sector_card.tscn")

@onready var modal_panel: PanelContainer = %PanelContainer
@onready var close_btn: Button = %CloseBtn
@onready var sector_list: VBoxContainer = %SectorList

const SECTORS = [
	{
		"id": "task",
		"name": "SECTOR 1: TASK SECTOR",
		"subtitle": "Daily Task Nodes & Guided Calibration",
		"enemies": "Adware (40 HP), Trojan (55 HP)",
		"primary_virus": "trojan",
		"target_wave": 0,
		"req_chapter": 1,
		"color": Color(0.15, 0.9, 0.8)
	},
	{
		"id": "body",
		"name": "SECTOR 2: BODY SECTOR",
		"subtitle": "Hardware Sensors & Thermal Core",
		"enemies": "Boss MOTHBALL (340 HP)",
		"primary_virus": "mothball",
		"target_wave": 2,
		"req_chapter": 2,
		"color": Color(1.0, 0.75, 0.2)
	},
	{
		"id": "memory",
		"name": "SECTOR 3: MEMORY SECTOR",
		"subtitle": "Partition Archive & Void Singularity",
		"enemies": "Boss LACUNA (420 HP) + Blotch",
		"primary_virus": "lacuna",
		"target_wave": 3,
		"req_chapter": 3,
		"color": Color(0.75, 0.5, 1.0)
	},
	{
		"id": "undernet",
		"name": "SECTOR 4: DEEP NET",
		"subtitle": "Shadow Depths beyond Firewall",
		"enemies": "Boss NIGHTJAR (380 HP)",
		"primary_virus": "nightjar",
		"target_wave": 4,
		"req_chapter": 4,
		"color": Color(1.0, 0.35, 0.5)
	},
	{
		"id": "core",
		"name": "SECTOR 5: DEEP CORE",
		"subtitle": "Epicenter: Backlog Titan Showdown",
		"enemies": "Final Boss UNDONE (480 HP)",
		"primary_virus": "undone",
		"target_wave": 5,
		"req_chapter": 5,
		"color": Color(1.3, 1.1, 0.3)
	}
]

var _expanded_sector_id: String = ""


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
	var base := ThemeKit.unwrap(modal_panel.get_theme_stylebox("panel"))
	if base is StyleBoxFlat:
		var sb := base.duplicate() as StyleBoxFlat
		sb.bg_color = bg.lerp(Color(0.01, 0.02, 0.05), 0.35)
		sb.border_color = pri
		modal_panel.add_theme_stylebox_override("panel", sb)


func open() -> void:
	# Port In (sector map) is disabled. Battle modes: Story, Scan, Battle Simulation.
	return
	@warning_ignore("unreachable_code")
	SoundManager.play_confirm()
	var cur_ch := int(Global.p2.get("story_chapter", 1))
	match cur_ch:
		1: _expanded_sector_id = "task"
		2: _expanded_sector_id = "body"
		3: _expanded_sector_id = "memory"
		4: _expanded_sector_id = "undernet"
		_: _expanded_sector_id = "core"
	visible = true
	_apply_theme(Global.theme_id)
	_render_sectors()


func close() -> void:
	SoundManager.play_confirm()
	visible = false


func _get_enemy_silhouette_tex(virus_id: String) -> Texture2D:
	var v_data: Dictionary = VirusDatabase.get_virus(virus_id)
	var art_id: String = str(v_data.get("art", virus_id))
	var sf: SpriteFrames = BnAtlas.get_virus_frames(art_id)
	if sf and sf.has_animation("idle") and sf.get_frame_count("idle") > 0:
		return sf.get_frame_texture("idle", 0)
	return null


func _render_sectors() -> void:
	if not sector_list:
		return
	for c in sector_list.get_children():
		c.queue_free()

	var cur_ch := int(Global.p2.get("story_chapter", 1))

	for sec in SECTORS:
		var sid: String = str(sec["id"])
		var is_open: bool = (sid == _expanded_sector_id)
		var tw: int = int(sec["target_wave"])
		var wk := str(tw)
		var best_rank = Global.wave_records.get(wk, Global.wave_records.get(tw, "--"))
		var req_ch := int(sec.get("req_chapter", 1))
		var is_locked := cur_ch < req_ch
		var fc_claimed := Global.is_sector_first_clear_claimed(wk)
		var fc_info: Dictionary = Global.SECTOR_FIRST_CLEAR_BOUNTIES.get(wk, {})
		var s_claimed := Global.is_sector_s_bounty_claimed(wk)
		var primary_vid := str(sec.get("primary_virus", ""))
		var badge := VirusDatabase.format_weakness_badge(primary_vid)

		var card := SECTOR_CARD_SCENE.instantiate()
		sector_list.add_child(card)
		card.call(
			"setup",
			sec,
			is_open,
			_get_enemy_silhouette_tex(primary_vid),
			best_rank,
			is_locked,
			fc_claimed,
			fc_info,
			s_claimed,
			badge
		)
		card.connect("toggled", func(toggled_id: String):
			SoundManager.play_select()
			_expanded_sector_id = "" if _expanded_sector_id == toggled_id else toggled_id
			_render_sectors()
		)


func _on_jack_in(target_wave: int) -> void:
	SoundManager.play_confirm()
	close()
	sector_selected.emit(target_wave)
