extends Control

signal order_updated(new_hand: Array)
signal resume_battle_requested

@onready var backdrop: ColorRect = $Backdrop
@onready var center_container: CenterContainer = $CenterContainer
@onready var panel_container: PanelContainer = $CenterContainer/PanelContainer
@onready var header_label: Label = $CenterContainer/PanelContainer/Margin/Box/Header
@onready var slots_container: VBoxContainer = $CenterContainer/PanelContainer/Margin/Box/SlotsList
@onready var combo_badge: Label = $CenterContainer/PanelContainer/Margin/Box/ComboBadge
@onready var resume_btn: Button = $CenterContainer/PanelContainer/Margin/Box/ResumeBtn

var current_hand: Array = []
var selected_index: int = -1
var think_source: Node = null   # the arena; used to show the THINK MODE timer

func close_from_timeout() -> void:
	_on_resume()

func _process(_delta: float) -> void:
	if visible and think_source != null and is_instance_valid(think_source) and bool(think_source.think_mode) and header_label and not _is_closing:
		header_label.text = "THINK MODE  x%.2f speed  -  %.1fs left" % [Engine.time_scale, float(think_source.think_left)]
var _slide_tween: Tween = null
var _is_closing: bool = false
var _swipe_active: bool = false
var _swipe_finger: int = -1
var _swipe_start: Vector2 = Vector2.ZERO

func _ready() -> void:
	SheetKit.dock_bottom(self)   # sits at the bottom so the arena stays visible above it
	resume_btn.pressed.connect(_on_resume)
	Global.theme_changed.connect(_apply_theme)
	_apply_theme(Global.theme_id)

func _apply_theme(_theme_id: String = "") -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.2, 0.85, 1.0))
	var bg: Color = th.get("bg", Color(0.04, 0.08, 0.16))
	if panel_container:
		var sb := ThemeKit.unwrap(panel_container.get_theme_stylebox("panel"))
		if sb is StyleBoxFlat:
			var dup := sb.duplicate() as StyleBoxFlat
			dup.bg_color = bg.lerp(Color(0.01, 0.02, 0.05), 0.3)
			dup.border_color = pri
			panel_container.add_theme_stylebox_override("panel", dup)
	if header_label:
		header_label.add_theme_color_override("font_color", pri)

func open(hand: Array) -> void:
	_apply_theme(Global.theme_id)
	current_hand = hand.duplicate()
	selected_index = -1
	_is_closing = false
	_swipe_active = false
	_swipe_finger = -1
	if resume_btn:
		resume_btn.disabled = false
	visible = true
	_refresh_slots()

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
		_swipe_active = true
		_swipe_start = event.position
		_swipe_finger = event.index if event is InputEventScreenTouch else -2
		return

	if not _swipe_active:
		return

	if (event is InputEventScreenDrag and event.index == _swipe_finger) or (event is InputEventMouseMotion and _swipe_finger == -2):
		var drag: Vector2 = event.position - _swipe_start
		if drag.x >= 52.0 and abs(drag.x) > abs(drag.y) * 1.35:
			_swipe_active = false
			_swipe_finger = -1
			get_viewport().set_input_as_handled()
			_on_resume()
	elif (event is InputEventScreenTouch and not event.pressed and event.index == _swipe_finger) or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and _swipe_finger == -2):
		var drag: Vector2 = event.position - _swipe_start
		_swipe_active = false
		_swipe_finger = -1
		if drag.x >= 38.0 and abs(drag.x) > abs(drag.y) * 1.25:
			get_viewport().set_input_as_handled()
			_on_resume()

func _refresh_slots() -> void:
	for child in slots_container.get_children():
		child.queue_free()

	var pa = ProgramAdvanceEngine.check_head_stack(current_hand)
	for i in range(current_hand.size()):
		var idx = i
		var pid = current_hand[idx]
		var pinfo = PromptData.get_prompt(pid)
		var p_tag = pinfo.get("tag", "Strike")
		var p_col = PromptData.TAG_COLORS.get(p_tag, Color.WHITE)

		var btn = Button.new()
		btn.custom_minimum_size = Vector2(332, 44)
		btn.clip_text = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 11)

		var chip_tex = BnAtlas.get_chip_texture(pid)
		if chip_tex:
			btn.icon = chip_tex
			btn.expand_icon = true

		var p_name = pinfo.get("name", pid)
		var dmg = int(pinfo.get("dmg", pinfo.get("damage", 0)))
		var is_heal := (str(pinfo.get("kind", "")) == "Heal")
		var dmg_str := ""
		if is_heal and dmg > 0:
			dmg_str = "+%d HP" % dmg
		elif dmg > 0:
			dmg_str = "%d DMG" % dmg
		else:
			dmg_str = str(pinfo.get("effect", "UTIL")).to_upper()
		var slot_tag = "[NEXT]" if idx == 0 else ("[HEAD %d]" % (idx + 1) if idx < 3 else "[QUEUE %d]" % (idx + 1))
		var sel_mark = "▶ " if idx == selected_index else ""
		btn.text = " %s%s %s [%s] - %s" % [sel_mark, slot_tag, p_name, p_tag, dmg_str]
		btn.add_theme_color_override("font_color", p_col)
		if idx == selected_index:
			btn.modulate = Color(1.2, 1.2, 0.4)
		elif not pa.is_empty() and idx < 3:
			btn.modulate = Color(1.25, 1.12, 0.55)

		btn.pressed.connect(func(): _on_slot_clicked(idx))
		slots_container.add_child(btn)

	_calculate_combos()

func _on_slot_clicked(idx: int) -> void:
	if _is_closing:
		return
	SoundManager.play_select()
	if selected_index == -1:
		selected_index = idx
	else:
		if selected_index != idx:
			# Swap slots
			var temp = current_hand[selected_index]
			current_hand[selected_index] = current_hand[idx]
			current_hand[idx] = temp
			SoundManager.play_confirm()
		selected_index = -1
	_refresh_slots()

func _calculate_combos() -> void:
	var combos_found = []
	var pa = ProgramAdvanceEngine.check_head_stack(current_hand)
	if not pa.is_empty():
		combos_found.append("★ PROGRAM ADVANCE READY: %s (%d DMG)!" % [str(pa["title"]), int(pa["dmg"])])

	for i in range(current_hand.size() - 1):
		var p1 = PromptData.get_prompt(current_hand[i])
		var p2 = PromptData.get_prompt(current_hand[i + 1])
		var t1 = p1.get("tag", "")
		var t2 = p2.get("tag", "")

		if t1 == "Boost" and t2 == "Strike":
			combos_found.append("BOOST > STRIKE (+50% DMG)")
		elif t1 == "Disrupt" and t2 == "Strike":
			combos_found.append("DISRUPT > STRIKE (+30% DMG + STUN)")
		elif t1 == "Guard" and t2 == "Patch":
			combos_found.append("GUARD > PATCH (+25 HP)")

	if combos_found.size() > 0:
		combo_badge.text = "⚡ ACTIVE COMBOS:\n" + "\n".join(combos_found)
		combo_badge.modulate = Color(1.0, 0.90, 0.22) if not pa.is_empty() else Color(1.0, 0.85, 0.25)
	else:
		combo_badge.text = "No adjacent combo pairs in current sequence."
		combo_badge.modulate = Color(0.65, 0.75, 0.85)

func _on_resume() -> void:
	if _is_closing:
		return
	_is_closing = true
	_swipe_active = false
	_swipe_finger = -1
	if resume_btn:
		resume_btn.disabled = true
	SoundManager.play_select()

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
	if center_container:
		center_container.position.x = 0.0
	visible = false
	_is_closing = false
	order_updated.emit(current_hand)
	resume_battle_requested.emit()
