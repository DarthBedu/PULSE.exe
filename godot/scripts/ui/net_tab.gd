extends Control
class_name NetTab

signal fullscreen_requested(enabled: bool)
signal battle_requested(config: Dictionary)

const NORMAL_TILE_TEX: Texture2D = preload("res://assets/sprites/tiles/tile_001_normal.png")
const NET20_FLOOR_TEX: Texture2D = preload("res://assets/sprites/net/tiles/tile_plaza_ivory.png")
const MINIMAP_SCRIPT: Script = preload("res://scripts/ui/components/net_minimap.gd")
const ARCADE_MODAL_SCRIPT: Script = preload("res://scripts/ui/components/pixelpop_arcade_modal.gd")
const NEWSBOARD_MODAL_SCRIPT: Script = preload("res://scripts/ui/components/net_newsboard_modal.gd")
const WORLD_OVERLAY_SCRIPT: Script = preload("res://scripts/ui/components/net_world_overlay_2d.gd")
const CRYSTAL_MODAL_SCRIPT: Script = preload("res://scripts/ui/components/net_crystal_shrine_modal.gd")
const CAFE_MODAL_SCRIPT: Script = preload("res://scripts/ui/components/net_cafe_modal.gd")

@onready var map_view: Control = %MapView
@onready var lines_layer: Control = %LinesLayer
@onready var nodes_layer: Control = %NodesLayer

@onready var room_view: Control = %RoomView
@onready var room_viewport: SubViewport = %RoomViewPort
@onready var world_3d: Node3D = %World3D
@onready var camera_3d: Camera3D = %Camera3D
@onready var dir_light: DirectionalLight3D = %DirectionalLight3D
@onready var world_env: WorldEnvironment = %WorldEnvironment
@onready var floor_mesh: MeshInstance3D = %FloorMesh
@onready var agent_sprite: NetPlayerController = %AgentSprite3D
@onready var zone_root: Node3D = %ZoneRoot

@onready var room_hud: Control = %RoomHUD
@onready var back_to_map_btn: Button = %BackToMapBtn
@onready var zone_title_lbl: Label = %ZoneTitleLbl
@onready var floor_badge_lbl: Label = %FloorBadgeLbl
@onready var zoom_pill: Control = get_node_or_null("%ZoomPill") as Control
@onready var zoom_out_btn: Button = get_node_or_null("%ZoomOutBtn") as Button
@onready var zoom_reset_btn: Button = get_node_or_null("%ZoomResetBtn") as Button
@onready var zoom_in_btn: Button = get_node_or_null("%ZoomInBtn") as Button
@onready var quest_log_btn: Button = %QuestLogBtn
@onready var tour_banner: PanelContainer = %TourBanner
@onready var tour_banner_lbl: Label = %TourBannerLbl
@onready var floor_fade_rect: ColorRect = %FloorFadeRect
@onready var quest_overlay: Control = %QuestOverlay
@onready var close_quest_btn: Button = %CloseQuestBtn
@onready var quest_log_panel: QuestLogPanel = %QuestLogPanel
@onready var dash_btn: Button = %DashBtn
@onready var interact_btn: Button = %InteractBtn
@onready var stick_ring: Panel = %StickRing
@onready var stick_knob: Panel = %StickKnob

@onready var shop_overlay: Control = %ShopOverlay
@onready var shop_header_tokens: Label = %ShopHeaderTokens
@onready var close_shop_btn: Button = %CloseShopBtn
@onready var shop_tab: Control = %ShopTab

var _active_zone: NetZoneBase = null
var _active_node_id: String = ""
var _last_visited_node_id: String = "net_2_0_home"
var _visit_cleared_enemies: Dictionary = {} # node_id -> Array[String] cleared during current map visit
var _zone_atmo_applied: bool = false
var _tour_banner_override: String = ""
var _banner_toggle_lbl: Label = null
var _banner_can_toggle: bool = false
var _minimap: Control = null
var _arcade_modal: Control = null
var _newsboard_modal: Control = null
var _crystal_modal: Control = null
var _mod_forge_modal: NetModForgeModal = null
var _cafe_modal: Control = null
var _buff_pills_box: VBoxContainer = null
var _world_overlay: Control = null
var _quick_floors_bar: HBoxContainer = null
var _qf_stack: VBoxContainer = null
var _qf_row2: HBoxContainer = null
var _qf_2f_btn: Button = null
var _qf_b1_btn: Button = null
var _qf_dmz_btn: Button = null
var _qf_undernet_btn: Button = null
var _scan_btn: Button = null
var _district_banner: PanelContainer = null
var _district_title_lbl: Label = null
var _district_sub_lbl: Label = null
var _district_tween: Tween = null
var _last_district_key: String = ""
var _district_cd_ms: int = 0
var _map_telemetry_lbl: Label = null
var _first_strike_streak: int = 0
var _dragging: bool = false
var _drag_origin: Vector2 = Vector2.ZERO
var _drag_start_pos: Vector2 = Vector2.ZERO
var _drag_moved: bool = false
var _kb_active: bool = false
var _touch_points: Dictionary = {}
var _pinch_prev_dist: float = 0.0
var _was_pinching: bool = false
var _safe_top: float = 0.0
var _safe_right: float = 0.0
var _safe_bottom: float = 0.0
const DRAG_MAX_RADIUS: float = 52.0
const TAP_MAX_DIST: float = 14.0

func _ready() -> void:
	if agent_sprite and camera_3d:
		agent_sprite.camera_node = camera_3d
		agent_sprite.nearest_interactable_changed.connect(_on_nearest_interactable_changed)
		if agent_sprite.has_signal("floor_level_changed"):
			agent_sprite.floor_level_changed.connect(func(fl: String):
				if floor_badge_lbl:
					floor_badge_lbl.text = fl
				_show_district_banner(fl)
			)
		if agent_sprite.has_signal("pulse_scan_triggered"):
			agent_sprite.pulse_scan_triggered.connect(_on_pulse_scan_triggered)
		if agent_sprite.has_signal("scan_state_changed"):
			agent_sprite.scan_state_changed.connect(func(ready: bool):
				if _scan_btn:
					_scan_btn.modulate = Color(0.55, 0.98, 0.98, 1.0) if ready else Color(0.50, 0.60, 0.68, 0.55)
			)
	if back_to_map_btn:
		back_to_map_btn.pressed.connect(exit_to_map)
	if zoom_out_btn:
		zoom_out_btn.pressed.connect(_on_zoom_out_pressed)
	if zoom_in_btn:
		zoom_in_btn.pressed.connect(_on_zoom_in_pressed)
	if zoom_reset_btn:
		zoom_reset_btn.pressed.connect(_on_zoom_pressed)
	if agent_sprite and agent_sprite.has_signal("camera_zoom_changed"):
		agent_sprite.camera_zoom_changed.connect(func(_s: float): _refresh_zoom_btn())
	_refresh_zoom_btn()
	if shop_header_tokens:
		shop_header_tokens.text = "%d Tk" % Global.tokens
		Global.stats_changed.connect(func(_hp, _max_hp, tokens, _exp):
			if shop_header_tokens:
				shop_header_tokens.text = "%d Tk" % tokens
		)
	if dash_btn:
		dash_btn.set_meta("ui_floor_skip_size", true)
		dash_btn.set_meta("tk_skip", true)
		dash_btn.pressed.connect(_on_dash_pressed)
		dash_btn.modulate = Color(1.0, 0.94, 0.55, 1.0)
	if agent_sprite and agent_sprite.has_signal("dash_state_changed"):
		agent_sprite.dash_state_changed.connect(func(ready: bool):
			if dash_btn:
				dash_btn.modulate = Color(1.0, 0.94, 0.55, 1.0) if ready else Color(0.55, 0.65, 0.78, 0.55)
		)
	if interact_btn:
		interact_btn.pressed.connect(_on_interact_pressed)
	if close_shop_btn:
		close_shop_btn.pressed.connect(close_kairo_shop)
	if quest_log_btn:
		quest_log_btn.pressed.connect(open_quest_log)
	if close_quest_btn:
		close_quest_btn.pressed.connect(close_quest_log)
	if not QuestManager.quest_changed.is_connected(_refresh_tracked_banner):
		QuestManager.quest_changed.connect(_refresh_tracked_banner)
	if not QuestManager.tracked_quest_changed.is_connected(_refresh_tracked_banner):
		QuestManager.tracked_quest_changed.connect(_refresh_tracked_banner)
	if not QuestManager.quest_changed.is_connected(_on_quest_wayfinder_dirty):
		QuestManager.quest_changed.connect(_on_quest_wayfinder_dirty)
	if not QuestManager.tracked_quest_changed.is_connected(_on_quest_wayfinder_dirty):
		QuestManager.tracked_quest_changed.connect(_on_quest_wayfinder_dirty)
	if room_hud:
		room_hud.gui_input.connect(_on_room_hud_gui_input)
	if not DialogueManager.dialogue_started.is_connected(_on_dialogue_started):
		DialogueManager.dialogue_started.connect(_on_dialogue_started)
	if not DialogueManager.dialogue_finished.is_connected(_on_story_state_dirty):
		DialogueManager.dialogue_finished.connect(_on_story_state_dirty)
	if not StoryManager.subchapter_cleared.is_connected(_on_subchapter_cleared_refresh):
		StoryManager.subchapter_cleared.connect(_on_subchapter_cleared_refresh)

	visibility_changed.connect(_on_visibility_changed)
	if map_view:
		map_view.resized.connect(func(): call_deferred("_draw_node_links"))
	_wire_map_nodes()
	_build_quick_floors_bar()
	_setup_minimap_and_arcade()
	_setup_dual_banner_ui()
	_show_map_view()
	_on_visibility_changed()

func _build_quick_floors_bar() -> void:
	if map_view == null or _quick_floors_bar != null:
		return
	_qf_stack = VBoxContainer.new()
	_qf_stack.name = "QuickTravelStack"
	_qf_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	_qf_stack.add_theme_constant_override("separation", 4)
	_qf_stack.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_qf_stack.anchor_left = 0.06
	_qf_stack.anchor_right = 0.94
	_qf_stack.anchor_top = 0.805
	_qf_stack.anchor_bottom = 0.805
	_qf_stack.offset_top = 0.0
	_qf_stack.offset_bottom = 72.0
	map_view.add_child(_qf_stack)

	_quick_floors_bar = HBoxContainer.new()
	_quick_floors_bar.name = "QuickFloorsBar"
	_quick_floors_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_quick_floors_bar.add_theme_constant_override("separation", 6)
	_qf_stack.add_child(_quick_floors_bar)

	_qf_row2 = HBoxContainer.new()
	_qf_row2.name = "QuickSubzonesBar"
	_qf_row2.alignment = BoxContainer.ALIGNMENT_CENTER
	_qf_row2.add_theme_constant_override("separation", 6)
	_qf_row2.visible = false
	_qf_stack.add_child(_qf_row2)

	var make_pill := func(label_txt: String, cb: Callable) -> Button:
		var b := Button.new()
		b.text = label_txt
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(92.0, 32.0)
		b.add_theme_font_override("font", preload("res://assets/fonts/JetBrainsMono-Bold.ttf"))
		b.add_theme_font_size_override("font_size", 11)
		b.add_theme_color_override("font_color", Color(0.90, 0.86, 0.78))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.10, 0.10, 0.145, 0.92)
		sb.border_color = Color(0.55, 0.50, 0.60, 0.72)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(5)
		sb.content_margin_left = 8.0
		sb.content_margin_right = 8.0
		sb.content_margin_top = 4.0
		sb.content_margin_bottom = 4.0
		var hsb := sb.duplicate() as StyleBoxFlat
		hsb.bg_color = Color(0.16, 0.15, 0.22, 0.98)
		hsb.border_color = NetPalette.GOLD_MID
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", hsb)
		b.add_theme_stylebox_override("pressed", hsb)
		b.pressed.connect(cb)
		return b

	var btn_1f: Button = make_pill.call("1F PLAZA", func():
		SoundManager.play_confirm()
		enter_node("net_2_0_home")
	)
	_qf_2f_btn = make_pill.call("2F CAFE", func():
		SoundManager.play_confirm()
		enter_node("net_2_0_home", Vector3(16.2, 1.60, 0.5))
	)
	_qf_b1_btn = make_pill.call("B1 UNDERCROFT", func():
		SoundManager.play_confirm()
		enter_node("net_b1_undercroft", Vector3(0.0, 0.45, 6.2))
	)
	_quick_floors_bar.add_child(btn_1f)
	_quick_floors_bar.add_child(_qf_2f_btn)
	_quick_floors_bar.add_child(_qf_b1_btn)

	_qf_dmz_btn = make_pill.call("◆ DMZ", func():
		SoundManager.play_confirm()
		enter_node("net_dmz", Vector3(0.0, 0.0, 5.2))
	)
	_qf_undernet_btn = make_pill.call("◇ UNDERNET", func():
		SoundManager.play_confirm()
		enter_node("net_undernet_alley", Vector3(0.0, 0.0, 5.4))
	)
	_qf_dmz_btn.visible = false
	_qf_undernet_btn.visible = false
	_qf_row2.add_child(_qf_dmz_btn)
	_qf_row2.add_child(_qf_undernet_btn)

	_map_telemetry_lbl = Label.new()
	_map_telemetry_lbl.name = "MapTelemetryLbl"
	_map_telemetry_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_map_telemetry_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_map_telemetry_lbl.anchor_left = 0.04
	_map_telemetry_lbl.anchor_right = 0.96
	_map_telemetry_lbl.anchor_top = 0.905
	_map_telemetry_lbl.anchor_bottom = 0.905
	_map_telemetry_lbl.offset_top = 0.0
	_map_telemetry_lbl.offset_bottom = 30.0
	_map_telemetry_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map_telemetry_lbl.add_theme_font_override("font", preload("res://assets/fonts/JetBrainsMono-Bold.ttf"))
	_map_telemetry_lbl.add_theme_font_size_override("font_size", 10)
	_map_telemetry_lbl.add_theme_color_override("font_color", Color(0.82, 0.86, 0.92, 0.88))
	map_view.add_child(_map_telemetry_lbl)

func _setup_minimap_and_arcade() -> void:
	if room_hud and _world_overlay == null:
		_world_overlay = WORLD_OVERLAY_SCRIPT.new() as Control
		_world_overlay.name = "NetWorldOverlay2D"
		room_hud.add_child(_world_overlay)
		room_hud.move_child(_world_overlay, 0)
		if _world_overlay.has_method("setup"):
			_world_overlay.call("setup", zone_root, camera_3d, room_viewport, agent_sprite)
	if room_hud and _minimap == null:
		_minimap = MINIMAP_SCRIPT.new() as Control
		_minimap.name = "NetMinimap"
		_minimap.position = Vector2(12.0, 74.0)
		room_hud.add_child(_minimap)
		if _minimap.has_method("setup"):
			_minimap.call("setup", zone_root, agent_sprite)
	if _arcade_modal == null:
		_arcade_modal = ARCADE_MODAL_SCRIPT.new() as Control
		_arcade_modal.name = "PixelPopArcadeModal"
		add_child(_arcade_modal)
		if _arcade_modal.has_signal("closed"):
			_arcade_modal.connect("closed", refresh_hub_buff_hud)
	if _newsboard_modal == null:
		_newsboard_modal = NEWSBOARD_MODAL_SCRIPT.new() as Control
		_newsboard_modal.name = "NetNewsboardModal"
		add_child(_newsboard_modal)
	if _crystal_modal == null:
		_crystal_modal = CRYSTAL_MODAL_SCRIPT.new() as Control
		_crystal_modal.name = "NetCrystalShrineModal"
		add_child(_crystal_modal)
		if _crystal_modal.has_signal("blessing_tuned"):
			_crystal_modal.connect("blessing_tuned", func(_bid: String):
				refresh_hub_buff_hud()
				if _active_zone and _active_zone.has_method("spawn_collect_burst"):
					var fnode := _active_zone.get_node_or_null("core_fountain") as Node3D
					if fnode:
						_active_zone.spawn_collect_burst(fnode.position, NetPalette.TEAL_LIGHT, "✦ CRYSTAL SYNCED!")
			)
		if _crystal_modal.has_signal("closed"):
			_crystal_modal.connect("closed", refresh_hub_buff_hud)
	if _cafe_modal == null:
		_cafe_modal = CAFE_MODAL_SCRIPT.new() as Control
		_cafe_modal.name = "NetCafeModal"
		add_child(_cafe_modal)
		if _cafe_modal.has_signal("drink_ordered"):
			_cafe_modal.connect("drink_ordered", func(popup_txt: String):
				refresh_hub_buff_hud()
				if _active_zone and _active_zone.has_method("spawn_collect_burst"):
					var cnode := _active_zone.get_node_or_null("data_cafe") as Node3D
					if cnode:
						_active_zone.spawn_collect_burst(cnode.position, NetPalette.CORAL_LIGHT, popup_txt)
			)
		if _cafe_modal.has_signal("closed"):
			_cafe_modal.connect("closed", refresh_hub_buff_hud)
	if room_hud and _buff_pills_box == null:
		_buff_pills_box = VBoxContainer.new()
		_buff_pills_box.name = "HubBuffPillsBox"
		_buff_pills_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_buff_pills_box.add_theme_constant_override("separation", 4)
		_buff_pills_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_buff_pills_box.anchor_left = 1.0
		_buff_pills_box.anchor_right = 1.0
		_buff_pills_box.offset_left = -168.0
		_buff_pills_box.offset_right = -12.0
		_buff_pills_box.offset_top = 106.0
		_buff_pills_box.offset_bottom = 170.0
		room_hud.add_child(_buff_pills_box)
	if room_hud and _scan_btn == null:
		_scan_btn = Button.new()
		_scan_btn.name = "ScanBtn"
		_scan_btn.text = "SCAN"
		_scan_btn.focus_mode = Control.FOCUS_NONE
		_scan_btn.set_meta("ui_floor_skip_size", true)
		_scan_btn.set_meta("tk_skip", true)
		_scan_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_scan_btn.anchor_left = 1.0
		_scan_btn.anchor_right = 1.0
		_scan_btn.anchor_top = 1.0
		_scan_btn.anchor_bottom = 1.0
		_scan_btn.offset_left = -104.0
		_scan_btn.offset_right = -16.0
		_scan_btn.offset_top = -176.0
		_scan_btn.offset_bottom = -132.0
		_scan_btn.add_theme_font_override("font", preload("res://assets/fonts/JetBrainsMono-Bold.ttf"))
		_scan_btn.add_theme_font_size_override("font_size", 13)
		var ssb := StyleBoxFlat.new()
		ssb.bg_color = Color(0.082, 0.086, 0.125, 0.88)
		ssb.border_color = NetPalette.TEAL_LIGHT
		ssb.set_border_width_all(1)
		ssb.set_corner_radius_all(5)
		_scan_btn.add_theme_stylebox_override("normal", ssb)
		_scan_btn.add_theme_stylebox_override("hover", ssb)
		_scan_btn.add_theme_stylebox_override("pressed", ssb)
		_scan_btn.modulate = Color(0.55, 0.98, 0.98, 1.0)
		_scan_btn.pressed.connect(_on_scan_pressed)
		room_hud.add_child(_scan_btn)
		_sync_action_buttons_safe_area()
	if room_hud and _district_banner == null:
		_district_banner = PanelContainer.new()
		_district_banner.name = "DistrictBanner"
		_district_banner.set_meta("tk_skip", true)
		_district_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_district_banner.modulate.a = 0.0
		_district_banner.set_anchors_preset(Control.PRESET_TOP_WIDE)
		_district_banner.anchor_left = 0.0
		_district_banner.anchor_right = 1.0
		_district_banner.offset_left = 128.0
		_district_banner.offset_right = -76.0
		_district_banner.offset_top = 100.0
		_district_banner.offset_bottom = 142.0
		var db_sb := StyleBoxFlat.new()
		db_sb.bg_color = Color(0.08, 0.085, 0.125, 0.90)
		db_sb.border_color = NetPalette.TEAL_LIGHT
		db_sb.set_border_width_all(1)
		db_sb.border_width_left = 4
		db_sb.set_corner_radius_all(6)
		db_sb.content_margin_left = 10.0
		db_sb.content_margin_right = 10.0
		db_sb.content_margin_top = 4.0
		db_sb.content_margin_bottom = 4.0
		_district_banner.add_theme_stylebox_override("panel", db_sb)
		var db_vb := VBoxContainer.new()
		db_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		db_vb.add_theme_constant_override("separation", 1)
		_district_banner.add_child(db_vb)
		_district_title_lbl = Label.new()
		_district_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_district_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_district_title_lbl.add_theme_font_override("font", preload("res://assets/fonts/JetBrainsMono-Bold.ttf"))
		_district_title_lbl.add_theme_font_size_override("font_size", 12)
		db_vb.add_child(_district_title_lbl)
		_district_sub_lbl = Label.new()
		_district_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_district_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_district_sub_lbl.add_theme_font_override("font", preload("res://assets/fonts/Barlow-Medium.ttf"))
		_district_sub_lbl.add_theme_font_size_override("font_size", 11)
		_district_sub_lbl.add_theme_color_override("font_color", Color(0.82, 0.84, 0.90))
		db_vb.add_child(_district_sub_lbl)
		room_hud.add_child(_district_banner)

func _is_any_modal_open() -> bool:
	return (_arcade_modal != null and _arcade_modal.visible) or (_newsboard_modal != null and _newsboard_modal.visible) or (_crystal_modal != null and _crystal_modal.visible) or (_cafe_modal != null and _cafe_modal.visible) or (_mod_forge_modal != null and _mod_forge_modal.visible)

func has_open_modal() -> bool:
	return _is_any_modal_open() or (shop_overlay != null and shop_overlay.visible) or (quest_overlay != null and quest_overlay.visible)

func open_mod_forge() -> void:
	_stop_drag()
	EventManager.overlay_opened.emit(&"net_modal")
	if _mod_forge_modal == null and room_view:
		_mod_forge_modal = NetModForgeModal.new()
		_mod_forge_modal.mods_updated.connect(_refresh_story_signposting)
		_mod_forge_modal.closed.connect(_refresh_story_signposting)
		room_view.add_child(_mod_forge_modal)
	if _mod_forge_modal:
		_mod_forge_modal.open_modal()

func open_crystal_shrine() -> void:
	_stop_drag()
	EventManager.overlay_opened.emit(&"net_modal")
	if _crystal_modal and _crystal_modal.has_method("open_modal"):
		_crystal_modal.call("open_modal")

func open_data_cafe() -> void:
	_stop_drag()
	EventManager.overlay_opened.emit(&"net_modal")
	if _cafe_modal and _cafe_modal.has_method("open_modal"):
		_cafe_modal.call("open_modal")

func refresh_hub_buff_hud() -> void:
	if _buff_pills_box:
		for ch in _buff_pills_box.get_children():
			ch.queue_free()
		var pills: Array[Dictionary] = NetHubBuffService.get_active_buff_pills()
		_buff_pills_box.visible = not pills.is_empty()
		for p in pills:
			var pill := PanelContainer.new()
			pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var col: Color = p.get("color", NetPalette.TEAL_LIGHT) as Color
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.08, 0.088, 0.13, 0.88)
			sb.border_color = Color(col.r, col.g, col.b, 0.82)
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(5)
			sb.content_margin_left = 7.0
			sb.content_margin_right = 7.0
			sb.content_margin_top = 3.0
			sb.content_margin_bottom = 3.0
			pill.add_theme_stylebox_override("panel", sb)
			var lbl := Label.new()
			lbl.text = str(p.get("label", ""))
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl.add_theme_font_override("font", preload("res://assets/fonts/JetBrainsMono-Bold.ttf"))
			lbl.add_theme_font_size_override("font_size", 11)
			lbl.add_theme_color_override("font_color", col)
			pill.add_child(lbl)
			_buff_pills_box.add_child(pill)
	if _active_zone and is_instance_valid(_active_zone) and _active_zone.has_method("refresh_hub_signs"):
		_active_zone.call("refresh_hub_signs")

func open_pixelpop_arcade() -> void:
	_stop_drag()
	EventManager.overlay_opened.emit(&"net_modal")
	if _arcade_modal and _arcade_modal.has_method("open_modal"):
		_arcade_modal.call("open_modal")

func open_newsboard() -> void:
	_stop_drag()
	EventManager.overlay_opened.emit(&"net_modal")
	if _newsboard_modal and _newsboard_modal.has_method("open_modal"):
		_newsboard_modal.call("open_modal")

func _wire_map_nodes() -> void:
	if nodes_layer == null:
		return
	for ch in nodes_layer.get_children():
		if ch is NetNodeBtn:
			var btn := ch as NetNodeBtn
			if not btn.pressed.is_connected(_on_node_btn_pressed):
				btn.pressed.connect(func(): _on_node_btn_pressed(btn))
	call_deferred("_draw_node_links")

func _draw_node_links() -> void:
	if lines_layer == null or nodes_layer == null:
		return
	var links: Array[Dictionary] = []
	for ch in nodes_layer.get_children():
		if not (ch is NetNodeBtn):
			continue
		var btn := ch as NetNodeBtn
		var from_center: Vector2 = btn.position + btn.size * 0.5
		for target_path in btn.connected_to:
			var target := btn.get_node_or_null(target_path) as Control
			if target == null:
				continue
			var active := btn.is_unlocked() and (target is NetNodeBtn and (target as NetNodeBtn).is_unlocked())
			var is_old := (target is NetNodeBtn and (target as NetNodeBtn).is_old_net) or btn.is_old_net
			var col: Color
			if not active:
				col = NetPalette.COBALT_MID
			elif is_old:
				col = Color(0.85, 0.44, 0.64)
			else:
				col = NetPalette.GOLD_MID
			links.append({
				"from": from_center,
				"to": target.position + target.size * 0.5,
				"color": col,
				"active": active
			})
	if lines_layer.has_method("set_links"):
		lines_layer.set_links(links)

func refresh_net_tab() -> void:
	var has_unclaimed_md := _has_unclaimed_mystery_data()
	var net_open: bool = Global.is_net_shop_online()
	var quest_zones: Dictionary = {}
	for qid in QuestDB.get_all_ids():
		var qst: String = QuestManager.get_state(qid)
		if qst == "active" or qst == "ready":
			var qdef: Dictionary = QuestDB.get_quest(qid)
			for obj in qdef.get("objectives", []):
				var oz: String = str((obj as Dictionary).get("zone", ""))
				if oz != "":
					quest_zones[oz] = true
	if _qf_2f_btn:
		_qf_2f_btn.visible = net_open
	if _qf_b1_btn:
		_qf_b1_btn.visible = net_open
	var step: Dictionary = NetStoryWayfinder.get_active_step()
	var step_map_node: String = str(step.get("map_node", ""))
	var step_zone: String = str(step.get("zone", ""))
	var dmz_unlocked: bool = bool(Global.p2.get("ch2_2_sentinel_briefed", false)) or int(StoryManager.get_subchapter_progress(2).get("cleared", 0)) >= 2 or StoryManager.get_chapter() >= 3
	var undernet_unlocked: bool = ModService.has_pass("undernet_pass")
	if _qf_dmz_btn:
		_qf_dmz_btn.visible = dmz_unlocked
		_style_quick_pill_highlight(_qf_dmz_btn, step_zone == "net_dmz")
	if _qf_undernet_btn:
		_qf_undernet_btn.visible = undernet_unlocked
		_style_quick_pill_highlight(_qf_undernet_btn, step_zone == "net_undernet_alley")
	if _qf_row2:
		_qf_row2.visible = dmz_unlocked or undernet_unlocked
	if nodes_layer:
		for ch in nodes_layer.get_children():
			if ch is NetNodeBtn:
				var btn := ch as NetNodeBtn
				btn.refresh_node_visual()
				if not step.is_empty() and btn.is_unlocked() and btn.node_id == step_map_node:
					btn.set_activity_badge("★ MAIN 2.%d" % int(step["sub"]), Color(1.0, 0.88, 0.34))
				elif btn.is_unlocked() and quest_zones.has(btn.node_id):
					btn.set_activity_badge("★ QUEST", NetPalette.GOLD_LIGHT)
				elif btn.node_id == "net_2_0_home" and NetExplorationService.is_daily_glitch_available():
					btn.set_activity_badge("⚡ GLITCH", NetPalette.CRIMSON)
				elif btn.node_id == "net_2_0_home" and has_unclaimed_md:
					btn.set_activity_badge("+DATA", Color(0.38, 0.90, 0.62))
				else:
					btn.set_activity_badge("")
				if btn.has_method("set_current_location"):
					btn.set_current_location(btn.node_id == _last_visited_node_id)
	if _map_telemetry_lbl:
		_map_telemetry_lbl.text = NetExplorationService.get_map_telemetry_summary()
	_draw_node_links()

func _style_quick_pill_highlight(btn: Button, active: bool) -> void:
	if btn == null:
		return
	var sb := btn.get_theme_stylebox("normal") as StyleBoxFlat
	if sb:
		sb.border_color = Color(1.0, 0.88, 0.34, 0.95) if active else Color(0.55, 0.50, 0.60, 0.72)
		sb.bg_color = Color(0.18, 0.15, 0.10, 0.95) if active else Color(0.10, 0.10, 0.145, 0.92)
	btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42) if active else Color(0.90, 0.86, 0.78))

func get_node_button(node_id: String) -> NetNodeBtn:
	if nodes_layer == null:
		return null
	for ch in nodes_layer.get_children():
		if ch is NetNodeBtn and (ch as NetNodeBtn).node_id == node_id:
			return ch as NetNodeBtn
	return null

func get_home_node_button() -> Control:
	return get_node_button("net_2_0_home") as Control

func mark_visit_enemy_cleared(node_id: String, battle_id: String) -> void:
	if node_id == "" or battle_id == "":
		return
	var arr: Array = _visit_cleared_enemies.get(node_id, [])
	if not arr.has(battle_id):
		arr.append(battle_id)
	_visit_cleared_enemies[node_id] = arr

func is_visit_enemy_cleared(node_id: String, battle_id: String) -> bool:
	var arr = _visit_cleared_enemies.get(node_id, [])
	return (arr is Array) and (arr as Array).has(battle_id)

func clear_visit_enemies(node_id: String = "") -> void:
	if node_id == "":
		_visit_cleared_enemies.clear()
	else:
		_visit_cleared_enemies.erase(node_id)

func enter_node(node_id: String, spawn_override: Variant = null, is_battle_return: bool = false) -> bool:
	if not is_battle_return and _active_node_id != "" and _active_node_id != node_id:
		clear_visit_enemies(_active_node_id)
		reset_first_strike_streak()
	elif not is_battle_return and node_id != "":
		# Entering a map fresh from the Node Map resets its per-visit defeated enemies
		clear_visit_enemies(node_id)
		reset_first_strike_streak()
	var btn := get_node_button(node_id)
	if btn != null:
		if not btn.is_unlocked() or btn.zone_script == "":
			return false
		_on_node_btn_pressed(btn)
		if spawn_override is Vector3:
			set_player_spawn(spawn_override)
		return true
	var zinfo := NetZoneRegistry.get_zone(node_id)
	if zinfo.is_empty():
		return false
	var ok := _enter_zone_by_script(node_id, str(zinfo.get("script", "")), str(zinfo.get("title", node_id)), str(zinfo.get("floor_label", "1F")))
	if ok and spawn_override is Vector3:
		set_player_spawn(spawn_override)
	return ok

func enter_home_base_node() -> void:
	enter_node("net_2_0_home")

func _has_unclaimed_mystery_data() -> bool:
	return NetInteractionHandler.has_unclaimed_home_md()

func change_floor(node_id: String, target_spawn: Variant = null) -> void:
	_stop_drag()
	if floor_fade_rect == null:
		enter_node(node_id, target_spawn)
		return
	var tw := create_tween()
	tw.tween_property(floor_fade_rect, "color:a", 1.0, 0.14)
	tw.tween_callback(func():
		enter_node(node_id, target_spawn)
	)
	tw.tween_property(floor_fade_rect, "color:a", 0.0, 0.16)

func _on_node_btn_pressed(btn: NetNodeBtn) -> void:
	SoundManager.play_confirm()
	if btn.zone_script == "":
		UIManager.show_toast("Zone under construction!")
		return
	var zinfo := NetZoneRegistry.get_zone(btn.node_id)
	var fl := str(zinfo.get("floor_label", "1F"))
	var ztitle := str(zinfo.get("title", btn.node_title.replace("\n", " // ")))
	_enter_zone_by_script(btn.node_id, btn.zone_script, ztitle, fl)

func _enter_zone_by_script(node_id: String, script_path: String, title_text: String, floor_label: String) -> bool:
	var script_res = load(script_path)
	if script_res == null:
		UIManager.show_toast("Missing zone script: " + script_path)
		return false

	_clear_active_zone()
	if agent_sprite:
		agent_sprite.clear_obstacles()
	var zone_inst = script_res.new()
	if not (zone_inst is NetZoneBase):
		if zone_inst is Node:
			zone_inst.queue_free()
		return false
	_active_zone = zone_inst as NetZoneBase
	_active_node_id = node_id
	_last_visited_node_id = node_id
	zone_root.add_child(_active_zone)
	if zone_title_lbl:
		zone_title_lbl.text = title_text
	if floor_badge_lbl:
		floor_badge_lbl.text = floor_label
	_zone_atmo_applied = false
	_show_room_view()
	if _active_zone and is_instance_valid(_active_zone):
		_active_zone.setup_zone(self, node_id)
	if not _zone_atmo_applied:
		apply_zone_atmosphere("net_2_0")
	_refresh_tracked_banner()
	refresh_hub_buff_hud()
	_refresh_quest_wayfinder()
	if _last_district_key == "":
		_show_district_banner(floor_label)
	if agent_sprite and agent_sprite.has_method("play_jack_in_beam"):
		agent_sprite.play_jack_in_beam()
	return true

func _clear_active_zone() -> void:
	set_tour_banner("")
	set_guide_target(null)
	set_camera_focus(Vector3.ZERO, false)
	if _district_tween and _district_tween.is_valid():
		_district_tween.kill()
		_district_tween = null
	if _district_banner:
		_district_banner.modulate.a = 0.0
	if _district_title_lbl:
		_district_title_lbl.text = ""
	if _district_sub_lbl:
		_district_sub_lbl.text = ""
	_last_district_key = ""
	_district_cd_ms = 0
	_active_node_id = ""
	if floor_mesh:
		floor_mesh.visible = true
	if _world_overlay and _world_overlay.has_method("_hide_all"):
		_world_overlay.call("_hide_all")
	_on_nearest_interactable_changed(null)
	if _active_zone and is_instance_valid(_active_zone):
		if _active_zone.get_parent() != null:
			_active_zone.get_parent().remove_child(_active_zone)
		_active_zone.queue_free()
	_active_zone = null

func request_zone_battle(config: Dictionary) -> void:
	var cfg := config.duplicate(true)
	if str(cfg.get("return_to_net_node", "")) == "" and _active_node_id != "":
		cfg["return_to_net_node"] = _active_node_id
	if not cfg.has("return_to_net_pos") and agent_sprite and is_instance_valid(agent_sprite):
		cfg["return_to_net_pos"] = agent_sprite.position
	battle_requested.emit(cfg)

func reset_engaged_viruses() -> void:
	if _active_zone == null or not is_instance_valid(_active_zone):
		return
	for ch in _active_zone.get_children():
		if ch.has_method("reset_after_cancel_or_defeat"):
			ch.call("reset_after_cancel_or_defeat")

func notify_battle_returned(battle_id: String, victory: bool) -> void:
	refresh_hub_buff_hud()
	if _active_zone and is_instance_valid(_active_zone) and _active_zone.has_method("on_battle_returned"):
		_active_zone.on_battle_returned(battle_id, victory)
	if not victory:
		reset_engaged_viruses()
	_refresh_tracked_banner()
	_refresh_quest_wayfinder()

func _on_dialogue_started(_dialogue_id: String) -> void:
	_stop_drag()

func _on_story_state_dirty(dialogue_id: String = "") -> void:
	if dialogue_id.begins_with("ch2_"):
		Global.p2["net_track_mode"] = "main"
	call_deferred("_refresh_story_signposting")

func _on_subchapter_cleared_refresh(_ch: int, _sub: int) -> void:
	Global.p2["net_track_mode"] = "main"
	call_deferred("_refresh_story_signposting")

func _refresh_story_signposting() -> void:
	_refresh_tracked_banner()
	_refresh_quest_wayfinder()
	refresh_hub_buff_hud()
	if _active_zone and is_instance_valid(_active_zone):
		for ch in _active_zone.get_children():
			if str(ch.name).begins_with("Npc_"):
				var qm := ch.get_node_or_null("QuestMarker")
				if qm and qm.has_method("refresh"):
					qm.call("refresh")
	if map_view and map_view.visible:
		refresh_net_tab()

func _setup_dual_banner_ui() -> void:
	if tour_banner == null or tour_banner_lbl == null or _banner_toggle_lbl != null:
		return
	tour_banner.mouse_filter = Control.MOUSE_FILTER_STOP
	tour_banner.gui_input.connect(_on_tour_banner_gui_input)
	var sb_orig := tour_banner.get_theme_stylebox("panel")
	if sb_orig is StyleBoxFlat:
		var sb_dup := (sb_orig as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb_dup.content_margin_left = 10.0
		sb_dup.content_margin_right = 8.0
		sb_dup.content_margin_top = 4.0
		sb_dup.content_margin_bottom = 4.0
		tour_banner.add_theme_stylebox_override("panel", sb_dup)
	var hbox := HBoxContainer.new()
	hbox.name = "BannerRow"
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 6)
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tour_banner.remove_child(tour_banner_lbl)
	tour_banner.add_child(hbox)
	tour_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tour_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tour_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tour_banner_lbl.clip_text = true
	tour_banner_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hbox.add_child(tour_banner_lbl)
	_banner_toggle_lbl = Label.new()
	_banner_toggle_lbl.name = "BannerToggleLbl"
	_banner_toggle_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_toggle_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_banner_toggle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_toggle_lbl.add_theme_font_override("font", preload("res://assets/fonts/JetBrainsMono-Bold.ttf"))
	_banner_toggle_lbl.add_theme_font_size_override("font_size", 10)
	_banner_toggle_lbl.text = "⇄ SIDE"
	_banner_toggle_lbl.visible = false
	hbox.add_child(_banner_toggle_lbl)

func _on_tour_banner_gui_input(event: InputEvent) -> void:
	if not _banner_can_toggle:
		return
	var pressed: bool = (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed) or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT)
	if not pressed:
		return
	var cur_mode: String = str(Global.p2.get("net_track_mode", "main"))
	Global.p2["net_track_mode"] = "side" if cur_mode != "side" else "main"
	SoundManager.play_select()
	SaveManager.save_game()
	_refresh_tracked_banner()
	_refresh_quest_wayfinder()
	var vp := get_viewport()
	if vp:
		vp.set_input_as_handled()

func _compute_main_banner_text() -> String:
	var step: Dictionary = NetStoryWayfinder.get_active_step(_active_node_id)
	if not step.is_empty():
		return str(step.get("banner", ""))
	if StoryManager.get_chapter() >= 2 and StoryManager.is_net_tour_done():
		var ch: int = mini(StoryManager.get_chapter(), StoryManager.MAX_RELEASED_CHAPTER)
		var total_subs: int = StoryManager.get_subchapter_count(ch)
		var prog: Dictionary = StoryManager.get_subchapter_progress(ch)
		var clr: int = int(prog.get("cleared", 0))
		if clr < total_subs:
			var act_sub: int = clampi(clr + 1, 1, total_subs)
			var lock_txt: String = StoryManager.get_subchapter_lock_reason(ch, act_sub)
			var sdef: Dictionary = StoryManager.get_subchapter_def(ch, act_sub)
			if lock_txt != "":
				return "[MAIN %d.%d] %s" % [ch, act_sub, lock_txt]
			if str(sdef.get("short", "")) != "":
				return "[MAIN %d.%d] %s" % [ch, act_sub, str(sdef.get("objective", sdef["short"]))]
	return ""

func set_tour_banner(text: String) -> void:
	_tour_banner_override = text
	_refresh_tracked_banner()

func _refresh_tracked_banner(_qid: String = "") -> void:
	var shown_txt: String = ""
	var showing_side: bool = false
	if _tour_banner_override != "":
		shown_txt = _tour_banner_override
		_banner_can_toggle = false
	else:
		var main_txt: String = _compute_main_banner_text()
		var side_raw: String = QuestManager.get_tracked_objective_text()
		var side_txt: String = ("[SIDE] " + side_raw) if side_raw != "" else ""
		_banner_can_toggle = (main_txt != "" and side_txt != "")
		var mode: String = str(Global.p2.get("net_track_mode", "main"))
		if (mode == "side" and side_txt != "") or (main_txt == "" and side_txt != ""):
			shown_txt = side_txt
			showing_side = true
		else:
			shown_txt = main_txt
			showing_side = false
	if tour_banner:
		tour_banner.visible = shown_txt != ""
		var sb := tour_banner.get_theme_stylebox("panel")
		if sb is StyleBoxFlat:
			(sb as StyleBoxFlat).border_color = NetPalette.TEAL_LIGHT if showing_side else NetPalette.GOLD_MID
	if tour_banner_lbl and shown_txt != "":
		tour_banner_lbl.text = shown_txt
		tour_banner_lbl.add_theme_color_override("font_color", Color(0.76, 0.94, 0.96, 1.0) if showing_side else Color(1.0, 0.92, 0.72, 1.0))
	if _banner_toggle_lbl:
		_banner_toggle_lbl.visible = _banner_can_toggle
		if _banner_can_toggle:
			_banner_toggle_lbl.text = "⇄ MAIN" if showing_side else "⇄ SIDE"
			_banner_toggle_lbl.add_theme_color_override("font_color", NetPalette.GOLD_LIGHT if showing_side else NetPalette.TEAL_LIGHT)
	_sync_sub_hud_positions()

func _sync_sub_hud_positions() -> void:
	var sub_top := (100.0 if (tour_banner and tour_banner.visible) else 66.0) + _safe_top
	if _minimap:
		_minimap.position.y = sub_top
	if zoom_pill:
		zoom_pill.offset_top = sub_top
		zoom_pill.offset_bottom = sub_top + 34.0
		zoom_pill.offset_right = -12.0 - _safe_right
		zoom_pill.offset_left = -68.0 - _safe_right
	if _district_banner:
		_district_banner.offset_top = sub_top
		_district_banner.offset_bottom = sub_top + 42.0
		_district_banner.offset_left = 128.0
		_district_banner.offset_right = -76.0 - _safe_right
	if _buff_pills_box:
		_buff_pills_box.offset_top = sub_top + 40.0
		_buff_pills_box.offset_bottom = sub_top + 104.0
		_buff_pills_box.offset_right = -12.0 - _safe_right
		_buff_pills_box.offset_left = -168.0 - _safe_right

func play_screen_fade(on_mid: Callable, on_done: Callable = Callable(), hold_sec: float = 0.55) -> void:
	var fade := ColorRect.new()
	fade.name = "ScreenFadeOverlay"
	fade.color = Color(0.0, 0.0, 0.0, 0.0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.55)
	tw.tween_callback(func():
		if on_mid.is_valid():
			on_mid.call()
	)
	tw.tween_interval(hold_sec)
	tw.tween_property(fade, "color:a", 0.0, 0.55)
	tw.tween_callback(func():
		if is_instance_valid(fade):
			fade.queue_free()
		if on_done.is_valid():
			on_done.call()
	)

func open_quest_log(initial_filter: String = "") -> void:
	_stop_drag()
	if quest_overlay:
		quest_overlay.visible = true
		if quest_log_panel:
			if initial_filter != "" and quest_log_panel.has_method("_set_filter"):
				quest_log_panel.call("_set_filter", initial_filter)
			else:
				quest_log_panel.refresh()
		UIManager.push_overlay(&"net_quest_log", quest_overlay, close_quest_log)

func close_quest_log() -> void:
	if quest_overlay:
		quest_overlay.visible = false

func set_guide_target(target: Node3D) -> void:
	if agent_sprite and agent_sprite.has_method("set_guide_target"):
		agent_sprite.set_guide_target(target)

func set_camera_focus(pos: Vector3, active: bool) -> void:
	if agent_sprite and agent_sprite.has_method("set_camera_focus"):
		agent_sprite.set_camera_focus(pos, active)

func _show_map_view() -> void:
	_stop_drag()
	close_kairo_shop()
	clear_visit_enemies()
	reset_first_strike_streak()
	_clear_active_zone()
	if map_view:
		map_view.visible = true
	if room_view:
		room_view.visible = false
	SoundManager.stop_net_bgm(0.35)
	if is_visible_in_tree():
		SoundManager.start_hub_bgm()
	_update_viewport_mode()
	refresh_net_tab()
	fullscreen_requested.emit(false)

func _show_room_view() -> void:
	if map_view:
		map_view.visible = false
	if room_view:
		room_view.visible = true
	var drag_hint := room_hud.get_node_or_null("DragHintLbl") as Control if room_hud else null
	if drag_hint:
		drag_hint.visible = not StoryManager.is_net_tour_done()
	_on_nearest_interactable_changed(null)
	_update_viewport_mode()
	fullscreen_requested.emit(true)

func exit_to_map() -> void:
	SoundManager.play_select()
	_show_map_view()

func apply_zone_atmosphere(preset: String) -> void:
	_zone_atmo_applied = true
	SoundManager.start_net_bgm(preset)
	if world_env and world_env.environment:
		var env := world_env.environment
		var sky_mat := env.sky.sky_material as ProceduralSkyMaterial if env.sky else null
		match preset:
			"undercroft", "undernet":
				if sky_mat:
					sky_mat.sky_top_color = Color(0.045, 0.052, 0.095)
					sky_mat.sky_horizon_color = Color(0.095, 0.11, 0.175)
					sky_mat.ground_bottom_color = Color(0.035, 0.04, 0.07)
					sky_mat.ground_horizon_color = Color(0.07, 0.08, 0.13)
				env.ambient_light_color = Color(0.46, 0.50, 0.64)
				env.ambient_light_energy = 0.50
				env.fog_light_color = Color(0.06, 0.075, 0.12)
				env.fog_density = 0.0052
				env.fog_aerial_perspective = 0.16
				env.fog_height = -1.6
				env.fog_height_density = 0.24
				env.glow_hdr_threshold = 1.18
				env.glow_intensity = 0.16
				if dir_light:
					dir_light.rotation_degrees = Vector3(-42.0, 64.0, 0.0)
					dir_light.light_color = Color(0.84, 0.88, 0.98)
					dir_light.light_energy = 0.76
					dir_light.shadow_opacity = 0.40
			"quarantine", "dmz":
				if sky_mat:
					sky_mat.sky_top_color = Color(0.09, 0.04, 0.11)
					sky_mat.sky_horizon_color = Color(0.42, 0.20, 0.17)
					sky_mat.ground_bottom_color = Color(0.05, 0.028, 0.07)
					sky_mat.ground_horizon_color = Color(0.24, 0.12, 0.11)
				env.ambient_light_color = Color(0.56, 0.48, 0.48)
				env.ambient_light_energy = 0.46
				env.fog_light_color = Color(0.20, 0.11, 0.13)
				env.fog_density = 0.0048
				env.fog_aerial_perspective = 0.18
				env.fog_height = -1.8
				env.fog_height_density = 0.24
				env.glow_hdr_threshold = 1.18
				env.glow_intensity = 0.18
				if dir_light:
					dir_light.rotation_degrees = Vector3(-34.0, 66.0, 0.0)
					dir_light.light_color = Color(1.0, 0.82, 0.68)
					dir_light.light_energy = 0.92
					dir_light.shadow_opacity = 0.44
			"old_net":
				if sky_mat:
					sky_mat.sky_top_color = Color(0.048, 0.036, 0.12)
					sky_mat.sky_horizon_color = Color(0.22, 0.14, 0.36)
					sky_mat.ground_bottom_color = Color(0.03, 0.022, 0.075)
					sky_mat.ground_horizon_color = Color(0.14, 0.085, 0.24)
				env.ambient_light_color = Color(0.52, 0.48, 0.68)
				env.ambient_light_energy = 0.48
				env.fog_light_color = Color(0.11, 0.07, 0.20)
				env.fog_density = 0.0050
				env.fog_aerial_perspective = 0.20
				env.fog_height = -4.2
				env.fog_height_density = 0.26
				env.glow_hdr_threshold = 1.18
				env.glow_intensity = 0.18
				if dir_light:
					dir_light.rotation_degrees = Vector3(-38.0, 64.0, 0.0)
					dir_light.light_color = Color(0.88, 0.82, 0.98)
					dir_light.light_energy = 0.86
					dir_light.shadow_opacity = 0.44
			_:
				if sky_mat:
					sky_mat.sky_top_color = Color(0.085, 0.08, 0.155)
					sky_mat.sky_horizon_color = Color(0.38, 0.23, 0.28)
					sky_mat.ground_bottom_color = Color(0.055, 0.05, 0.10)
					sky_mat.ground_horizon_color = Color(0.22, 0.14, 0.20)
				env.ambient_light_color = Color(0.44, 0.44, 0.58)
				env.ambient_light_energy = 0.42
				env.fog_light_color = Color(0.20, 0.15, 0.23)
				env.fog_density = 0.0042
				env.fog_aerial_perspective = 0.18
				env.fog_height = -1.8
				env.fog_height_density = 0.24
				env.glow_hdr_threshold = 1.22
				env.glow_intensity = 0.15
				if dir_light:
					dir_light.rotation_degrees = Vector3(-34.0, 62.0, 0.0)
					dir_light.light_color = Color(1.0, 0.82, 0.64)
					dir_light.light_energy = 0.94
					dir_light.shadow_opacity = 0.48

func configure_room(
	floor_color: Color,
	bounds: Vector2,
	floor_tex: Texture2D = null,
	tile_repeat_divisor: float = 1.0,
	main_deck_size: Vector2 = Vector2.ZERO,
	accent_color: Color = Color(0.15, 0.69, 0.72, 1.0),
	sparkle_color: Color = Color(0.90, 0.62, 0.17, 1.0)
) -> void:
	if agent_sprite:
		agent_sprite.room_bounds = bounds
	if floor_mesh:
		var deck_w := main_deck_size.x if main_deck_size.x > 0.5 else maxf(2.0, roundf(bounds.x * 2.0 + 1.0))
		var deck_d := main_deck_size.y if main_deck_size.y > 0.5 else maxf(2.0, roundf(bounds.y * 2.0 + 1.0))
		var plane := PlaneMesh.new()
		plane.size = Vector2(deck_w, deck_d)
		floor_mesh.mesh = plane
		floor_mesh.position.y = 0.0
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/net_cyber_floor.gdshader")
		var tex_to_use := floor_tex if floor_tex != null else NET20_FLOOR_TEX
		var is_dark_circuit := tex_to_use != null and tex_to_use.resource_path.ends_with("net_2_0_floor_tile_example.png")
		var is_damp_floor := tex_to_use != null and (tex_to_use.resource_path.ends_with("tile_undercroft_slate.png") or tex_to_use.resource_path.ends_with("tile_quarantine_rust.png"))
		mat.set_shader_parameter("floor_tex", tex_to_use)
		mat.set_shader_parameter("use_floor_tex", tex_to_use != null)
		mat.set_shader_parameter("tint_color", floor_color)
		mat.set_shader_parameter("accent_color", accent_color)
		mat.set_shader_parameter("sparkle_color", sparkle_color)
		mat.set_shader_parameter("tile_scale", 1.0 / maxf(0.5, tile_repeat_divisor))
		mat.set_shader_parameter("trace_glow_strength", 0.42 if is_dark_circuit else 0.0)
		mat.set_shader_parameter("foot_glow_strength", 0.48 if is_dark_circuit else 0.22)
		mat.set_shader_parameter("surface_roughness", 0.78 if is_damp_floor else 0.88)
		mat.set_shader_parameter("surface_metallic", 0.06 if is_damp_floor else 0.03)
		floor_mesh.material_override = mat
		if agent_sprite and agent_sprite.has_method("register_floor_shader_material"):
			agent_sprite.register_floor_shader_material(mat)

func add_room_obstacle(pos_xz: Vector2, radius: float) -> void:
	if agent_sprite:
		agent_sprite.add_obstacle(pos_xz, radius)

func set_player_spawn(pos: Vector3) -> void:
	if agent_sprite:
		agent_sprite.reset_position(pos)

func open_kairo_shop(initial_filter: String = "ALL", header_title: String = "KAIRO'S PROMPT MART") -> void:
	_stop_drag()
	var persona := "hex" if initial_filter == "UPGRADES" else "kairo"
	if shop_overlay:
		shop_overlay.visible = true
		var title_lbl := shop_overlay.get_node_or_null("ShopPanel/VBox/Header/Title") as Label
		if title_lbl:
			title_lbl.text = header_title
			title_lbl.add_theme_color_override("font_color", Color(0.55, 0.80, 1.0) if persona == "hex" else Color(1.0, 0.84, 0.42))
	if shop_header_tokens:
		shop_header_tokens.text = "%d Tk" % Global.tokens
	if shop_tab:
		if shop_tab.has_method("configure_shop_persona"):
			shop_tab.configure_shop_persona(persona)
		if shop_tab.has_method("_switch_view"):
			shop_tab._switch_view("buy")
		if shop_tab.has_method("_set_filter"):
			shop_tab._set_filter(initial_filter)
		elif shop_tab.has_method("refresh_shop"):
			shop_tab.refresh_shop()

func open_style_boutique() -> void:
	_stop_drag()
	var drawer := get_tree().root.find_child("ThemeDrawer", true, false)
	if drawer and drawer.has_method("open"):
		drawer.open()
	else:
		UIManager.show_toast("✦ Prisma Boutique: Pick your Cyber-PET theme anytime!")

func close_kairo_shop() -> void:
	if shop_tab and shop_tab.get("modal") and shop_tab.modal.visible:
		shop_tab.modal.visible = false
	if shop_overlay:
		shop_overlay.visible = false

func _on_dash_pressed() -> void:
	if (shop_overlay and shop_overlay.visible) or (quest_overlay and quest_overlay.visible) or _is_any_modal_open() or DialogueManager.is_playing():
		return
	if agent_sprite and agent_sprite.has_method("trigger_dash"):
		agent_sprite.trigger_dash()

func _process(_delta: float) -> void:
	if room_view == null or not room_view.visible or not is_visible_in_tree():
		return
	if (shop_overlay and shop_overlay.visible) or (quest_overlay and quest_overlay.visible) or _is_any_modal_open() or DialogueManager.is_playing():
		if _kb_active and agent_sprite:
			_kb_active = false
			agent_sprite.set_move_input(Vector2.ZERO)
		return
	if _dragging:
		return
	var kb := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if kb.length_squared() > 0.01:
		_kb_active = true
		if agent_sprite:
			agent_sprite.set_move_input(kb)
	elif _kb_active:
		_kb_active = false
		if agent_sprite:
			agent_sprite.set_move_input(Vector2.ZERO)

func _unhandled_input(event: InputEvent) -> void:
	if room_view == null or not room_view.visible:
		return
	if (shop_overlay and shop_overlay.visible) or (quest_overlay and quest_overlay.visible) or _is_any_modal_open() or DialogueManager.is_playing():
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if k.keycode == KEY_SHIFT:
				_on_dash_pressed()
			elif k.keycode == KEY_Q:
				_on_scan_pressed()
			elif k.keycode == KEY_E or k.keycode == KEY_SPACE or k.keycode == KEY_ENTER:
				_on_interact_pressed()
			elif k.keycode == KEY_EQUAL or k.keycode == KEY_KP_ADD or k.keycode == KEY_BRACKETRIGHT:
				if agent_sprite and agent_sprite.has_method("step_camera_zoom"):
					agent_sprite.step_camera_zoom(-0.55)
			elif k.keycode == KEY_MINUS or k.keycode == KEY_KP_SUBTRACT or k.keycode == KEY_BRACKETLEFT:
				if agent_sprite and agent_sprite.has_method("step_camera_zoom"):
					agent_sprite.step_camera_zoom(0.55)
			elif k.keycode == KEY_0:
				if agent_sprite and agent_sprite.has_method("set_camera_zoom"):
					agent_sprite.set_camera_zoom(NetPlayerController.ZOOM_DEFAULT, true)

func _on_interact_pressed() -> void:
	if agent_sprite == null:
		return
	var target := agent_sprite.get_nearest_interactable()
	if target:
		SoundManager.play_confirm()
		target.trigger_interact()

func _on_nearest_interactable_changed(target: NetInteractable) -> void:
	if interact_btn == null:
		return
	if target:
		interact_btn.visible = true
		interact_btn.disabled = false
		interact_btn.text = target.action_label
		interact_btn.modulate = Color(1.0, 0.92, 0.55, 1.0)
	else:
		interact_btn.disabled = true
		interact_btn.visible = false
		interact_btn.text = "INTERACT"

func _on_zoom_pressed() -> void:
	if agent_sprite and agent_sprite.has_method("reset_or_toggle_zoom"):
		SoundManager.play_select()
		agent_sprite.reset_or_toggle_zoom()
		_refresh_zoom_btn()

func _on_zoom_in_pressed() -> void:
	if agent_sprite and agent_sprite.has_method("step_camera_zoom"):
		SoundManager.play_select()
		agent_sprite.step_camera_zoom(-NetPlayerController.ZOOM_STEP)
		_refresh_zoom_btn()

func _on_zoom_out_pressed() -> void:
	if agent_sprite and agent_sprite.has_method("step_camera_zoom"):
		SoundManager.play_select()
		agent_sprite.step_camera_zoom(NetPlayerController.ZOOM_STEP)
		_refresh_zoom_btn()

func _refresh_zoom_btn() -> void:
	if agent_sprite == null:
		return
	var mult: float = agent_sprite.get_zoom_multiplier() if agent_sprite.has_method("get_zoom_multiplier") else 1.0
	if zoom_reset_btn:
		zoom_reset_btn.text = "%.1f×" % mult
	if zoom_in_btn:
		zoom_in_btn.disabled = agent_sprite.camera_ortho_size <= NetPlayerController.ZOOM_MIN + 0.05
	if zoom_out_btn:
		zoom_out_btn.disabled = agent_sprite.camera_ortho_size >= NetPlayerController.ZOOM_MAX - 0.05

func _on_room_hud_gui_input(event: InputEvent) -> void:
	if (shop_overlay and shop_overlay.visible) or (quest_overlay and quest_overlay.visible) or _is_any_modal_open() or DialogueManager.is_playing():
		return
	if event is InputEventMagnifyGesture:
		var mg := event as InputEventMagnifyGesture
		if agent_sprite and agent_sprite.has_method("set_camera_zoom") and mg.factor > 0.01:
			agent_sprite.set_camera_zoom(agent_sprite.camera_ortho_size / mg.factor, true)
			_refresh_zoom_btn()
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_touch_points[st.index] = st.position
			if _touch_points.size() >= 2:
				_was_pinching = true
				_stop_drag_only()
				_pinch_prev_dist = _get_pinch_distance()
			else:
				_was_pinching = false
				_start_drag(st.position)
		else:
			_touch_points.erase(st.index)
			if _was_pinching:
				_pinch_prev_dist = 0.0
				if _touch_points.size() == 1:
					var rem_pos: Vector2 = _touch_points.values()[0]
					_start_drag(rem_pos)
					_drag_moved = true
				elif _touch_points.is_empty():
					_was_pinching = false
					_stop_drag_only()
					if agent_sprite and agent_sprite.has_method("set_camera_zoom"):
						agent_sprite.set_camera_zoom(agent_sprite.camera_ortho_size, true)
			else:
				_stop_drag()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_touch_points[sd.index] = sd.position
		if _touch_points.size() >= 2:
			var cur_dist := _get_pinch_distance()
			if _pinch_prev_dist > 12.0 and cur_dist > 12.0 and agent_sprite and agent_sprite.has_method("set_camera_zoom"):
				agent_sprite.set_camera_zoom(agent_sprite.camera_ortho_size * (_pinch_prev_dist / cur_dist), false)
				_refresh_zoom_btn()
			_pinch_prev_dist = cur_dist
			return
		if _dragging:
			_update_drag(sd.position)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			if agent_sprite and agent_sprite.has_method("set_camera_zoom"):
				agent_sprite.set_camera_zoom(agent_sprite.camera_ortho_size - 0.45, true)
				_refresh_zoom_btn()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if agent_sprite and agent_sprite.has_method("set_camera_zoom"):
				agent_sprite.set_camera_zoom(agent_sprite.camera_ortho_size + 0.45, true)
				_refresh_zoom_btn()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_start_drag(mb.position)
			else:
				_stop_drag()
	elif event is InputEventMouseMotion:
		if _dragging:
			_update_drag((event as InputEventMouseMotion).position)

func _get_pinch_distance() -> float:
	var keys := _touch_points.keys()
	if keys.size() < 2:
		return 0.0
	return (_touch_points[keys[0]] as Vector2).distance_to(_touch_points[keys[1]] as Vector2)

func _stop_drag_only() -> void:
	_dragging = false
	_drag_moved = false
	if stick_ring:
		stick_ring.visible = false
	if agent_sprite:
		agent_sprite.set_move_input(Vector2.ZERO)

func _start_drag(pos: Vector2) -> void:
	_dragging = true
	_drag_origin = pos
	_drag_start_pos = pos
	_drag_moved = false
	if stick_ring:
		stick_ring.visible = true
		stick_ring.position = pos - stick_ring.size * 0.5
	if stick_knob:
		stick_knob.position = (stick_ring.size - stick_knob.size) * 0.5 if stick_ring else Vector2.ZERO
	if agent_sprite:
		agent_sprite.set_move_input(Vector2.ZERO)

func _update_drag(pos: Vector2) -> void:
	if pos.distance_to(_drag_start_pos) > TAP_MAX_DIST:
		_drag_moved = true
	var delta := pos - _drag_origin
	var dist := delta.length()
	# Floating-tether stick: smoothly pull origin toward thumb so reversing direction is instant
	if dist > DRAG_MAX_RADIUS:
		_drag_origin = pos - delta.normalized() * DRAG_MAX_RADIUS
		delta = pos - _drag_origin
		if stick_ring:
			stick_ring.position = _drag_origin - stick_ring.size * 0.5
	var clamped := delta.limit_length(DRAG_MAX_RADIUS)
	if stick_ring and stick_knob:
		stick_knob.position = (stick_ring.size - stick_knob.size) * 0.5 + clamped
	if agent_sprite:
		var norm_mag: float = clampf((clamped.length() - 4.0) / 30.0, 0.0, 1.0)
		var out_vec: Vector2 = (clamped.normalized() * norm_mag) if (norm_mag > 0.0 and clamped.length_squared() > 0.01) else Vector2.ZERO
		agent_sprite.set_move_input(out_vec)

func _stop_drag() -> void:
	var was_tap := _dragging and not _drag_moved
	var tap_pos := _drag_start_pos
	_dragging = false
	_drag_moved = false
	if stick_ring:
		stick_ring.visible = false
	if agent_sprite:
		agent_sprite.set_move_input(Vector2.ZERO)
	if was_tap:
		_try_tap_interact(tap_pos)

func _try_tap_interact(screen_pos: Vector2) -> void:
	if agent_sprite == null or camera_3d == null or room_viewport == null:
		return
	var vp_size := Vector2(room_viewport.size)
	var hud_size := room_hud.size if room_hud else vp_size
	if hud_size.x < 1.0 or hud_size.y < 1.0:
		return
	var vp_pos := Vector2(screen_pos.x * vp_size.x / hud_size.x, screen_pos.y * vp_size.y / hud_size.y)
	var target := agent_sprite.get_nearest_interactable()
	if target != null and is_instance_valid(target):
		var tgt_world := target.global_position + Vector3(0.0, 0.95, 0.0)
		if not camera_3d.is_position_behind(tgt_world):
			var proj := camera_3d.unproject_position(tgt_world)
			var tap_r := clampf(110.0 * (NetPlayerController.ZOOM_DEFAULT / maxf(2.0, agent_sprite.camera_ortho_size)), 78.0, 145.0)
			if proj.distance_to(vp_pos) < tap_r:
				_on_interact_pressed()
				return
	if agent_sprite.has_method("project_screen_to_ground") and agent_sprite.has_method("set_walk_target"):
		var hit_pos: Variant = agent_sprite.call("project_screen_to_ground", camera_3d, vp_pos)
		if hit_pos is Vector3:
			agent_sprite.set_walk_target(hit_pos as Vector3)

func increment_first_strike_streak() -> int:
	_first_strike_streak += 1
	return _first_strike_streak

func reset_first_strike_streak() -> void:
	_first_strike_streak = 0

func _on_scan_pressed() -> void:
	if (shop_overlay and shop_overlay.visible) or (quest_overlay and quest_overlay.visible) or _is_any_modal_open() or DialogueManager.is_playing():
		return
	if agent_sprite and agent_sprite.has_method("trigger_pulse_scan"):
		agent_sprite.trigger_pulse_scan()

func _on_pulse_scan_triggered(origin: Vector3, radius: float) -> void:
	if _active_zone == null or not is_instance_valid(_active_zone):
		return
	var revealed: int = 0
	var tagged: int = 0
	var nearest_unrevealed: float = 999.0
	for ch in _active_zone.get_children():
		if ch is NetHiddenCache:
			var hc := ch as NetHiddenCache
			var d: float = Vector2(hc.position.x - origin.x, hc.position.z - origin.z).length()
			if d <= radius and absf(hc.position.y - origin.y) < 1.8:
				if hc.reveal_by_scan():
					revealed += 1
			elif not hc.is_revealed():
				nearest_unrevealed = minf(nearest_unrevealed, d)
		elif ch is NetRoamingVirus:
			var rv := ch as NetRoamingVirus
			var dv: float = Vector2(rv.position.x - origin.x, rv.position.z - origin.z).length()
			if dv <= radius:
				rv.apply_scan_highlight(4.0)
				tagged += 1
	if revealed > 0:
		UIManager.show_toast("✦ PULSE SCAN: Hidden Signal Cache uncovered!")
	elif tagged > 0:
		UIManager.show_toast("⚡ PULSE SCAN: %d virus cone(s) exposed — Dash behind for First Strike!" % tagged)
	elif nearest_unrevealed < 900.0:
		UIManager.show_toast("◎ PULSE SCAN: Faint signal detected ~%dm away!" % maxi(1, int(round(nearest_unrevealed))))
	else:
		UIManager.show_toast("◎ PULSE SCAN: Area clear.")

func _show_district_banner(fl: String) -> void:
	if _district_banner == null or _active_node_id == "":
		return
	var key: String = "%s:%s" % [_active_node_id, fl]
	var now_ms: int = Time.get_ticks_msec()
	if key == _last_district_key or now_ms - _district_cd_ms < 1400:
		return
	var info: Dictionary = NetExplorationService.get_district_banner_info(_active_node_id, fl)
	if info.is_empty():
		return
	_last_district_key = key
	_district_cd_ms = now_ms
	var col: Color = info.get("color", NetPalette.TEAL_LIGHT) as Color
	if _district_title_lbl:
		_district_title_lbl.text = str(info.get("title", ""))
		_district_title_lbl.add_theme_color_override("font_color", col)
	if _district_sub_lbl:
		_district_sub_lbl.text = str(info.get("sub", ""))
	var raw_sb: StyleBox = _district_banner.get_theme_stylebox("panel")
	var sb: StyleBoxFlat = ThemeKit.unwrap(raw_sb) as StyleBoxFlat
	if sb:
		sb.border_color = col
	if _district_tween and _district_tween.is_valid():
		_district_tween.kill()
	_district_banner.modulate.a = 0.0
	_district_tween = create_tween()
	_district_tween.tween_property(_district_banner, "modulate:a", 1.0, 0.18)
	_district_tween.tween_interval(1.75)
	_district_tween.tween_property(_district_banner, "modulate:a", 0.0, 0.35)

func _on_quest_wayfinder_dirty(_qid: String = "") -> void:
	_refresh_quest_wayfinder()

func _refresh_quest_wayfinder() -> void:
	if _active_zone == null or not is_instance_valid(_active_zone):
		return
	if _active_node_id == "net_2_0_home" and not StoryManager.is_net_tour_done():
		return
	var tgt: Node3D = NetExplorationService.resolve_wayfinder_target(_active_zone, _active_node_id)
	set_guide_target(tgt)

func _on_visibility_changed() -> void:
	if not visible and room_view and room_view.visible:
		_show_map_view()
	else:
		_update_viewport_mode()

func _update_viewport_mode() -> void:
	if room_viewport == null:
		return
	var active := is_visible_in_tree() and room_view != null and room_view.visible
	room_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED

func _sync_action_buttons_safe_area() -> void:
	if _scan_btn:
		_scan_btn.offset_right = -16.0 - _safe_right
		_scan_btn.offset_left = -104.0 - _safe_right
		_scan_btn.offset_top = -176.0 - _safe_bottom
		_scan_btn.offset_bottom = -132.0 - _safe_bottom
	if dash_btn:
		dash_btn.offset_right = -16.0 - _safe_right
		dash_btn.offset_left = -104.0 - _safe_right
		dash_btn.offset_top = -122.0 - _safe_bottom
		dash_btn.offset_bottom = -78.0 - _safe_bottom
	if interact_btn:
		interact_btn.offset_right = -16.0 - _safe_right
		interact_btn.offset_left = -162.0 - _safe_right
		interact_btn.offset_top = -68.0 - _safe_bottom
		interact_btn.offset_bottom = -16.0 - _safe_bottom

func apply_safe_area(top_px: float, bottom_px: float, left_px: float, right_px: float) -> void:
	_safe_top = top_px
	_safe_right = right_px
	_safe_bottom = bottom_px
	if room_hud == null:
		return
	var top_bar := room_hud.get_node_or_null("TopBar") as Control
	if top_bar:
		top_bar.offset_left = 10.0 + left_px
		top_bar.offset_top = 6.0 + top_px
		top_bar.offset_right = -10.0 - right_px
		top_bar.offset_bottom = 52.0 + top_px
	if tour_banner:
		tour_banner.offset_left = 12.0 + left_px
		tour_banner.offset_top = 64.0 + top_px
		tour_banner.offset_right = -12.0 - right_px
		tour_banner.offset_bottom = 94.0 + top_px
	_sync_sub_hud_positions()
	var drag_hint := room_hud.get_node_or_null("DragHintLbl") as Control
	if drag_hint:
		drag_hint.offset_left = 16.0 + left_px
		drag_hint.offset_top = -44.0 - bottom_px
		drag_hint.offset_bottom = -16.0 - bottom_px
	_sync_action_buttons_safe_area()
	if shop_overlay:
		var sp := shop_overlay.get_node_or_null("ShopPanel") as Control
		if sp:
			sp.offset_top = 18.0 + top_px
			sp.offset_bottom = -14.0 - bottom_px
	if quest_overlay:
		var qp := quest_overlay.get_node_or_null("QuestPanel") as Control
		if qp:
			qp.offset_top = 18.0 + top_px
			qp.offset_bottom = -14.0 - bottom_px
