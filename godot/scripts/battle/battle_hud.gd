extends Control

signal battle_finished(victory: bool, rewards: Dictionary)
signal open_order_drawer_requested

@onready var root_vbox: VBoxContainer = $RootVBox
@onready var vp_cont: SubViewportContainer = $RootVBox/ViewportContainer
@onready var subviewport: SubViewport = $RootVBox/ViewportContainer/SubViewport
@onready var arena_3d: TensorArena25D = $RootVBox/ViewportContainer/SubViewport/Arena25D

# Top Status Bar
@onready var btn_order: Button = $RootVBox/TopBar/HBox/OrderBtn
@onready var compute_bar: ProgressBar = $RootVBox/TopBar/HBox/ComputeContainer/ComputeBar
@onready var compute_status: Label = $RootVBox/TopBar/HBox/ComputeContainer/ComputeStatus
@onready var debug_btn: Button = $RootVBox/TopBar/HBox/DebugBtn

# Status Strip
@onready var player_hp_bar: ProgressBar = $RootVBox/StatusStrip/HBox/PlayerHpContainer/HpBar
@onready var player_hp_text: Label = $RootVBox/StatusStrip/HBox/PlayerHpContainer/HpText
@onready var threat_badge: Panel = $RootVBox/StatusStrip/HBox/ThreatBadge
@onready var threat_label: Label = $RootVBox/StatusStrip/HBox/ThreatBadge/ThreatLabel
@onready var threat_bar: ProgressBar = $RootVBox/StatusStrip/HBox/ThreatBadge/ThreatBar

# D-Pad Controls
@onready var btn_up: Button = $RootVBox/Controls/HBox/DPadWrap/DPad/BtnUp
@onready var btn_down: Button = $RootVBox/Controls/HBox/DPadWrap/DPad/BtnDown
@onready var btn_left: Button = $RootVBox/Controls/HBox/DPadWrap/DPad/BtnLeft
@onready var btn_right: Button = $RootVBox/Controls/HBox/DPadWrap/DPad/BtnRight

# Actions
@onready var btn_cast_prompt: Button = $RootVBox/Controls/HBox/RightActionsWrap/RightActions/CastPromptBtn
@onready var btn_shoot: Button = $RootVBox/Controls/HBox/RightActionsWrap/RightActions/ShootBtn
@onready var btn_guard: Button = $RootVBox/Controls/HBox/RightActionsWrap/RightActions/GuardBtn

# Cyber Battle Debug Panel
@onready var debug_panel: Panel = get_node_or_null("DebugPanel")
@onready var debug_toast: Label = get_node_or_null("DebugPanel/Margin/VBox/DebugToastLabel")
var current_battle_config: Dictionary = {}

# Active combat hand (5 prompt IDs; top 3 float above Iris's head in 3D)
var current_hand: Array = []
var threat_countdown: float = 0.0
var threat_max_dur: float = 1.0
var touch_start: Vector2 = Vector2.ZERO
var touch_active: bool = false
var _touch_finger_id: int = -1
var _active_touch_controls: Dictionary = {}
var _cast_art: TextureRect = null
var _cast_tag_lbl: Label = null
var _cast_name_lbl: Label = null
var _cast_dmg_lbl: Label = null
var _last_cast_ready: bool = false

# Live Manual Camera Debug Controller
var cam_debug_panel: Panel = null
var _cam_sliders: Dictionary = {}
var _cam_mode_btn: Button = null
var _cam_pause_btn: Button = null
var _cam_readout_lbl: Label = null
var _syncing_cam_ui: bool = false
var _cam_paused_battle: bool = false

func _ready() -> void:
	_init_cast_prompt_btn()

	# Responsive D-Pad bindings (Instant on touch down) - 3rd Person Orientation
	if btn_up: btn_up.button_down.connect(func():
		arena_3d.step_hero(1, 0) # Move forward towards enemy
		_punch_btn(btn_up)
	)
	if btn_down: btn_down.button_down.connect(func():
		arena_3d.step_hero(-1, 0) # Move backward towards camera
		_punch_btn(btn_down)
	)
	if btn_left: btn_left.button_down.connect(func():
		arena_3d.step_hero(0, -1) # Move to left lane
		_punch_btn(btn_left)
	)
	if btn_right: btn_right.button_down.connect(func():
		arena_3d.step_hero(0, 1) # Move to right lane
		_punch_btn(btn_right)
	)
	
	# Action buttons
	if btn_shoot:
		btn_shoot.button_down.connect(func():
			arena_3d.start_charging_buster()
			_punch_btn(btn_shoot)
		)
		btn_shoot.button_up.connect(func(): arena_3d.release_buster())
	if btn_guard:
		btn_guard.button_down.connect(func():
			arena_3d.trigger_guard()
			_punch_btn(btn_guard)
		)
	if btn_cast_prompt:
		btn_cast_prompt.pressed.connect(func():
			_punch_btn(btn_cast_prompt)
			_on_slot_cast(0)
		)
	if btn_order:
		btn_order.pressed.connect(func():
			_punch_btn(btn_order)
			open_order_drawer_requested.emit()
		)
	
	# Viewport Touch & Swipe Gesture bindings
	if vp_cont:
		vp_cont.gui_input.connect(_on_viewport_gui_input)
	
	# Arena events
	if arena_3d:
		arena_3d.player_hit.connect(_on_player_hit)
		arena_3d.threat_telegraphed.connect(_on_threat_telegraphed)
		arena_3d.parry_success.connect(_on_parry_success)
		arena_3d.counter_hit_triggered.connect(_on_counter_hit)
		arena_3d.prompts_locked_changed.connect(_on_prompts_locked_changed)
		arena_3d.battle_won.connect(_on_battle_won)
		arena_3d.battle_lost.connect(_on_battle_lost)
	
	if threat_badge:
		threat_badge.visible = false
	
	_setup_debug_panel()
	
	# Auto-start battle if opened directly or running standalone
	if current_hand.is_empty() and get_tree().current_scene == self:
		start_battle({
			"name": "Trojan Simulation",
			"enemies": [["trojan_tut", 4, 1]],
			"tokens": 25,
			"exp": 50,
			"reward": "Token Stream"
		})

func apply_safe_area(top_px: float, bottom_px: float, left_px: float, right_px: float) -> void:
	if root_vbox:
		root_vbox.offset_left = left_px
		root_vbox.offset_top = top_px
		root_vbox.offset_right = -right_px
		root_vbox.offset_bottom = -bottom_px

func _init_cast_prompt_btn() -> void:
	if not btn_cast_prompt:
		return
	var hbox = HBoxContainer.new()
	hbox.name = "CastHBox"
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 8.0
	hbox.offset_right = -8.0
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 8)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	_cast_art = TextureRect.new()
	_cast_art.name = "CastArt"
	_cast_art.custom_minimum_size = Vector2(42, 42)
	_cast_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cast_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cast_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(_cast_art)
	
	var vbox = VBoxContainer.new()
	vbox.name = "CastVBox"
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 1)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	_cast_tag_lbl = Label.new()
	_cast_tag_lbl.name = "CastTag"
	_cast_tag_lbl.add_theme_font_size_override("font_size", 10)
	_cast_tag_lbl.clip_text = true
	_cast_tag_lbl.text = "⚡ CAST!"
	_cast_tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_cast_tag_lbl)
	
	_cast_name_lbl = Label.new()
	_cast_name_lbl.name = "CastName"
	_cast_name_lbl.add_theme_font_size_override("font_size", 13)
	_cast_name_lbl.clip_text = true
	_cast_name_lbl.text = "CANNON"
	_cast_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_cast_name_lbl)
	
	_cast_dmg_lbl = Label.new()
	_cast_dmg_lbl.name = "CastDmg"
	_cast_dmg_lbl.add_theme_font_size_override("font_size", 11)
	_cast_dmg_lbl.clip_text = true
	_cast_dmg_lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.35))
	_cast_dmg_lbl.text = "40 DMG"
	_cast_dmg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_cast_dmg_lbl)
	
	hbox.add_child(vbox)
	btn_cast_prompt.add_child(hbox)

func _punch_btn(btn: Button) -> void:
	if not btn: return
	btn.pivot_offset = btn.size / 2.0
	var tw = create_tween()
	btn.scale = Vector2(0.88, 0.88)
	tw.tween_property(btn, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_viewport_gui_input(event: InputEvent) -> void:
	if not visible or not arena_3d or not arena_3d.is_battle_active or arena_3d.is_paused:
		return
	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		return

	if (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		if not touch_active:
			touch_start = event.position
			touch_active = true
			_touch_finger_id = event.index if event is InputEventScreenTouch else -2
		return

	if (event is InputEventScreenDrag and touch_active and event.index == _touch_finger_id) or (event is InputEventMouseMotion and touch_active and _touch_finger_id == -2):
		var drag: Vector2 = event.position - touch_start
		if drag.x <= -48.0 and abs(drag.x) > abs(drag.y) * 1.25:
			touch_active = false
			_touch_finger_id = -1
			SoundManager.play_select()
			open_order_drawer_requested.emit()
			vp_cont.accept_event()
		return

	if (event is InputEventScreenTouch and not event.pressed and touch_active and event.index == _touch_finger_id) or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and touch_active and _touch_finger_id == -2):
		var drag: Vector2 = event.position - touch_start
		touch_active = false
		_touch_finger_id = -1
		if drag.x <= -32.0 and abs(drag.x) > abs(drag.y) * 1.15:
			SoundManager.play_select()
			open_order_drawer_requested.emit()
			vp_cont.accept_event()
		elif drag.length() > 28.0:
			# Responsive Swipe gesture (3rd Person: Swipe Up = Forward, Swipe Down = Back)
			if abs(drag.x) > abs(drag.y):
				if drag.x > 0:
					arena_3d.step_hero(0, 1)
			else:
				if drag.y < 0:
					arena_3d.step_hero(1, 0) # Swipe UP moves forward towards enemy
				else:
					arena_3d.step_hero(-1, 0) # Swipe DOWN moves back towards camera
		else:
			# Direct tap on player grid area via 3D camera raycast (resolution independent)
			var grid_coord = arena_3d.screen_to_grid(event.position)
			if grid_coord.x >= 0 and grid_coord.x <= arena_3d.player_max_row and grid_coord.y >= 0 and grid_coord.y < arena_3d.lanes:
				arena_3d.move_hero_to(grid_coord.x, grid_coord.y)

func _hit_battle_button(pos: Vector2) -> Button:
	for btn in [btn_shoot, btn_guard, btn_cast_prompt, btn_up, btn_down, btn_left, btn_right]:
		if btn and btn.visible and not btn.disabled and btn.get_global_rect().has_point(pos):
			return btn
	return null

func _input(event: InputEvent) -> void:
	if not visible or not arena_3d or not arena_3d.is_battle_active or arena_3d.is_paused:
		return
	if (debug_panel and debug_panel.visible) or (cam_debug_panel and cam_debug_panel.visible):
		return

	if (event is InputEventMouseButton or event is InputEventMouseMotion) and event.device == InputEvent.DEVICE_ID_EMULATION:
		if _hit_battle_button(event.position) != null:
			get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			var btn := _hit_battle_button(event.position)
			if btn:
				_active_touch_controls[event.index] = btn
				get_viewport().set_input_as_handled()
				_punch_btn(btn)
				if btn == btn_shoot:
					arena_3d.start_charging_buster()
				elif btn == btn_guard:
					arena_3d.trigger_guard()
				elif btn == btn_cast_prompt:
					_on_slot_cast(0)
				elif btn == btn_up:
					arena_3d.step_hero(1, 0)
				elif btn == btn_down:
					arena_3d.step_hero(-1, 0)
				elif btn == btn_left:
					arena_3d.step_hero(0, -1)
				elif btn == btn_right:
					arena_3d.step_hero(0, 1)
		elif _active_touch_controls.has(event.index):
			var released_btn: Button = _active_touch_controls[event.index]
			_active_touch_controls.erase(event.index)
			get_viewport().set_input_as_handled()
			if released_btn == btn_shoot:
				arena_3d.release_buster()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not arena_3d or not arena_3d.is_battle_active or arena_3d.is_paused:
		return
	
	# Movement: WASD or Arrow Keys (3rd Person: W/Up = Forward, S/Down = Back)
	if event.is_action_pressed("ui_up") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_W):
		arena_3d.step_hero(1, 0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_down") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_S):
		arena_3d.step_hero(-1, 0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_A):
		arena_3d.step_hero(0, -1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_D):
		arena_3d.step_hero(0, 1)
		get_viewport().set_input_as_handled()
	
	# Buster Shoot & Charge: Space or J
	if event.is_action_pressed("battle_shoot") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_SPACE or event.keycode == KEY_J)):
		arena_3d.start_charging_buster()
		get_viewport().set_input_as_handled()
	elif event.is_action_released("battle_shoot") or (event is InputEventKey and not event.pressed and (event.keycode == KEY_SPACE or event.keycode == KEY_J)):
		arena_3d.release_buster()
		get_viewport().set_input_as_handled()
	
	# Guard / Parry Shield: Shift or K
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_SHIFT or event.keycode == KEY_K):
		arena_3d.trigger_guard()
		get_viewport().set_input_as_handled()
	
	# Prompt Cast: 1, E, F
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1 or event.keycode == KEY_E or event.keycode == KEY_F:
			_on_slot_cast(0)
			get_viewport().set_input_as_handled()
	
	# Order Drawer / Pause: Tab, O, Enter
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_TAB or event.keycode == KEY_O or event.keycode == KEY_ENTER):
		open_order_drawer_requested.emit()
		get_viewport().set_input_as_handled()

func start_battle(config: Dictionary) -> void:
	visible = true
	if Global.hp <= 0:
		Global.heal_hp(Global.max_hp)
	if threat_badge:
		threat_badge.visible = false
	threat_countdown = 0.0
	touch_active = false
	_touch_finger_id = -1
	_active_touch_controls.clear()
	if debug_panel:
		debug_panel.visible = false
	if cam_debug_panel and cam_debug_panel.visible:
		_close_camera_debug_panel()
	current_battle_config = config.duplicate(true)
	# Initialize hand from active loadout
	var lo_prompts = Global.get_active_loadout_prompts()
	current_hand = lo_prompts.duplicate()
	if current_hand.size() < 5:
		var starters = ["Cannon", "QuickShot", "Spread", "Sword", "Barrier"]
		for p in starters:
			if current_hand.size() >= 5: break
			if not current_hand.has(p):
				current_hand.append(p)
		while current_hand.size() < 5:
			current_hand.append("Cannon")
	if current_hand.size() > 5:
		current_hand = current_hand.slice(0, 5)
	
	arena_3d.setup_battle(config)
	_refresh_hand_ui()
	_update_player_hp()

func _process(delta: float) -> void:
	if not visible or not arena_3d or not arena_3d.is_battle_active or arena_3d.is_paused:
		return
	
	# Update single unified compute gauge
	var cp = arena_3d.compute_pct
	if compute_bar:
		compute_bar.value = cp
	
	var is_locked = (arena_3d.prompt_lock_timer > 0.0)
	var allow_restore = (current_hand.size() > 0 and PromptData.normalize_name(str(current_hand[0])) == "Restore")
	var pa_head = ProgramAdvanceEngine.check_head_stack(current_hand)
	var is_ready = (cp >= 50.0) and (not is_locked or allow_restore)
	if is_ready:
		var pulse = sin(Time.get_ticks_msec() * 0.008) * 0.15 + 0.85
		if compute_bar:
			compute_bar.modulate = Color(0.2 * pulse, 1.0 * pulse, 0.4 * pulse)
		if compute_status:
			compute_status.text = "%d%% READY" % int(cp)
			compute_status.modulate = Color(0.3 * pulse, 1.2 * pulse, 0.5 * pulse)
	else:
		if compute_bar:
			compute_bar.modulate = Color(0.3, 0.75, 1.0)
		if compute_status:
			compute_status.text = "%d%%" % int(cp)
			compute_status.modulate = Color(0.65, 0.85, 1.0)
	
	if is_ready != _last_cast_ready or is_locked:
		_update_cast_btn_ready_state(is_ready, is_locked and not allow_restore, not pa_head.is_empty())
	
	# Update threat countdown bar & guard button feedback
	if threat_countdown > 0.0:
		threat_countdown = maxf(0.0, threat_countdown - delta)
		if threat_bar: threat_bar.value = threat_countdown
		if threat_countdown <= 0.45:
			# Flash vibrant green parry signal!
			if btn_guard:
				var flash = sin(Time.get_ticks_msec() * 0.03) * 0.3 + 1.2
				btn_guard.modulate = Color(0.2, flash * 1.4, 0.5)
		else:
			if btn_guard: btn_guard.modulate = Color(1.3, 0.4, 0.4) # Alert red
		if threat_countdown <= 0.0:
			if threat_badge: threat_badge.visible = false
	elif btn_guard:
		if arena_3d.guard_cooldown_timer > 0.0:
			btn_guard.modulate = Color(0.55, 0.65, 0.78, 0.80)
		else:
			btn_guard.modulate = Color.WHITE
	
	# Buster Auto-Charge + Manual Charge visual on Shoot button
	if btn_shoot:
		var auto_pct = clampf(arena_3d.auto_charge_timer / maxf(0.01, arena_3d.AUTO_CHARGE_DURATION), 0.0, 1.0)
		var manual_pct = clampf(arena_3d.buster_charge_timer / maxf(0.01, arena_3d.BUSTER_CHARGE_MAX), 0.0, 1.0) if arena_3d.is_charging_buster else 0.0
		var charge_pct = maxf(auto_pct, manual_pct)
		if charge_pct >= 1.0:
			var p = sin(Time.get_ticks_msec() * 0.02) * 0.2 + 1.2
			btn_shoot.modulate = Color(p * 1.5, p * 1.3, 0.3)
			btn_shoot.text = "⚡ CHARGE\nREADY!"
		elif arena_3d.is_charging_buster or charge_pct > 0.12:
			btn_shoot.modulate = Color(0.55 + charge_pct * 0.65, 1.0, 1.0)
			btn_shoot.text = "CHARGING\n%d%%" % int(round(charge_pct * 100.0))
		else:
			btn_shoot.modulate = Color.WHITE
			btn_shoot.text = "PULSE\nSHOT"

func _on_prompts_locked_changed(_lock_time: float) -> void:
	_refresh_hand_ui()

func _update_cast_btn_ready_state(is_ready: bool, is_locked: bool = false, is_pa: bool = false) -> void:
	_last_cast_ready = is_ready
	if not btn_cast_prompt:
		return
	btn_cast_prompt.disabled = not is_ready
	if is_locked:
		btn_cast_prompt.modulate = Color(0.75, 0.48, 0.42, 0.85)
	elif is_ready and is_pa:
		btn_cast_prompt.modulate = Color(1.18, 1.12, 0.72)
	elif is_ready:
		btn_cast_prompt.modulate = Color(1.08, 1.08, 1.08)
	else:
		btn_cast_prompt.modulate = Color(0.55, 0.60, 0.70, 0.85)
	if _cast_tag_lbl:
		if is_locked and arena_3d:
			_cast_tag_lbl.text = "🔒 LOCKED %.1fs" % arena_3d.prompt_lock_timer
			_cast_tag_lbl.modulate = Color(1.0, 0.55, 0.25)
		elif is_ready and is_pa:
			_cast_tag_lbl.text = "★ P.A. READY!"
			_cast_tag_lbl.modulate = Color(1.0, 0.92, 0.25)
		elif is_ready:
			_cast_tag_lbl.text = "⚡ CAST!"
			_cast_tag_lbl.modulate = Color(0.4, 1.2, 0.6)
		else:
			_cast_tag_lbl.text = "50% REQ"
			_cast_tag_lbl.modulate = Color(0.65, 0.72, 0.82)

func _refresh_hand_ui() -> void:
	if arena_3d:
		arena_3d.set_prompt_queue(current_hand.slice(0, 3))
	
	if not btn_cast_prompt or current_hand.is_empty():
		return
	
	var pid = str(current_hand[0])
	var pinfo = PromptData.get_prompt(pid)
	var p_name = str(pinfo.get("name", pid))
	var p_tag = str(pinfo.get("tag", "Strike"))
	var p_color: Color = PromptData.TAG_COLORS.get(p_tag, Color(0.2, 0.85, 1.0))
	var dmg = int(pinfo.get("dmg", pinfo.get("damage", 0)))
	var is_heal := (str(pinfo.get("kind", "")) == "Heal")
	var dmg_str := ""
	if is_heal and dmg > 0:
		dmg_str = "+%d HP" % dmg
	elif dmg > 0:
		dmg_str = "%d DMG" % dmg
	else:
		dmg_str = str(pinfo.get("effect", "UTIL")).to_upper()
	
	var pa = ProgramAdvanceEngine.check_head_stack(current_hand)
	var is_pa := not pa.is_empty()
	if is_pa:
		p_name = "★ " + str(pa.get("title", "ADVANCE"))
		p_color = pa.get("color", Color(1.0, 0.85, 0.2)).lerp(Color(1.0, 0.90, 0.25), 0.45)
		dmg_str = "%d DMG [P.A.]" % int(pa.get("dmg", 200))
	
	if _cast_art:
		_cast_art.texture = BnAtlas.get_chip_texture(pid)
	if _cast_name_lbl:
		_cast_name_lbl.text = p_name.to_upper()
		_cast_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.45) if is_pa else Color.WHITE)
	if _cast_dmg_lbl:
		_cast_dmg_lbl.text = dmg_str
		_cast_dmg_lbl.add_theme_color_override("font_color", p_color.lerp(Color(1.0, 0.92, 0.35), 0.5))
	
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.08, 0.03, 0.96) if is_pa else Color(0.04, 0.09, 0.19, 0.96)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 3
	sb.border_color = p_color
	sb.set_corner_radius_all(8)
	sb.shadow_color = Color(p_color.r, p_color.g, p_color.b, 0.55 if is_pa else 0.35)
	sb.shadow_size = 7 if is_pa else 5
	btn_cast_prompt.add_theme_stylebox_override("normal", sb)
	
	var sb_hover = sb.duplicate()
	sb_hover.bg_color = Color(0.09, 0.18, 0.32, 0.98)
	sb_hover.border_color = Color.WHITE
	btn_cast_prompt.add_theme_stylebox_override("hover", sb_hover)
	
	var sb_pressed = sb.duplicate()
	sb_pressed.bg_color = Color(0.15, 0.28, 0.48, 0.98)
	btn_cast_prompt.add_theme_stylebox_override("pressed", sb_pressed)
	
	var sb_disabled = sb.duplicate()
	sb_disabled.bg_color = Color(0.03, 0.05, 0.10, 0.85)
	sb_disabled.border_color = Color(p_color.r * 0.45, p_color.g * 0.45, p_color.b * 0.45, 0.65)
	sb_disabled.shadow_size = 0
	btn_cast_prompt.add_theme_stylebox_override("disabled", sb_disabled)
	
	var is_locked := (arena_3d != null and arena_3d.prompt_lock_timer > 0.0 and PromptData.normalize_name(pid) != "Restore")
	var is_ready := (arena_3d != null and arena_3d.compute_pct >= 50.0 and not is_locked)
	_update_cast_btn_ready_state(is_ready, is_locked, is_pa)

func _on_slot_cast(idx: int) -> void:
	if idx < 0 or idx >= current_hand.size():
		return
	if idx == 0 and current_hand.size() >= 3:
		var pa = ProgramAdvanceEngine.check_head_stack(current_hand)
		if not pa.is_empty():
			if arena_3d and arena_3d.cast_program_advance(pa):
				SoundManager.play_advance()
				for _k in range(3):
					current_hand.remove_at(0)
				var pa_pool = Global.get_active_loadout_prompts()
				if pa_pool.is_empty():
					pa_pool = ["Cannon", "QuickShot", "Spread", "Sword", "Barrier"]
				for _k in range(3):
					current_hand.append(pa_pool.pick_random())
				_refresh_hand_ui()
			return
	var pid = current_hand[idx]
	if arena_3d.cast_prompt(pid):
		SoundManager.play_advance()
		# Draw next prompt from deck / recycle
		current_hand.remove_at(idx)
		var pool = Global.get_active_loadout_prompts()
		if pool.is_empty():
			pool = ["Cannon", "QuickShot", "Spread", "Sword", "Barrier"]
		var next_pid = pool.pick_random()
		current_hand.append(next_pid)
		_refresh_hand_ui()

func _update_player_hp() -> void:
	if player_hp_bar:
		player_hp_bar.max_value = Global.max_hp
		player_hp_bar.value = Global.hp
	if player_hp_text:
		player_hp_text.text = "%d/%d" % [Global.hp, Global.max_hp]

func _on_player_hit(_dmg: int, _rem_hp: int) -> void:
	_update_player_hp()

func _on_threat_telegraphed(threat_name: String, duration: float) -> void:
	if threat_badge:
		threat_badge.visible = true
	if threat_label:
		threat_label.text = "! %s %.1fs" % [threat_name, duration]
	threat_max_dur = duration
	threat_countdown = duration
	if threat_bar:
		threat_bar.max_value = duration
		threat_bar.value = duration

func _on_parry_success() -> void:
	if threat_badge:
		threat_badge.visible = false
	threat_countdown = 0.0
	if btn_guard:
		btn_guard.modulate = Color.WHITE

func _on_counter_hit(_enemy_name: String) -> void:
	if threat_badge:
		threat_badge.visible = false
	threat_countdown = 0.0
	if btn_guard:
		btn_guard.modulate = Color.WHITE

func _on_battle_won(rewards: Dictionary) -> void:
	battle_finished.emit(true, rewards)

func _on_battle_lost() -> void:
	battle_finished.emit(false, {})

# --- CYBER BATTLE DEBUG CONTROLLER ---
func _setup_debug_panel() -> void:
	if not debug_panel:
		return
	
	if debug_btn:
		debug_btn.pressed.connect(func():
			_punch_btn(debug_btn)
			if cam_debug_panel and cam_debug_panel.visible:
				_close_camera_debug_panel()
			debug_panel.visible = not debug_panel.visible
			SoundManager.play_select()
			if debug_panel.visible and arena_3d:
				var hb := debug_panel.find_child("HeroModelBtn", true, false) as Button
				if hb:
					hb.text = "Hero: CUSTOM" if arena_3d.hero_model_mode == "custom" else "Hero: IRIS"
				var gb := debug_panel.find_child("GodModeBtn", true, false) as Button
				if gb:
					gb.text = "God: ON" if Global.god_mode else "God: OFF"
				_set_debug_toast("DEBUG ACTIVE: %d LANES x %d ROWS" % [arena_3d.lanes, arena_3d.rows])
		)
	
	var cam_btn = debug_panel.get_node_or_null("Margin/VBox/CameraBtn") as Button
	if cam_btn:
		cam_btn.pressed.connect(func():
			_punch_btn(cam_btn)
			debug_panel.visible = false
			if cam_debug_panel:
				cam_debug_panel.visible = true
			if arena_3d:
				arena_3d.enable_manual_camera(true)
			_sync_cam_debug_ui()
			SoundManager.play_select()
		)
	
	var close_btn = debug_panel.get_node_or_null("Margin/VBox/HeaderHBox/CloseBtn") as Button
	if close_btn:
		close_btn.pressed.connect(func():
			_punch_btn(close_btn)
			debug_panel.visible = false
			SoundManager.play_select()
		)
	
	# Action buttons
	var reset_btn = debug_panel.get_node_or_null("Margin/VBox/ActionRow/ResetBtn") as Button
	if reset_btn:
		reset_btn.pressed.connect(func():
			_punch_btn(reset_btn)
			SoundManager.play_confirm()
			start_battle(current_battle_config)
			_set_debug_toast("🔄 BATTLE RESET COMPLETE!")
		)
	
	var comp_btn = debug_panel.get_node_or_null("Margin/VBox/ActionRow/MaxComputeBtn") as Button
	if comp_btn:
		comp_btn.pressed.connect(func():
			_punch_btn(comp_btn)
			SoundManager.play_charged()
			if arena_3d: arena_3d.compute_pct = 100.0
			_set_debug_toast("⚡ COMPUTE CHARGED TO 100%!")
		)
	
	var heal_btn = debug_panel.get_node_or_null("Margin/VBox/ActionRow/FullHealBtn") as Button
	if heal_btn:
		heal_btn.pressed.connect(func():
			_punch_btn(heal_btn)
			SoundManager.play_advance()
			Global.hp = Global.max_hp
			_update_player_hp()
			_set_debug_toast("❤️ FULL HEAL! HP RESTORED.")
		)
	
	var kill_btn = debug_panel.get_node_or_null("Margin/VBox/ActionRow/KillBtn") as Button
	if kill_btn:
		kill_btn.pressed.connect(func():
			_punch_btn(kill_btn)
			if arena_3d and arena_3d.enemies.size() > 0:
				arena_3d._damage_enemy(0, 9999)
				_set_debug_toast("💀 ENEMY DEFEATED!")
		)
	
	# Hero model switch: player's custom look or the fixed IRIS model
	var action_row = debug_panel.get_node_or_null("Margin/VBox/ActionRow")
	if action_row and arena_3d:
		var hero_btn := Button.new()
		hero_btn.name = "HeroModelBtn"
		hero_btn.text = "Hero: CUSTOM" if arena_3d.hero_model_mode == "custom" else "Hero: IRIS"
		hero_btn.custom_minimum_size = Vector2(0, 40)
		action_row.get_parent().add_child(hero_btn)
		action_row.get_parent().move_child(hero_btn, action_row.get_index() + 1)
		hero_btn.pressed.connect(func():
			_punch_btn(hero_btn)
			SoundManager.play_confirm()
			var to_iris: bool = arena_3d.hero_model_mode == "custom"
			arena_3d.set_hero_model("iris" if to_iris else "custom")
			hero_btn.text = "Hero: IRIS" if to_iris else "Hero: CUSTOM"
			_set_debug_toast("HERO MODEL: IRIS" if to_iris else "HERO MODEL: CUSTOM LOOK")
		)

	# Random look: gives the hero a random custom look (for testing; saved to Global but not to disk)
	if action_row and arena_3d:
		var rand_btn := Button.new()
		rand_btn.text = "Random look"
		rand_btn.custom_minimum_size = Vector2(0, 40)
		action_row.get_parent().add_child(rand_btn)
		action_row.get_parent().move_child(rand_btn, action_row.get_index() + 2)
		rand_btn.pressed.connect(func():
			_punch_btn(rand_btn)
			SoundManager.play_confirm()
			_set_debug_toast(arena_3d.debug_random_look())
			var hb := debug_panel.find_child("HeroModelBtn", true, false) as Button
			if hb:
				hb.text = "Hero: CUSTOM"
		)
	# God mode: same shared flag as the field debug overlay
	if action_row:
		var god_btn := Button.new()
		god_btn.name = "GodModeBtn"
		god_btn.text = "God: ON" if Global.god_mode else "God: OFF"
		god_btn.custom_minimum_size = Vector2(0, 40)
		action_row.get_parent().add_child(god_btn)
		action_row.get_parent().move_child(god_btn, action_row.get_index() + 3)
		god_btn.pressed.connect(func():
			_punch_btn(god_btn)
			SoundManager.play_confirm()
			Global.god_mode = not Global.god_mode
			god_btn.text = "God: ON" if Global.god_mode else "God: OFF"
			_set_debug_toast("GOD MODE: ON" if Global.god_mode else "GOD MODE: OFF")
		)

	# Grid Topology Presets
	_bind_dbg_grid("Margin/VBox/GridPresetsHBox/Grid3x6Btn", 3, 6, "3x6 Standard")
	_bind_dbg_grid("Margin/VBox/GridPresetsHBox/Grid5x6Btn", 5, 6, "5x6 Wide")
	_bind_dbg_grid("Margin/VBox/GridPresetsHBox/Grid3x8Btn", 3, 8, "3x8 Deep")
	_bind_dbg_grid("Margin/VBox/GridPresetsHBox/Grid5x8Btn", 5, 8, "5x8 Overdrive")
	
	# Enemy Selection
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyTrojanBtn", "trojan_tut", "Trojan")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyOverlordBtn", "overlord", "OVERLORD (Boss)")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyLacunaBtn", "lacuna", "LACUNA (Boss)")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyNightjarBtn", "nightjar", "NIGHTJAR (Boss)")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyTankBtn", "tank", "TankVirus")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemySpikeBtn", "spike", "SpikeBug")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyDroneBtn", "drone", "DroneVirus")
	_bind_dbg_enemy("Margin/VBox/EnemyGrid/EnemyWormBtn", "worm", "Worm")
	
	var dbg_vbox = debug_panel.get_node_or_null("Margin/VBox") as VBoxContainer
	if dbg_vbox and not dbg_vbox.has_node("Phase3Row"):
		var p3_row = HBoxContainer.new()
		p3_row.name = "Phase3Row"
		p3_row.add_theme_constant_override("separation", 4)
		var toast_node = dbg_vbox.get_node_or_null("DebugToastLabel")
		dbg_vbox.add_child(p3_row)
		if toast_node:
			dbg_vbox.move_child(p3_row, toast_node.get_index())

		var btn_sb = StyleBoxFlat.new()
		btn_sb.bg_color = Color(0.06, 0.14, 0.28, 0.95)
		btn_sb.border_width_left = 1
		btn_sb.border_width_top = 1
		btn_sb.border_width_right = 1
		btn_sb.border_width_bottom = 1
		btn_sb.border_color = Color(0.25, 0.85, 1.0, 0.75)
		btn_sb.set_corner_radius_all(4)

		var traps_btn = _make_cam_btn("⚡ TRAPS", Color(1.0, 0.55, 0.30), Vector2(0, 26), btn_sb)
		traps_btn.name = "Phase3TrapsBtn"
		traps_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		traps_btn.pressed.connect(func():
			_punch_btn(traps_btn)
			SoundManager.play_confirm()
			if arena_3d:
				arena_3d.set_panel_state(0, 0, "heal")
				arena_3d.set_panel_state(0, 2, "spike")
				arena_3d.set_panel_state(1, 0, "cracked")
			_set_debug_toast("⚡ SPAWNED 3D HEAL / SPIKE / CRACKED TRAPS!")
		)
		p3_row.add_child(traps_btn)

		var pa_btn = _make_cam_btn("★ P.A.", Color(1.0, 0.90, 0.25), Vector2(0, 26), btn_sb)
		pa_btn.name = "Phase3PABtn"
		pa_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pa_btn.pressed.connect(func():
			_punch_btn(pa_btn)
			SoundManager.play_charged()
			current_hand = ["Cannon", "Cannon", "Cannon", "Sword", "Heal"]
			if arena_3d:
				arena_3d.compute_pct = 100.0
			_refresh_hand_ui()
			_set_debug_toast("★ GIGA CANNON PROGRAM ADVANCE READY!")
		)
		p3_row.add_child(pa_btn)

		var moth_btn = _make_cam_btn("Mothball", Color(0.85, 0.55, 1.0), Vector2(0, 26), btn_sb)
		moth_btn.name = "Phase3MothballBtn"
		moth_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		moth_btn.pressed.connect(func():
			_punch_btn(moth_btn)
			SoundManager.play_confirm()
			current_battle_config["name"] = "MOTHBALL SIMULATION"
			current_battle_config["enemies"] = [["mothball", 4, 1]]
			current_battle_config["traps"] = {"0,2": "heal", "1,0": "spike"}
			current_battle_config["wave"] = 2
			start_battle(current_battle_config)
			_set_debug_toast("🦋 SPAWNED MOTHBALL (BOSS) + TRAPS!")
		)
		p3_row.add_child(moth_btn)

		var duo_btn = _make_cam_btn("Klaxon+Husk", Color(1.0, 0.45, 0.45), Vector2(0, 26), btn_sb)
		duo_btn.name = "Phase3DuoBtn"
		duo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		duo_btn.pressed.connect(func():
			_punch_btn(duo_btn)
			SoundManager.play_confirm()
			current_battle_config["name"] = "KLAXON + HUSK SIMULATION"
			current_battle_config["enemies"] = [["klaxon", 4, 0], ["husk", 5, 2]]
			current_battle_config["traps"] = {"1,1": "spike", "0,2": "heal"}
			current_battle_config["wave"] = 1
			start_battle(current_battle_config)
			_set_debug_toast("👾 SPAWNED KLAXON (ECHO) + HUSK (ARMOR)!")
		)
		p3_row.add_child(duo_btn)
	_setup_camera_debug_panel()

func _setup_camera_debug_panel() -> void:
	if is_instance_valid(cam_debug_panel):
		return
	
	cam_debug_panel = Panel.new()
	cam_debug_panel.name = "CameraDebugPanel"
	cam_debug_panel.visible = false
	cam_debug_panel.anchor_left = 0.0
	cam_debug_panel.anchor_right = 1.0
	cam_debug_panel.anchor_top = 1.0
	cam_debug_panel.anchor_bottom = 1.0
	cam_debug_panel.offset_left = 6.0
	cam_debug_panel.offset_right = -6.0
	cam_debug_panel.offset_top = -236.0
	cam_debug_panel.offset_bottom = -4.0
	
	var panel_sb = StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.03, 0.06, 0.14, 0.90)
	panel_sb.border_width_left = 2
	panel_sb.border_width_top = 2
	panel_sb.border_width_right = 2
	panel_sb.border_width_bottom = 2
	panel_sb.border_color = Color(0.25, 0.85, 1.0, 0.9)
	panel_sb.set_corner_radius_all(8)
	cam_debug_panel.add_theme_stylebox_override("panel", panel_sb)
	
	var btn_sb = StyleBoxFlat.new()
	btn_sb.bg_color = Color(0.06, 0.15, 0.28, 0.95)
	btn_sb.border_width_left = 1
	btn_sb.border_width_top = 1
	btn_sb.border_width_right = 1
	btn_sb.border_width_bottom = 1
	btn_sb.border_color = Color(0.25, 0.9, 1.0, 0.8)
	btn_sb.set_corner_radius_all(4)
	
	var margin = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	cam_debug_panel.add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	margin.add_child(vbox)
	
	# 1. Header Row
	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 4)
	vbox.add_child(header)
	
	var title = Label.new()
	title.text = "📷 CAMERA"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25))
	header.add_child(title)
	
	_cam_mode_btn = _make_cam_btn("LOCK: ON", Color(0.3, 1.0, 0.5), Vector2(72, 24), btn_sb)
	_cam_mode_btn.pressed.connect(func():
		if not arena_3d:
			return
		var st = arena_3d.get_camera_state()
		arena_3d.enable_manual_camera(not bool(st["manual"]))
		_sync_cam_debug_ui()
		SoundManager.play_select()
	)
	header.add_child(_cam_mode_btn)
	
	_cam_pause_btn = _make_cam_btn("⏸ PAUSE", Color(1.0, 0.85, 0.3), Vector2(68, 24), btn_sb)
	_cam_pause_btn.pressed.connect(func():
		if not arena_3d:
			return
		_cam_paused_battle = not _cam_paused_battle
		arena_3d.set_paused(_cam_paused_battle)
		_cam_pause_btn.text = "▶ PLAY" if _cam_paused_battle else "⏸ PAUSE"
		SoundManager.play_select()
	)
	header.add_child(_cam_pause_btn)
	
	var reset_cam_btn = _make_cam_btn("↺ RST", Color(0.25, 0.9, 1.0), Vector2(54, 24), btn_sb)
	reset_cam_btn.pressed.connect(func():
		if arena_3d:
			arena_3d.reset_camera_default()
		_sync_cam_debug_ui()
		SoundManager.play_confirm()
	)
	header.add_child(reset_cam_btn)
	
	var copy_cam_btn = _make_cam_btn("📋 COPY", Color(0.9, 0.85, 1.0), Vector2(60, 24), btn_sb)
	copy_cam_btn.pressed.connect(func():
		if not arena_3d:
			return
		var st = arena_3d.get_camera_state()
		var p: Vector3 = st["pos"]
		var r: Vector3 = st["rot"]
		var txt = "POS(%.2f, %.2f, %.2f) ROT(%.1f, %.1f, %.1f) FOV(%.0f)" % [p.x, p.y, p.z, r.x, r.y, r.z, float(st["fov"])]
		DisplayServer.clipboard_set(txt)
		print("[CameraDebug] ", txt)
		if _cam_readout_lbl:
			_cam_readout_lbl.text = "COPIED: " + txt
		SoundManager.play_confirm()
	)
	header.add_child(copy_cam_btn)
	
	var close_cam_btn = _make_cam_btn("✕", Color(1.0, 0.4, 0.45), Vector2(28, 24), btn_sb)
	close_cam_btn.pressed.connect(func():
		_close_camera_debug_panel()
		SoundManager.play_select()
	)
	header.add_child(close_cam_btn)
	
	# 2. Presets Row
	var presets = HBoxContainer.new()
	presets.add_theme_constant_override("separation", 4)
	vbox.add_child(presets)
	
	var preset_defs = [
		["Star Force", Callable()],
		["High", [Vector3(0.0, 7.2, 8.6), Vector3(-43.0, 0.0, 0.0), 60.0]],
		["Close", [Vector3(0.0, 3.2, 7.6), Vector3(-24.0, 0.0, 0.0), 68.0]],
		["Side 3D", [Vector3(-4.5, 5.2, 8.8), Vector3(-30.0, -24.0, 0.0), 60.0]]
	]
	for pdef in preset_defs:
		var p_btn = _make_cam_btn(str(pdef[0]), Color(0.85, 0.95, 1.0), Vector2(0, 22), btn_sb)
		p_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if pdef[0] == "Star Force":
			p_btn.pressed.connect(func():
				if arena_3d:
					arena_3d.reset_camera_default()
				_sync_cam_debug_ui()
				SoundManager.play_confirm()
			)
		else:
			var vals = pdef[1]
			p_btn.pressed.connect(func():
				if arena_3d:
					arena_3d.set_manual_camera(vals[0], vals[1], float(vals[2]))
				_sync_cam_debug_ui()
				SoundManager.play_confirm()
			)
		presets.add_child(p_btn)
	
	# 3. 2-Column x 3-Row Axis Control Grid
	var grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 3)
	vbox.add_child(grid)
	
	var axes = [
		["x", "X", -10.0, 10.0, 0.1, "%.1f"],
		["pitch", "PITCH", -75.0, 15.0, 0.5, "%.1f"],
		["y", "Y", 0.5, 16.0, 0.1, "%.1f"],
		["yaw", "YAW", -60.0, 60.0, 0.5, "%.1f"],
		["z", "Z", 1.5, 20.0, 0.1, "%.1f"],
		["fov", "FOV", 25.0, 90.0, 1.0, "%.0f"]
	]
	for ax in axes:
		var key: String = ax[0]
		var lbl_txt: String = ax[1]
		var min_v: float = ax[2]
		var max_v: float = ax[3]
		var step_v: float = ax[4]
		var fmt_s: String = ax[5]
		
		var row = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 3)
		
		var name_lbl = Label.new()
		name_lbl.text = lbl_txt
		name_lbl.custom_minimum_size = Vector2(36, 0)
		name_lbl.add_theme_font_size_override("font_size", 9)
		name_lbl.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
		row.add_child(name_lbl)
		
		var slider = HSlider.new()
		slider.min_value = min_v
		slider.max_value = max_v
		slider.step = step_v
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.custom_minimum_size = Vector2(44, 20)
		slider.value_changed.connect(_on_cam_slider_changed)
		
		var minus_btn = _make_cam_btn("-", Color.WHITE, Vector2(22, 22), btn_sb)
		minus_btn.pressed.connect(func():
			slider.value = clampf(slider.value - step_v, min_v, max_v)
		)
		row.add_child(minus_btn)
		row.add_child(slider)
		
		var plus_btn = _make_cam_btn("+", Color.WHITE, Vector2(22, 22), btn_sb)
		plus_btn.pressed.connect(func():
			slider.value = clampf(slider.value + step_v, min_v, max_v)
		)
		row.add_child(plus_btn)
		
		var val_lbl = Label.new()
		val_lbl.custom_minimum_size = Vector2(34, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.add_theme_font_size_override("font_size", 9)
		val_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.65))
		val_lbl.text = fmt_s % 0.0
		row.add_child(val_lbl)
		
		_cam_sliders[key] = {"slider": slider, "val_lbl": val_lbl, "fmt": fmt_s}
		grid.add_child(row)
	
	# 4. Footer Readout
	_cam_readout_lbl = Label.new()
	_cam_readout_lbl.custom_minimum_size = Vector2(0, 16)
	_cam_readout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cam_readout_lbl.add_theme_font_size_override("font_size", 9)
	_cam_readout_lbl.add_theme_color_override("font_color", Color(0.35, 1.0, 0.70))
	_cam_readout_lbl.text = "POS(0.0, 3.6, 6.8)  ROT(-12.5, 0.0, 0.0)  FOV:62"
	vbox.add_child(_cam_readout_lbl)
	
	add_child(cam_debug_panel)

func _make_cam_btn(text_val: String, font_col: Color, min_sz: Vector2, sb: StyleBoxFlat) -> Button:
	var btn = Button.new()
	btn.text = text_val
	btn.custom_minimum_size = min_sz
	btn.add_theme_font_size_override("font_size", 9)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_stylebox_override("normal", sb)
	return btn

func _close_camera_debug_panel() -> void:
	if is_instance_valid(cam_debug_panel):
		cam_debug_panel.visible = false
	if _cam_paused_battle and arena_3d:
		_cam_paused_battle = false
		arena_3d.set_paused(false)
		if is_instance_valid(_cam_pause_btn):
			_cam_pause_btn.text = "⏸ PAUSE"

func _on_cam_slider_changed(_val: float) -> void:
	if _syncing_cam_ui or not arena_3d or _cam_sliders.is_empty():
		return
	var x = (_cam_sliders["x"]["slider"] as HSlider).value
	var y = (_cam_sliders["y"]["slider"] as HSlider).value
	var z = (_cam_sliders["z"]["slider"] as HSlider).value
	var pitch = (_cam_sliders["pitch"]["slider"] as HSlider).value
	var yaw = (_cam_sliders["yaw"]["slider"] as HSlider).value
	var fov_v = (_cam_sliders["fov"]["slider"] as HSlider).value
	
	arena_3d.set_manual_camera(Vector3(x, y, z), Vector3(pitch, yaw, 0.0), fov_v)
	_update_cam_readout_only()

func _sync_cam_debug_ui() -> void:
	if not arena_3d or _cam_sliders.is_empty():
		return
	_syncing_cam_ui = true
	var st = arena_3d.get_camera_state()
	var pos: Vector3 = st["pos"]
	var rot: Vector3 = st["rot"]
	var fov_v: float = float(st["fov"])
	
	(_cam_sliders["x"]["slider"] as HSlider).value = pos.x
	(_cam_sliders["y"]["slider"] as HSlider).value = pos.y
	(_cam_sliders["z"]["slider"] as HSlider).value = pos.z
	(_cam_sliders["pitch"]["slider"] as HSlider).value = rot.x
	(_cam_sliders["yaw"]["slider"] as HSlider).value = rot.y
	(_cam_sliders["fov"]["slider"] as HSlider).value = fov_v
	
	_update_cam_readout_only()
	_syncing_cam_ui = false

func _update_cam_readout_only() -> void:
	if not arena_3d or _cam_sliders.is_empty():
		return
	var st = arena_3d.get_camera_state()
	var pos: Vector3 = st["pos"]
	var rot: Vector3 = st["rot"]
	var fov_v: float = float(st["fov"])
	var is_manual: bool = bool(st["manual"])
	
	for key in _cam_sliders.keys():
		var item = _cam_sliders[key]
		var s: HSlider = item["slider"]
		var lbl: Label = item["val_lbl"]
		lbl.text = item["fmt"] % s.value
	
	if is_instance_valid(_cam_mode_btn):
		_cam_mode_btn.text = "LOCK: ON" if is_manual else "AUTO"
		_cam_mode_btn.add_theme_color_override("font_color", Color(0.3, 1.0, 0.5) if is_manual else Color(0.6, 0.85, 1.0))
	if is_instance_valid(_cam_readout_lbl):
		_cam_readout_lbl.text = "POS(%.1f, %.1f, %.1f)  ROT(%.1f, %.1f, %.1f)  FOV:%.0f" % [pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, fov_v]

func _bind_dbg_grid(path: String, lanes: int, rows: int, desc: String) -> void:
	var btn = debug_panel.get_node_or_null(path) as Button
	if btn:
		btn.pressed.connect(func():
			_punch_btn(btn)
			SoundManager.play_confirm()
			current_battle_config["lanes"] = lanes
			current_battle_config["rows"] = rows
			current_battle_config["player_max_row"] = (rows / 2) - 1
			current_battle_config["enemy_min_row"] = rows / 2
			
			# Re-clamp enemy spawn coordinates to new grid
			if current_battle_config.has("enemies") and current_battle_config["enemies"].size() > 0:
				for e in current_battle_config["enemies"]:
					e[1] = clampi(e[1], rows / 2, rows - 1)
					e[2] = clampi(e[2], 0, lanes - 1)
			
			start_battle(current_battle_config)
			_set_debug_toast("📐 GRID: %s!" % desc.to_upper())
		)

func _bind_dbg_enemy(path: String, v_id: String, desc: String) -> void:
	var btn = debug_panel.get_node_or_null(path) as Button
	if btn:
		btn.pressed.connect(func():
			_punch_btn(btn)
			SoundManager.play_confirm()
			var mid_r = arena_3d.enemy_min_row + 1 if arena_3d else 4
			var mid_c = arena_3d.lanes / 2 if arena_3d else 1
			current_battle_config["name"] = "%s SIMULATION" % desc.to_upper()
			current_battle_config["enemies"] = [[v_id, mid_r, mid_c]]
			
			# Background & traps per virus/boss preset
			var v_low := v_id.to_lower()
			if "lacuna" in v_low:
				current_battle_config["wave"] = 3
				current_battle_config["traps"] = {"0,1": "heal", "1,0": "cracked"}
			elif "overlord" in v_low:
				current_battle_config["wave"] = 4
				current_battle_config["traps"] = {"0,2": "heal", "3,0": "spike"}
			elif "nightjar" in v_low:
				current_battle_config["wave"] = 4
				current_battle_config["traps"] = {"0,0": "heal", "1,2": "spike"}
			elif v_low == "trojan_tut":
				current_battle_config["wave"] = 0
				current_battle_config["traps"] = {}
			else:
				current_battle_config["wave"] = 0
				current_battle_config["traps"] = {"0,2": "heal", "1,0": "spike"}
			
			start_battle(current_battle_config)
			_set_debug_toast("👾 SPAWNED %s!" % desc.to_upper())
		)

func _set_debug_toast(msg: String) -> void:
	if debug_toast:
		debug_toast.text = "● " + msg
		debug_toast.modulate = Color(1.5, 1.2, 0.4)
		var tw = create_tween()
		tw.tween_property(debug_toast, "modulate", Color(0.3, 1.0, 0.6), 0.35)
