extends Control

@onready var root_vbox: VBoxContainer = $VBox
@onready var top_section: PanelContainer = $VBox/TopSection
@onready var name_label: Label = $VBox/TopSection/Margin/HeaderVBox/TitleBar/NameLabel
@onready var status_label: Label = $VBox/TopSection/Margin/HeaderVBox/TitleBar/StatusLabel
@onready var collapse_btn: Button = $VBox/TopSection/Margin/HeaderVBox/TitleBar/CollapseBtn
@onready var details_row: HBoxContainer = $VBox/TopSection/Margin/HeaderVBox/DetailsRow
@onready var portrait_rect: TextureRect = $VBox/TopSection/Margin/HeaderVBox/DetailsRow/PortraitRect

@onready var chat_scroll: ScrollContainer = $VBox/ChatScroll
@onready var chat_container: VBoxContainer = $VBox/ChatScroll/ChatContainer
@onready var chips_container: HBoxContainer = $VBox/ChipsScroll/ChipsRow
@onready var input_edit: LineEdit = $VBox/InputRow/LineEdit
@onready var send_btn: Button = $VBox/InputRow/SendBtn

var is_collapsed: bool = false
var blink_timer: float = 0.0
var talk_anim_timer: float = 0.0
var is_talking: bool = false
var current_mouth_frame: String = "normal"
var _ai_online: bool = false
var _ai_model: String = "LOCAL"
var _awaiting_bridge_reply: bool = false

func _ready() -> void:
	send_btn.pressed.connect(_on_send_pressed)
	input_edit.text_submitted.connect(func(_t): _on_send_pressed())
	collapse_btn.pressed.connect(_toggle_collapse)
	
	PulseBridge.model_detected.connect(_on_bridge_model_detected)
	PulseBridge.chat_completed.connect(_on_bridge_chat_completed)
	_ai_online = PulseBridge.llm_online
	_ai_model = PulseBridge.active_model_name if _ai_online else "LOCAL"
	
	_setup_quick_chips()
	_update_header()
	_refresh_portrait("normal")
	
	if DisplayServer.get_name() != "headless":
		PulseBridge.probe_llm()
	
	# Initial welcome message if chat is empty
	if chat_container.get_child_count() == 0:
		add_agent_message("Hello, %s. Systems are synchronized. What would you like to work on?" % Global.shown_operator_name())

func _process(delta: float) -> void:
	if not visible:
		return
	if root_vbox and DisplayServer.get_name() != "headless":
		var win_h := DisplayServer.window_get_size().y
		var vp_h := get_viewport_rect().size.y
		var scale_factor := (vp_h / float(win_h)) if win_h > 0 else 1.0
		var k_raw := float(DisplayServer.virtual_keyboard_get_height())
		var target_bottom := -maxf(8.0, (k_raw * scale_factor) + 8.0) if k_raw > 0.0 else -8.0
		root_vbox.offset_bottom = lerpf(root_vbox.offset_bottom, target_bottom, delta * 15.0)
	# Eye blinking logic
	blink_timer += delta
	if blink_timer > 3.8:
		blink_timer = 0.0
		_trigger_blink()
	
	# Mouth animation logic
	if is_talking:
		talk_anim_timer += delta
		if talk_anim_timer > 0.18:
			talk_anim_timer = 0.0
			current_mouth_frame = "talk" if current_mouth_frame == "normal" else "normal"
			_refresh_portrait(current_mouth_frame)

func _trigger_blink() -> void:
	if is_talking:
		return
	_refresh_portrait("blink")
	get_tree().create_timer(0.15).timeout.connect(func():
		if is_instance_valid(self):
			_refresh_portrait("normal")
	)

func _refresh_portrait(pose: String) -> void:
	var tex = AgentLookCompositor.compose_bust_portrait(Global.hero_look, pose)
	if tex:
		portrait_rect.texture = tex

func _update_header() -> void:
	var agent_txt = Global.shown_agent_name()
	name_label.text = agent_txt
	var bridge_txt := ("AI: " + _ai_model) if _ai_online else "LOCAL"
	status_label.text = "SYNC: %.1f%% // %s" % [Global.sync_rate, bridge_txt]

func _on_bridge_model_detected(model_name: String, is_online: bool) -> void:
	_ai_online = is_online
	_ai_model = model_name if is_online else "LOCAL"
	_update_header()

func _strip_emotion_tag(raw: String) -> String:
	var txt := raw.strip_edges()
	if txt.begins_with("["):
		var close_idx := txt.find("]")
		if close_idx > 0 and close_idx < 16:
			var inner := txt.substr(1, close_idx - 1).to_lower()
			if inner in ["happy", "smug", "think", "neutral", "sad", "angry", "surprised", "lacuna"]:
				txt = txt.substr(close_idx + 1).strip_edges()
	return txt

func _on_bridge_chat_completed(full_text: String) -> void:
	if not _awaiting_bridge_reply:
		return
	_awaiting_bridge_reply = false
	var clean_text := _strip_emotion_tag(full_text)
	if clean_text == "":
		clean_text = "Systems nominal, %s." % Global.shown_operator_name()
	add_agent_message(clean_text)

func _toggle_collapse() -> void:
	is_collapsed = not is_collapsed
	details_row.visible = not is_collapsed
	collapse_btn.text = "▼" if is_collapsed else "▲"

func _setup_quick_chips() -> void:
	var chips = [
		{"label": "+ To-do", "prompt": "Add to-do: "},
		{"label": "+ Remind", "prompt": "Remind me to: "},
		{"label": "Brief News", "prompt": "Brief News"},
		{"label": "Note:", "prompt": "Note: "},
		{"label": "Status", "prompt": "Status report"}
	]
	for c in chips:
		var btn = Button.new()
		btn.text = c["label"]
		btn.custom_minimum_size = Vector2(72, 56)   # 56 units is about 48 dp (was 38 tall)
		btn.add_theme_font_size_override("font_size", 13)
		var p = c["prompt"]
		btn.pressed.connect(func():
			input_edit.text = p
			input_edit.grab_focus()
			input_edit.caret_column = p.length()
		)
		chips_container.add_child(btn)
	# The row's scroll box must be tall enough for the bigger chips (it was 44).
	var chips_scroll := chips_container.get_parent() as Control
	if chips_scroll:
		chips_scroll.custom_minimum_size.y = maxf(chips_scroll.custom_minimum_size.y, 62.0)

func _on_send_pressed() -> void:
	var text = input_edit.text.strip_edges()
	if text.is_empty():
		return
	
	input_edit.text = ""
	add_user_message(text)
	SoundManager.play_confirm()
	
	# Parse common assistant commands locally
	_handle_assistant_command(text)

func add_user_message(text: String) -> void:
	var bubble = _create_bubble(Global.shown_operator_name(), text, Color(0.12, 0.22, 0.38, 0.95), Color(0.3, 0.85, 1.0))
	chat_container.add_child(bubble)
	_scroll_to_bottom()

func add_agent_message(text: String) -> void:
	var agent_txt = Global.shown_agent_name()
	var bubble = _create_bubble(agent_txt, text, Color(0.08, 0.14, 0.24, 0.95), Color(1.0, 0.85, 0.25))
	chat_container.add_child(bubble)
	_scroll_to_bottom()
	
	if Global.chirp_enabled:
		SoundManager.play_agent_chirp()
	
	# Start lip-sync
	is_talking = true
	get_tree().create_timer(1.2).timeout.connect(func():
		if not is_instance_valid(self):
			return
		is_talking = false
		_refresh_portrait("normal")
	)

func _create_bubble(sender: String, text: String, bg_color: Color, name_color: Color) -> PanelContainer:
	var panel = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = bg_color
	style.set_corner_radius_all(6)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	
	var name_lbl = Label.new()
	name_lbl.text = sender
	name_lbl.add_theme_font_size_override("font_size", 10)
	name_lbl.modulate = name_color
	vbox.add_child(name_lbl)
	
	var text_lbl = Label.new()
	text_lbl.text = text
	text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(text_lbl)
	
	panel.add_child(vbox)
	return panel

func _handle_assistant_command(msg: String) -> void:
	var lower = msg.to_lower()
	get_tree().create_timer(0.15).timeout.connect(func():
		if not is_instance_valid(self) or not is_inside_tree():
			return
		if lower.begins_with("add to-do:") or lower.begins_with("todo:"):
			var task = msg.substr(msg.find(":") + 1).strip_edges()
			if task != "":
				Global.add_todo(task, 2)
				add_agent_message("Noted! Added to your to-do list: '%s'. Tick it off on the PET tab to earn Tokens!" % task)
			else:
				add_agent_message("What task should I add, %s?" % Global.shown_operator_name())
		elif lower.begins_with("remind me to:") or lower.begins_with("remind:"):
			var rem = msg.substr(msg.find(":") + 1).strip_edges()
			if rem != "":
				Global.add_reminder(rem, "18:00")
				add_agent_message("Reminder set for '%s'. (+5 Tokens)" % rem)
			else:
				add_agent_message("What should I remind you about, %s?" % Global.shown_operator_name())
		elif lower.begins_with("note:"):
			var note = msg.substr(5).strip_edges()
			if note != "":
				Global.add_note(note)
				add_agent_message("Memory fact recorded into your Case File: '%s'" % note)
			else:
				add_agent_message("What note should I save, %s?" % Global.shown_operator_name())
		elif _is_news_request(lower):
			# The news Trojan fight can be won (and pays) once per day. Before it is beaten
			# the alert can come back; after that, "news" just says news is offline today.
			if str(Global.p2.get("news_trojan_beaten_day", "")) == Global.today_key():
				add_agent_message("News is still offline in this version. You already cleared today's Trojan. Check again tomorrow!")
			else:
				add_agent_message("Wait, I can't reach the internet. We have signal, but something is blocking my connection...\n[ALERT] A Trojan is sitting in the Task Sector!")
				Global.virus_alert.emit("trojan", 1)
		elif lower.contains("status"):
			add_agent_message("Current status:\n• Level: %d (EXP: %d)\n• Tokens: %d Tk\n• Sync Rate: %.1f%%\n• Fuel: %d%%" % [
				Global.level, Global.exp_points, Global.tokens, Global.sync_rate, int(Global.get_fuel())
			])
		else:
			_awaiting_bridge_reply = true
			PulseBridge.send_chat_message(msg)
	)

## "news" as a whole word only (so "newspaper" or "renews" do not start a Trojan fight).
func _is_news_request(lower: String) -> bool:
	if lower.contains("brief news"):
		return true
	var re := RegEx.new()
	re.compile("\\bnews\\b")
	return re.search(lower) != null

func _scroll_to_bottom() -> void:
	await get_tree().process_frame
	chat_scroll.scroll_vertical = int(chat_scroll.get_v_scroll_bar().max_value)
