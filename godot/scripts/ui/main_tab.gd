extends Control

signal open_grid_requested
signal open_talk_requested
signal open_story_requested
signal open_case_file_requested
signal open_settings_requested

@onready var portrait_texture: TextureRect = $Scroll/Content/GreetingCard/HBox/PortraitRect
@onready var greeting_label: Label = $Scroll/Content/GreetingCard/HBox/VBox/GreetingLabel
@onready var fuel_bar: ProgressBar = $Scroll/Content/GreetingCard/HBox/VBox/FuelBar
@onready var fuel_label: Label = $Scroll/Content/GreetingCard/HBox/VBox/FuelLabel

@onready var charge_val: Label = $Scroll/Content/StatsCard/HBox/ChargeVal
@onready var sync_val: Label = $Scroll/Content/StatsCard/HBox/SyncVal
@onready var battery_val: Label = $Scroll/Content/StatsCard/HBox/BatteryVal

@onready var story_title: Label = $Scroll/Content/StoryCard/VBox/StoryTitle
@onready var story_reqs: Label = $Scroll/Content/StoryCard/VBox/StoryReqs
@onready var story_btn: Button = $Scroll/Content/StoryCard/VBox/StoryBtn

@onready var todo_container: VBoxContainer = $Scroll/Content/TodayCard/VBox/TodoList
@onready var add_todo_btn: Button = $Scroll/Content/TodayCard/VBox/ActionRow/AddTodoBtn
@onready var add_remind_btn: Button = $Scroll/Content/TodayCard/VBox/ActionRow/AddRemindBtn
@onready var log_day_btn: Button = $Scroll/Content/TodayCard/VBox/ActionRow/LogDayBtn

@onready var case_btn: Button = $Scroll/Content/MoreCard/Grid/CaseBtn
@onready var tour_btn: Button = $Scroll/Content/MoreCard/Grid/TourBtn
@onready var port_in_btn: Button = $Scroll/Content/MoreCard/Grid/PortInBtn
@onready var settings_btn: Button = $Scroll/Content/MoreCard/Grid/SettingsBtn

# Input Dialog for adding tasks
@onready var add_modal: Panel = $AddModal
@onready var modal_title: Label = $AddModal/Box/Title
@onready var modal_edit: LineEdit = $AddModal/Box/LineEdit
@onready var modal_ok: Button = $AddModal/Box/BtnRow/OkBtn
@onready var modal_cancel: Button = $AddModal/Box/BtnRow/CancelBtn
var modal_mode: String = "todo" # "todo", "remind", "log"

func _ready() -> void:
	add_todo_btn.pressed.connect(_on_add_todo_clicked)
	add_remind_btn.pressed.connect(_on_add_remind_clicked)
	log_day_btn.pressed.connect(_on_log_day_clicked)
	story_btn.pressed.connect(func(): open_story_requested.emit())
	case_btn.pressed.connect(func(): open_case_file_requested.emit())
	port_in_btn.pressed.connect(func(): open_grid_requested.emit())
	var grid_launch_banner = get_node_or_null("Scroll/Content/GridLaunchBanner")
	if grid_launch_banner:
		grid_launch_banner.pressed.connect(func():
			SoundManager.play_confirm()
			open_grid_requested.emit()
		)
	settings_btn.pressed.connect(func(): open_settings_requested.emit())
	tour_btn.pressed.connect(func(): open_talk_requested.emit())
	
	modal_ok.pressed.connect(_on_modal_ok)
	modal_cancel.pressed.connect(_on_modal_cancel)
	
	Global.todo_list_updated.connect(refresh_todo_list)
	Global.fuel_changed.connect(_update_fuel)
	Global.compute_charge_changed.connect(_update_charges)
	Global.pet_sync_changed.connect(_update_sync)
	
	refresh_all()

func refresh_all() -> void:
	_update_portrait()
	_update_greeting()
	_update_fuel(Global.get_fuel())
	_update_charges(Global.p2.get("charges", 1))
	_update_sync(Global.sync_rate)
	_update_story_card()
	refresh_todo_list()

func _update_portrait() -> void:
	if not is_inside_tree():
		return
	var tex = AgentLookCompositor.compose_bust_portrait(Global.hero_look, "normal")
	if tex:
		portrait_texture.texture = tex

func _update_greeting() -> void:
	var pending = 0
	for t in Global.todos:
		if not t.get("done", false):
			pending += 1
	var agent_txt = Global.agent_name if Global.agent_name != "" else Global.persona_name
	greeting_label.text = "%s // OPERATIONAL\nWelcome back, %s. %d tasks pending." % [agent_txt, Global.operator_name, pending]

func _update_fuel(val: float) -> void:
	fuel_bar.value = val
	fuel_label.text = "FUEL: %d%% // %s" % [int(val), "OPTIMAL" if val >= 50.0 else "LOW"]

func _update_charges(charges: int) -> void:
	charge_val.text = "%d/3" % charges

func _update_sync(sync: float) -> void:
	sync_val.text = "%.1f%%" % sync
	battery_val.text = "%d%%" % Global.battery_pct

func _update_story_card() -> void:
	var ch = Global.p2.get("story_chapter", 1)
	story_title.text = "CHAPTER %d: INFECTION TRACE" % ch
	var todos_ticked = Global.totals.get("todo", 0)
	var lvl_ok = Global.level >= 2
	var todo_ok = todos_ticked >= 3
	story_reqs.text = "%s Level >= 2 (%d)   %s Complete >= 3 To-dos (%d/3)" % [
		"✓" if lvl_ok else "○", Global.level,
		"✓" if todo_ok else "○", todos_ticked
	]

func refresh_todo_list() -> void:
	for child in todo_container.get_children():
		child.queue_free()
	
	for i in range(Global.todos.size()):
		var idx = i
		var item = Global.todos[idx]
		var hbox = HBoxContainer.new()
		hbox.custom_minimum_size = Vector2(0, 36)
		hbox.add_theme_constant_override("separation", 8)
		
		var chk = CheckBox.new()
		chk.button_pressed = item.get("done", false)
		chk.toggled.connect(func(_pressed):
			SoundManager.play_confirm()
			Global.toggle_todo(idx)
			refresh_all()
		)
		hbox.add_child(chk)
		
		var lbl = Label.new()
		lbl.text = item.get("text", "")
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if item.get("done", false):
			lbl.modulate = Color(0.5, 0.5, 0.5)
		else:
			lbl.modulate = Color(0.9, 0.95, 1.0)
		lbl.add_theme_font_size_override("font_size", 12)
		hbox.add_child(lbl)
		
		var weight_badge = Label.new()
		var w = item.get("weight", 2)
		var w_str = "MED"
		var w_col = Color(0.3, 0.8, 1.0)
		if w >= 3:
			w_str = "HIGH"
			w_col = Color(1.0, 0.4, 0.4)
		elif w <= 1:
			w_str = "LOW"
			w_col = Color(0.5, 0.7, 0.5)
		weight_badge.text = "[%s]" % w_str
		weight_badge.modulate = w_col
		weight_badge.add_theme_font_size_override("font_size", 10)
		hbox.add_child(weight_badge)
		
		todo_container.add_child(hbox)

func _on_add_todo_clicked() -> void:
	modal_mode = "todo"
	modal_title.text = "+ ADD NEW TO-DO"
	modal_edit.placeholder_text = "What needs doing today?"
	modal_edit.text = ""
	add_modal.visible = true
	modal_edit.grab_focus()

func _on_add_remind_clicked() -> void:
	modal_mode = "remind"
	modal_title.text = "+ SET REMINDER"
	modal_edit.placeholder_text = "e.g. Check server backups at 16:00"
	modal_edit.text = ""
	add_modal.visible = true
	modal_edit.grab_focus()

func _on_log_day_clicked() -> void:
	modal_mode = "log"
	modal_title.text = "LOG THE DAY"
	modal_edit.placeholder_text = "Today's summary or achievement..."
	modal_edit.text = ""
	add_modal.visible = true
	modal_edit.grab_focus()

func _on_modal_ok() -> void:
	var txt = modal_edit.text.strip_edges()
	if txt != "":
		match modal_mode:
			"todo":
				Global.add_todo(txt, 2)
			"remind":
				Global.add_reminder(txt, "18:00")
			"log":
				Global.add_day_log(txt)
		SoundManager.play_confirm()
	add_modal.visible = false
	refresh_all()

func _on_modal_cancel() -> void:
	add_modal.visible = false
