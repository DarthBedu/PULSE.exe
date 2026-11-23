extends Control

signal battle_finished(victory: bool, rewards: Dictionary)
signal open_order_drawer_requested

@onready var subviewport: SubViewport = $ViewportContainer/SubViewport
@onready var arena_3d: TensorArena25D = $ViewportContainer/SubViewport/Arena25D

# Top Status Bar
@onready var enemy_name_label: Label = $TopBar/EnemyHpContainer/EnemyName
@onready var enemy_hp_bar: ProgressBar = $TopBar/EnemyHpContainer/EnemyHpBar

# Status Strip
@onready var player_hp_bar: ProgressBar = $StatusStrip/HBox/PlayerHpContainer/HpBar
@onready var player_hp_text: Label = $StatusStrip/HBox/PlayerHpContainer/HpText
@onready var threat_badge: Panel = $StatusStrip/HBox/ThreatBadge
@onready var threat_label: Label = $StatusStrip/HBox/ThreatBadge/ThreatLabel
@onready var threat_bar: ProgressBar = $StatusStrip/HBox/ThreatBadge/ThreatBar
@onready var compute_dial_bar: ProgressBar = $StatusStrip/HBox/ComputeContainer/ComputeDialBar
@onready var compute_dial_lbl: Label = $StatusStrip/HBox/ComputeContainer/ComputeDialBar/DialLabel

# Hand Bar (5 slots) & Compute Header
@onready var hand_container: HBoxContainer = $HandBar/SlotsRow
@onready var compute_header: HBoxContainer = get_node_or_null("HandBar/ComputeHeader")
@onready var compute_header_bar: ProgressBar = get_node_or_null("HandBar/ComputeHeader/ComputeBar")
@onready var compute_header_status: Label = get_node_or_null("HandBar/ComputeHeader/ComputeStatus")

# D-Pad Controls
@onready var btn_up: Button = $Controls/HBox/DPad/BtnUp
@onready var btn_down: Button = $Controls/HBox/DPad/BtnDown
@onready var btn_left: Button = $Controls/HBox/DPad/BtnLeft
@onready var btn_right: Button = $Controls/HBox/DPad/BtnRight

# Actions
@onready var btn_order: Button = $Controls/HBox/CenterActions/OrderBtn
@onready var btn_shoot: Button = $Controls/HBox/RightActions/ShootBtn
@onready var btn_guard: Button = $Controls/HBox/RightActions/GuardBtn

# Active combat hand (5 prompt IDs)
var current_hand: Array = []
var threat_countdown: float = 0.0
var threat_max_dur: float = 1.0
var touch_start: Vector2 = Vector2.ZERO
var touch_active: bool = false

func _ready() -> void:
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
	if btn_order:
		btn_order.pressed.connect(func():
			_punch_btn(btn_order)
			if arena_3d and arena_3d.compute_pct >= 50.0 and current_hand.size() > 0:
				_on_slot_cast(0)
			else:
				open_order_drawer_requested.emit()
		)
	
	# Viewport Touch & Swipe Gesture bindings
	var vp_cont = get_node_or_null("ViewportContainer")
	if vp_cont:
		vp_cont.gui_input.connect(_on_viewport_gui_input)
	
	# Arena events
	if arena_3d:
		arena_3d.player_hit.connect(_on_player_hit)
		arena_3d.enemy_hit.connect(_on_enemy_hit)
		arena_3d.enemy_defeated.connect(_on_enemy_defeated)
		arena_3d.threat_telegraphed.connect(_on_threat_telegraphed)
		arena_3d.parry_success.connect(_on_parry_success)
		arena_3d.prompt_hit_triggered.connect(_on_prompt_hit_triggered)
		arena_3d.battle_won.connect(_on_battle_won)
		arena_3d.battle_lost.connect(_on_battle_lost)
	
	if threat_badge:
		threat_badge.visible = false
	
	# Auto-start battle if opened directly or running standalone
	if current_hand.is_empty():
		start_battle({
			"name": "Trojan Simulation",
			"enemies": [["trojan_tut", 4, 1]],
			"tokens": 25,
			"exp": 50,
			"reward": "Token Stream"
		})

func _punch_btn(btn: Button) -> void:
	if not btn: return
	var tw = create_tween()
	btn.scale = Vector2(0.92, 0.92)
	tw.tween_property(btn, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_viewport_gui_input(event: InputEvent) -> void:
	if not visible or not arena_3d or not arena_3d.is_battle_active:
		return
	
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.pressed:
			touch_start = event.position
			touch_active = true
		else:
			if touch_active:
				var drag = event.position - touch_start
				if drag.length() > 28.0:
					# Responsive Swipe gesture (3rd Person: Swipe Up = Forward, Swipe Down = Back)
					if abs(drag.x) > abs(drag.y):
						if drag.x > 0: arena_3d.step_hero(0, 1)
						else: arena_3d.step_hero(0, -1)
					else:
						if drag.y < 0: arena_3d.step_hero(1, 0) # Swipe UP moves forward towards enemy
						else: arena_3d.step_hero(-1, 0) # Swipe DOWN moves back towards camera
				else:
					# Direct tap on player grid area via 3D camera raycast (resolution independent)
					if arena_3d:
						var grid_coord = arena_3d.screen_to_grid(event.position)
						if grid_coord.x >= 0 and grid_coord.x <= TensorArena25D.PLAYER_MAX_ROW and grid_coord.y >= 0 and grid_coord.y < TensorArena25D.LANES:
							arena_3d.move_hero_to(grid_coord.x, grid_coord.y)
				touch_active = false

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not arena_3d or not arena_3d.is_battle_active:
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
	
	# Prompt Cast: 1, 2, 3, 4, 5
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_1: _on_slot_cast(0); get_viewport().set_input_as_handled()
		elif event.keycode == KEY_2: _on_slot_cast(1); get_viewport().set_input_as_handled()
		elif event.keycode == KEY_3: _on_slot_cast(2); get_viewport().set_input_as_handled()
		elif event.keycode == KEY_4: _on_slot_cast(3); get_viewport().set_input_as_handled()
		elif event.keycode == KEY_5: _on_slot_cast(4); get_viewport().set_input_as_handled()
	
	# Order Drawer / Pause: Tab, O, Enter
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_TAB or event.keycode == KEY_O or event.keycode == KEY_ENTER):
		open_order_drawer_requested.emit()
		get_viewport().set_input_as_handled()

func start_battle(config: Dictionary) -> void:
	visible = true
	# Initialize hand from active loadout
	var lo_prompts = Global.get_active_loadout_prompts()
	current_hand = lo_prompts.duplicate()
	if current_hand.size() < 5:
		var starters = ["Tensor Beam", "Token Stream", "Multi-Head", "Zero-Shot", "Guardrail"]
		for p in starters:
			if current_hand.size() >= 5: break
			if not current_hand.has(p):
				current_hand.append(p)
		while current_hand.size() < 5:
			current_hand.append("Tensor Beam")
	if current_hand.size() > 5:
		current_hand = current_hand.slice(0, 5)
	
	_refresh_hand_ui()
	_update_player_hp()
	
	# Setup enemy HP
	var enemies = config.get("enemies", [["trojan_tut", 4, 1]])
	if enemies.size() > 0:
		var v_id = enemies[0][0]
		var v_data = VirusDatabase.get_virus(v_id)
		enemy_name_label.text = v_data.get("name", "Virus").to_upper()
		enemy_hp_bar.max_value = v_data.get("hp", 40)
		enemy_hp_bar.value = v_data.get("hp", 40)
	
	arena_3d.setup_battle(config)

func _process(delta: float) -> void:
	if not visible or not arena_3d or not arena_3d.is_battle_active:
		return
	
	# Update compute gauge & header
	var cp = arena_3d.compute_pct
	if compute_dial_bar:
		compute_dial_bar.value = cp
	if compute_dial_lbl:
		compute_dial_lbl.text = "%d%%" % int(cp)
	if compute_header_bar:
		compute_header_bar.value = cp
	
	var is_ready = (cp >= 50.0)
	if is_ready:
		var pulse = sin(Time.get_ticks_msec() * 0.008) * 0.15 + 0.85
		if compute_header_bar:
			compute_header_bar.modulate = Color(0.2 * pulse, 1.0 * pulse, 0.4 * pulse)
		if compute_dial_bar:
			compute_dial_bar.modulate = Color(0.2, 1.0, 0.4)
		if compute_header_status:
			compute_header_status.text = "%d%% [TAP CHIP TO CAST!]" % int(cp)
			compute_header_status.modulate = Color(0.3 * pulse, 1.2 * pulse, 0.5 * pulse)
		_set_hand_clickable(true)
		if btn_order:
			btn_order.text = "⚡ CAST\nPROMPT"
			btn_order.modulate = Color(1.0, 0.9, 0.3)
	else:
		if compute_header_bar:
			compute_header_bar.modulate = Color(0.3, 0.75, 1.0)
		if compute_dial_bar:
			compute_dial_bar.modulate = Color(0.7, 0.7, 0.8)
		if compute_header_status:
			compute_header_status.text = "%d%% [CHARGING...]" % int(cp)
			compute_header_status.modulate = Color(0.65, 0.8, 1.0)
		_set_hand_clickable(false)
		if btn_order:
			btn_order.text = "ORDER\n(PAUSE)"
			btn_order.modulate = Color.WHITE
	
	# Update threat countdown bar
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
			if btn_guard: btn_guard.modulate = Color.WHITE
	
	# Buster charge visual on Shoot button
	if arena_3d.is_charging_buster:
		var charge_pct = clampf(arena_3d.buster_charge_timer / arena_3d.BUSTER_CHARGE_MAX, 0.0, 1.0)
		if charge_pct >= 1.0:
			var p = sin(Time.get_ticks_msec() * 0.02) * 0.2 + 1.2
			if btn_shoot: btn_shoot.modulate = Color(p * 1.5, p * 1.3, 0.3)
		else:
			if btn_shoot: btn_shoot.modulate = Color(0.5 + charge_pct * 0.8, 1.0, 1.0)
	elif btn_shoot and not (threat_countdown > 0.0):
		btn_shoot.modulate = Color.WHITE

func _set_hand_clickable(can_click: bool) -> void:
	if not hand_container:
		return
	for i in range(hand_container.get_child_count()):
		var slot = hand_container.get_child(i)
		if slot is Button and i < current_hand.size():
			slot.disabled = not can_click
			var pid = current_hand[i]
			var pinfo = PromptData.get_prompt(pid)
			var p_name = pinfo.get("name", pid)
			var p_tag = pinfo.get("tag", "Strike")
			var p_color = PromptData.TAG_COLORS.get(p_tag, Color(0.2, 0.85, 1.0))
			var dmg = pinfo.get("dmg", pinfo.get("damage", 0))
			var dmg_str = "%d DMG" % dmg if dmg > 0 else (pinfo.get("effect", "UTIL"))
			var status_str = "[⚡]" if can_click else "[50%]"
			
			var card_lbl = slot.get_node_or_null("VBox/CardLabel") as Label
			if card_lbl:
				card_lbl.text = "%s\n%s %s" % [p_name.to_upper(), dmg_str, status_str]
				card_lbl.add_theme_color_override("font_color", p_color if can_click else Color(0.5, 0.55, 0.65))
			var card_tr = slot.get_node_or_null("VBox/CardArt") as TextureRect
			if card_tr:
				card_tr.modulate = Color(1.1, 1.1, 1.1) if can_click else Color(0.5, 0.55, 0.65, 0.7)
			
			slot.modulate = Color(1.1, 1.1, 1.1) if can_click else Color(0.65, 0.65, 0.75, 0.8)

func _refresh_hand_ui() -> void:
	if not hand_container:
		return
	for child in hand_container.get_children():
		child.queue_free()
	
	var can_click = (arena_3d and arena_3d.compute_pct >= 50.0)
	
	for i in range(current_hand.size()):
		var idx = i
		var pid = current_hand[idx]
		var pinfo = PromptData.get_prompt(pid)
		var p_name = pinfo.get("name", pid)
		var p_tag = pinfo.get("tag", "Strike")
		var p_color = PromptData.TAG_COLORS.get(p_tag, Color(0.2, 0.85, 1.0))
		var dmg = pinfo.get("dmg", pinfo.get("damage", 0))
		var dmg_str = "%d DMG" % dmg if dmg > 0 else (pinfo.get("effect", "UTIL"))
		var status_str = "[⚡]" if can_click else "[50%]"
		
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(74, 52)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		
		# Cyberpunk holographic card style
		var sb = StyleBoxFlat.new()
		sb.bg_color = Color(0.03, 0.07, 0.15, 0.95)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = p_color
		sb.set_corner_radius_all(6)
		sb.shadow_color = Color(p_color.r, p_color.g, p_color.b, 0.35)
		sb.shadow_size = 4
		btn.add_theme_stylebox_override("normal", sb)
		
		var sb_hover = sb.duplicate()
		sb_hover.bg_color = Color(0.08, 0.16, 0.28, 0.98)
		sb_hover.border_color = Color.WHITE
		sb_hover.shadow_size = 6
		btn.add_theme_stylebox_override("hover", sb_hover)
		
		var sb_pressed = sb.duplicate()
		sb_pressed.bg_color = Color(0.14, 0.28, 0.48, 0.98)
		btn.add_theme_stylebox_override("pressed", sb_pressed)
		
		var sb_disabled = sb.duplicate()
		sb_disabled.bg_color = Color(0.02, 0.04, 0.08, 0.8)
		sb_disabled.border_color = Color(0.2, 0.25, 0.35, 0.6)
		sb_disabled.shadow_size = 0
		btn.add_theme_stylebox_override("disabled", sb_disabled)
		
		btn.disabled = not can_click
		btn.modulate = Color(1.1, 1.1, 1.1) if can_click else Color(0.65, 0.65, 0.75, 0.8)
		
		# Internal Card Layout: Card Art TextureRect on top + Neon Label below
		var vbox = VBoxContainer.new()
		vbox.name = "VBox"
		vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_theme_constant_override("separation", 1)
		
		var card_art = TextureRect.new()
		card_art.name = "CardArt"
		card_art.custom_minimum_size = Vector2(28, 24)
		card_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chip_tex = BnAtlas.get_chip_texture(pid)
		if chip_tex:
			card_art.texture = chip_tex
		card_art.modulate = Color(1.1, 1.1, 1.1) if can_click else Color(0.5, 0.55, 0.65, 0.7)
		vbox.add_child(card_art)
		
		var card_lbl = Label.new()
		card_lbl.name = "CardLabel"
		card_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		card_lbl.add_theme_font_size_override("font_size", 8)
		card_lbl.add_theme_color_override("font_color", p_color if can_click else Color(0.5, 0.55, 0.65))
		card_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_lbl.text = "%s\n%s %s" % [p_name.to_upper(), dmg_str, status_str]
		vbox.add_child(card_lbl)
		
		btn.add_child(vbox)
		
		btn.pressed.connect(func():
			_punch_btn(btn)
			_on_slot_cast(idx)
		)
		hand_container.add_child(btn)

func _on_slot_cast(idx: int) -> void:
	if idx < 0 or idx >= current_hand.size():
		return
	var pid = current_hand[idx]
	if arena_3d.cast_prompt(pid):
		SoundManager.play_advance()
		# Draw next prompt from deck / recycle
		current_hand.remove_at(idx)
		var pool = Global.get_active_loadout_prompts()
		if pool.is_empty():
			pool = ["Tensor Beam", "Token Stream", "Multi-Head", "Zero-Shot", "Guardrail"]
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

func _on_enemy_hit(_idx: int, _dmg: int, rem_hp: int) -> void:
	if enemy_hp_bar:
		enemy_hp_bar.value = rem_hp

func _on_enemy_defeated(_idx: int, _name: String) -> void:
	# Find next alive enemy to track on HUD
	var next_target = null
	for e in arena_3d.enemies:
		if e["alive"]:
			next_target = e
			break
	if next_target != null:
		if enemy_name_label:
			enemy_name_label.text = next_target["name"].to_upper()
		if enemy_hp_bar:
			enemy_hp_bar.max_value = next_target["max_hp"]
			enemy_hp_bar.value = next_target["hp"]
	else:
		if enemy_hp_bar: enemy_hp_bar.value = 0
		if enemy_name_label: enemy_name_label.text = "DEFEATED"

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

func _on_battle_won(rewards: Dictionary) -> void:
	battle_finished.emit(true, rewards)

func _on_battle_lost() -> void:
	battle_finished.emit(false, {})

# --- BATTLE PROMPT ATTACK SPLIT-SCREEN CINEMATIC ---
var split_screen_root: Control = null

func _on_prompt_hit_triggered(enemy_name: String, _enemy_hp: int, damage: int, chip_name: String) -> void:
	_show_prompt_hit_split_screen(enemy_name, damage, chip_name)

func _show_prompt_hit_split_screen(enemy_name: String, damage: int, chip_name: String) -> void:
	if is_instance_valid(split_screen_root):
		split_screen_root.queue_free()
	
	split_screen_root = Control.new()
	split_screen_root.name = "SplitScreenHit"
	split_screen_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	split_screen_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(split_screen_root)
	
	var vp_size = get_viewport_rect().size
	var mid_y = vp_size.y * 0.40
	
	# 1. Left/Upper Panel: Operator Attack Cut-In (Cyan Cyber Theme)
	var left_panel = Panel.new()
	left_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	left_panel.size = Vector2(vp_size.x, mid_y)
	
	var left_style = StyleBoxFlat.new()
	left_style.bg_color = Color(0.02, 0.09, 0.22, 0.94)
	left_style.border_width_bottom = 3
	left_style.border_color = Color(0.2, 0.9, 1.0, 1.0)
	left_style.shadow_color = Color(0.0, 0.6, 1.0, 0.4)
	left_style.shadow_size = 12
	left_panel.add_theme_stylebox_override("panel", left_style)
	
	var left_vbox = VBoxContainer.new()
	left_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	left_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	left_vbox.add_theme_constant_override("separation", 2)
	
	var chip_tex = BnAtlas.get_chip_texture(chip_name)
	if chip_tex:
		var c_tr = TextureRect.new()
		c_tr.texture = chip_tex
		c_tr.custom_minimum_size = Vector2(40, 36)
		c_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		c_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		left_vbox.add_child(c_tr)
	
	var l_sub = Label.new()
	l_sub.text = "⚡ OPERATOR ENGAGE"
	l_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_sub.add_theme_color_override("font_color", Color(0.3, 0.95, 1.0))
	l_sub.add_theme_font_size_override("font_size", 12)
	left_vbox.add_child(l_sub)
	
	var l_chip = Label.new()
	l_chip.text = "[ %s ]" % (chip_name.to_upper() if chip_name != "" else "BATTLE PROMPT")
	l_chip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l_chip.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	l_chip.add_theme_font_size_override("font_size", 18)
	left_vbox.add_child(l_chip)
	
	left_panel.add_child(left_vbox)
	split_screen_root.add_child(left_panel)
	
	# 2. Right/Lower Panel: Enemy Target Impact (Crimson Cyber Theme)
	var right_panel = Panel.new()
	right_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_panel.position = Vector2(0, mid_y + 4)
	right_panel.size = Vector2(vp_size.x, vp_size.y * 0.30)
	
	var right_style = StyleBoxFlat.new()
	right_style.bg_color = Color(0.24, 0.03, 0.07, 0.94)
	right_style.border_width_top = 3
	right_style.border_color = Color(1.0, 0.25, 0.35, 1.0)
	right_style.shadow_color = Color(1.0, 0.1, 0.3, 0.45)
	right_style.shadow_size = 12
	right_panel.add_theme_stylebox_override("panel", right_style)
	
	var right_vbox = VBoxContainer.new()
	right_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	right_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	right_vbox.add_theme_constant_override("separation", 2)
	
	var v_tex = BnAtlas.get_texture("v_overlord")
	if v_tex:
		var v_tr = TextureRect.new()
		v_tr.texture = v_tex
		v_tr.custom_minimum_size = Vector2(48, 36)
		v_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		v_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		v_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		right_vbox.add_child(v_tr)
	
	var r_sub = Label.new()
	r_sub.text = "💥 TARGET IMPACT: %s" % (enemy_name.to_upper() if enemy_name != "" else "VIRUS")
	r_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_sub.add_theme_color_override("font_color", Color(1.0, 0.45, 0.55))
	r_sub.add_theme_font_size_override("font_size", 12)
	right_vbox.add_child(r_sub)
	
	var r_dmg = Label.new()
	r_dmg.text = "-%d HP DIRECT HIT!" % damage
	r_dmg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_dmg.add_theme_color_override("font_color", Color(1.0, 0.9, 0.15))
	r_dmg.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	r_dmg.add_theme_font_size_override("font_size", 20)
	right_vbox.add_child(r_dmg)
	
	right_panel.add_child(right_vbox)
	split_screen_root.add_child(right_panel)
	
	# 3. High-Energy Slide-In Cut Animation
	left_panel.position.x = -vp_size.x
	right_panel.position.x = vp_size.x
	
	var tw = create_tween().set_parallel(true)
	tw.tween_property(left_panel, "position:x", 0.0, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(right_panel, "position:x", 0.0, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	# Flash Screen on impact
	var flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.color = Color(1.0, 1.0, 1.0, 0.6)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	split_screen_root.add_child(flash_rect)
	
	var tw_flash = create_tween()
	tw_flash.tween_property(flash_rect, "color:a", 0.0, 0.12)
	tw_flash.tween_callback(func(): flash_rect.queue_free())
	
	# Hold for dramatic hit-stop, then slide out
	get_tree().create_timer(0.42).timeout.connect(func():
		if is_instance_valid(split_screen_root):
			var tw_out = create_tween().set_parallel(true)
			tw_out.tween_property(left_panel, "position:x", -vp_size.x, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw_out.tween_property(right_panel, "position:x", vp_size.x, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw_out.chain().tween_callback(func():
				if is_instance_valid(split_screen_root):
					split_screen_root.queue_free()
			)
	)
