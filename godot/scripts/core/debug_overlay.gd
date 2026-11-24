extends CanvasLayer
class_name DebugOverlay

## Mobile On-Screen Debug & Testing Terminal for PULSE
@onready var root_control: Control = $RootControl
@onready var min_pill: Button = $RootControl/MinPill
@onready var main_panel: PanelContainer = $RootControl/MainPanel

@onready var stats_label: Label = $RootControl/MainPanel/Margin/VBox/StatsLabel
@onready var log_display: RichTextLabel = $RootControl/MainPanel/Margin/VBox/LogScroll/LogDisplay
@onready var log_scroll: ScrollContainer = $RootControl/MainPanel/Margin/VBox/LogScroll

@onready var tokens_btn: Button = $RootControl/MainPanel/Margin/VBox/ActionGrid/TokensBtn
@onready var heal_btn: Button = $RootControl/MainPanel/Margin/VBox/ActionGrid/HealBtn
@onready var godmode_btn: Button = $RootControl/MainPanel/Margin/VBox/ActionGrid/GodmodeBtn
@onready var copy_btn: Button = $RootControl/MainPanel/Margin/VBox/ActionGrid/CopyBtn

@onready var w0_btn: Button = $RootControl/MainPanel/Margin/VBox/WaveGrid/W0Btn
@onready var w1_btn: Button = $RootControl/MainPanel/Margin/VBox/WaveGrid/W1Btn
@onready var w2_btn: Button = $RootControl/MainPanel/Margin/VBox/WaveGrid/W2Btn
@onready var w3_btn: Button = $RootControl/MainPanel/Margin/VBox/WaveGrid/W3Btn
@onready var w4_btn: Button = get_node_or_null("RootControl/MainPanel/Margin/VBox/WaveGrid/W4Btn")
@onready var w5_btn: Button = get_node_or_null("RootControl/MainPanel/Margin/VBox/WaveGrid/W5Btn")

@onready var ch1_btn: Button = get_node_or_null("RootControl/MainPanel/Margin/VBox/StoryGrid/Ch1Btn")
@onready var ch2_btn: Button = get_node_or_null("RootControl/MainPanel/Margin/VBox/StoryGrid/Ch2Btn")
@onready var ch3_btn: Button = get_node_or_null("RootControl/MainPanel/Margin/VBox/StoryGrid/Ch3Btn")
@onready var deck_btn: Button = get_node_or_null("RootControl/MainPanel/Margin/VBox/StoryGrid/DeckBtn")
@onready var sector_dbg_btn: Button = get_node_or_null("RootControl/MainPanel/Margin/VBox/StoryGrid/SectorBtn")

@onready var close_btn: Button = $RootControl/MainPanel/Margin/VBox/HeaderHBox/CloseBtn

var is_godmode: bool = false
var _logs: Array[String] = []
const MAX_LOGS: int = 120

var main_controller: MainController = null

func _ready() -> void:
	layer = 100 # Topmost canvas layer
	min_pill.pressed.connect(_expand)
	close_btn.pressed.connect(_collapse)

	tokens_btn.pressed.connect(_on_add_tokens)
	heal_btn.pressed.connect(_on_heal)
	godmode_btn.pressed.connect(_on_toggle_godmode)
	copy_btn.pressed.connect(_on_copy_logs)

	w0_btn.pressed.connect(func(): _warp_to_wave(0))
	w1_btn.pressed.connect(func(): _warp_to_wave(1))
	w2_btn.pressed.connect(func(): _warp_to_wave(2))
	w3_btn.pressed.connect(func(): _warp_to_wave(3))
	if w4_btn: w4_btn.pressed.connect(func(): _warp_to_wave(4))
	if w5_btn: w5_btn.pressed.connect(func(): _warp_to_wave(5))

	if ch1_btn: ch1_btn.pressed.connect(func(): _play_story(1))
	if ch2_btn: ch2_btn.pressed.connect(func(): _play_story(2))
	if ch3_btn: ch3_btn.pressed.connect(func(): _play_story(3))
	if deck_btn: deck_btn.pressed.connect(_open_deck_builder)
	if sector_dbg_btn: sector_dbg_btn.pressed.connect(_open_sector_nav)

	_add_hero_model_button()
	_collapse()
	log_event("Debug Terminal initialized on S24+.")
	log_event("Resolution: %dx%d | Renderer: %s" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y, RenderingServer.get_rendering_device() if RenderingServer.has_method("get_rendering_device") else "GLES3"])

func _process(_delta: float) -> void:
	if main_panel.visible:
		var fps = Engine.get_frames_per_second()
		var mem_mb = OS.get_static_memory_usage() / 1048576.0
		stats_label.text = "⚡ %d FPS | 🧠 %.1f MB | 🪙 %d Tk | ❤️ %d/%d HP" % [fps, mem_mb, Global.tokens, Global.hp, Global.max_hp]

func log_event(text: String) -> void:
	var time_str = Time.get_time_string_from_system()
	var line = "[%s] %s" % [time_str, text]
	_logs.append(line)
	if _logs.size() > MAX_LOGS:
		_logs.pop_front()

	if log_display:
		log_display.text = "\n".join(_logs)
		if log_scroll:
			log_scroll.scroll_vertical = int(log_scroll.get_v_scroll_bar().max_value)

func _expand() -> void:
	min_pill.visible = false
	_sync_hero_button()
	main_panel.visible = true

func _collapse() -> void:
	min_pill.visible = true
	main_panel.visible = false

## Debug button: switch the battle hero between the player's custom look and the fixed IRIS model.
func _add_hero_model_button() -> void:
	var grid := godmode_btn.get_parent()
	var b := Button.new()
	b.name = "HeroModelBtn"
	b.text = "Hero: CUSTOM"
	b.custom_minimum_size = godmode_btn.custom_minimum_size
	b.size_flags_horizontal = godmode_btn.size_flags_horizontal
	grid.add_child(b)
	b.pressed.connect(func():
		if not main_controller:
			main_controller = get_tree().current_scene as MainController
		if not main_controller or not main_controller.battle_hud or not main_controller.battle_hud.arena_3d:
			log_event("Hero switch: arena not found")
			return
		var arena = main_controller.battle_hud.arena_3d
		var to_iris: bool = arena.hero_model_mode == "custom"
		arena.set_hero_model("iris" if to_iris else "custom")
		b.text = "Hero: IRIS" if to_iris else "Hero: CUSTOM"
		log_event("Battle hero model: %s" % ("IRIS" if to_iris else "CUSTOM look"))
	)
	var r := Button.new()
	r.text = "Random look"
	r.custom_minimum_size = godmode_btn.custom_minimum_size
	r.size_flags_horizontal = godmode_btn.size_flags_horizontal
	grid.add_child(r)
	r.pressed.connect(func():
		if not main_controller:
			main_controller = get_tree().current_scene as MainController
		if not main_controller or not main_controller.battle_hud or not main_controller.battle_hud.arena_3d:
			log_event("Random look: arena not found")
			return
		log_event(main_controller.battle_hud.arena_3d.debug_random_look())
		b.text = "Hero: CUSTOM"
	)

## Keep the Hero button text in step with the arena (the battle panel can change it too).
func _sync_hero_button() -> void:
	_refresh_god_button()
	var b := main_panel.find_child("HeroModelBtn", true, false) as Button
	if not b:
		return
	if not main_controller:
		main_controller = get_tree().current_scene as MainController
	if main_controller and main_controller.battle_hud and main_controller.battle_hud.arena_3d:
		b.text = "Hero: CUSTOM" if main_controller.battle_hud.arena_3d.hero_model_mode == "custom" else "Hero: IRIS"

func _on_add_tokens() -> void:
	Global.award_tokens(500, "Debug Cheat")
	log_event("Added +500 Tokens (Total: %d)" % Global.tokens)

func _on_heal() -> void:
	Global.heal_hp(Global.max_hp)
	log_event("HP Restored to full (%d/%d)" % [Global.hp, Global.max_hp])

func _on_toggle_godmode() -> void:
	is_godmode = not Global.god_mode
	Global.god_mode = is_godmode
	_refresh_god_button()
	log_event("Godmode toggled: %s" % ("ENABLED" if is_godmode else "DISABLED"))

func _refresh_god_button() -> void:
	is_godmode = Global.god_mode
	godmode_btn.text = "God: ON" if is_godmode else "God: OFF"
	godmode_btn.modulate = Color(1.4, 1.3, 0.4) if is_godmode else Color.WHITE

func _on_copy_logs() -> void:
	var full_text = "\n".join(_logs)
	DisplayServer.clipboard_set(full_text)
	log_event("📋 Log copied to Android Clipboard!")
	copy_btn.text = "COPIED! ✓"
	get_tree().create_timer(1.5).timeout.connect(func():
		copy_btn.text = "📋 Copy Log"
	)

func _warp_to_wave(wave_idx: int) -> void:
	if not main_controller:
		main_controller = get_tree().current_scene as MainController

	if main_controller:
		var v_id = "trojan"
		var is_boss := false
		match wave_idx:
			1: v_id = "phishing"
			2:
				v_id = "mothball"
				is_boss = true
			3:
				v_id = "lacuna"
				is_boss = true
			4:
				v_id = "nightjar"
				is_boss = true
			5:
				v_id = "undone"
				is_boss = true

		var config = {
			"id": "warp_wave_%d" % wave_idx,
			"area": "core" if wave_idx >= 5 else "task",
			"name": "DEBUG 2.5D WAVE %d" % (wave_idx + 1),
			"enemies": [[v_id, 4, 1]],
			"traps": {},
			"reward": "Cannon",
			"boss": is_boss,
			"is_sandbox": true,
			"tokens": 40 + wave_idx * 10,
			"exp": 80 + wave_idx * 20
		}
		main_controller._launch_battle_direct(config)
		log_event("Warped directly to 2.5D Wave %d (%s)!" % [wave_idx + 1, v_id.to_upper()])
		_collapse()

func _play_story(ch_id: int) -> void:
	_collapse()
	var story = get_tree().root.find_child("StoryDialogueOverlay", true, false)
	if story and story.has_method("play_chapter"):
		story.play_chapter(ch_id)
		log_event("Playing Story Chapter %d" % ch_id)

func _open_deck_builder() -> void:
	_collapse()
	if not main_controller:
		main_controller = get_tree().current_scene as MainController
	if main_controller:
		main_controller.switch_tab(int(Global.Tab.AGENT))
		if main_controller.agent_tab:
			main_controller.agent_tab._switch_page(2)
		log_event("Opened Agent Loadouts Editor")

func _open_sector_nav() -> void:
	_collapse()
	var sector_ui = get_tree().root.find_child("SectorNavOverlay", true, false)
	if sector_ui and sector_ui.has_method("open"):
		sector_ui.open()
		log_event("Opened Sector Navigator")
