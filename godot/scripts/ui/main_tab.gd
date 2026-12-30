extends Control

signal open_grid_requested
signal open_talk_requested
signal open_case_file_requested
signal open_settings_requested
signal open_deep_scan_requested

const TODO_ROW_SCENE: PackedScene = preload("res://scenes/ui/components/desk_todo_row.tscn")
const DeskTodoRowScript = preload("res://scripts/ui/components/desk_todo_row.gd")

# Hero Companion Stage Elements (Exact match to stylized-theme-mockup.html)
@onready var hero_card: PanelContainer = %HeroCompanion
@onready var mood_tag: Label = %MoodTag
@onready var hero_iris: CharacterPortrait = %HeroIris
@onready var poke_btn: Button = %PokeBtn
@onready var speech_speaker: Label = %SpeakerLabel
@onready var speech_text: Label = %SpeechText

# 3 Tactile Pet Interaction Buttons (TALK lives in the dock)
@onready var pet_poke_btn: Button = %PetBtnPoke
@onready var pet_snack_btn: Button = %PetBtnSnack
@onready var pet_scan_btn: Button = %PetBtnScan

# Hardware Segmented Status Dossier
@onready var hero_hp_val: Label = %HpVal
@onready var hero_hp_bar: ProgressBar = %HpBar
@onready var hero_synapse_val: Label = %SynapseVal
@onready var hero_synapse_bar: ProgressBar = %SynapseBar

# Massive Kinetic Combat CTA
@onready var hero_portin_btn: Button = %HeroPortInBtn

# To-do list (the story log and its unlock info now live on the Battle tab)
@onready var todo_open_btn: Button = %OpenTodoListBtn
@onready var todo_container: VBoxContainer = %TodoList
@onready var todo_empty_lbl: Label = %EmptyLabel
@onready var add_todo_btn: Button = %AddTodoBtn
@onready var add_remind_btn: Button = %AddRemindBtn
@onready var log_day_btn: Button = %LogDayBtn

@onready var case_btn: Button = %CaseBtn
@onready var tour_btn: Button = %TourBtn
@onready var port_in_btn: Button = %PortInBtn
@onready var settings_btn: Button = %SettingsBtn

# Todo Sheet overlay
@onready var todo_sheet: Control = %TodoSheet
@onready var todo_sheet_panel: PanelContainer = %Panel
@onready var todo_sheet_title: Label = %SheetTitle
@onready var sheet_list: VBoxContainer = %SheetList
@onready var sheet_empty_lbl: Label = %SheetEmptyLabel
@onready var sheet_remind_btn: Button = %SheetRemindBtn
@onready var sheet_close_btn: Button = %SheetCloseBtn

# Input Dialog for adding tasks
@onready var add_modal: Control = %AddModal
@onready var modal_center: CenterContainer = %CenterContainer
@onready var modal_title: Label = %Title
@onready var modal_edit: LineEdit = %LineEdit
@onready var modal_ok: Button = %OkBtn
@onready var modal_cancel: Button = %CancelBtn

var modal_mode: String = "todo"
var _todo_unfolded: bool = false
var _idle_tw: Tween = null
var _poke_gen: int = 0

func _ready() -> void:
	if poke_btn:
		poke_btn.pressed.connect(_poke_iris)

	if pet_poke_btn:
		pet_poke_btn.pressed.connect(_poke_iris)
	if pet_snack_btn:
		pet_snack_btn.pressed.connect(_on_snack_clicked)

	if hero_portin_btn:
		hero_portin_btn.pressed.connect(func():
			SoundManager.play_confirm()
			open_grid_requested.emit()
		)

	if todo_open_btn:
		todo_open_btn.pressed.connect(_toggle_todo_unfold)
		if Global.font_tech:
			todo_open_btn.add_theme_font_override("font", Global.font_tech)

	if sheet_remind_btn:
		sheet_remind_btn.pressed.connect(func(): _sheet_action(_on_add_remind_clicked))
	if sheet_close_btn:
		sheet_close_btn.pressed.connect(func():
			if todo_sheet:
				todo_sheet.visible = false
		)

	_start_idle_life()
	if add_todo_btn: add_todo_btn.pressed.connect(_on_add_todo_clicked)
	if add_remind_btn: add_remind_btn.pressed.connect(_on_add_remind_clicked)
	if case_btn: case_btn.pressed.connect(func(): open_case_file_requested.emit())
	if port_in_btn: port_in_btn.pressed.connect(func(): open_grid_requested.emit())
	if settings_btn: settings_btn.pressed.connect(func(): open_settings_requested.emit())
	if tour_btn: tour_btn.pressed.connect(func(): open_talk_requested.emit())

	if modal_ok: modal_ok.pressed.connect(_on_modal_ok)
	if modal_cancel: modal_cancel.pressed.connect(_on_modal_cancel)
	if modal_edit: modal_edit.text_submitted.connect(func(_t): _on_modal_ok())

	_setup_fonts()

	Global.todo_list_updated.connect(refresh_todo_list)
	Global.fuel_changed.connect(_update_fuel)
	Global.compute_charge_changed.connect(_update_charges)
	Global.pet_sync_changed.connect(_update_sync)
	Global.theme_changed.connect(_apply_theme)
	Global.stats_changed.connect(_on_stats_changed)
	Global.pet_hp_changed.connect(_on_pet_hp_changed)
	Global.character_changed.connect(func(_id): refresh_all())
	Global.setup_completed.connect(refresh_all)

	_apply_theme(Global.theme_id)
	refresh_all()

func _process(delta: float) -> void:
	if not visible or not add_modal or not add_modal.visible or not modal_center or DisplayServer.get_name() == "headless":
		return
	var win_h := DisplayServer.window_get_size().y
	var vp_h := get_viewport_rect().size.y
	var scale_factor := (vp_h / float(win_h)) if win_h > 0 else 1.0
	var k_raw := float(DisplayServer.virtual_keyboard_get_height())
	var target_bottom := -(k_raw * scale_factor) if k_raw > 0.0 else 0.0
	modal_center.offset_bottom = lerpf(modal_center.offset_bottom, target_bottom, delta * 15.0)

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
	_poke_gen += 1
	SoundManager.play_agent_chirp()
	Global.record_quest_progress("poke", 1)
	if Global._consume_daily_reward_slot("poke"):
		Global.boost_sync(8.0 + TokenEconomyService.get_keepsake_poke_synapse_bonus())
	if hero_iris:
		if _idle_tw: _idle_tw.kill()
		hero_iris.pivot_offset = hero_iris.size * 0.5
		var tw := create_tween()
		tw.tween_property(hero_iris, "scale", Vector2(0.92, 1.08), 0.08).set_trans(Tween.TRANS_SPRING)
		tw.tween_property(hero_iris, "scale", Vector2(1.08, 0.94), 0.08).set_trans(Tween.TRANS_SPRING)
		tw.tween_property(hero_iris, "scale", Vector2(1.0, 1.0), 0.12).set_trans(Tween.TRANS_SPRING)
		tw.finished.connect(_start_idle_life)

	var resp := CharacterManager.get_poke_response("active")
	var emo: String = str(resp.get("emotion", "happy"))
	var owned_k: Array[Dictionary] = TokenEconomyService.get_owned_keepsakes()
	var line_out: String = str(resp.get("line", ""))
	if not owned_k.is_empty() and randf() < 0.35:
		var pick_k: Dictionary = owned_k[randi() % owned_k.size()]
		line_out = "\"%s\"" % str(pick_k.get("line", line_out))
	if speech_text:
		speech_text.text = line_out
	if mood_tag:
		var k_icons: String = ""
		for kd in owned_k:
			k_icons += " " + str(kd.get("icon", "✦"))
		mood_tag.text = "• STATUS: %s%s" % [emo.to_upper(), k_icons]
	if hero_iris:
		hero_iris.talk(emo, 0.55)

func _on_snack_clicked() -> void:
	if Global.pet_hp >= Global.max_hp:
		SoundManager.play_select()
		if speech_text:
			speech_text.text = "\"I'm already at full PET Energy! Ready to Port In.\""
		return
	var heal_amt := maxi(20, int(round(float(Global.max_hp) * 0.25)))
	if Global.tokens < Global.SNACK_TOKEN_COST and not Global.can_afford_port_in():
		SoundManager.play_confirm()
		_happy_hop()
		var healed := Global.restore_pet_hp(heal_amt)
		Global.boost_sync(10.0)
		Global.record_quest_progress("snack", 1)
		if speech_text:
			speech_text.text = "\"Quick recharge complete! PET Energy restored +%d (Emergency Rest).\"" % healed
		if mood_tag:
			mood_tag.text = "• STATUS: RECHARGED"
		refresh_all()
		return
	if Global.tokens < Global.SNACK_TOKEN_COST:
		SoundManager.play_cancel()
		if speech_text:
			speech_text.text = "\"Need %d Tokens for a snack! Clear a fight or Desk task first.\"" % Global.SNACK_TOKEN_COST
		return
	Global.award_tokens(-Global.SNACK_TOKEN_COST, "PET Snack")
	var healed := Global.restore_pet_hp(heal_amt)
	Global.boost_sync(10.0)
	Global.record_quest_progress("snack", 1)
	SoundManager.play_confirm()
	_happy_hop()
	var cid := Global.get_character_id()
	if speech_text:
		speech_text.text = CharacterManager.get_snack_line(cid, healed, Global.SNACK_TOKEN_COST)
	if hero_iris:
		hero_iris.set_emotion("happy")
	if mood_tag:
		mood_tag.text = "• STATUS: RECHARGED"
	refresh_all()

func _on_scan_clicked() -> void:
	SoundManager.play_select()
	open_deep_scan_requested.emit()

func _apply_theme(_theme_id: String = "") -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.941, 0.678, 0.302))
	var acc: Color = th.get("accent", Color(0.239, 0.722, 0.690))
	var bg: Color = th.get("bg", Color(0.118, 0.122, 0.176))
	var surface: Color = th.get("surface", bg.lerp(Color(0.16, 0.17, 0.23), 0.7))
	var text_col: Color = th.get("text", Color(0.929, 0.902, 0.851))
	var rad: int = int(th.get("corner_radius", 6))
	var bw: int = int(th.get("border_width", 2))
	var is_dusk: bool = (str(Global.theme_id) == "warm_dusk")

	if hero_card:
		var base := ThemeKit.unwrap(hero_card.get_theme_stylebox("panel"))
		var sb: StyleBoxFlat = (base.duplicate() as StyleBoxFlat) if base is StyleBoxFlat else StyleBoxFlat.new()
		sb.bg_color = surface if is_dusk else bg.lerp(Color(0.06, 0.08, 0.14), 0.5)
		sb.set_border_width_all(bw)
		sb.border_color = acc if is_dusk else pri
		sb.set_corner_radius_all(rad)
		hero_card.add_theme_stylebox_override("panel", sb)

	if speech_speaker:
		speech_speaker.add_theme_color_override("font_color", pri)
	if speech_text:
		speech_text.add_theme_color_override("font_color", text_col)
	if mood_tag:
		mood_tag.add_theme_color_override("font_color", acc if is_dusk else pri)

	if hero_portin_btn:
		PulseUiKit.style_primary_cta(hero_portin_btn, pri)

	if hero_hp_bar:
		var base_hp := hero_hp_bar.get_theme_stylebox("fill")
		var fill_sb: StyleBoxFlat = (base_hp.duplicate() as StyleBoxFlat) if base_hp is StyleBoxFlat else StyleBoxFlat.new()
		fill_sb.bg_color = Color(0.28, 0.78, 0.64) if is_dusk else pri
		fill_sb.set_corner_radius_all(mini(rad, 3))
		hero_hp_bar.add_theme_stylebox_override("fill", fill_sb)
		var bg_hp := hero_hp_bar.get_theme_stylebox("background")
		if bg_hp is StyleBoxFlat:
			var tr_hp: StyleBoxFlat = (bg_hp as StyleBoxFlat).duplicate() as StyleBoxFlat
			tr_hp.bg_color = Color(0.086, 0.094, 0.141, 0.96)
			hero_hp_bar.add_theme_stylebox_override("background", tr_hp)

	if hero_synapse_bar:
		var base_syn := hero_synapse_bar.get_theme_stylebox("fill")
		var syn_sb: StyleBoxFlat = (base_syn.duplicate() as StyleBoxFlat) if base_syn is StyleBoxFlat else StyleBoxFlat.new()
		syn_sb.bg_color = pri if is_dusk else acc
		syn_sb.set_corner_radius_all(mini(rad, 3))
		hero_synapse_bar.add_theme_stylebox_override("fill", syn_sb)
		var bg_syn := hero_synapse_bar.get_theme_stylebox("background")
		if bg_syn is StyleBoxFlat:
			var tr_syn: StyleBoxFlat = (bg_syn as StyleBoxFlat).duplicate() as StyleBoxFlat
			tr_syn.bg_color = Color(0.086, 0.094, 0.141, 0.96)
			hero_synapse_bar.add_theme_stylebox_override("background", tr_syn)

	for b in [pet_poke_btn, pet_snack_btn, pet_scan_btn]:
		if b:
			b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, 52.0)
			PulseUiKit.style_secondary_btn(b, acc if is_dusk else pri)

	if todo_sheet_panel:
		var base_sh := ThemeKit.unwrap(todo_sheet_panel.get_theme_stylebox("panel"))
		var sh_sb: StyleBoxFlat = (base_sh.duplicate() as StyleBoxFlat) if base_sh is StyleBoxFlat else StyleBoxFlat.new()
		sh_sb.bg_color = surface if is_dusk else sh_sb.bg_color
		sh_sb.border_color = pri
		todo_sheet_panel.add_theme_stylebox_override("panel", sh_sb)
	if todo_sheet_title:
		todo_sheet_title.modulate = pri

func refresh_all() -> void:
	if hero_iris:
		hero_iris.set_active_agent("neutral", false)
	_update_greeting()
	if Global.get_ch1_stage() == "1.2_scan":
		if speech_text:
			speech_text.text = "\"External Net is blocked. Open TENSOR GRID and tap SCAN CORE! to sweep the app core.\""
	else:
		if Global.get_ch1_stage() == "1.3_loadout" and speech_text and (speech_text.text.strip_edges() == "" or "SCAN CORE" in speech_text.text):
			speech_text.text = "\"App Core Worm cleared! Open AGENT > LOADOUTS to inspect Loadout #1.\""
		elif Global.get_ch1_stage() == "1.4_levelup" and speech_text and (speech_text.text.strip_edges() == "" or "SCAN CORE" in speech_text.text or "LOADOUT" in speech_text.text):
			speech_text.text = "\"Loadout #1 is clean! IRIS is tracing the gateway blockage — let's reach Level %d via Daily Quests and Deep Scan.\"" % Global.STORY_GATE_LEVEL
		elif Global.get_ch1_stage() == "1.3_breach" and speech_text and (speech_text.text.strip_edges() == "" or "SCAN CORE" in speech_text.text or "LOADOUT" in speech_text.text):
			speech_text.text = "\"Level %d reached! Spend our Upgrade Points in AGENT > STATS, then let's clear the gateway trials.\"" % Global.STORY_GATE_LEVEL
	_update_hero_stats()
	_refresh_snack_btn()
	refresh_todo_list()

func _refresh_snack_btn() -> void:
	if not pet_snack_btn:
		return
	if Global.pet_hp >= Global.max_hp:
		pet_snack_btn.text = "SNACK (FULL)"
	elif Global.tokens < Global.SNACK_TOKEN_COST and not Global.can_afford_port_in():
		pet_snack_btn.text = "REST (FREE)"
	else:
		pet_snack_btn.text = "SNACK (%d Tk)" % Global.SNACK_TOKEN_COST

func _refresh_vitals_labels() -> void:
	if hero_hp_val:
		if not Global.can_afford_port_in():
			hero_hp_val.text = "%d / %d  (LOW!)" % [Global.pet_hp, Global.max_hp]
			hero_hp_val.modulate = Color(1.0, 0.45, 0.40)
		else:
			hero_hp_val.text = "%d / %d" % [Global.pet_hp, Global.max_hp]
			hero_hp_val.modulate = Color.WHITE
	if hero_synapse_val:
		var s := int(Global.sync_rate)
		var chg_cnt: int = int(Global.p2.get("charges", 1))
		var chg_tag: String = " · ⚡%d/3" % chg_cnt
		if Global.sync_rate >= 80.0:
			hero_synapse_val.text = "%d%% (+15%%⚡)%s" % [s, chg_tag]
			hero_synapse_val.modulate = Color(0.35, 1.0, 0.85)
		elif Global.sync_rate < 50.0:
			hero_synapse_val.text = "%d%% (-15%%▲)%s" % [s, chg_tag]
			hero_synapse_val.modulate = Color(1.0, 0.72, 0.30)
		else:
			hero_synapse_val.text = "%d%%%s" % [s, chg_tag]
			hero_synapse_val.modulate = Color.WHITE

func _update_hero_stats() -> void:
	if hero_hp_bar:
		hero_hp_bar.max_value = Global.max_hp
		hero_hp_bar.value = Global.pet_hp
	if hero_synapse_bar:
		hero_synapse_bar.max_value = 100.0
		hero_synapse_bar.value = Global.sync_rate
	_refresh_vitals_labels()

func _on_pet_hp_changed(cur_pet_hp: int, max_val: int) -> void:
	if hero_hp_bar:
		hero_hp_bar.max_value = max_val
		hero_hp_bar.value = cur_pet_hp
	_refresh_vitals_labels()
	_refresh_snack_btn()

func _on_stats_changed(_hp_val: int, max_hp_val: int, _tokens: int, _exp_pts: int) -> void:
	if hero_hp_bar:
		hero_hp_bar.max_value = max_hp_val
		hero_hp_bar.value = Global.pet_hp
	_refresh_vitals_labels()
	_refresh_snack_btn()

func _update_greeting() -> void:
	if speech_speaker:
		var agent_txt = Global.shown_agent_name()
		speech_speaker.text = "%s [AI COMPANION]" % agent_txt
	if speech_text and (speech_text.text.strip_edges() == "" or "Compile Tensor Shaders" in speech_text.text):
		var top_todo := ""
		for td in Global.todos:
			if td is Dictionary and not bool(td.get("done", false)):
				top_todo = str(td.get("text", ""))
				break
		var cid := Global.get_character_id()
		if top_todo != "":
			match cid:
				"irene":
					speech_text.text = "\"Next up: '%s'. Don't keep me waiting, Operator.\"" % top_todo
				"sera":
					speech_text.text = "\"Priority objective: '%s'. Ready when you are.\"" % top_todo
				"rook":
					speech_text.text = "\"Top task on deck: '%s'. I've got your back.\"" % top_todo
				_:
					speech_text.text = "\"Operator, today's priority: '%s'. Shall we port in?\"" % top_todo
		else:
			match cid:
				"irene":
					speech_text.text = "\"Desk is clear, Operator. Ready to port in?\""
				"sera":
					speech_text.text = "\"All tasks accounted for. Shall we sweep the Grid?\""
				"rook":
					speech_text.text = "\"Sector desk is clear. Standing by for your order.\""
				_:
					speech_text.text = "\"All subroutines optimal. Operator, lead the way!\""

func show_post_tutorial_greeting(play_audio: bool = true) -> void:
	refresh_all()
	var op := Global.shown_operator_name()
	var cid := Global.get_character_id()
	var line := ""
	match cid:
		"irene":
			line = "\"Calibration Trojan cleared! Not bad, Operator %s—our sync is locked in. Ready to run the desk?\"" % op
		"sera":
			line = "\"Calibration complete, Operator %s. That Trojan didn't stand a chance. Where shall we move next?\"" % op
		"rook":
			line = "\"Shields held and Trojan cleared, Operator %s. Welcome to the desk—I've got your back.\"" % op
		_:
			line = "\"Calibration complete, Operator %s! Sector 01-04 Trojan cleared—welcome to your Cyber-PET desk!\"" % op
	if speech_text:
		speech_text.text = line
	if mood_tag:
		mood_tag.text = "• STATUS: CALIBRATED"
	_happy_hop()
	if play_audio:
		SoundManager.play_agent_chirp()

func _update_fuel(_val: float) -> void:
	pass

func _update_charges(_charges: int) -> void:
	pass

func _update_sync(sync: float) -> void:
	if hero_synapse_bar:
		hero_synapse_bar.value = sync
	_refresh_vitals_labels()

func refresh_todo_list() -> void:
	if not todo_container: return
	todo_container.visible = _todo_unfolded
	if _todo_unfolded:
		_fill_todo_rows(todo_container, todo_empty_lbl, -1, 40)
	var left_cnt: int = 0
	for item in Global.todos:
		if not item.get("done", false):
			left_cnt += 1
	for rem in Global.reminders:
		if rem is Dictionary and not bool((rem as Dictionary).get("done", false)):
			left_cnt += 1
	if todo_open_btn:
		var arrow := "▴" if _todo_unfolded else "▾"
		todo_open_btn.text = "◎ MISSIONS & TO-DOS (%d LEFT)  %s" % [left_cnt, arrow]
	if sheet_list:
		_fill_todo_rows(sheet_list, sheet_empty_lbl, -1, 44)

func _toggle_todo_unfold() -> void:
	SoundManager.play_confirm()
	_todo_unfolded = not _todo_unfolded
	refresh_todo_list()

## Fills a list with task rows plus active reminders. limit < 0 means all rows.
func _fill_todo_rows(target: VBoxContainer, empty_lbl: Label, limit: int, row_h: int) -> void:
	for child in target.get_children():
		if child != empty_lbl:
			target.remove_child(child)
			child.queue_free()
	var active_rems: Array[int] = []
	for ri in range(Global.reminders.size()):
		if Global.reminders[ri] is Dictionary and not bool((Global.reminders[ri] as Dictionary).get("done", false)):
			active_rems.append(ri)
	if empty_lbl:
		empty_lbl.visible = Global.todos.is_empty() and active_rems.is_empty()
	if Global.todos.is_empty() and active_rems.is_empty():
		return

	# The first task that is not done is the "next" one: it gets an arrow and a bright colour.
	var next_idx := -1
	for j in range(Global.todos.size()):
		if not Global.todos[j].get("done", false):
			next_idx = j
			break

	var shown: int = Global.todos.size() if limit < 0 else mini(limit, Global.todos.size())
	for i in range(shown):
		var row: DeskTodoRowScript = TODO_ROW_SCENE.instantiate() as DeskTodoRowScript
		target.add_child(row)
		row.setup(Global.todos[i], i, i == next_idx, row_h)
		row.toggled_item.connect(_on_todo_row_toggled)

	for rem_idx in active_rems:
		var rdict: Dictionary = Global.reminders[rem_idx] as Dictionary
		var due_str: String = str(rdict.get("due", ""))
		var title_txt: String = str(rdict.get("title", rdict.get("text", "Reminder")))
		var synth: Dictionary = {
			"text": "[REMINDER%s] %s" % [(" · " + due_str) if due_str != "" else "", title_txt],
			"done": false,
			"weight": 2
		}
		var rrow: DeskTodoRowScript = TODO_ROW_SCENE.instantiate() as DeskTodoRowScript
		target.add_child(rrow)
		rrow.setup(synth, rem_idx, false, row_h)
		rrow.toggled_item.connect(_on_reminder_row_toggled)

func _on_todo_row_toggled(idx: int) -> void:
	SoundManager.play_confirm()
	Global.toggle_todo(idx)
	_update_hero_stats()

func _on_reminder_row_toggled(rem_idx: int) -> void:
	if rem_idx >= 0 and rem_idx < Global.reminders.size() and Global.reminders[rem_idx] is Dictionary:
		SoundManager.play_confirm()
		(Global.reminders[rem_idx] as Dictionary)["done"] = true
		SaveManager.save_game()
		refresh_todo_list()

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
