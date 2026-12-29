extends Control

const QUICK_CHIP_SCENE: PackedScene = preload("res://scenes/ui/components/desk_quick_chip.tscn")
const CHAT_BUBBLE_SCENE: PackedScene = preload("res://scenes/ui/components/desk_chat_bubble.tscn")
const DeskQuickChipScript = preload("res://scripts/ui/components/desk_quick_chip.gd")
const DeskChatBubbleScript = preload("res://scripts/ui/components/desk_chat_bubble.gd")

const QUICK_CHIPS: Array[Dictionary] = [
	{"label": "+ To-do", "prompt": "Add to-do: ", "auto_send": false},
	{"label": "+ Remind", "prompt": "Remind me to: ", "auto_send": false},
	{"label": "Brief News", "prompt": "Brief News", "auto_send": true},
	{"label": "Note:", "prompt": "Note: ", "auto_send": false},
	{"label": "Status", "prompt": "Status report", "auto_send": true},
	{"label": "Snack", "prompt": "Snack", "auto_send": true}
]

@onready var root_vbox: VBoxContainer = %VBox
@onready var top_section: PanelContainer = %TopSection
@onready var name_label: Label = %NameLabel
@onready var status_label: Label = %StatusLabel
@onready var collapse_btn: Button = %CollapseBtn
@onready var details_row: Control = %DetailsRow
@onready var portrait_frame: PanelContainer = %PortraitFrame
@onready var _portrait: CharacterPortrait = %AgentPortrait

@onready var chat_scroll: ScrollContainer = %ChatScroll
@onready var chat_container: VBoxContainer = %ChatContainer
@onready var chips_container: HBoxContainer = %ChipsRow
@onready var input_edit: LineEdit = %LineEdit
@onready var send_btn: Button = %SendBtn

var is_collapsed: bool = false
var current_emotion: String = "neutral"
var _ai_online: bool = false
var _ai_model: String = "LOCAL"
var _awaiting_bridge_reply: bool = false

func _ready() -> void:
	for c in chat_container.get_children():
		chat_container.remove_child(c)
		c.queue_free()

	send_btn.pressed.connect(_on_send_pressed)
	input_edit.text_submitted.connect(func(_t): _on_send_pressed())
	collapse_btn.pressed.connect(_toggle_collapse)

	PulseBridge.model_detected.connect(_on_bridge_model_detected)
	PulseBridge.chat_completed.connect(_on_bridge_chat_completed)
	Global.character_changed.connect(func(_cid: String):
		_update_header()
		_style_portrait_frame()
		if _portrait:
			_portrait.set_active_agent(current_emotion, false)
	)
	Global.setup_completed.connect(_on_setup_completed)
	_ai_online = PulseBridge.llm_online
	_ai_model = PulseBridge.active_model_name if _ai_online else "LOCAL"

	_setup_quick_chips()
	_update_header()
	_style_portrait_frame()
	if _portrait:
		_portrait.set_active_agent(current_emotion, false)

	if DisplayServer.get_name() != "headless":
		PulseBridge.probe_llm()

	# Initial welcome message if chat is empty and onboarding is already complete
	if Global.setup_done and chat_container.get_child_count() == 0:
		add_agent_message(_get_initial_greeting())

func _process(delta: float) -> void:
	if not visible:
		return
	if root_vbox and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		var win_h := DisplayServer.window_get_size().y
		var vp_h := get_viewport_rect().size.y
		var scale_factor := (vp_h / float(win_h)) if win_h > 0 else 1.0
		var k_raw := float(DisplayServer.virtual_keyboard_get_height())
		var below := maxf(0.0, vp_h - (global_position.y + size.y))
		var target_bottom := -maxf(8.0, (k_raw * scale_factor) - below + 8.0) if k_raw > 0.0 else -8.0
		root_vbox.offset_bottom = lerpf(root_vbox.offset_bottom, target_bottom, delta * 15.0)
		if k_raw > 0.0 and details_row and details_row.visible:
			details_row.visible = false
			if collapse_btn:
				collapse_btn.text = "▼"

func _style_portrait_frame() -> void:
	if portrait_frame == null:
		return
	var info := Global.get_character_info()
	var acc: Color = info.get("accent", Color(0.25, 0.85, 1.0))
	var base := ThemeKit.unwrap(portrait_frame.get_theme_stylebox("panel"))
	var sb: StyleBoxFlat = (base.duplicate() as StyleBoxFlat) if base is StyleBoxFlat else StyleBoxFlat.new()
	sb.border_color = acc
	sb.shadow_color = Color(acc.r, acc.g, acc.b, 0.28)
	portrait_frame.add_theme_stylebox_override("panel", sb)

func refresh_portrait(emotion: String = "") -> void:
	var next_emotion := emotion.strip_edges().to_lower()
	if next_emotion == "normal":
		next_emotion = "neutral"
	if next_emotion != "":
		current_emotion = next_emotion
	_style_portrait_frame()
	if _portrait:
		_portrait.set_active_agent(current_emotion, false)

## Compatibility shim for older callers that still use the pre-refactor method name.
func _refresh_portrait(emotion: String = "") -> void:
	refresh_portrait(emotion)

func _get_initial_greeting() -> String:
	var op := Global.shown_operator_name()
	var cid := Global.get_character_id()
	var tut_cleared := bool(Global.p2.get("tutorial_reward_paid", false))
	if not tut_cleared:
		for td in Global.todos:
			if td is Dictionary and str(td.get("id", "")) == "t2" and bool(td.get("done", false)):
				tut_cleared = true
				break
	var stage := Global.get_ch1_stage()
	if stage == "1.2_scan":
		match cid:
			"irene":
				return "External Net is still jammed, %s. Tap SCAN CORE! in the TENSOR GRID tab so we can find what's blocking it." % op
			"sera":
				return "Our outbound link is blocked, %s. Run SCAN CORE! in the TENSOR GRID tab to locate the anomaly." % op
			"rook":
				return "Net's still locked down, %s. Head to the TENSOR GRID tab and hit SCAN CORE! so we can sweep it." % op
			_:
				return "External Net is blocked, %s. Tap SCAN CORE! in the TENSOR GRID tab to sweep the app core." % op
	if stage == "1.3_loadout":
		match cid:
			"irene":
				return "App Core Worm is toast, %s, but Loadout #1 is throwing an error. Open AGENT > LOADOUTS so we can check it." % op
			"sera":
				return "Local port is clear, %s, but Loadout #1 is corrupted. Head to AGENT > LOADOUTS to inspect it." % op
			"rook":
				return "Worm's cleared, %s. Let's check Loadout #1 in AGENT > LOADOUTS before we push further." % op
			_:
				return "App Core Worm cleared! Open AGENT > LOADOUTS to inspect Loadout #1, %s." % op
	if stage == "1.4_levelup":
		match cid:
			"irene":
				return "Loadout #1 is clean, %s. Let's hit Level %d while IRIS finishes tracing the gateway blockage." % [op, Global.STORY_GATE_LEVEL]
			"sera":
				return "Loadout #1 is restored, %s. Reaching Level %d now will prepare us for whatever is blocking our Net 2.0 link." % [op, Global.STORY_GATE_LEVEL]
			"rook":
				return "Loadout #1 is secure, %s. Let's train up to Level %d while IRIS runs her scan." % [op, Global.STORY_GATE_LEVEL]
			_:
				return "Loadout #1 restored! Let's reach Level %d while IRIS finishes tracing the gateway, %s." % [Global.STORY_GATE_LEVEL, op]
	if stage == "1.3_breach":
		match cid:
			"irene":
				return "Level %d reached, %s! Spend our Upgrade Points in AGENT > STATS, then let's crack that Gatekeeper and reach Net 2.0." % [Global.STORY_GATE_LEVEL, op]
			"sera":
				return "The Gatekeeper virus is isolated on our gateway, %s. Let's clear the trials and reopen our link to Net 2.0." % op
			"rook":
				return "Ready for the gateway, %s. Once the Gatekeeper falls, Net 2.0 is wide open." % op
			_:
				return "The Gatekeeper virus is blocking Net 2.0! Clear the trials to restore our link, %s." % op
	if tut_cleared:
		match cid:
			"irene":
				return "Not bad, Operator %s—that Trojan is toast. Sync is locked at %.0f%%. What's next?" % [op, Global.sync_rate]
			"sera":
				return "Trojan cleared, Operator %s. Memory resonance is steady at %.0f%%. Where shall we move next?" % [op, Global.sync_rate]
			"rook":
				return "Perimeter secure, Operator %s. Trojan cleared, sync at %.0f%%. Give the word." % [op, Global.sync_rate]
			_:
				return "Operator %s! Sector 01-04 Trojan cleared. Memory resonance is holding stable at %.0f%%. What's our next objective?" % [op, Global.sync_rate]
	match cid:
		"irene":
			return "Systems are synced, %s. What are we tackling today?" % op
		"sera":
			return "Good to see you, %s. Everything is calibrated—what's our plan?" % op
		"rook":
			return "Standing by, %s. Systems are green. What's the objective?" % op
		_:
			return "Hello, %s. Systems are synchronized. What would you like to work on?" % op

func show_post_tutorial_greeting() -> void:
	_update_header()
	refresh_portrait()
	if chat_container.get_child_count() <= 1:
		for c in chat_container.get_children():
			chat_container.remove_child(c)
			c.queue_free()
	add_agent_message(_get_initial_greeting())

func _on_setup_completed() -> void:
	_update_header()
	refresh_portrait()
	if chat_container.get_child_count() == 0:
		add_agent_message(_get_initial_greeting())

func _update_header() -> void:
	var agent_txt = Global.shown_agent_name()
	name_label.text = agent_txt
	var shown_model := (_ai_model.left(14) + "…") if _ai_model.length() > 14 else _ai_model
	var bridge_txt := ("AI: " + shown_model) if _ai_online else "LOCAL"
	status_label.text = "SYNC: %.1f%% // %s" % [Global.sync_rate, bridge_txt]
	if Global.setup_done and chat_container.get_child_count() == 0:
		add_agent_message(_get_initial_greeting())

func _on_bridge_model_detected(model_name: String, is_online: bool) -> void:
	_ai_online = is_online
	_ai_model = model_name if is_online else "LOCAL"
	_update_header()

func _strip_emotion_tag(raw: String) -> String:
	var txt := raw.strip_edges()
	var parsed_emo := ""
	if txt.begins_with("["):
		var close_idx := txt.find("]")
		if close_idx > 0 and close_idx < 16:
			var inner := txt.substr(1, close_idx - 1).to_lower()
			if inner in ["happy", "smug", "think", "neutral", "sad", "angry", "surprised", "tsundere", "blush", "hurt", "lacuna"]:
				parsed_emo = inner
				txt = txt.substr(close_idx + 1).strip_edges()
	current_emotion = parsed_emo if parsed_emo != "" else _infer_emotion_from_text(txt)
	return txt

func _infer_emotion_from_text(txt: String) -> String:
	var low := txt.to_lower()
	if "hmph" in low or "not like" in low or "idiot" in low or "don't get the wrong idea" in low:
		return "tsundere"
	if "sorry" in low or "offline" in low or "error" in low or "warning" in low:
		return "sad"
	if "!" in txt and ("great" in low or "nice" in low or "awesome" in low or "ready" in low or "earn" in low):
		return "smug" if Global.get_character_id() in ["irene", "sera"] else "happy"
	if "?" in txt:
		return "think"
	if "!" in txt:
		return "happy"
	return "neutral"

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
	for c in chips_container.get_children():
		chips_container.remove_child(c)
		c.queue_free()
	for c in QUICK_CHIPS:
		var chip: DeskQuickChipScript = QUICK_CHIP_SCENE.instantiate() as DeskQuickChipScript
		chips_container.add_child(chip)
		chip.setup(str(c["label"]), str(c["prompt"]), bool(c.get("auto_send", false)))
		chip.chip_pressed.connect(_on_quick_chip_pressed)

func _on_quick_chip_pressed(prompt: String, auto_send: bool) -> void:
	input_edit.text = prompt
	if auto_send:
		_on_send_pressed()
	else:
		input_edit.grab_focus()
		input_edit.caret_column = prompt.length()

func _on_send_pressed() -> void:
	var text = input_edit.text.strip_edges()
	if text.is_empty():
		return

	input_edit.text = ""
	add_user_message(text)
	Global.record_quest_progress("ai_chat", 1)
	SoundManager.play_confirm()

	# Parse common assistant commands locally
	_handle_assistant_command(text)

func add_user_message(text: String) -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.941, 0.678, 0.302))
	var bg_col: Color = Color(0.212, 0.176, 0.165, 0.96) if str(Global.theme_id) == "warm_dusk" else Color(0.12, 0.22, 0.38, 0.95)
	var name_col: Color = pri if str(Global.theme_id) == "warm_dusk" else Color(0.3, 0.85, 1.0)
	var bubble: DeskChatBubbleScript = _create_bubble(Global.shown_operator_name(), text, bg_col, name_col)
	chat_container.add_child(bubble)
	_scroll_to_bottom()

func add_agent_message(text: String) -> void:
	var clean_txt := _strip_emotion_tag(text)
	var agent_txt = Global.shown_agent_name()
	var th: Dictionary = Global.get_current_theme()
	var acc: Color = th.get("accent", Color(0.239, 0.722, 0.690))
	var bg_col: Color = Color(0.149, 0.157, 0.227, 0.96) if str(Global.theme_id) == "warm_dusk" else Color(0.08, 0.14, 0.24, 0.95)
	var name_col: Color = acc if str(Global.theme_id) == "warm_dusk" else Color(1.0, 0.85, 0.25)
	var bubble: DeskChatBubbleScript = _create_bubble(agent_txt, clean_txt, bg_col, name_col)
	chat_container.add_child(bubble)
	_scroll_to_bottom()

	if Global.chirp_enabled:
		SoundManager.play_agent_chirp()

	# Start multi-frame emotion lip-sync scaled to message length
	var talk_dur := clampf(float(clean_txt.length()) * 0.028, 0.9, 2.4)
	if _portrait:
		_portrait.talk(current_emotion, talk_dur)

func _create_bubble(sender: String, text: String, bg_color: Color, name_color: Color) -> DeskChatBubbleScript:
	var bubble: DeskChatBubbleScript = CHAT_BUBBLE_SCENE.instantiate() as DeskChatBubbleScript
	bubble.setup(sender, text, bg_color, name_color)
	return bubble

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
		elif lower in ["status", "status report", "/status"]:
			var hp_note := "Port-In ready" if Global.can_afford_port_in() else "LOW — feed SNACK!"
			var sync_note := "+15% Combat Charge" if Global.sync_rate >= 80.0 else ("-15% Low Sync" if Global.sync_rate < 50.0 else "Normal")
			var obj := "Investigate the restored Net" if int(Global.p2.get("story_chapter", 1)) >= 2 else "Clear the PULSE app breach"
			var st := Global.get_ch1_stage()
			if st == "1.2_scan": obj = "Run SCAN CORE! in Tensor Grid"
			elif st == "1.4_levelup": obj = "Reach Level %d (AGENT > STATS)" % Global.STORY_GATE_LEVEL
			elif st == "1.3_breach": obj = "Defeat the Gatekeeper virus"
			add_agent_message("Current status:\n• Level: %d (EXP: %d)\n• PET HP: %d/%d (%s)\n• Synapse Charge: %.0f%% (%s)\n• Tokens: %d Tk\n• Objective: %s" % [
				Global.level, Global.exp_points, Global.pet_hp, Global.max_hp, hp_note, Global.sync_rate, sync_note, Global.tokens, obj
			])
		elif lower in ["snack", "heal", "/snack"]:
			if Global.pet_hp >= Global.max_hp:
				add_agent_message("I'm already at full PET HP (%d/%d), %s!" % [Global.pet_hp, Global.max_hp, Global.shown_operator_name()])
			else:
				var heal_amt := maxi(20, int(round(float(Global.max_hp) * 0.25)))
				if Global.tokens < Global.SNACK_TOKEN_COST and not Global.can_afford_port_in():
					var healed := Global.restore_pet_hp(heal_amt)
					Global.record_quest_progress("snack", 1)
					add_agent_message("[happy] Emergency rest complete! PET HP +%d (%d/%d)." % [healed, Global.pet_hp, Global.max_hp])
				elif Global.tokens < Global.SNACK_TOKEN_COST:
					add_agent_message("[sad] Need %d Tokens for a snack, %s. Clear a Desk task or fight first." % [Global.SNACK_TOKEN_COST, Global.shown_operator_name()])
				else:
					Global.award_tokens(-Global.SNACK_TOKEN_COST, "PET Snack")
					var healed := Global.restore_pet_hp(heal_amt)
					Global.record_quest_progress("snack", 1)
					add_agent_message("[happy] Snack absorbed! PET HP +%d (%d/%d) for %d Tk." % [healed, Global.pet_hp, Global.max_hp, Global.SNACK_TOKEN_COST])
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
