extends VBoxContainer
class_name QuestLogPanel

## Reusable Quest Log UI component hosted in both Net HUD and AGENT > QUESTS.

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const FONT_BODY: Font = preload("res://assets/fonts/Barlow-Medium.ttf")

@onready var clearance_lbl: Label = %ClearanceLbl
@onready var cp_bar: ProgressBar = %CpBar
@onready var cp_val_lbl: Label = %CpValLbl
@onready var active_btn: Button = %ActiveBtn
@onready var avail_btn: Button = %AvailBtn
@onready var bounties_btn: Button = get_node_or_null("%BountiesBtn") as Button
@onready var done_btn: Button = %DoneBtn
@onready var list_box: VBoxContainer = %QuestList
@onready var empty_lbl: Label = %EmptyLbl

var _filter: String = "active"

func _ready() -> void:
	if active_btn:
		active_btn.pressed.connect(func(): _set_filter("active"))
	if avail_btn:
		avail_btn.pressed.connect(func(): _set_filter("available"))
	if bounties_btn:
		bounties_btn.pressed.connect(func(): _set_filter("bounties"))
	if done_btn:
		done_btn.pressed.connect(func(): _set_filter("completed"))
	if not QuestManager.quest_changed.is_connected(_on_quest_changed):
		QuestManager.quest_changed.connect(_on_quest_changed)
	if not QuestManager.clearance_changed.is_connected(_on_clearance_changed):
		QuestManager.clearance_changed.connect(_on_clearance_changed)
	if not QuestManager.tracked_quest_changed.is_connected(_on_quest_changed):
		QuestManager.tracked_quest_changed.connect(_on_quest_changed)
	refresh()

func _set_filter(f: String) -> void:
	SoundManager.play_select()
	_filter = f
	refresh()

func _on_quest_changed(_qid: String = "") -> void:
	if is_visible_in_tree():
		refresh()

func _on_clearance_changed(_lvl: int) -> void:
	if is_visible_in_tree():
		refresh()

func refresh() -> void:
	var lvl := QuestManager.get_clearance_level()
	var cp := QuestManager.get_clearance_cp()
	var next_cp := QuestManager.get_next_clearance_cp()
	if clearance_lbl:
		clearance_lbl.text = "FIREWALL CLEARANCE LV %d" % lvl
	if cp_bar:
		cp_bar.max_value = maxf(1.0, float(next_cp))
		cp_bar.value = minf(float(cp), cp_bar.max_value)
	if cp_val_lbl:
		cp_val_lbl.text = "%d / %d CP" % [cp, next_cp]

	var active_cnt := 0
	var avail_cnt := 0
	var done_cnt := 0
	for qid in QuestDB.get_all_ids():
		var st_c := QuestManager.get_state(qid)
		if st_c == "active" or st_c == "ready":
			active_cnt += 1
		elif st_c == "available" or st_c == "posted":
			avail_cnt += 1
		elif st_c == "completed":
			done_cnt += 1

	var bounties: Array[Dictionary] = NetBountyService.get_contracts()
	var bounty_ready_cnt: int = 0
	for bc in bounties:
		if bool(bc.get("ready", false)):
			bounty_ready_cnt += 1

	if active_btn:
		active_btn.text = "ACTIVE (%d)" % active_cnt if active_cnt > 0 else "ACTIVE"
	if avail_btn:
		avail_btn.text = "BOARD (%d)" % avail_cnt if avail_cnt > 0 else "BOARD"
	if bounties_btn:
		bounties_btn.text = "BOUNTY (%d★)" % bounty_ready_cnt if bounty_ready_cnt > 0 else "BOUNTIES"
	if done_btn:
		done_btn.text = "LOG (%d)" % done_cnt if done_cnt > 0 else "LOG"

	var tab_btns := {"active": active_btn, "available": avail_btn, "bounties": bounties_btn, "completed": done_btn}
	for k in tab_btns.keys():
		var b: Button = tab_btns[k]
		if b:
			if k == _filter:
				b.modulate = Color(0.25, 0.92, 1.0)
			elif k == "bounties" and bounty_ready_cnt > 0:
				b.modulate = Color(0.38, 1.0, 0.62)
			elif k == "available" and active_cnt == 0 and avail_cnt > 0 and _filter == "active":
				b.modulate = Color(1.0, 0.88, 0.35)
			else:
				b.modulate = Color(0.68, 0.72, 0.78)

	if list_box == null:
		return
	for c in list_box.get_children():
		c.queue_free()

	# Pin active Main Story step cleanly at the top so Main Story & Side Quests stay unmistakable
	var main_pin := _build_main_story_pin()
	if main_pin != null:
		list_box.add_child(main_pin)

	if _filter == "bounties":
		var b_hdr := Label.new()
		b_hdr.text = "REPEATABLE OVERWORLD BOUNTIES (EXP & TOKENS)"
		b_hdr.add_theme_font_override("font", FONT_MONO)
		b_hdr.add_theme_font_size_override("font_size", 11)
		b_hdr.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
		list_box.add_child(b_hdr)
		for bc in bounties:
			list_box.add_child(_build_bounty_card(bc))
		if empty_lbl:
			empty_lbl.visible = false
		return

	var sq_hdr := Label.new()
	if _filter == "available":
		sq_hdr.text = "QUEST BOARD — ACCEPT & TRACK SIDE QUESTS"
	elif _filter == "completed":
		sq_hdr.text = "COMPLETED QUEST LOG"
	else:
		sq_hdr.text = "SIDE QUESTS"
	sq_hdr.add_theme_font_override("font", FONT_MONO)
	sq_hdr.add_theme_font_size_override("font_size", 11)
	sq_hdr.add_theme_color_override("font_color", Color(0.60, 0.78, 0.94))
	list_box.add_child(sq_hdr)

	var shown := 0
	var tracked := QuestManager.get_tracked_quest_id()
	for qid in QuestDB.get_all_ids():
		var st := QuestManager.get_state(qid)
		var matches := (_filter == "active" and (st == "active" or st == "ready")) or (_filter == "available" and (st == "available" or st == "posted")) or (_filter == st)
		if not matches:
			continue
		shown += 1
		var qdef := QuestDB.get_quest(qid)
		var card := _build_card(qid, qdef, st, qid == tracked)
		list_box.add_child(card)

	if empty_lbl:
		empty_lbl.visible = false
	if shown == 0:
		list_box.add_child(_build_empty_card(avail_cnt, cp, next_cp))

func _build_main_story_pin() -> PanelContainer:
	var ch: int = mini(StoryManager.get_chapter(), StoryManager.MAX_RELEASED_CHAPTER)
	var total_subs: int = maxi(1, StoryManager.get_subchapter_count(ch))
	var prog: Dictionary = StoryManager.get_subchapter_progress(ch)
	var cleared: int = int(prog.get("cleared", 0))
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.21, 0.96)
	sb.border_color = Color(1.0, 0.84, 0.30, 0.88)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	pc.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	pc.add_child(vb)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	vb.add_child(top_row)

	var hdr := Label.new()
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if cleared >= total_subs:
		hdr.text = "MAIN // CH %d COMPLETE (%d/%d)" % [ch, cleared, total_subs]
	else:
		var act_sub: int = clampi(cleared + 1, 1, total_subs)
		var sdef: Dictionary = StoryManager.get_subchapter_def(ch, act_sub)
		hdr.text = "MAIN // CH %d.%d: %s" % [ch, act_sub, str(sdef.get("title", "STORY")).to_upper()]
	hdr.add_theme_font_override("font", FONT_MONO)
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.38))
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top_row.add_child(hdr)

	if cleared < total_subs and str(Global.p2.get("net_track_mode", "main")) == "side":
		var track_main_btn := Button.new()
		track_main_btn.text = "TRACK MAIN"
		track_main_btn.focus_mode = Control.FOCUS_NONE
		track_main_btn.add_theme_font_override("font", FONT_MONO)
		track_main_btn.add_theme_font_size_override("font_size", 10)
		track_main_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
		var tsb := StyleBoxFlat.new()
		tsb.bg_color = Color(0.16, 0.14, 0.08, 0.95)
		tsb.border_color = Color(1.0, 0.84, 0.30, 0.90)
		tsb.set_border_width_all(1)
		tsb.set_corner_radius_all(4)
		tsb.content_margin_left = 6
		tsb.content_margin_right = 6
		tsb.content_margin_top = 2
		tsb.content_margin_bottom = 2
		track_main_btn.add_theme_stylebox_override("normal", tsb)
		track_main_btn.add_theme_stylebox_override("hover", tsb)
		track_main_btn.add_theme_stylebox_override("pressed", tsb)
		track_main_btn.pressed.connect(func():
			SoundManager.play_select()
			Global.p2["net_track_mode"] = "main"
			SaveManager.save_game()
			QuestManager.tracked_quest_changed.emit(QuestManager.get_tracked_quest_id())
			refresh()
		)
		top_row.add_child(track_main_btn)

	var body := Label.new()
	if cleared >= total_subs:
		body.text = "All current chapter milestones cleared."
	else:
		var act_sub: int = clampi(cleared + 1, 1, total_subs)
		var step: Dictionary = NetStoryWayfinder.get_active_step("")
		var live_banner: String = str(step.get("banner", ""))
		if live_banner != "":
			var br_idx: int = live_banner.find("] ")
			body.text = live_banner.substr(br_idx + 2) if (live_banner.begins_with("[MAIN") and br_idx >= 0) else live_banner
		else:
			var lock_txt: String = StoryManager.get_subchapter_lock_reason(ch, act_sub)
			var sdef: Dictionary = StoryManager.get_subchapter_def(ch, act_sub)
			body.text = lock_txt if lock_txt != "" else str(sdef.get("objective", ""))
	body.add_theme_font_override("font", FONT_BODY)
	body.add_theme_font_size_override("font_size", 12)
	body.add_theme_color_override("font_color", Color(0.86, 0.92, 1.0))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(body)
	return pc

func _build_bounty_card(bc: Dictionary) -> PanelContainer:
	var cid: String = str(bc.get("id", ""))
	var ready: bool = bool(bc.get("ready", false))
	var cur: int = int(bc.get("progress", 0))
	var cap: int = int(bc.get("target", 2))
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.10, 0.18, 0.96)
	sb.border_color = Color(0.36, 1.0, 0.62, 0.92) if ready else Color(0.95, 0.76, 0.28, 0.62)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	pc.add_theme_stylebox_override("panel", sb)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	pc.add_child(h)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 2)
	h.add_child(vb)

	var t_lbl := Label.new()
	t_lbl.text = str(bc.get("title", cid)) + (" [CLAIM!]" if ready else "")
	t_lbl.add_theme_font_override("font", FONT_MONO)
	t_lbl.add_theme_font_size_override("font_size", 13)
	t_lbl.add_theme_color_override("font_color", Color(0.42, 1.0, 0.68) if ready else Color(1.0, 0.88, 0.40))
	vb.add_child(t_lbl)

	var d_lbl := Label.new()
	d_lbl.text = "%s (%d / %d)" % [str(bc.get("desc", "")), cur, cap]
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.add_theme_font_override("font", FONT_BODY)
	d_lbl.add_theme_font_size_override("font_size", 12)
	d_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0))
	vb.add_child(d_lbl)

	var r_lbl := Label.new()
	r_lbl.text = "Repeatable: +%d EXP · +%d Tk" % [int(bc.get("exp", 0)), int(bc.get("tokens", 0))]
	r_lbl.add_theme_font_override("font", FONT_MONO)
	r_lbl.add_theme_font_size_override("font_size", 11)
	r_lbl.add_theme_color_override("font_color", Color(0.55, 0.90, 1.0))
	vb.add_child(r_lbl)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(72, 34)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.text = "CLAIM" if ready else ("%d/%d" % [cur, cap])
	btn.disabled = not ready
	btn.add_theme_font_override("font", FONT_MONO)
	btn.add_theme_font_size_override("font_size", 11)
	if ready:
		btn.pressed.connect(func():
			NetBountyService.claim_contract(cid)
			refresh()
		)
	h.add_child(btn)
	return pc

func _build_empty_card(avail_cnt: int, cp: int, next_cp: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.16, 0.94)
	sb.border_color = Color(0.95, 0.80, 0.30, 0.72) if (_filter == "active" and avail_cnt > 0) else Color(0.24, 0.36, 0.52, 0.75)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	pc.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pc.add_child(vb)

	var msg := Label.new()
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.add_theme_font_override("font", FONT_BODY)
	msg.add_theme_font_size_override("font_size", 14)
	if _filter == "active" and avail_cnt > 0:
		var plural := "" if avail_cnt == 1 else "s"
		msg.text = "No active quests yet.\n\nAccept side quests from NPCs with [!] or tap below to see %d available quest%s and earn Firewall Clearance CP (%d / %d CP)." % [avail_cnt, plural, cp, next_cp]
		msg.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	else:
		msg.text = "No %s quests." % _filter
		msg.add_theme_color_override("font_color", Color(0.70, 0.78, 0.88))
	vb.add_child(msg)

	if _filter == "active" and avail_cnt > 0:
		var cta := Button.new()
		cta.text = "VIEW AVAILABLE QUESTS (%d) →" % avail_cnt
		cta.custom_minimum_size = Vector2(0, 40)
		cta.focus_mode = Control.FOCUS_NONE
		cta.add_theme_font_override("font", FONT_MONO)
		cta.add_theme_font_size_override("font_size", 13)
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.18, 0.14, 0.05, 0.98)
		csb.border_color = Color(1.0, 0.84, 0.30, 0.92)
		csb.set_border_width_all(1)
		csb.set_corner_radius_all(7)
		cta.add_theme_stylebox_override("normal", csb)
		cta.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
		cta.pressed.connect(func(): _set_filter("available"))
		vb.add_child(cta)

	return pc

func _build_card(qid: String, qdef: Dictionary, st: String, is_tracked: bool) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.09, 0.17, 0.95)
	sb.border_color = Color(0.3, 1.0, 0.55) if st == "ready" else (Color(0.25, 0.9, 1.0) if is_tracked else Color(0.22, 0.36, 0.52))
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	pc.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	pc.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	var title_lbl := Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var badge := " [READY]" if st == "ready" else (" [MEET POSTER]" if st == "available" else "")
	title_lbl.text = str(qdef.get("title", qid)) + badge
	title_lbl.add_theme_font_override("font", FONT_MONO)
	title_lbl.add_theme_font_size_override("font_size", 15)
	title_lbl.add_theme_color_override("font_color", Color(0.3, 1.0, 0.55) if st == "ready" else Color(1.0, 0.88, 0.35))
	top.add_child(title_lbl)

	if st == "posted":
		var pin_btn := Button.new()
		pin_btn.text = "ACCEPT"
		pin_btn.add_theme_font_override("font", FONT_MONO)
		pin_btn.add_theme_font_size_override("font_size", 12)
		pin_btn.pressed.connect(func():
			SoundManager.play_confirm()
			if QuestManager.pin_from_board(qid):
				UIManager.show_toast("✦ Quest Accepted & Tracked: %s" % str(qdef.get("title", qid)))
				refresh()
		)
		top.add_child(pin_btn)
	elif st == "active" or st == "ready" or st == "available":
		var track_btn := Button.new()
		track_btn.text = "★ TRACK" if is_tracked else "TRACK"
		track_btn.add_theme_font_override("font", FONT_MONO)
		track_btn.add_theme_font_size_override("font_size", 13)
		track_btn.pressed.connect(func():
			SoundManager.play_select()
			QuestManager.set_tracked_quest(qid)
		)
		top.add_child(track_btn)

	var giver_id: String = str(qdef.get("giver", "NPC"))
	var giver_lbl := Label.new()
	giver_lbl.text = "Posted by: %s • %s" % [giver_id.capitalize(), QuestManager.get_poster_location(giver_id)]
	giver_lbl.add_theme_font_override("font", FONT_BODY)
	giver_lbl.add_theme_font_size_override("font_size", 13)
	giver_lbl.add_theme_color_override("font_color", Color(0.70, 0.85, 0.96))
	vb.add_child(giver_lbl)

	if st == "completed" and str(qdef.get("log", "")) != "":
		var log_lbl := Label.new()
		log_lbl.text = "≡ " + str(qdef["log"])
		log_lbl.add_theme_font_override("font", FONT_BODY)
		log_lbl.add_theme_font_size_override("font_size", 13)
		log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		log_lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 0.90))
		vb.add_child(log_lbl)
	else:
		var objs: Array = qdef.get("objectives", [])
		var prog := QuestManager.get_progress(qid)
		for i in range(objs.size()):
			var o: Dictionary = objs[i]
			var cap := maxi(1, int(o.get("count", 1)))
			var cur := cap if st == "completed" else int(prog[i])
			var olbl := Label.new()
			olbl.text = "• %s (%d/%d)" % [str(o.get("text", "")), cur, cap]
			olbl.add_theme_font_override("font", FONT_BODY)
			olbl.add_theme_font_size_override("font_size", 14)
			olbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			olbl.add_theme_color_override("font_color", Color(0.45, 0.95, 0.65) if cur >= cap else Color(0.88, 0.94, 1.0))
			vb.add_child(olbl)

	var rew: Dictionary = qdef.get("rewards", {})
	var parts: Array[String] = []
	if int(rew.get("tokens", 0)) > 0:
		parts.append("+%d Tk" % int(rew["tokens"]))
	if int(rew.get("exp", 0)) > 0:
		parts.append("+%d EXP" % int(rew["exp"]))
	if int(rew.get("cp", 0)) > 0:
		parts.append("+%d CP" % int(rew["cp"]))
	var rlbl := Label.new()
	rlbl.text = "Rewards: " + " · ".join(parts)
	rlbl.add_theme_font_override("font", FONT_MONO)
	rlbl.add_theme_font_size_override("font_size", 13)
	rlbl.add_theme_color_override("font_color", Color(0.60, 0.88, 1.0))
	vb.add_child(rlbl)

	return pc
