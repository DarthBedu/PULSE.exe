extends Control
class_name ChatController

## Cyber-Console Talk & Productivity Controller
@onready var message_container: VBoxContainer = $ScrollContainer/MessageContainer
@onready var scroll_container: ScrollContainer = $ScrollContainer
@onready var input_field: LineEdit = $InputBar/InputField
@onready var send_button: Button = $InputBar/SendButton
@onready var deep_toggle: Button = $ChipsBar/DeepToggle
@onready var list_chip: Button = get_node_or_null("ChipsBar/ListChip")
@onready var brief_chip: Button = get_node_or_null("ChipsBar/BriefChip")
@onready var status_bar: Label = $StatusBar

var force_deep: bool = false
var avatar_ref: AvatarController = null

func _ready() -> void:
	send_button.pressed.connect(_on_send_pressed)
	input_field.text_submitted.connect(func(_t): _on_send_pressed())
	deep_toggle.pressed.connect(_on_deep_toggle)

	if list_chip:
		list_chip.pressed.connect(func():
			SoundManager.play_confirm()
			_handle_todo_list()
		)
	if brief_chip:
		brief_chip.pressed.connect(func():
			SoundManager.play_confirm()
			_handle_brief_me()
		)

	_style_chat_ui()
	PulseBridge.chat_completed.connect(_on_ai_reply)
	PulseBridge.model_detected.connect(_on_model_detected)
	if PulseBridge.llm_online:
		_on_model_detected(PulseBridge.active_model_name, true)
	else:
		_on_model_detected(PulseBridge.active_model_name, false)

	# Initial Greeting
	add_message("iris", "Hello! Connected to Net Core. How can I assist you today?")

func _style_chat_ui() -> void:
	# Style Quick Chips
	var chips = [deep_toggle, list_chip, brief_chip]
	for c in chips:
		if c:
			var csb = StyleBoxFlat.new()
			csb.corner_radius_top_left = 12
			csb.corner_radius_top_right = 12
			csb.corner_radius_bottom_right = 12
			csb.corner_radius_bottom_left = 12
			csb.bg_color = Color(0.06, 0.1, 0.16, 0.9)
			csb.border_width_left = 1
			csb.border_width_top = 1
			csb.border_width_right = 1
			csb.border_width_bottom = 1
			csb.border_color = Color(0.2, 0.65, 0.9, 0.7)
			c.add_theme_stylebox_override("normal", csb)

			var hsb = csb.duplicate()
			hsb.border_color = Color(0.3, 0.9, 1.0)
			hsb.bg_color = Color(0.1, 0.16, 0.25, 0.95)
			c.add_theme_stylebox_override("hover", hsb)
			c.add_theme_stylebox_override("pressed", hsb)

	# Style Input Field
	if input_field:
		var if_sb = StyleBoxFlat.new()
		if_sb.corner_radius_top_left = 6
		if_sb.corner_radius_top_right = 6
		if_sb.corner_radius_bottom_right = 6
		if_sb.corner_radius_bottom_left = 6
		if_sb.bg_color = Color(0.04, 0.06, 0.12, 0.95)
		if_sb.border_width_left = 1
		if_sb.border_width_top = 1
		if_sb.border_width_right = 1
		if_sb.border_width_bottom = 1
		if_sb.border_color = Color(0.18, 0.45, 0.75, 0.8)
		input_field.add_theme_stylebox_override("normal", if_sb)

		var if_focus = if_sb.duplicate()
		if_focus.border_color = Color(0.25, 0.85, 1.0)
		input_field.add_theme_stylebox_override("focus", if_focus)

	# Style Send Button
	if send_button:
		var sb_btn = StyleBoxFlat.new()
		sb_btn.corner_radius_top_left = 6
		sb_btn.corner_radius_top_right = 6
		sb_btn.corner_radius_bottom_right = 6
		sb_btn.corner_radius_bottom_left = 6
		sb_btn.bg_color = Color(0.12, 0.4, 0.7, 0.95)
		sb_btn.border_width_left = 1
		sb_btn.border_width_top = 1
		sb_btn.border_width_right = 1
		sb_btn.border_width_bottom = 1
		sb_btn.border_color = Color(0.3, 0.85, 1.0)
		send_button.add_theme_stylebox_override("normal", sb_btn)

	_update_status("READY")

func _on_model_detected(model_name: String, online: bool) -> void:
	if not status_bar: return
	if online:
		status_bar.text = "● [ QWEN: ONLINE (%s) ]" % model_name
		status_bar.modulate = Color(0.3, 1.3, 0.6)
	else:
		status_bar.text = "● [ NET CORE: OFFLINE SIM // STANDBY ]"
		status_bar.modulate = Color(0.4, 0.8, 1.0)

func _update_status(state: String) -> void:
	if not status_bar: return
	match state:
		"THINKING":
			status_bar.text = "⚡ [ NEURAL CORE: PROCESSING THOUGHT STREAM... ]"
			status_bar.modulate = Color(1.3, 1.2, 0.3)
		"DEEP":
			status_bar.text = "🧠 [ STEP-BY-STEP DEEP REASONING ENGAGED ]"
			status_bar.modulate = Color(1.4, 0.8, 1.4)
		"TASK":
			status_bar.text = "📋 [ VAULT // TO-DO SYNCHRONIZATION ACTIVE ]"
			status_bar.modulate = Color(0.3, 1.2, 0.8)
		_:
			if PulseBridge.llm_online:
				status_bar.text = "● [ QWEN: ONLINE (%s) ]" % PulseBridge.active_model_name
				status_bar.modulate = Color(0.3, 1.3, 0.6)
			else:
				status_bar.text = "● [ NET CORE: OFFLINE SIM // STANDBY ]"
				status_bar.modulate = Color(0.4, 0.8, 1.0)

func set_avatar_reference(avatar: AvatarController) -> void:
	avatar_ref = avatar

func _on_deep_toggle() -> void:
	SoundManager.play_confirm()
	force_deep = !force_deep
	deep_toggle.modulate = Color(1.4, 1.2, 0.4) if force_deep else Color.WHITE
	_update_status("DEEP" if force_deep else "READY")

func _on_send_pressed() -> void:
	var text = input_field.text.strip_edges()
	if text.is_empty():
		return

	input_field.text = ""
	add_message("you", text)

	# Local commands (To-Do List check)
	if text.to_lower().contains("list") or text.to_lower().contains("to-do"):
		_handle_todo_list()
		return
	elif text.to_lower() == "brief" or text.to_lower() == "brief me":
		_handle_brief_me()
		return

	_update_status("THINKING")
	PulseBridge.send_chat_message(text, force_deep)

	# Reset deep toggle if active (one-turn mode)
	if force_deep:
		force_deep = false
		deep_toggle.modulate = Color.WHITE

func _handle_brief_me() -> void:
	status_bar.text = "Compiling Net Brief..."
	PulseBridge.send_chat_message("Provide a concise morning daily briefing. Check my open tasks and system status, then give an encouraging PET operator sign-off.", false)

func _handle_todo_list() -> void:
	status_bar.text = "Fetching Vault to-dos..."
	PulseBridge.fetch_todos(func(todos):
		status_bar.text = "Status: Ready"
		if todos.is_empty():
			add_message("iris", "Your to-do list is empty. All clear!")
		else:
			add_message("iris", "Here are your active tasks (%d open). Tap the checkbox to complete and earn +10 🪙 each:" % todos.size())
			var todo_card_scene = preload("res://scenes/chat/todo_card.tscn")
			for i in range(todos.size()):
				var card = todo_card_scene.instantiate()
				message_container.add_child(card)
				card.setup(i + 1, str(todos[i]))
				card.item_completed.connect(func(item):
					status_bar.text = "Task completed! +10 Tokens awarded."
				)

			await get_tree().process_frame
			scroll_container.scroll_vertical = int(scroll_container.get_v_scroll_bar().max_value)
	)

func _on_ai_reply(reply_text: String) -> void:
	_update_status("READY")

	# Parse emotion tags like [happy], [sad], [smug], [think]
	var cleaned = reply_text
	var regex = RegEx.new()
	regex.compile("^\\[(happy|sad|angry|surprised|shy|smug|think|neutral)\\]\\s*")
	var match_result = regex.search(reply_text)
	if match_result and avatar_ref:
		var emotion = match_result.get_string(1).to_lower()
		avatar_ref.set_emotion(emotion)
		cleaned = regex.sub(reply_text, "").strip_edges()

	add_message("iris", cleaned, true)

func add_message(sender: String, text: String, typewriter: bool = false) -> void:
	var bubble = PanelContainer.new()
	var sb = StyleBoxFlat.new()
	sb.set_corner_radius_all(6)
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 8)

	var label = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	margin.add_child(label)
	bubble.add_child(margin)

	if sender == "you":
		sb.bg_color = Color(0.04, 0.1, 0.18, 0.95)
		sb.border_width_left = 3
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(0.2, 0.85, 1.0)
		bubble.add_theme_stylebox_override("panel", sb)
		label.text = "[color=#33d6ff][b]◆ OPERATOR // LAN:[/b][/color]\n" + text
		message_container.add_child(bubble)
		await get_tree().process_frame
		scroll_container.scroll_vertical = int(scroll_container.get_v_scroll_bar().max_value)
	else:
		sb.bg_color = Color(0.06, 0.08, 0.14, 0.96)
		sb.border_width_left = 3
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(1.0, 0.85, 0.25)
		bubble.add_theme_stylebox_override("panel", sb)
		message_container.add_child(bubble)

		var emotion_tag = (" [color=#ff9f43][i][" + avatar_ref.current_emotion.to_upper() + "][/i][/color]") if (avatar_ref and avatar_ref.current_emotion != "neutral") else ""
		var prefix = "[color=#ffd23f][b]◈ PULSE // IRIS.EXE" + emotion_tag + ":[/b][/color]\n"
		if not typewriter:
			label.text = prefix + text
			await get_tree().process_frame
			scroll_container.scroll_vertical = int(scroll_container.get_v_scroll_bar().max_value)
		else:
			label.text = prefix
			if avatar_ref:
				avatar_ref.is_speaking = true

			var total_len = text.length()
			for i in range(total_len):
				label.text = prefix + text.substr(0, i + 1)
				if i % 3 == 0 and text[i] != " ":
					SoundManager.play_chirp(1.0 + (i % 5) * 0.04)
				await get_tree().create_timer(0.018).timeout
				scroll_container.scroll_vertical = int(scroll_container.get_v_scroll_bar().max_value)

			if avatar_ref:
				avatar_ref.is_speaking = false
				if avatar_ref.portrait_sprite:
					avatar_ref.portrait_sprite.scale = avatar_ref.base_scale

func add_port_in_card(sec_idx: int, wave_idx: int, sec_name: String, virus_name: String, on_port_in_cb: Callable) -> void:
	var card_scene = preload("res://scenes/chat/port_in_chat_card.tscn")
	var card = card_scene.instantiate()
	message_container.add_child(card)
	card.setup(sec_idx, wave_idx, sec_name, virus_name)
	card.port_in_requested.connect(func(s_idx, w_idx, s_name):
		if on_port_in_cb.is_valid():
			on_port_in_cb.call(s_idx, w_idx, s_name)
	)
	await get_tree().process_frame
	scroll_container.scroll_vertical = int(scroll_container.get_v_scroll_bar().max_value)

