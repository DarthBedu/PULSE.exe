extends Control

signal open_grid_requested
signal open_talk_requested
signal open_case_file_requested
signal open_settings_requested

# Hero Companion Stage Elements (Exact match to stylized-theme-mockup.html)
@onready var hero_card: PanelContainer = get_node_or_null("Scroll/Content/HeroCompanion")
@onready var mood_tag: Label = get_node_or_null("Scroll/Content/HeroCompanion/MoodTagPanel/MoodTag")
@onready var hero_iris: TextureRect = get_node_or_null("Scroll/Content/HeroCompanion/HeroIris")
@onready var poke_btn: Button = get_node_or_null("Scroll/Content/HeroCompanion/PokeBtn")
@onready var speech_speaker: Label = get_node_or_null("Scroll/Content/HeroCompanion/SpeechCapsule/VBox/SpeakerLabel")
@onready var speech_text: Label = get_node_or_null("Scroll/Content/HeroCompanion/SpeechCapsule/VBox/SpeechText")

# 3 Tactile Pet Interaction Buttons (TALK lives in the dock)
@onready var pet_poke_btn: Button = get_node_or_null("Scroll/Content/PetCluster/PetBtnPoke")
@onready var pet_snack_btn: Button = get_node_or_null("Scroll/Content/PetCluster/PetBtnSnack")
@onready var pet_scan_btn: Button = get_node_or_null("Scroll/Content/PetCluster/PetBtnScan")

# Hardware Segmented Status Dossier
@onready var hero_hp_val: Label = get_node_or_null("Scroll/Content/StatusDossier/VBox/HpRow/Meta/HpVal")
@onready var hero_hp_bar: ProgressBar = get_node_or_null("Scroll/Content/StatusDossier/VBox/HpRow/HpBar")
@onready var hero_synapse_val: Label = get_node_or_null("Scroll/Content/StatusDossier/VBox/SynapseRow/Meta/SynapseVal")
@onready var hero_synapse_bar: ProgressBar = get_node_or_null("Scroll/Content/StatusDossier/VBox/SynapseRow/SynapseBar")

# Massive Kinetic Combat CTA
@onready var hero_portin_btn: Button = get_node_or_null("Scroll/Content/HeroPortInBtn")

# To-do list (the story log and its unlock info now live on the Battle tab)
@onready var todo_container: VBoxContainer = get_node_or_null("Scroll/Content/TodayCard/VBox/TodoList")
@onready var add_todo_btn: Button = get_node_or_null("Scroll/Content/TodayCard/VBox/ActionRow/AddTodoBtn")
@onready var add_remind_btn: Button = get_node_or_null("Scroll/Content/TodayCard/VBox/ActionRow/AddRemindBtn")
@onready var log_day_btn: Button = get_node_or_null("Scroll/Content/TodayCard/VBox/ActionRow/LogDayBtn")

@onready var case_btn: Button = get_node_or_null("Scroll/Content/MoreCard/Grid/CaseBtn")
@onready var tour_btn: Button = get_node_or_null("Scroll/Content/MoreCard/Grid/TourBtn")
@onready var port_in_btn: Button = get_node_or_null("Scroll/Content/MoreCard/Grid/PortInBtn")
@onready var settings_btn: Button = get_node_or_null("Scroll/Content/MoreCard/Grid/SettingsBtn")

# Fallback bindings

# Input Dialog for adding tasks
@onready var add_modal: Control = get_node_or_null("AddModal")
@onready var modal_center: CenterContainer = get_node_or_null("AddModal/CenterContainer")
@onready var modal_title: Label = get_node_or_null("AddModal/CenterContainer/PanelContainer/Box/Title")
@onready var modal_edit: LineEdit = get_node_or_null("AddModal/CenterContainer/PanelContainer/Box/LineEdit")
@onready var modal_ok: Button = get_node_or_null("AddModal/CenterContainer/PanelContainer/Box/BtnRow/OkBtn")
@onready var modal_cancel: Button = get_node_or_null("AddModal/CenterContainer/PanelContainer/Box/BtnRow/CancelBtn")
var modal_mode: String = "todo"
var todo_open_btn: Button = null
var todo_sheet: Control = null
var sheet_list: VBoxContainer = null

func _ready() -> void:
	# Poke button on hero card
	if poke_btn:
		poke_btn.pressed.connect(_poke_iris)
	
	# 3 pet cluster buttons
	if pet_poke_btn:
		pet_poke_btn.pressed.connect(_poke_iris)
	if pet_snack_btn:
		pet_snack_btn.pressed.connect(_on_snack_clicked)
	if pet_scan_btn:
		pet_scan_btn.pressed.connect(_on_scan_clicked)
	
	# Hero Port In CTA
	if hero_portin_btn:
		hero_portin_btn.pressed.connect(func():
			SoundManager.play_confirm()
			open_grid_requested.emit()
		)
	
	# To-do dialog
	if add_todo_btn: add_todo_btn.pressed.connect(_on_add_todo_clicked)
	_apply_pet_fit()
	_build_todo_sheet()
	_start_idle_life()
	if add_remind_btn: add_remind_btn.pressed.connect(_on_add_remind_clicked)
	if log_day_btn: log_day_btn.pressed.connect(_on_log_day_clicked)
	if case_btn: case_btn.pressed.connect(func(): open_case_file_requested.emit())
	if port_in_btn: port_in_btn.pressed.connect(func(): open_grid_requested.emit())
	if settings_btn: settings_btn.pressed.connect(func(): open_settings_requested.emit())
	if tour_btn: tour_btn.pressed.connect(func(): open_talk_requested.emit())
	
	if modal_ok: modal_ok.pressed.connect(_on_modal_ok)
	if modal_cancel: modal_cancel.pressed.connect(_on_modal_cancel)
	if modal_edit: modal_edit.text_submitted.connect(func(_t): _on_modal_ok())
	
	# Fonts
	_setup_fonts()
	
	Global.todo_list_updated.connect(refresh_todo_list)
	Global.fuel_changed.connect(_update_fuel)
	Global.compute_charge_changed.connect(_update_charges)
	Global.pet_sync_changed.connect(_update_sync)
	Global.theme_changed.connect(_apply_theme)
	Global.stats_changed.connect(_on_stats_changed)
	
	_apply_theme(Global.theme_id)
	refresh_all()

func _setup_fonts() -> void:
	if Global.font_display:
		if hero_portin_btn: hero_portin_btn.add_theme_font_override("font", Global.font_display)
	if Global.font_tech:
		if speech_text: speech_text.add_theme_font_override("font", Global.font_tech)
		if pet_poke_btn: pet_poke_btn.add_theme_font_override("font", Global.font_tech)
		if pet_snack_btn: pet_snack_btn.add_theme_font_override("font", Global.font_tech)
		if pet_scan_btn: pet_scan_btn.add_theme_font_override("font", Global.font_tech)
	if Global.font_mono:
		if mood_tag: mood_tag.add_theme_font_override("font", Global.font_mono)
		if speech_speaker: speech_speaker.add_theme_font_override("font", Global.font_mono)
		if hero_hp_val: hero_hp_val.add_theme_font_override("font", Global.font_mono)
		if hero_synapse_val: hero_synapse_val.add_theme_font_override("font", Global.font_mono)

var _idle_tw: Tween = null

## The portrait is the player's own created agent. Give it a calm "alive" loop:
## slow breathing, a tiny sway, and now and then a quick glance to the side.
func _start_idle_life() -> void:
	if hero_iris == null:
		return
	if hero_iris.size.y < 2.0:   # layout not ready yet
		await get_tree().process_frame
		await get_tree().process_frame
	if _idle_tw: _idle_tw.kill()
	hero_iris.pivot_offset = Vector2(hero_iris.size.x * 0.5, hero_iris.size.y)   # feet stay put
	hero_iris.scale = Vector2.ONE
	hero_iris.rotation = 0.0
	_idle_tw = create_tween().set_loops()
	_idle_tw.tween_property(hero_iris, "scale", Vector2(0.992, 1.016), 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_idle_tw.parallel().tween_property(hero_iris, "rotation", deg_to_rad(0.3), 1.5).set_trans(Tween.TRANS_SINE)
	_idle_tw.tween_property(hero_iris, "scale", Vector2(1.006, 0.992), 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_idle_tw.parallel().tween_property(hero_iris, "rotation", deg_to_rad(-0.3), 1.7).set_trans(Tween.TRANS_SINE)
	_idle_tw.tween_callback(_glance)

func _glance() -> void:
	if hero_iris == null or randf() > 0.4:
		return
	var dir: float = [-1.0, 1.0].pick_random()
	var tw := create_tween()
	tw.tween_property(hero_iris, "rotation", deg_to_rad(1.0 * dir), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)

func _happy_hop() -> void:
	if hero_iris == null:
		return
	if _idle_tw: _idle_tw.kill()
	hero_iris.pivot_offset = Vector2(hero_iris.size.x * 0.5, hero_iris.size.y)
	var tw := create_tween()
	tw.tween_property(hero_iris, "scale", Vector2(1.08, 0.88), 0.07)
	tw.tween_property(hero_iris, "scale", Vector2(0.94, 1.12), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(hero_iris, "scale", Vector2(1.04, 0.95), 0.10)
	tw.tween_property(hero_iris, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.finished.connect(_start_idle_life)

func _poke_iris() -> void:
	SoundManager.play_chirp()
	if hero_iris:
		if _idle_tw: _idle_tw.kill()
		hero_iris.pivot_offset = hero_iris.size * 0.5
		var tw := create_tween()
		tw.tween_property(hero_iris, "scale", Vector2(0.92, 1.08), 0.08).set_trans(Tween.TRANS_SPRING)
		tw.tween_property(hero_iris, "scale", Vector2(1.08, 0.94), 0.08).set_trans(Tween.TRANS_SPRING)
		tw.tween_property(hero_iris, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_SPRING)
		tw.finished.connect(_start_idle_life)
	
	var quotes := [
		"\"Hehe! That tickles Operator! Shall we port into Tensor Grid?\"",
		"\"Synapse links calibrated and locked at 100%!\"",
		"\"Today's priority task is ready for compilation!\"",
		"\"Pulse Shot charged! Let's clear some viruses together!\"",
		"\"All subroutines optimal. Operator, lead the way!\""
	]
	quotes.shuffle()
	if speech_text:
		speech_text.text = quotes[0]
	if mood_tag:
		mood_tag.text = "• STATUS: CHEERFUL"

func _on_snack_clicked() -> void:
	SoundManager.play_confirm()
	_happy_hop()
	Global.hp = mini(Global.max_hp, Global.hp + 20)
	Global.emit_signal("stats_changed", Global.hp, Global.max_hp, Global.tokens, Global.exp_points)
	if speech_text:
		speech_text.text = "\"Yum! Cyber-snack energy absorbed! HP restored +20.\""
	if mood_tag:
		mood_tag.text = "• STATUS: RECHARGED"
	refresh_all()

func _on_scan_clicked() -> void:
	SoundManager.play_select()
	if speech_text:
		speech_text.text = "\"Scanning Tensor Grid... Sector 01-04 clear. Trojan signal dormant.\""
	if mood_tag:
		mood_tag.text = "• STATUS: SCANNING"

func _apply_theme(_theme_id: String = "") -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.25, 0.9, 1.0))
	var acc: Color = th.get("accent", Color(1.0, 0.0, 0.33))
	var bg: Color = th.get("bg", Color(0.04, 0.05, 0.08))
	var rad: int = int(th.get("corner_radius", 6))
	var bw: int = int(th.get("border_width", 2))
	
	if hero_card:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg.lerp(Color(0.06, 0.08, 0.14), 0.5)
		sb.border_width_left = bw
		sb.border_width_top = bw
		sb.border_width_right = bw
		sb.border_width_bottom = bw
		sb.border_color = pri
		sb.set_corner_radius_all(rad)
		sb.shadow_color = Color(0, 0, 0, 0.85)
		sb.shadow_size = 8
		hero_card.add_theme_stylebox_override("panel", sb)
	
	if speech_speaker:
		speech_speaker.add_theme_color_override("font_color", pri)
	if mood_tag:
		mood_tag.add_theme_color_override("font_color", pri)
	
	if hero_portin_btn:
		var btn_sb := StyleBoxFlat.new()
		btn_sb.bg_color = pri
		btn_sb.border_width_left = bw
		btn_sb.border_width_top = bw
		btn_sb.border_width_right = bw
		btn_sb.border_width_bottom = bw
		btn_sb.border_color = Color.BLACK
		btn_sb.set_corner_radius_all(rad)
		btn_sb.shadow_color = Color(0, 0, 0, 0.8)
		btn_sb.shadow_size = 5
		btn_sb.shadow_offset = Vector2(3, 3)
		hero_portin_btn.add_theme_stylebox_override("normal", btn_sb)
		hero_portin_btn.add_theme_stylebox_override("hover", btn_sb)
		hero_portin_btn.add_theme_stylebox_override("pressed", btn_sb)
		hero_portin_btn.add_theme_stylebox_override("focus", btn_sb)
		hero_portin_btn.add_theme_color_override("font_color", Color.BLACK)
	
	if hero_hp_bar:
		var fill_sb := StyleBoxFlat.new()
		fill_sb.bg_color = pri
		fill_sb.set_corner_radius_all(mini(rad, 2))
		hero_hp_bar.add_theme_stylebox_override("fill", fill_sb)
	
	if hero_synapse_bar:
		var syn_sb := StyleBoxFlat.new()
		syn_sb.bg_color = acc
		syn_sb.set_corner_radius_all(mini(rad, 2))
		hero_synapse_bar.add_theme_stylebox_override("fill", syn_sb)
	
	# 3 pet cluster buttons restyle
	for b in [pet_poke_btn, pet_snack_btn, pet_scan_btn]:
		if b:
			var bsb := StyleBoxFlat.new()
			bsb.bg_color = bg.darkened(0.15)
			bsb.border_width_left = bw
			bsb.border_width_top = bw
			bsb.border_width_right = bw
			bsb.border_width_bottom = bw
			bsb.border_color = pri.lerp(Color.WHITE, 0.2)
			bsb.set_corner_radius_all(rad)
			bsb.shadow_color = Color(0, 0, 0, 0.6)
			bsb.shadow_size = 4
			bsb.shadow_offset = Vector2(2, 2)
			b.add_theme_stylebox_override("normal", bsb)
			b.add_theme_stylebox_override("hover", bsb)
			b.add_theme_stylebox_override("pressed", bsb)
			b.add_theme_stylebox_override("focus", bsb)
			b.add_theme_color_override("font_color", Color.WHITE)

func refresh_all() -> void:
	if hero_iris:
		var _pt = AgentLookCompositor.compose_bust_portrait(Global.hero_look, "normal")
		if _pt:
			hero_iris.texture = _pt
	_update_greeting()
	_update_hero_stats()
	refresh_todo_list()

func _update_hero_stats() -> void:
	if hero_hp_bar:
		hero_hp_bar.max_value = Global.max_hp
		hero_hp_bar.value = Global.hp
	if hero_hp_val:
		hero_hp_val.text = "%d / %d" % [Global.hp, Global.max_hp]
	if hero_synapse_bar:
		hero_synapse_bar.max_value = 100.0
		hero_synapse_bar.value = Global.sync_rate
	if hero_synapse_val:
		hero_synapse_val.text = "%d%%" % int(Global.sync_rate)

func _on_stats_changed(hp_val: int, max_hp_val: int, _tokens: int, _exp_pts: int) -> void:
	if hero_hp_bar:
		hero_hp_bar.max_value = max_hp_val
		hero_hp_bar.value = hp_val
	if hero_hp_val:
		hero_hp_val.text = "%d / %d" % [hp_val, max_hp_val]

func _update_greeting() -> void:
	if speech_speaker:
		var agent_txt = Global.shown_agent_name()
		speech_speaker.text = "%s [AI COMPANION]" % agent_txt

func _update_fuel(_val: float) -> void:
	pass

func _update_charges(_charges: int) -> void:
	pass

func _update_sync(sync: float) -> void:
	if hero_synapse_bar:
		hero_synapse_bar.value = sync
	if hero_synapse_val:
		hero_synapse_val.text = "%d%%" % int(sync)

func refresh_todo_list() -> void:
	if not todo_container: return
	_fill_todo_rows(todo_container, 3, 36)
	if todo_open_btn:
		todo_open_btn.text = "▸ OPEN FULL LIST (%d)" % Global.todos.size()
	if sheet_list:
		_fill_todo_rows(sheet_list, -1, 44)

## Fills a list with task rows. limit < 0 means all rows.
func _fill_todo_rows(target: VBoxContainer, limit: int, row_h: int) -> void:
	for child in target.get_children():
		child.queue_free()
	if Global.todos.is_empty():
		var empty_lbl = Label.new()
		empty_lbl.text = "All caught up! Tap + TO-DO to add a task."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.modulate = Color(0.65, 0.75, 0.85)
		empty_lbl.add_theme_font_size_override("font_size", 11)
		target.add_child(empty_lbl)
		return

	# The first task that is not done is the "next" one: it gets an arrow and a bright colour.
	var next_idx := -1
	for j in range(Global.todos.size()):
		if not Global.todos[j].get("done", false):
			next_idx = j
			break

	var shown: int = Global.todos.size() if limit < 0 else mini(limit, Global.todos.size())
	for i in range(shown):
		var idx: int = i
		var item = Global.todos[idx]
		var hbox = HBoxContainer.new()
		hbox.custom_minimum_size = Vector2(0, row_h)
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
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if item.get("done", false):
			lbl.modulate = Color(0.66, 0.7, 0.76)
		elif idx == next_idx:
			lbl.text = "▶ " + lbl.text
			lbl.modulate = Color(0.55, 0.95, 1.0)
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
		weight_badge.add_theme_font_size_override("font_size", 11)
		hbox.add_child(weight_badge)

		target.add_child(hbox)
func _on_add_todo_clicked() -> void:
	if not add_modal: return
	modal_mode = "todo"
	modal_title.text = "+ ADD NEW TO-DO"
	modal_edit.placeholder_text = "What needs doing today?"
	modal_edit.text = ""
	add_modal.visible = true
	modal_edit.grab_focus()

func _on_add_remind_clicked() -> void:
	if not add_modal: return
	modal_mode = "remind"
	modal_title.text = "+ SET REMINDER"
	modal_edit.placeholder_text = "e.g. Check server backups at 16:00"
	modal_edit.text = ""
	add_modal.visible = true
	modal_edit.grab_focus()

func _on_log_day_clicked() -> void:
	if not add_modal: return
	modal_mode = "log"
	modal_title.text = "LOG THE DAY"
	modal_edit.placeholder_text = "Today's summary or achievement..."
	modal_edit.text = ""
	add_modal.visible = true
	modal_edit.grab_focus()

func _flash_button_feedback(btn: Button, msg: String) -> void:
	if not btn: return
	if not btn.has_meta("orig_text"):
		btn.set_meta("orig_text", btn.text)
	var orig_text := str(btn.get_meta("orig_text"))
	btn.text = msg
	get_tree().create_timer(1.2).timeout.connect(func():
		if is_instance_valid(btn):
			btn.text = orig_text
	)

func _on_modal_ok() -> void:
	if not modal_edit: return
	var txt = modal_edit.text.strip_edges()
	if txt != "":
		match modal_mode:
			"todo":
				Global.add_todo(txt, 2)
				_flash_button_feedback(add_todo_btn, "✓ ADDED!")
			"remind":
				Global.add_reminder(txt, "18:00")
				_flash_button_feedback(add_remind_btn, "✓ SET!")
			"log":
				Global.add_day_log(txt)
				_flash_button_feedback(log_day_btn, "✓ LOGGED!")
		SoundManager.play_confirm()
	if add_modal: add_modal.visible = false
	refresh_all()

func _on_modal_cancel() -> void:
	if add_modal: add_modal.visible = false

## Keeps the PET screen on one screen: a smaller hero, a short to-do list (top 3 tasks, no scrolling), and a button that opens the full list in a window.
func _apply_pet_fit() -> void:
	if hero_card:
		hero_card.custom_minimum_size.y = 210.0
	if hero_iris:
		hero_iris.custom_minimum_size = Vector2(240, 190)
	var _more := get_node_or_null("Scroll/Content/MoreCard")
	if _more:
		_more.visible = false   # CASE FILES lives in AGENT, DIALOGUE is the TALK tab: no duplicate card here
	if settings_btn:
		settings_btn.visible = false   # the dock SETTINGS tab does this
	if port_in_btn:
		port_in_btn.visible = false    # PORT IN // TENSOR ARENA above does this
	if todo_container and todo_container.get_parent() and todo_open_btn == null:
		var box: Node = todo_container.get_parent()
		todo_open_btn = Button.new()
		todo_open_btn.name = "OpenTodoListBtn"
		todo_open_btn.custom_minimum_size = Vector2(0, 32)
		todo_open_btn.add_theme_font_size_override("font_size", 11)
		if Global.font_tech:
			todo_open_btn.add_theme_font_override("font", Global.font_tech)
		todo_open_btn.pressed.connect(_open_todo_sheet)
		box.add_child(todo_open_btn)
		box.move_child(todo_open_btn, todo_container.get_index() + 1)

## Builds the full task-list window once. It sits above the PET page and below nothing else.
func _build_todo_sheet() -> void:
	todo_sheet = Control.new()
	todo_sheet.name = "TodoSheet"
	todo_sheet.visible = false
	todo_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(todo_sheet)
	todo_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	todo_sheet.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	todo_sheet.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 16.0
	panel.offset_top = 90.0
	panel.offset_right = -16.0
	panel.offset_bottom = -100.0
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.25, 0.9, 1.0))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.05, 0.08)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = pri
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", sb)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var title := Label.new()
	title.text = "TASK LIST"
	title.modulate = pri
	box.add_child(title)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(sc)
	sheet_list = VBoxContainer.new()
	sheet_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(sheet_list)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var b_todo := Button.new()
	b_todo.text = "+ TO-DO"
	b_todo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_todo.pressed.connect(func(): _sheet_action(_on_add_todo_clicked))
	row.add_child(b_todo)
	var b_rem := Button.new()
	b_rem.text = "+ REMIND"
	b_rem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_rem.pressed.connect(func(): _sheet_action(_on_add_remind_clicked))
	row.add_child(b_rem)
	var b_log := Button.new()
	b_log.text = "LOG DAY"
	b_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_log.pressed.connect(func(): _sheet_action(_on_log_day_clicked))
	row.add_child(b_log)
	var b_close := Button.new()
	b_close.text = "CLOSE"
	b_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_close.pressed.connect(func(): todo_sheet.visible = false)
	row.add_child(b_close)

func _open_todo_sheet() -> void:
	if todo_sheet == null:
		return
	SoundManager.play_confirm()
	refresh_todo_list()
	todo_sheet.visible = true

## Hides the list window, then runs an add action so its input window is not hidden behind it.
func _sheet_action(handler: Callable) -> void:
	if todo_sheet:
		todo_sheet.visible = false
	handler.call()