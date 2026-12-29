extends RefCounted
class_name AgentStatsController

## Lazy-bound helper owning AgentTab's Stats allocation draft,
## live combat profile preview, stat reset, and Elements guide page.

const StatCardScript = preload("res://scripts/ui/components/agent_stat_card.gd")

var _host: Control = null
var _draft_alloc: Dictionary = {}
var _stat_cards: Dictionary = {}
var _profile_val_lbls: Dictionary = {}

func _init(host: Control = null) -> void:
	_host = host

func clear_draft() -> void:
	_draft_alloc.clear()

func bind_stats_and_elements() -> void:
	if _host == null:
		return
	_profile_val_lbls = {
		"hp": _host._prof_hp_val,
		"atk": _host._prof_atk_val,
		"crit": _host._prof_crit_val,
		"def": _host._prof_def_val,
		"strike": _host._prof_strike_val,
		"disrupt": _host._prof_disrupt_val,
	}
	var card_nodes: Dictionary = {
		"vit": _host.get_node_or_null("%StatVit") as StatCardScript,
		"atk": _host.get_node_or_null("%StatAtk") as StatCardScript,
		"crit": _host.get_node_or_null("%StatCrit") as StatCardScript,
		"def": _host.get_node_or_null("%StatDef") as StatCardScript,
		"strike_atk": _host.get_node_or_null("%StatStrikeAtk") as StatCardScript,
		"disrupt_atk": _host.get_node_or_null("%StatDisruptAtk") as StatCardScript,
		"strike_res": _host.get_node_or_null("%StatStrikeRes") as StatCardScript,
		"disrupt_res": _host.get_node_or_null("%StatDisruptRes") as StatCardScript,
	}
	var def_map: Dictionary = {}
	for d in Global.STAT_DEFS:
		def_map[str(d["key"])] = d
	for key in card_nodes.keys():
		var card: StatCardScript = card_nodes[key] as StatCardScript
		if card == null:
			continue
		if def_map.has(key):
			card.setup_def(def_map[key])
		card.minus_pressed.connect(on_stat_minus)
		card.plus_pressed.connect(on_stat_plus)
		_stat_cards[key] = card

	var recommend_btn: Button = _host._recommend_btn as Button
	var elements_guide_btn: Button = _host._elements_guide_btn as Button
	var apply_btn: Button = _host._apply_btn as Button
	var clear_draft_btn: Button = _host._clear_draft_btn as Button
	var reset_all_btn: Button = _host._reset_all_btn as Button
	var elements_back_btn: Button = _host._elements_back_btn as Button

	if recommend_btn:
		recommend_btn.pressed.connect(on_auto_recommend_pressed)
	if elements_guide_btn:
		elements_guide_btn.pressed.connect(func():
			SoundManager.play_select()
			_host._switch_page(int(_host.ELEMENTS_PAGE))
		)
	if apply_btn:
		apply_btn.pressed.connect(on_apply_draft_pressed)
	if clear_draft_btn:
		clear_draft_btn.pressed.connect(func():
			SoundManager.play_select()
			_draft_alloc.clear()
			update_stats_ui_values()
		)
	if reset_all_btn:
		reset_all_btn.text = "RESET ALL (%d Tk)" % Global.STAT_RESET_COST
		reset_all_btn.pressed.connect(func():
			if Global.reset_stat_points():
				_draft_alloc.clear()
				SoundManager.play_confirm()
				update_stats_ui_values()
		)
	if elements_back_btn:
		elements_back_btn.pressed.connect(func():
			SoundManager.play_select()
			_host._switch_page(int(_host.STATS_PAGE))
		)

func open_stats_page() -> void:
	if _host == null:
		return
	if Global.has_method("is_stats_tab_unlocked") and not Global.is_stats_tab_unlocked():
		SoundManager.play_cancel()
		return
	_draft_alloc.clear()
	_host._switch_page(int(_host.STATS_PAGE))

func get_stats_apply_area() -> Control:
	if _host == null:
		return null
	var bar_card: PanelContainer = _host._draft_bar_card as PanelContainer
	if bar_card != null:
		return bar_card
	return _host._stats_page as Control

func draft_spent() -> int:
	var n: int = 0
	for v in _draft_alloc.values():
		n += int(v)
	return n

func draft_remaining() -> int:
	return maxi(0, Global.get_stat_points_available() - draft_spent())

func refresh_stats_page() -> void:
	if _host == null:
		return
	var stats_page: VBoxContainer = _host._stats_page as VBoxContainer
	if stats_page == null:
		return
	update_stats_ui_values()
	_host._finalize_scroll_page(stats_page)

func on_stat_minus(key: String) -> void:
	var cur_d: int = int(_draft_alloc.get(key, 0))
	if cur_d > 0:
		SoundManager.play_select()
		_draft_alloc[key] = cur_d - 1
		update_stats_ui_values()

func on_stat_plus(key: String) -> void:
	var card: StatCardScript = _stat_cards.get(key) as StatCardScript
	var mx: int = card.max_value if card else 30
	var cur_c: int = Global.get_stat(key)
	var cur_d: int = int(_draft_alloc.get(key, 0))
	if draft_remaining() > 0 and (cur_c + cur_d) < mx:
		SoundManager.play_select()
		_draft_alloc[key] = cur_d + 1
		update_stats_ui_values()

func on_auto_recommend_pressed() -> void:
	var rem: int = Global.get_stat_points_available()
	if rem <= 0:
		SoundManager.play_cancel()
		return
	_draft_alloc.clear()
	var cid: String = Global.get_character_id()
	var order: Array = ["atk", "crit", "strike_atk", "vit"] if cid == "irene" else (["disrupt_atk", "vit", "atk", "def"] if cid == "sera" else ["vit", "def", "atk", "strike_res"])
	var idx: int = 0
	var guard: int = 0
	while rem > 0 and guard < 60:
		guard += 1
		var k: String = str(order[idx % order.size()])
		idx += 1
		var card: StatCardScript = _stat_cards.get(k) as StatCardScript
		var mx: int = card.max_value if card else 20
		var cur: int = Global.get_stat(k) + int(_draft_alloc.get(k, 0))
		if cur < mx:
			_draft_alloc[k] = int(_draft_alloc.get(k, 0)) + 1
			rem -= 1
	SoundManager.play_confirm()
	update_stats_ui_values()

func on_apply_draft_pressed() -> void:
	if _host == null:
		return
	var total: int = draft_spent()
	if total <= 0:
		return
	for k in _draft_alloc.keys():
		var cnt: int = int(_draft_alloc[k])
		for _i in range(cnt):
			Global.spend_stat_point(str(k))
	_draft_alloc.clear()
	SoundManager.play_advance()
	var stats_portrait: CharacterPortrait = _host._stats_portrait as CharacterPortrait
	if stats_portrait:
		stats_portrait.talk("happy", 0.6)
	update_stats_ui_values()
	_host.stats_applied.emit(total)

func _set_panel_border(panel: PanelContainer, border_col: Color) -> void:
	if panel == null:
		return
	var base: StyleBox = panel.get_theme_stylebox("panel")
	var sb: StyleBoxFlat = (base.duplicate() as StyleBoxFlat) if base is StyleBoxFlat else StyleBoxFlat.new()
	sb.border_color = border_col
	panel.add_theme_stylebox_override("panel", sb)

func update_stats_ui_values() -> void:
	if _host == null:
		return
	var stats_page: VBoxContainer = _host._stats_page as VBoxContainer
	if stats_page == null:
		return
	var stats_story_banner: PanelContainer = _host._stats_story_banner as PanelContainer
	if stats_story_banner:
		stats_story_banner.visible = Global.has_method("is_ch1_4_stats_alloc_required") and Global.is_ch1_4_stats_alloc_required()
	var accent: Color = _host._get_accent_color() as Color
	var head_card: PanelContainer = _host._head_card as PanelContainer
	_set_panel_border(head_card, accent)
	for lbl_var in [_host._stats_lvl_lbl, _host._profile_title_lbl, _host._core_attr_title, _host._elem_mastery_title]:
		var lbl: Label = lbl_var as Label
		if lbl:
			lbl.add_theme_color_override("font_color", accent)

	var avail: int = Global.get_stat_points_available()
	var d_spent: int = draft_spent()
	var rem: int = draft_remaining()

	var cap: int = Global.get_level_cap()
	var at_cap: bool = (Global.level >= cap)
	var stats_lvl_lbl: Label = _host._stats_lvl_lbl as Label
	if stats_lvl_lbl:
		stats_lvl_lbl.text = "%s  //  LV %d / %d%s" % [Global.shown_agent_name(), Global.level, cap, " (CAP)" if at_cap else ""]
	var need: int = Global.get_required_exp(Global.level)
	var stats_exp_bar: ProgressBar = _host._stats_exp_bar as ProgressBar
	if stats_exp_bar:
		stats_exp_bar.max_value = float(need)
		stats_exp_bar.value = float(need) if at_cap else float(Global.exp_points)
	var stats_exp_lbl: Label = _host._stats_exp_lbl as Label
	if stats_exp_lbl:
		stats_exp_lbl.text = ("MAX FOR CH %d (EXP → TOKENS)" % StoryManager.get_chapter()) if at_cap else ("EXP %d / %d" % [Global.exp_points, need])
	var stats_pts_lbl: Label = _host._stats_pts_lbl as Label
	if stats_pts_lbl:
		stats_pts_lbl.text = "UPGRADE POINTS: %d%s" % [rem, (" (STAGED %d)" % d_spent) if d_spent > 0 else ""]
		stats_pts_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3) if avail > 0 else Color(0.7, 0.75, 0.85))
	var stats_portrait: CharacterPortrait = _host._stats_portrait as CharacterPortrait
	if stats_portrait:
		stats_portrait.set_active_agent("neutral", false)

	var recommend_btn: Button = _host._recommend_btn as Button
	var apply_btn: Button = _host._apply_btn as Button
	var clear_draft_btn: Button = _host._clear_draft_btn as Button
	var reset_all_btn: Button = _host._reset_all_btn as Button
	if recommend_btn:
		recommend_btn.disabled = (avail <= 0)
	if apply_btn:
		apply_btn.disabled = (d_spent <= 0)
		apply_btn.text = ("✓ APPLY (+%d PTS)" % d_spent) if d_spent > 0 else "✓ APPLY UPGRADES"
	if clear_draft_btn:
		clear_draft_btn.disabled = (d_spent <= 0)
	if reset_all_btn:
		reset_all_btn.disabled = (Global.get_stat_points_spent() == 0 or Global.tokens < Global.STAT_RESET_COST)

	var eff: Dictionary = LevelManager.get_effective_stats("active") if LevelManager else {}
	var d_vit: int = int(_draft_alloc.get("vit", 0))
	var d_atk: int = int(_draft_alloc.get("atk", 0))
	var d_crit: int = int(_draft_alloc.get("crit", 0))
	var d_def: int = int(_draft_alloc.get("def", 0))
	var d_satk: int = int(_draft_alloc.get("strike_atk", 0))
	var d_datk: int = int(_draft_alloc.get("disrupt_atk", 0))
	var d_sres: int = int(_draft_alloc.get("strike_res", 0))
	var d_dres: int = int(_draft_alloc.get("disrupt_res", 0))

	var base_hp: int = int(eff.get("max_hp", Global.max_hp))
	var new_hp: int = base_hp + d_vit * Global.STAT_HP_PER_POINT
	var hp_lbl: Label = _profile_val_lbls.get("hp") as Label
	if hp_lbl:
		hp_lbl.text = ("%d → %d (+%d)" % [base_hp, new_hp, new_hp - base_hp]) if d_vit > 0 else ("%d / %d" % [mini(Global.hp, base_hp), base_hp])
		hp_lbl.add_theme_color_override("font_color", Color(0.35, 1.0, 0.58) if d_vit > 0 else Color.WHITE)

	var atk_str: String = Global.get_agent_attack_summary() if Global.has_method("get_agent_attack_summary") else "10 / 50"
	var cur_dmg: float = float(eff.get("dmg_mult", Global.stat_dmg_mult()))
	var new_dmg: float = cur_dmg + float(d_atk) * 0.03
	var atk_lbl: Label = _profile_val_lbls.get("atk") as Label
	if atk_lbl:
		atk_lbl.text = ("%s (x%.2f → x%.2f)" % [atk_str, cur_dmg, new_dmg]) if d_atk > 0 else ("%s (x%.2f)" % [atk_str, cur_dmg])
		atk_lbl.add_theme_color_override("font_color", Color(0.35, 1.0, 0.58) if d_atk > 0 else Color.WHITE)

	var cur_crit: int = int(round(float(eff.get("crit_chance", Global.stat_crit_chance())) * 100.0))
	var new_crit: int = mini(85, cur_crit + d_crit)
	var crit_lbl: Label = _profile_val_lbls.get("crit") as Label
	if crit_lbl:
		crit_lbl.text = ("%d%% → %d%%" % [cur_crit, new_crit]) if d_crit > 0 else ("%d%% (x2)" % cur_crit)
		crit_lbl.add_theme_color_override("font_color", Color(0.35, 1.0, 0.58) if d_crit > 0 else Color.WHITE)

	var cur_def: int = int(round((1.0 - float(eff.get("def_mult", Global.stat_def_mult()))) * 100.0))
	var new_def: int = mini(75, cur_def + d_def * 2)
	var def_lbl: Label = _profile_val_lbls.get("def") as Label
	if def_lbl:
		def_lbl.text = ("%d%% → %d%%" % [cur_def, new_def]) if d_def > 0 else ("%d%%" % cur_def)
		def_lbl.add_theme_color_override("font_color", Color(0.35, 1.0, 0.58) if d_def > 0 else Color.WHITE)

	var strike_lbl: Label = _profile_val_lbls.get("strike") as Label
	if strike_lbl:
		var sa: int = int(round((float(eff.get("strike_atk_mult", 1.0)) - 1.0) * 100.0)) + d_satk * 5
		var sr: int = int(round((1.0 - float(eff.get("strike_res_mult", 1.0))) * 100.0)) + d_sres * 4
		strike_lbl.text = "+%d%% / -%d%%" % [sa, sr]
		strike_lbl.add_theme_color_override("font_color", Color(0.35, 1.0, 0.58) if (d_satk > 0 or d_sres > 0) else Color.WHITE)

	var disrupt_lbl: Label = _profile_val_lbls.get("disrupt") as Label
	if disrupt_lbl:
		var da: int = int(round((float(eff.get("disrupt_atk_mult", 1.0)) - 1.0) * 100.0)) + d_datk * 5
		var dr: int = int(round((1.0 - float(eff.get("disrupt_res_mult", 1.0))) * 100.0)) + d_dres * 4
		disrupt_lbl.text = "+%d%% / -%d%%" % [da, dr]
		disrupt_lbl.add_theme_color_override("font_color", Color(0.35, 1.0, 0.58) if (d_datk > 0 or d_dres > 0) else Color.WHITE)

	for key in _stat_cards.keys():
		var card: StatCardScript = _stat_cards[key] as StatCardScript
		if card:
			card.update_values(Global.get_stat(key), int(_draft_alloc.get(key, 0)), rem, accent)

func refresh_elements_page() -> void:
	if _host == null:
		return
	var elements_page: VBoxContainer = _host._elements_page as VBoxContainer
	if elements_page == null:
		return
	var accent: Color = _host._get_accent_color() as Color
	var elements_header_lbl: Label = _host._elements_header_lbl as Label
	if elements_header_lbl:
		elements_header_lbl.add_theme_color_override("font_color", accent)
	var elem_sec4_card: PanelContainer = _host._elem_sec4_card as PanelContainer
	_set_panel_border(elem_sec4_card, accent)
	var elem_sec4_title: Label = _host._elem_sec4_title as Label
	if elem_sec4_title:
		elem_sec4_title.add_theme_color_override("font_color", accent)
	var elem_sec4_body: Label = _host._elem_sec4_body as Label
	if elem_sec4_body:
		elem_sec4_body.text = "ATTACK adds damage to every hit.\nSTRIKE / DISRUPT ATTACK adds extra damage only to prompts of that element: put points where you use the most.\nSTRIKE / DISRUPT RESIST reduces damage from enemies of that element.\nYou have: Strike atk +%d%%, Disrupt atk +%d%%, Strike resist -%d%%, Disrupt resist -%d%%." % [
			int(round((Global.stat_elem_atk_mult("strike") - 1.0) * 100.0)),
			int(round((Global.stat_elem_atk_mult("disrupt") - 1.0) * 100.0)),
			int(round((1.0 - Global.stat_elem_res_mult("strike")) * 100.0)),
			int(round((1.0 - Global.stat_elem_res_mult("disrupt")) * 100.0)),
		]
	_host._finalize_scroll_page(elements_page)
