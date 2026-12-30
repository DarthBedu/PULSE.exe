extends VBoxContainer
class_name StoryRoadmapView

## Visual Chapter Roadmap combining a connected vertical Main Story timeline,
## Firewall Clearance CP progress gates, Agent Level readiness, and linked
## lighthearted NPC Sub-Quests. Completed entries open a Chronicle Log recap
## instead of replaying finished story battles.

signal subchapter_activated(ch: int, sub: int)
signal subchapter_replay_requested(ch: int, sub: int)
signal open_net_node_requested(node_id: String)
signal quest_tracked(qid: String)

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")
const FONT_BODY: Font = preload("res://assets/fonts/Barlow-Medium.ttf")

const GIVER_HINTS: Dictionary = {
	"handler": {"label": "Handler · 1F Guild Hall", "zone": "net_2_0_home"},
	"kairo": {"label": "Kairo · 1F Market", "zone": "net_2_0_home"},
	"hex": {"label": "Hex · 1F Mod Forge", "zone": "net_2_0_home"},
	"prisma": {"label": "Prisma · 1F Boutique", "zone": "net_2_0_home"},
	"pop": {"label": "Pop · 1F PixelPop Arcade", "zone": "net_2_0_home"},
	"barista": {"label": "Barista · 2F Cafe", "zone": "net_2_0_home"},
	"nori": {"label": "Nori · 1F East Square", "zone": "net_2_0_home"},
	"byte": {"label": "Byte · 1F Plaza", "zone": "net_2_0_home"},
	"mika": {"label": "Mika · 1F North Ave", "zone": "net_2_0_home"},
	"ren": {"label": "Ren · 1F South Plaza", "zone": "net_2_0_home"},
	"sentinel": {"label": "Sentinel · Quarantine", "zone": "quarantine_firewall"},
	"noir": {"label": "Noir · Undernet Alley", "zone": "net_undernet_alley"},
	"archivist": {"label": "Archivist · Archive 1F", "zone": "old_net_archive"},
	"iris": {"label": "IRIS · 1F Plaza", "zone": "net_2_0_home"}
}

var _chapter_id: int = 1
var _quest_filter: String = "auto"
var _expanded_logs: Dictionary = {}

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

func toggle_log_key(key: String) -> void:
	if bool(_expanded_logs.get(key, false)):
		_expanded_logs.erase(key)
	else:
		_expanded_logs[key] = true
	render_chapter(_chapter_id)

func render_chapter(ch: int) -> void:
	_chapter_id = ch
	for c in get_children():
		c.queue_free()

	var prog: Dictionary = StoryManager.get_subchapter_progress(ch)
	var max_unlocked: int = int(prog.get("unlocked", 0))
	var max_cleared: int = int(prog.get("cleared", 0))

	# 1. Compact progress summary strip (no story replay / S-rank clutter)
	var sum_row := HBoxContainer.new()
	sum_row.add_theme_constant_override("separation", 6)
	add_child(sum_row)

	var total_subs: int = StoryManager.get_subchapter_count(ch)
	var ms_lbl := Label.new()
	ms_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ms_lbl.text = "CHRONICLE: %d / %d CLEARED" % [max_cleared, total_subs]
	ms_lbl.add_theme_font_override("font", FONT_MONO)
	ms_lbl.add_theme_font_size_override("font_size", 12)
	ms_lbl.add_theme_color_override("font_color", Color(0.75, 0.90, 1.0))
	sum_row.add_child(ms_lbl)

	var cap_lv: int = StoryManager.get_level_cap(ch)
	var lv_lbl := Label.new()
	lv_lbl.text = "AGENT LV %d / %d" % [Global.level, cap_lv]
	lv_lbl.add_theme_font_override("font", FONT_MONO)
	lv_lbl.add_theme_font_size_override("font_size", 12)
	lv_lbl.add_theme_color_override("font_color", Color(0.38, 0.96, 0.65) if Global.level >= cap_lv else Color(1.0, 0.85, 0.35))
	sum_row.add_child(lv_lbl)

	# 2. Firewall Clearance milestone bar (for chapters with Clearance gates)
	var has_gates: bool = _chapter_has_clearance_gates(ch)
	if has_gates:
		add_child(_build_clearance_card())

	# 3. Connected vertical Main Story timeline (1..6)
	var tl_box := VBoxContainer.new()
	tl_box.add_theme_constant_override("separation", 0)
	add_child(tl_box)

	var active_sub: int = clampi(max_cleared + 1, 1, total_subs)
	for si in range(1, total_subs + 1):
		var sub_idx: int = si
		var sub_def: Dictionary = StoryManager.get_subchapter_def(ch, sub_idx)
		var is_cleared: bool = sub_idx <= max_cleared
		var is_unlocked: bool = sub_idx <= max_unlocked
		var is_active: bool = (sub_idx == active_sub) and (max_cleared < total_subs) and is_unlocked
		var lock_reason: String = StoryManager.get_subchapter_lock_reason(ch, sub_idx) if not is_cleared else ""

		# Inline Gate banners before Clearance-, Level-, or Pass-gated milestones (released only)
		var req: Dictionary = sub_def.get("requires", {})
		if not is_cleared and StoryManager.is_subchapter_released(ch, sub_idx):
			if req.has("clearance") and QuestManager.get_clearance_level() < int(req["clearance"]):
				tl_box.add_child(_build_gate_banner(int(req["clearance"])))
			elif req.has("level") and Global.level < int(req["level"]):
				tl_box.add_child(_build_level_gate_banner(int(req["level"])))
			elif req.has("pass") and not ModService.has_pass(str(req["pass"])):
				tl_box.add_child(_build_pass_gate_banner(str(req["pass"])))

		tl_box.add_child(_build_milestone_row(ch, sub_idx, sub_def, is_cleared, is_unlocked, is_active, lock_reason, sub_idx < total_subs))

	# 4. Linked Chapter Sub-Quests Branch (Ch 2+)
	if has_gates:
		add_child(_build_subquest_section(ch))

func _chapter_has_clearance_gates(ch: int) -> bool:
	var total_subs: int = StoryManager.get_subchapter_count(ch)
	for si in range(1, total_subs + 1):
		var sdef: Dictionary = StoryManager.get_subchapter_def(ch, si)
		var req: Dictionary = sdef.get("requires", {})
		if req.has("clearance") or req.has("level"):
			return true
	return false

func _build_clearance_card() -> PanelContainer:
	var lvl: int = QuestManager.get_clearance_level()
	var cp: int = QuestManager.get_clearance_cp()
	var next_cp: int = QuestManager.get_next_clearance_cp()
	var lv1_cp: int = QuestManager.CLEARANCE_THRESHOLDS[1]
	var lv2_cp: int = QuestManager.CLEARANCE_THRESHOLDS[2]

	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.09, 0.16, 0.96)
	sb.border_color = Color(0.95, 0.78, 0.28, 0.72) if lvl < 2 else Color(0.32, 0.95, 0.65, 0.78)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	pc.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	pc.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	var l_lbl := Label.new()
	l_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_lbl.text = "◈ FIREWALL CLEARANCE LV %d" % lvl
	l_lbl.add_theme_font_override("font", FONT_MONO)
	l_lbl.add_theme_font_size_override("font_size", 12)
	l_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	top.add_child(l_lbl)

	var cp_lbl := Label.new()
	cp_lbl.text = "%d / %d CP" % [cp, next_cp]
	cp_lbl.add_theme_font_override("font", FONT_MONO)
	cp_lbl.add_theme_font_size_override("font_size", 12)
	cp_lbl.add_theme_color_override("font_color", Color(0.38, 0.94, 1.0))
	top.add_child(cp_lbl)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 10)
	bar.show_percentage = false
	bar.max_value = float(maxi(1, lv2_cp))
	bar.value = clampf(float(cp), 0.0, float(lv2_cp))
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.10, 0.14, 0.24, 1.0)
	bg_sb.set_corner_radius_all(4)
	var fg_sb := StyleBoxFlat.new()
	fg_sb.bg_color = Color(0.30, 0.92, 0.72, 1.0) if lvl >= 2 else Color(0.95, 0.78, 0.28, 1.0)
	fg_sb.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg_sb)
	bar.add_theme_stylebox_override("fill", fg_sb)
	vb.add_child(bar)

	var gates_row := HBoxContainer.new()
	gates_row.add_theme_constant_override("separation", 8)
	vb.add_child(gates_row)

	var g1 := Label.new()
	g1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g1.text = "%s LV1 (%d CP) → 2.6 Breach" % ["✓" if lvl >= 1 else "○", lv1_cp]
	g1.add_theme_font_override("font", FONT_BODY)
	g1.add_theme_font_size_override("font_size", 12)
	g1.add_theme_color_override("font_color", Color(0.45, 0.95, 0.65) if lvl >= 1 else Color(0.84, 0.88, 0.95))
	gates_row.add_child(g1)

	var g2 := Label.new()
	g2.text = "%s LV2 (%d CP) → 2.9 Deep" % ["✓" if lvl >= 2 else "○", lv2_cp]
	g2.add_theme_font_override("font", FONT_BODY)
	g2.add_theme_font_size_override("font_size", 12)
	g2.add_theme_color_override("font_color", Color(0.45, 0.95, 0.65) if lvl >= 2 else Color(0.84, 0.88, 0.95))
	gates_row.add_child(g2)

	return pc

func _build_gate_banner(req_cl: int) -> PanelContainer:
	var idx: int = clampi(req_cl, 0, QuestManager.CLEARANCE_THRESHOLDS.size() - 1)
	var need_cp: int = QuestManager.CLEARANCE_THRESHOLDS[idx]
	var cur_cp: int = QuestManager.get_clearance_cp()
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.11, 0.04, 0.94)
	sb.border_color = Color(0.96, 0.72, 0.24, 0.82)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	pc.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = "◈ GATE: LV %d CLEARANCE (%d/%d CP) — SUB-QUESTS ↓" % [req_cl, cur_cp, need_cp]
	lbl.add_theme_font_override("font", FONT_MONO)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.40))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(lbl)
	return pc

func _build_level_gate_banner(req_lv: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.08, 0.06, 0.95)
	sb.border_color = Color(1.0, 0.56, 0.28, 0.88)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	pc.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = "★ GATE: AGENT LV %d REQUIRED (LV %d/%d) — EXPLORE & QUEST ↓" % [req_lv, Global.level, req_lv]
	lbl.add_theme_font_override("font", FONT_MONO)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.40))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(lbl)
	return pc

func _build_pass_gate_banner(pass_id: String) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.08, 0.20, 0.95)
	sb.border_color = Color(0.76, 0.54, 1.0, 0.88)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	pc.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	var pname: String = pass_id.replace("_", " ").to_upper()
	lbl.text = "◈ GATE: %s REQUIRED — HEX'S MOD FORGE (2.3)" % pname
	lbl.add_theme_font_override("font", FONT_MONO)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.86, 0.70, 1.0))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(lbl)
	return pc

func _build_milestone_row(
	ch: int,
	sub_idx: int,
	sub_def: Dictionary,
	is_cleared: bool,
	is_unlocked: bool,
	is_active: bool,
	lock_reason: String,
	has_next: bool
) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	# Left timeline spine
	var rail := VBoxContainer.new()
	rail.custom_minimum_size = Vector2(24, 0)
	rail.add_theme_constant_override("separation", 0)
	row.add_child(rail)

	var dot_panel := PanelContainer.new()
	dot_panel.custom_minimum_size = Vector2(22, 22)
	var dsb := StyleBoxFlat.new()
	dsb.set_corner_radius_all(11)
	dsb.set_border_width_all(1)
	var gated: bool = lock_reason != ""
	if is_cleared:
		dsb.bg_color = Color(0.08, 0.24, 0.16, 1.0)
		dsb.border_color = Color(0.35, 0.96, 0.65, 1.0)
	elif is_active and not gated:
		dsb.bg_color = Color(0.26, 0.20, 0.05, 1.0)
		dsb.border_color = Color(1.0, 0.85, 0.30, 1.0)
	else:
		dsb.bg_color = Color(0.08, 0.10, 0.16, 1.0)
		dsb.border_color = Color(0.34, 0.42, 0.56, 0.8)
	dot_panel.add_theme_stylebox_override("panel", dsb)
	var dot_lbl := Label.new()
	dot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dot_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dot_lbl.add_theme_font_override("font", FONT_MONO)
	dot_lbl.add_theme_font_size_override("font_size", 11)
	dot_lbl.text = "✓" if is_cleared else ("▶" if (is_active and not gated) else ("◈" if gated else "·"))
	dot_lbl.add_theme_color_override("font_color", Color(0.42, 1.0, 0.70) if is_cleared else (Color(1.0, 0.88, 0.35) if is_active else Color(0.60, 0.68, 0.78)))
	dot_panel.add_child(dot_lbl)
	rail.add_child(dot_panel)

	if has_next:
		var line_wrap := CenterContainer.new()
		line_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var line := ColorRect.new()
		line.custom_minimum_size = Vector2(2, 18)
		line.color = Color(0.35, 0.92, 0.65, 0.72) if is_cleared else Color(0.26, 0.36, 0.52, 0.65)
		line_wrap.add_child(line)
		rail.add_child(line_wrap)

	# Card body
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var csb := StyleBoxFlat.new()
	csb.set_corner_radius_all(6)
	csb.set_border_width_all(1)
	csb.content_margin_left = 8
	csb.content_margin_right = 8
	csb.content_margin_top = 5
	csb.content_margin_bottom = 5
	if is_active and not gated:
		csb.bg_color = Color(0.11, 0.14, 0.24, 0.98)
		csb.border_color = Color(1.0, 0.84, 0.30, 0.92)
	elif is_cleared:
		csb.bg_color = Color(0.05, 0.10, 0.15, 0.92)
		csb.border_color = Color(0.25, 0.62, 0.48, 0.70)
	else:
		csb.bg_color = Color(0.05, 0.07, 0.13, 0.84)
		csb.border_color = Color(0.20, 0.28, 0.40, 0.58)
	card.add_theme_stylebox_override("panel", csb)
	var card_wrap := MarginContainer.new()
	card_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_wrap.add_theme_constant_override("margin_bottom", 5 if has_next else 0)
	card_wrap.add_child(card)
	row.add_child(card_wrap)

	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 4)
	card.add_child(cvb)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	cvb.add_child(h)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	h.add_child(info)

	var etype: String = str(sub_def.get("entry_type", "battle"))
	var bcfg: Dictionary = sub_def.get("battle_config", {}) as Dictionary if sub_def.get("battle_config") is Dictionary else {}
	var is_boss: bool = bool(bcfg.get("boss", false)) or (sub_idx == StoryManager.get_subchapter_count(ch) and etype != "net_zone")
	var type_tag: String = "BOSS" if is_boss else ("NET" if etype == "net_zone" else "BATTLE")
	var title_txt: String = "%d.%d %s" % [ch, sub_idx, str(sub_def.get("title", sub_def.get("short", "Part %d" % sub_idx)))]
	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 5)
	info.add_child(t_row)

	var t_lbl := Label.new()
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.text = title_txt
	t_lbl.clip_text = true
	t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t_lbl.add_theme_font_override("font", FONT_MONO)
	t_lbl.add_theme_font_size_override("font_size", 12)
	t_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45) if (is_active and not gated) else (Color(0.84, 0.95, 0.90) if is_cleared else Color(0.68, 0.76, 0.88)))
	t_row.add_child(t_lbl)

	var tag_lbl := Label.new()
	var best_rk: String = str(StoryManager.get_subchapter_progress(ch).get("ranks", {}).get(str(sub_idx), ""))
	if is_cleared and etype != "net_zone" and best_rk != "":
		tag_lbl.text = "★ %s" % best_rk
	else:
		tag_lbl.text = "DONE" if is_cleared else type_tag
	tag_lbl.add_theme_font_override("font", FONT_MONO)
	tag_lbl.add_theme_font_size_override("font_size", 11)
	var tag_col := Color(1.0, 0.85, 0.25) if (is_cleared and best_rk == "S") else (Color(0.35, 0.95, 0.65) if is_cleared else (Color(1.0, 0.55, 0.35) if type_tag == "BOSS" else (Color(0.36, 0.90, 1.0) if type_tag == "NET" else Color(0.95, 0.80, 0.35))))
	tag_lbl.add_theme_color_override("font_color", tag_col)
	t_row.add_child(tag_lbl)

	var obj_txt: String = str(sub_def.get("objective", ""))
	if is_active and ch == 2 and sub_idx <= 5:
		var live_step: Dictionary = NetStoryWayfinder.get_active_step()
		if not live_step.is_empty() and int(live_step.get("sub", 0)) == sub_idx:
			obj_txt = str(live_step.get("short_obj", obj_txt))
	if obj_txt != "" and not is_cleared:
		var obj_lbl := Label.new()
		obj_lbl.text = obj_txt
		obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		obj_lbl.add_theme_font_override("font", FONT_BODY)
		obj_lbl.add_theme_font_size_override("font_size", 11)
		obj_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94) if is_unlocked else Color(0.48, 0.54, 0.66))
		info.add_child(obj_lbl)

	if is_cleared and etype != "net_zone":
		var rep_btn := Button.new()
		rep_btn.text = "↻"
		rep_btn.tooltip_text = "Replay battle for Tokens & Materials"
		rep_btn.custom_minimum_size = Vector2(36, 34)
		rep_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rep_btn.focus_mode = Control.FOCUS_NONE
		rep_btn.add_theme_font_override("font", FONT_MONO)
		rep_btn.add_theme_font_size_override("font_size", 13)
		var ch_rcap: int = ch
		var sub_rcap: int = sub_idx
		rep_btn.pressed.connect(func():
			SoundManager.play_confirm()
			subchapter_replay_requested.emit(ch_rcap, sub_rcap)
		)
		h.add_child(rep_btn)

	var log_key: String = "sub_%d_%d" % [ch, sub_idx]
	var log_open: bool = bool(_expanded_logs.get(log_key, false))
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(56, 34)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", FONT_MONO)
	btn.add_theme_font_size_override("font_size", 11)
	if is_cleared:
		btn.text = "HIDE" if log_open else "LOG"
		btn.pressed.connect(func():
			SoundManager.play_select()
			toggle_log_key(log_key)
		)
	elif not is_unlocked or gated:
		btn.text = "LOCK"
		btn.disabled = true
	else:
		btn.text = "GO" if etype == "net_zone" else "PLAY"
		var ch_cap: int = ch
		var sub_cap: int = sub_idx
		btn.pressed.connect(func():
			subchapter_activated.emit(ch_cap, sub_cap)
		)
	h.add_child(btn)

	if is_cleared and log_open:
		var log_txt: String = str(sub_def.get("log", sub_def.get("desc", "Completed.")))
		cvb.add_child(_build_log_drawer(log_txt))

	return row

func _build_log_drawer(text_body: String) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.06, 0.11, 0.95)
	sb.border_color = Color(0.28, 0.72, 0.56, 0.62)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	pc.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = "≡ " + text_body
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_override("font", FONT_BODY)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 0.90))
	pc.add_child(lbl)
	return pc

func _build_subquest_section(ch: int) -> VBoxContainer:
	var sec := VBoxContainer.new()
	sec.add_theme_constant_override("separation", 6)

	var div := HSeparator.new()
	sec.add_child(div)

	var hdr := Label.new()
	hdr.text = "SUB-QUESTS · EXPLORE NET 2.0 & LEVEL UP"
	hdr.add_theme_font_override("font", FONT_MONO)
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.add_theme_color_override("font_color", Color(0.38, 0.94, 1.0))
	sec.add_child(hdr)

	var active_ids: Array[String] = []
	var avail_ids: Array[String] = []
	var done_ids: Array[String] = []
	for qid in QuestDB.get_all_ids():
		var qdef: Dictionary = QuestDB.get_quest(qid)
		if int(qdef.get("chapter", ch)) != ch:
			continue
		var st: String = QuestManager.get_state(qid)
		if st == "active" or st == "ready":
			active_ids.append(qid)
		elif st == "available":
			avail_ids.append(qid)
		elif st == "completed":
			done_ids.append(qid)

	var eff_filter: String = _quest_filter
	if eff_filter == "auto":
		eff_filter = "active" if not active_ids.is_empty() else ("available" if not avail_ids.is_empty() else "completed")

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 5)
	sec.add_child(tabs)
	for pair in [
		["active", "ACTIVE (%d)" % active_ids.size()],
		["available", "AVAIL (%d)" % avail_ids.size()],
		["completed", "LOG (%d)" % done_ids.size()]
	]:
		var fkey: String = str(pair[0])
		var tb := Button.new()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 34)
		tb.focus_mode = Control.FOCUS_NONE
		tb.text = str(pair[1])
		tb.add_theme_font_override("font", FONT_MONO)
		tb.add_theme_font_size_override("font_size", 11)
		tb.modulate = Color(0.32, 0.94, 1.0) if fkey == eff_filter else Color(0.66, 0.72, 0.80)
		tb.pressed.connect(func():
			SoundManager.play_select()
			_quest_filter = fkey
			render_chapter(_chapter_id)
		)
		tabs.add_child(tb)

	var shown_ids: Array[String] = active_ids if eff_filter == "active" else (avail_ids if eff_filter == "available" else done_ids)
	if shown_ids.is_empty():
		var empty := Label.new()
		empty.text = "No %s sub-quests yet." % eff_filter
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_font_override("font", FONT_BODY)
		empty.add_theme_font_size_override("font_size", 12)
		empty.add_theme_color_override("font_color", Color(0.60, 0.68, 0.78))
		sec.add_child(empty)
		return sec

	for qid in shown_ids:
		sec.add_child(_build_subquest_card(qid, eff_filter))

	return sec

func _build_subquest_card(qid: String, st_bucket: String) -> PanelContainer:
	var qdef: Dictionary = QuestDB.get_quest(qid)
	var st: String = QuestManager.get_state(qid)
	var is_tracked: bool = (QuestManager.get_tracked_quest_id() == qid)
	var giver: String = str(qdef.get("giver", "npc"))
	var ginfo: Dictionary = GIVER_HINTS.get(giver, {"label": giver.capitalize() + " · Net 2.0", "zone": "net_2_0_home"})
	var rew: Dictionary = qdef.get("rewards", {})
	var cp_val: int = int(rew.get("cp", 0))
	var exp_val: int = int(rew.get("exp", 0))

	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.15, 0.94)
	sb.border_color = Color(0.32, 0.96, 0.62, 0.85) if st == "ready" else (Color(0.30, 0.90, 1.0, 0.80) if is_tracked else Color(0.20, 0.30, 0.44, 0.68))
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	pc.add_theme_stylebox_override("panel", sb)

	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override("separation", 4)
	pc.add_child(cvb)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	cvb.add_child(h)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	h.add_child(info)

	var tr := HBoxContainer.new()
	tr.add_theme_constant_override("separation", 6)
	info.add_child(tr)

	var t_lbl := Label.new()
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_lbl.text = str(qdef.get("title", qid)) + (" [READY]" if st == "ready" else "")
	t_lbl.clip_text = true
	t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t_lbl.add_theme_font_override("font", FONT_MONO)
	t_lbl.add_theme_font_size_override("font_size", 12)
	t_lbl.add_theme_color_override("font_color", Color(0.38, 1.0, 0.65) if (st == "ready" or st_bucket == "completed") else Color(0.95, 0.88, 0.48))
	tr.add_child(t_lbl)

	if st_bucket != "completed":
		var badge_parts: Array[String] = []
		if exp_val > 0:
			badge_parts.append("+%d EXP" % exp_val)
		if cp_val > 0:
			badge_parts.append("+%d CP" % cp_val)
		if not badge_parts.is_empty():
			var rb := Label.new()
			rb.text = " · ".join(badge_parts)
			rb.add_theme_font_override("font", FONT_MONO)
			rb.add_theme_font_size_override("font_size", 11)
			rb.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0))
			tr.add_child(rb)

	var sub_lbl := Label.new()
	if st_bucket == "active":
		var objs: Array = qdef.get("objectives", [])
		var qprog: Array = QuestManager.get_progress(qid)
		if not objs.is_empty():
			var o0: Dictionary = objs[0]
			var idx_show: int = 0
			for oi in range(objs.size()):
				var oc: Dictionary = objs[oi]
				if int(qprog[oi]) < maxi(1, int(oc.get("count", 1))):
					o0 = oc
					idx_show = oi
					break
			sub_lbl.text = "%s (%d/%d)" % [str(o0.get("text", "")), int(qprog[idx_show]), maxi(1, int(o0.get("count", 1)))]
		else:
			sub_lbl.text = str(ginfo["label"])
	elif st_bucket == "completed":
		sub_lbl.text = "✓ Completed · " + str(ginfo["label"])
	else:
		sub_lbl.text = "Talk to " + str(ginfo["label"])
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_override("font", FONT_BODY)
	sub_lbl.add_theme_font_size_override("font_size", 11)
	sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94))
	info.add_child(sub_lbl)

	if st_bucket == "completed":
		var log_key: String = "q_" + qid
		var log_open: bool = bool(_expanded_logs.get(log_key, false))
		var lbtn := Button.new()
		lbtn.custom_minimum_size = Vector2(56, 34)
		lbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lbtn.focus_mode = Control.FOCUS_NONE
		lbtn.add_theme_font_override("font", FONT_MONO)
		lbtn.add_theme_font_size_override("font_size", 11)
		lbtn.text = "HIDE" if log_open else "LOG"
		lbtn.pressed.connect(func():
			SoundManager.play_select()
			toggle_log_key(log_key)
		)
		h.add_child(lbtn)
		if log_open:
			cvb.add_child(_build_log_drawer(str(qdef.get("log", "Quest completed."))))
	else:
		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(56, 34)
		act_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		act_btn.focus_mode = Control.FOCUS_NONE
		act_btn.add_theme_font_override("font", FONT_MONO)
		act_btn.add_theme_font_size_override("font_size", 11)
		if st_bucket == "active" and not is_tracked:
			act_btn.text = "TRACK"
			var q_cap: String = qid
			act_btn.pressed.connect(func():
				SoundManager.play_select()
				QuestManager.set_tracked_quest(q_cap)
				quest_tracked.emit(q_cap)
				render_chapter(_chapter_id)
			)
		else:
			act_btn.text = "GO"
			var target_zone: String = str(ginfo.get("zone", "net_2_0_home"))
			act_btn.pressed.connect(func():
				SoundManager.play_confirm()
				open_net_node_requested.emit(target_zone)
			)
		h.add_child(act_btn)

	return pc
