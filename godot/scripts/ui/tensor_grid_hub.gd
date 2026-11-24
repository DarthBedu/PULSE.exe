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

func _on_sandbox_pressed() -> void:
	SoundManager.play_confirm()
	var config = {
		"id": "sandbox_dummy",
		"area": "task",
		"name": "SANDBOX PRACTICE // DUMMY",
		"enemies": [["dummy", 4, 1]],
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
