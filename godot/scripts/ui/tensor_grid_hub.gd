extends Control

signal start_battle_requested(fight_config: Dictionary)
signal open_sector_nav_requested
signal open_loadout_requested

@onready var banner_title: Label = $Scroll/Content/StoryBanner/VBox/Title
@onready var banner_desc: Label = $Scroll/Content/StoryBanner/VBox/Desc
@onready var port_in_btn: Button = $Scroll/Content/PortInBtn
@onready var daily_btn: Button = $Scroll/Content/ModeGrid/DailyBtn
@onready var sandbox_btn: Button = $Scroll/Content/ModeGrid/SandboxBtn
@onready var tutorial_btn: Button = $Scroll/Content/ModeGrid/TutorialBtn
@onready var loadout_row: HBoxContainer = $Scroll/Content/LoadoutCard/VBox/PromptRow
@onready var loadout_name_lbl: Label = $Scroll/Content/LoadoutCard/VBox/Header/NameLabel
@onready var edit_loadout_btn: Button = $Scroll/Content/LoadoutCard/VBox/Header/EditBtn

func _ready() -> void:
	port_in_btn.pressed.connect(func():
		SoundManager.play_confirm()
		open_sector_nav_requested.emit()
	)
	
	daily_btn.pressed.connect(_on_daily_pressed)
	sandbox_btn.pressed.connect(_on_sandbox_pressed)
	tutorial_btn.pressed.connect(_on_tutorial_pressed)
	edit_loadout_btn.pressed.connect(func(): open_loadout_requested.emit())
	
	refresh_hub()

func refresh_hub() -> void:
	var ch := int(Global.p2.get("story_chapter", 1))
	banner_title.text = "STORY MISSION // CHAPTER %d" % ch
	match ch:
		1:
			banner_desc.text = "Task Sector Anomaly: Stray Trojan feeding on system logs."
		2:
			banner_desc.text = "Body Sector Thermal Spike: Boss MOTHBALL corrupting panels."
		3:
			banner_desc.text = "Memory Archive Breach: Void Singularity LACUNA detected."
		4:
			banner_desc.text = "Undernet Night Shift: Cloaked predator NIGHTJAR prowling."
		5:
			banner_desc.text = "Undernet Descent: Tracing L.'s lost reminders toward the Core."
		_:
			banner_desc.text = "Deep Core Finale: Confront UNDONE and stabilize the network."
	
	_refresh_loadout_display()

func _refresh_loadout_display() -> void:
	for child in loadout_row.get_children():
		child.queue_free()
	
	var lo = Global.get_active_loadout()
	loadout_name_lbl.text = "ACTIVE LOADOUT: %s" % lo.get("name", "Standard")
	var prompts = lo.get("prompts", ["Cannon", "Cannon", "Spread", "Sword", "Heal"])
	
	for pid in prompts:
		var pinfo = PromptData.get_prompt(pid)
		var p_tag = pinfo.get("tag", "Strike")
		var p_color = PromptData.TAG_COLORS.get(p_tag, Color.WHITE)
		
		var card = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 78)
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.08, 0.12, 0.2, 0.95)
		style.border_width_left = 1
		style.border_width_top = 1
		style.border_width_right = 1
		style.border_width_bottom = 2
		style.border_color = p_color
		style.set_corner_radius_all(4)
		card.add_theme_stylebox_override("panel", style)
		
		var vbox = VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 2)
		
		var chip_tex = BnAtlas.get_chip_texture(pid)
		if chip_tex:
			var tr = TextureRect.new()
			tr.texture = chip_tex
			tr.custom_minimum_size = Vector2(28, 24)
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			vbox.add_child(tr)
		
		var p_name = pinfo.get("name", pid)
		var name_lbl = Label.new()
		name_lbl.text = p_name
		name_lbl.clip_text = true
		name_lbl.add_theme_font_size_override("font_size", 10)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(name_lbl)
		
		var tag_lbl = Label.new()
		tag_lbl.text = p_tag
		tag_lbl.modulate = p_color
		tag_lbl.add_theme_font_size_override("font_size", 10)
		tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(tag_lbl)
		
		var dmg_lbl = Label.new()
		var dmg = int(pinfo.get("dmg", pinfo.get("damage", 0)))
		var is_heal := (str(pinfo.get("kind", "")) == "Heal")
		if is_heal and dmg > 0:
			dmg_lbl.text = "+%d HP" % dmg
		elif dmg > 0:
			dmg_lbl.text = "%d DMG" % dmg
		else:
			dmg_lbl.text = "UTIL"
		dmg_lbl.add_theme_font_size_override("font_size", 10)
		dmg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(dmg_lbl)
		
		card.add_child(vbox)
		loadout_row.add_child(card)

func _on_daily_pressed() -> void:
	SoundManager.play_confirm()
	var config = {
		"id": "daily_encounter",
		"area": "task",
		"name": "DAILY VIRUS PATROL",
		"enemies": [["klaxon", 4, 0], ["husk", 5, 2]],
		"traps": {"1,1": "spike", "0,2": "heal", "4,1": "spike"},
		"reward": "Tensor Beam",
		"tokens": 50,
		"exp": 100
	}
	start_battle_requested.emit(config)

const SB_DIFFS: Array = [
	["EASY", {"hp": 0.6, "dmg": 0.6, "fire": 1.3}],
	["NORMAL", {"hp": 1.0, "dmg": 1.0, "fire": 1.0}],
	["HARD", {"hp": 1.6, "dmg": 1.4, "fire": 0.8}],
	["BRUTAL", {"hp": 2.5, "dmg": 2.0, "fire": 0.65}],
]
const SB_LANES: Array = [3, 4, 5]
const SB_ROWS: Array = [6, 8]
# Remembered between visits: enemy ids (3 slots), lanes index, rows index, difficulty index
static var _sb_enemies: Array = ["dummy", "", ""]
static var _sb_lanes_i: int = 0
static var _sb_rows_i: int = 0
static var _sb_diff_i: int = 1
var _sb_overlay: Control = null

func _on_sandbox_pressed() -> void:
	SoundManager.play_confirm()
	_open_sandbox_setup()

func _sb_option(label_text: String, items: Array, selected: int, parent: Control) -> OptionButton:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(110, 0)
	l.add_theme_font_size_override("font_size", 16)
	row.add_child(l)
	var ob := OptionButton.new()
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.custom_minimum_size = Vector2(0, 46)
	ob.add_theme_font_size_override("font_size", 16)
	for it in items:
		ob.add_item(str(it))
	ob.select(clampi(selected, 0, maxi(0, items.size() - 1)))
	row.add_child(ob)
	parent.add_child(row)
	return ob

func _open_sandbox_setup() -> void:
	if is_instance_valid(_sb_overlay):
		_sb_overlay.queue_free()
	var ids: Array = []
	var names: Array = []
	for k in VirusDatabase.TYPES.keys():
		var v: Dictionary = VirusDatabase.TYPES[k]
		if v.has("hp"):
			ids.append(str(k))
			names.append("%s  (HP %d)" % [str(v.get("name", k)), int(v.get("hp", 0))])
	var overlay := Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.04
	panel.anchor_right = 0.96
	panel.anchor_top = 0.14
	panel.anchor_bottom = 0.14
	panel.grow_vertical = Control.GROW_DIRECTION_END
	overlay.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	var title := Label.new()
	title.text = "SANDBOX SETUP"
	title.add_theme_font_size_override("font_size", 26)
	vb.add_child(title)
	var enemy_obs: Array = []
	for i in range(3):
		var items: Array = []
		if i > 0:
			items.append("(none)")
		items.append_array(names)
		var cur: int = ids.find(str(_sb_enemies[i]))
		var sel: int = (cur + 1) if i > 0 else maxi(0, cur)
		if i > 0 and str(_sb_enemies[i]) == "":
			sel = 0
		enemy_obs.append(_sb_option("ENEMY %d" % (i + 1), items, sel, vb))
	var lane_ob := _sb_option("LANES", SB_LANES, _sb_lanes_i, vb)
	var row_ob := _sb_option("ROWS", SB_ROWS, _sb_rows_i, vb)
	var diff_names: Array = []
	for d in SB_DIFFS:
		diff_names.append(d[0])
	var diff_ob := _sb_option("DIFFICULTY", diff_names, _sb_diff_i, vb)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	var cancel := Button.new()
	cancel.text = "CANCEL"
	cancel.custom_minimum_size = Vector2(0, 56)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func():
		SoundManager.play_cancel()
		overlay.queue_free())
	var go := Button.new()
	go.text = "START"
	go.custom_minimum_size = Vector2(0, 56)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.pressed.connect(func():
		var picks: Array = []
		for i in range(3):
			var idx: int = enemy_obs[i].selected
			if i > 0:
				idx -= 1
			if idx >= 0 and idx < ids.size():
				picks.append(ids[idx])
			else:
				picks.append("")
		_sb_enemies = picks
		_sb_lanes_i = lane_ob.selected
		_sb_rows_i = row_ob.selected
		_sb_diff_i = diff_ob.selected
		overlay.queue_free()
		_start_sandbox())
	btns.add_child(cancel)
	btns.add_child(go)
	vb.add_child(btns)
	add_child(overlay)
	_sb_overlay = overlay

func _start_sandbox() -> void:
	SoundManager.play_confirm()
	var lanes: int = int(SB_LANES[_sb_lanes_i])
	var rows: int = int(SB_ROWS[_sb_rows_i])
	var er: int = rows / 2
	var spots: Array = [[er + 1, lanes / 2], [er + 1, 0], [er + 1, lanes - 1]]
	var defs: Array = []
	for i in range(3):
		if str(_sb_enemies[i]) != "":
			defs.append([str(_sb_enemies[i]), spots[defs.size()][0], spots[defs.size()][1]])
	if defs.is_empty():
		defs.append(["dummy", spots[0][0], spots[0][1]])
	var diff: Array = SB_DIFFS[_sb_diff_i]
	var config = {
		"id": "sandbox_custom",
		"area": "task",
		"name": "SANDBOX // %s" % str(diff[0]),
		"enemies": defs,
		"lanes": lanes,
		"rows": rows,
		"player_max_row": er - 1,
		"enemy_min_row": er,
		"difficulty_mult": diff[1],
		"traps": {"0,0": "heal", "0,2": "spike", "1,0": "cracked"},
		"reward": "",
		"tokens": 0,
		"exp": 0,
		"is_sandbox": true
	}
	start_battle_requested.emit(config)

func _on_tutorial_pressed() -> void:
	SoundManager.play_confirm()
	var config = {
		"id": "tutorial_trojan",
		"area": "task",
		"name": "GUIDED CALIBRATION // TROJAN",
		"enemies": [["trojan_tut", 4, 1]],
		"traps": {},
		"reward": "Token Stream",
		"tokens": 20,
		"exp": 50,
		"is_tutorial": true
	}
	start_battle_requested.emit(config)
