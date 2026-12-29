extends Control

## MY CHIPS drawer in battle (2026-11-26): the player PICKS their next 3 chips with taps.
## The old "tap two slots to swap" step is gone. The 3 picks become the next 3 chips, in tap
## order (1 plays first). The chips not picked stay in the hand after them, so the hand keeps
## its 5 chips and the combat code (cast, SUPER COMBO check on the first 3, refill) is unchanged.
## BACK (or a swipe right) closes without changes. Nothing here is saved to the save file.

signal order_updated(new_hand: Array)
signal resume_battle_requested

@onready var backdrop: ColorRect = %Backdrop
@onready var center_container: CenterContainer = %CenterContainer
@onready var panel_container: PanelContainer = %PanelContainer
@onready var header_label: Label = %Header
@onready var tip_label: Label = %Tip
@onready var slots_container: VBoxContainer = %SlotsList
@onready var pick_grid: ChipPickGrid = %ChipPickGrid
@onready var combo_badge: Label = %ComboBadge
@onready var resume_btn: Button = %ResumeBtn
@onready var ready_btn: Button = %ReadyBtn
@onready var _status_panel: PanelContainer = %ThinkStatusPanel
@onready var _agent_status_lbl: Label = %AgentStatusLbl
@onready var _enemy_status_lbl: Label = %EnemyStatusLbl

const HEADER_TEXT := "PICK YOUR NEXT 3 PROMPTS"

var current_hand: Array = []
var selected_index: int = -1   # kept for old callers; the pick list does not use it
var think_source: Node = null   # the arena; used to show the slow-time timer
var arena_ref: Node = null      # fallback arena reference when think mode is paused/tutorial
var _apply_on_close: bool = false
var _slide_tween: Tween = null
var _is_closing: bool = false
var _swipe_active: bool = false
var _swipe_finger: int = -1
var _swipe_start: Vector2 = Vector2.ZERO

func close_from_timeout() -> void:
	# Time ran out: use the pick if it is complete, else keep the old order.
	_apply_on_close = pick_grid != null and pick_grid.is_complete()
	_on_resume()

func _resolve_arena() -> Node:
	if think_source != null and is_instance_valid(think_source):
		return think_source
	if arena_ref != null and is_instance_valid(arena_ref):
		return arena_ref
	var p := get_parent()
	if p != null:
		var bh := p.get_node_or_null("BattleHUD")
		if bh != null:
			var a = bh.get("arena_3d")
			if a is Node and is_instance_valid(a):
				return a as Node
	return null

func _process(_delta: float) -> void:
	if visible and not _is_closing:
		if think_source != null and is_instance_valid(think_source) and bool(think_source.think_mode) and header_label:
			header_label.text = "PICK 3 PROMPTS  -  %.1fs left" % float(think_source.think_left)
		_update_tactical_status_panel()

func _ready() -> void:
	SheetKit.dock_bottom(self)   # sits at the bottom so the arena stays visible above it
	if pick_grid:
		pick_grid.picks_changed.connect(func(_ids): _update_pick_state())
	if ready_btn:
		ready_btn.pressed.connect(_on_ready_pressed)
	if resume_btn:
		resume_btn.pressed.connect(_on_back_pressed)
	Global.theme_changed.connect(_apply_theme)
	_apply_theme(Global.theme_id)

func _update_tactical_status_panel() -> void:
	if not _agent_status_lbl or not _enemy_status_lbl:
		return
	var a: Node = _resolve_arena()
	var buffs: Array[String] = []
	var debuffs: Array[String] = []
	var chg_pct: int = 0
	var cmp_pct: int = 0
	if a != null and is_instance_valid(a):
		chg_pct = int(round(a.get_charge_pct() * 100.0)) if a.has_method("get_charge_pct") else 0
		cmp_pct = int(round(float(a.get("compute_pct"))))
		if bool(a.get("hero_shield_active")):
			buffs.append("◇ BARRIER %.1fs" % float(a.get("hero_barrier_timer")))
		var hr: int = int(a.get("hero_row"))
		var hc: int = int(a.get("hero_col"))
		var panels = a.get("panel_nodes")
		if panels is Array and hr >= 0 and hr < panels.size() and hc >= 0 and hc < panels[hr].size():
			var tst: String = str(panels[hr][hc].get("state", "normal"))
			match tst:
				"overclock": buffs.append("⚡ OVERCLOCK +30%")
				"shield_node": buffs.append("◇ SHIELD TILE")
				"high": buffs.append("▲ HIGH +30%/-25%")
				"cover": buffs.append("■ COVER -40% IN")
				"heal": buffs.append("⊕ HEAL TILE")
				"spike": debuffs.append("▲ SPIKE TILE")
		if float(a.get("prompt_lock_timer")) > 0.0:
			debuffs.append("⊘ LOCKED %.1fs" % float(a.get("prompt_lock_timer")))
	if Global.hp > 0 and float(Global.hp) / float(maxi(1, Global.max_hp)) <= 0.25:
		debuffs.append("▲ LOW HP (<25%)")
	var cid := Global.get_character_id()
	if cid == "irene":
		buffs.append("★ 12% ×2.25 CRIT")
	elif cid == "sera":
		buffs.append("◆ MARK +20% / +12% CMP")
	elif cid == "rook":
		buffs.append("◇ -15% DMG TAKEN")
	var buff_str := ", ".join(buffs) if not buffs.is_empty() else "NONE"
	var debuff_str := ", ".join(debuffs) if not debuffs.is_empty() else "CLEAR"
	_agent_status_lbl.text = "%s  HP %d/%d\nCHG %d%%  •  CMP %d%%\nBUFF: %s\nDEBUFF: %s" % [
		Global.shown_agent_name().to_upper(), Global.hp, Global.max_hp, chg_pct, cmp_pct, buff_str, debuff_str
	]

	var elines: Array[String] = []
	if a != null and is_instance_valid(a):
		var enemies_arr = a.get("enemies")
		if enemies_arr is Array:
			var now_ms := Time.get_ticks_msec()
			for e in enemies_arr:
				if not (e is Dictionary) or not bool(e.get("alive", false)):
					continue
				var tags: Array[String] = []
				if bool(e.get("armor", false)):
					tags.append("◇ARMOR")
				if float(e.get("break_timer", 0.0)) > 0.0:
					tags.append("⚡BREAK %.1fs" % float(e["break_timer"]))
				else:
					var bp := int(round(clampf(float(e.get("break_val", 0.0)) / maxf(1.0, float(e.get("break_max", 100.0))), 0.0, 1.0) * 100.0))
					tags.append("BRK %d%%" % bp)
				if int(e.get("sera_marked_until", 0)) > now_ms:
					tags.append("◆MARK")
				if float(e.get("primer_timer", 0.0)) > 0.0:
					tags.append("⚡%s" % str(e.get("primer_tag", "")).to_upper())
				if float(e.get("frozen_timer", 0.0)) > 0.0:
					tags.append("◇STUN")
				if float(e.get("cloak_timer", 0.0)) > 0.0:
					tags.append("◇CLOAK")
				var wk := str(e.get("weak", "")).to_upper()
				if wk != "":
					tags.append("WK:%s" % wk.substr(0, 3))
				elines.append("%s %d/%d\n  %s" % [str(e.get("name", "VIRUS")).to_upper(), int(e.get("hp", 0)), int(e.get("max_hp", 1)), " ".join(tags)])
	_enemy_status_lbl.text = "\n".join(elines) if not elines.is_empty() else "NO ACTIVE TARGETS"

func _apply_theme(_theme_id: String = "") -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.941, 0.678, 0.302))
	var acc: Color = th.get("accent", Color(0.239, 0.722, 0.690))
	var bg: Color = th.get("bg", Color(0.118, 0.122, 0.176))
	var surface: Color = th.get("surface", Color(0.157, 0.165, 0.231))
	var is_dusk: bool = (str(Global.theme_id) == "warm_dusk")
	if panel_container:
		var sb := ThemeKit.unwrap(panel_container.get_theme_stylebox("panel"))
		if sb is StyleBoxFlat:
			var dup := (sb as StyleBoxFlat).duplicate() as StyleBoxFlat
			dup.bg_color = Color(surface.r, surface.g, surface.b, 0.97) if is_dusk else bg.lerp(Color(0.01, 0.02, 0.05), 0.3)
			dup.border_color = pri
			panel_container.add_theme_stylebox_override("panel", dup)
	if _status_panel:
		var ssb := ThemeKit.unwrap(_status_panel.get_theme_stylebox("panel"))
		if ssb is StyleBoxFlat:
			var sdup := (ssb as StyleBoxFlat).duplicate() as StyleBoxFlat
			sdup.bg_color = Color(bg.r, bg.g, bg.b, 0.96) if is_dusk else sdup.bg_color
			sdup.border_color = acc if is_dusk else pri
			_status_panel.add_theme_stylebox_override("panel", sdup)
	if header_label:
		header_label.add_theme_color_override("font_color", pri)

func open(hand: Array) -> void:
	_apply_theme(Global.theme_id)
	current_hand = hand.duplicate()
	selected_index = -1
	_is_closing = false
	_apply_on_close = false
	_swipe_active = false
	_swipe_finger = -1
	if resume_btn:
		resume_btn.disabled = false
	if header_label:
		header_label.text = HEADER_TEXT
	visible = true
	_update_tactical_status_panel()
	_refresh_slots()
	if pick_grid:
		if Global.battle_helper_enabled and not current_hand.is_empty():
			pick_grid.show_initial_detail(str(current_hand[0]))
		else:
			pick_grid.hide_detail()
	_fit_sheet()
	_fit_sheet.call_deferred()

	if _slide_tween and _slide_tween.is_valid():
		_slide_tween.kill()
		_slide_tween = null

	var vp_w := maxf(get_viewport_rect().size.x, 480.0)
	if center_container:
		center_container.position.x = vp_w
	if backdrop:
		backdrop.modulate.a = 0.0

	_slide_tween = create_tween().set_parallel(true)
	_slide_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_slide_tween.set_speed_scale(1.0 / maxf(Engine.time_scale, 0.05))   # slide at normal speed even in slow motion
	if center_container:
		_slide_tween.tween_property(center_container, "position:x", 0.0, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if backdrop:
		_slide_tween.tween_property(backdrop, "modulate:a", 1.0, 0.16)

func _input(event: InputEvent) -> void:
	if not visible or _is_closing:
		return
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return

	if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		if pick_grid and pick_grid.get_global_rect().has_point(event.position):
			return
		if ready_btn and ready_btn.get_global_rect().has_point(event.position):
			return
		if resume_btn and resume_btn.get_global_rect().has_point(event.position):
			return
		_swipe_active = true
		_swipe_start = event.position
		_swipe_finger = event.index if event is InputEventScreenTouch else -2
		return

	if not _swipe_active:
		return

	# A swipe right closes the drawer without changes (same as BACK).
	if (event is InputEventScreenDrag and event.index == _swipe_finger) or (event is InputEventMouseMotion and _swipe_finger == -2):
		var drag: Vector2 = event.position - _swipe_start
		if drag.x >= 52.0 and abs(drag.x) > abs(drag.y) * 1.35:
			_swipe_active = false
			_swipe_finger = -1
			get_viewport().set_input_as_handled()
			_on_back_pressed()
	elif (event is InputEventScreenTouch and not event.pressed and event.index == _swipe_finger) or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and _swipe_finger == -2):
		var drag: Vector2 = event.position - _swipe_start
		_swipe_active = false
		_swipe_finger = -1
		if drag.x >= 38.0 and abs(drag.x) > abs(drag.y) * 1.25:
			get_viewport().set_input_as_handled()
			_on_back_pressed()

## The sheet is docked to the bottom and grows up. A container grows but never shrinks by itself,
## and wrapped labels are very tall for one frame before they get their width. So shrink it back
## to its content: the sheet then sits on the bottom edge again.
func _fit_sheet() -> void:
	if center_container and center_container.anchor_top >= 1.0:
		center_container.offset_top = center_container.offset_bottom - 1.0

## Fills the pick list with the chips in the hand right now (each copy is its own card).
func _refresh_slots() -> void:
	if pick_grid:
		pick_grid.set_chips(current_hand, [])
	_update_pick_state()

func _update_pick_state() -> void:
	if ready_btn and pick_grid:
		var need := pick_grid.needed_count()
		var have := pick_grid.picked_count()
		var complete: bool = pick_grid.is_complete()
		ready_btn.disabled = not complete
		if need == 0:
			ready_btn.text = "NO PROMPTS"
		else:
			ready_btn.text = "READY (%d/%d) ▶" % [have, need] if complete else "PICK %d MORE" % maxi(0, need - have)
		if complete:
			PulseUiKit.style_primary_cta(ready_btn)
		else:
			PulseUiKit.style_secondary_btn(ready_btn, Color(0.32, 0.31, 0.44))
	_calculate_combos()
	if visible:
		_fit_sheet.call_deferred()   # the tip can change from 2 lines to 1

## The hand after the pick: the picks first (in tap order), then the chips not picked.
func build_new_hand(picks: Array) -> Array:
	var rest: Array = current_hand.duplicate()
	for p in picks:
		var at := -1
		for i in range(rest.size()):
			if PromptData.normalize_name(str(rest[i])) == PromptData.normalize_name(str(p)):
				at = i
				break
		if at >= 0:
			rest.remove_at(at)
	var out: Array = picks.duplicate()
	out.append_array(rest)
	return out

func _calculate_combos() -> void:
	if not combo_badge:
		return
	var picks: Array = pick_grid.get_picked_ids() if pick_grid else []
	var pa := ProgramAdvanceEngine.check_head_stack(picks)
	if not pa.is_empty():
		combo_badge.text = "★ SUPER COMBO: %s (%d DMG)!" % [str(pa["title"]), int(pa["dmg"])]
		combo_badge.modulate = Color(1.0, 0.90, 0.22)
		return
	var pairs: Array = []
	for i in range(picks.size() - 1):
		var t1 := PromptData.tag_of(str(picks[i]))
		var t2 := PromptData.tag_of(str(picks[i + 1]))
		var rule: Dictionary = PromptData.evaluate_combo(t1, t2)
		if not rule.is_empty():
			pairs.append("%s then %s: %s" % [t1.to_upper(), t2.to_upper(), str(rule.get("bonus", ""))])
	if not pairs.is_empty():
		combo_badge.text = "⚡ " + "\n⚡ ".join(pairs)
		combo_badge.modulate = Color(1.0, 0.85, 0.25)
	else:
		combo_badge.text = "Tip: 3× Cannon/Sword/Spread, or Barrier+Heal+Jump = SUPER COMBO."
		combo_badge.modulate = Color(0.72, 0.80, 0.90)

func _on_ready_pressed() -> void:
	if _is_closing or pick_grid == null or not pick_grid.is_complete():
		return
	SoundManager.play_confirm()
	_apply_on_close = true
	_on_resume()

func _on_back_pressed() -> void:
	_apply_on_close = false
	_on_resume()

func _on_resume() -> void:
	if _is_closing:
		return
	_is_closing = true
	_swipe_active = false
	_swipe_finger = -1
	if resume_btn:
		resume_btn.disabled = true
	if ready_btn:
		ready_btn.disabled = true
	SoundManager.play_select()
	if _apply_on_close and pick_grid and pick_grid.is_complete():
		current_hand = build_new_hand(pick_grid.get_picked_ids())
	_apply_on_close = false

	if _slide_tween and _slide_tween.is_valid():
		_slide_tween.kill()
		_slide_tween = null

	var vp_w := maxf(get_viewport_rect().size.x, 480.0)
	_slide_tween = create_tween().set_parallel(true)
	_slide_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_slide_tween.set_speed_scale(1.0 / maxf(Engine.time_scale, 0.05))
	if center_container:
		_slide_tween.tween_property(center_container, "position:x", vp_w, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if backdrop:
		_slide_tween.tween_property(backdrop, "modulate:a", 0.0, 0.14)

	await _slide_tween.finished
	if not _is_closing:
		return
	if center_container:
		center_container.position.x = 0.0
	visible = false
	_is_closing = false
	order_updated.emit(current_hand)
	resume_battle_requested.emit()

func force_close() -> void:
	if _slide_tween and _slide_tween.is_valid():
		_slide_tween.kill()
		_slide_tween = null
	_is_closing = false
	_swipe_active = false
	_swipe_finger = -1
	_apply_on_close = false
	if center_container:
		center_container.position.x = 0.0
	visible = false
