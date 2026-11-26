extends Panel
class_name TopNavBar

## Sleek 48px Game Top Status Header & Theme Dial (Exact match to stylized-theme-mockup.html)

signal tab_selected(tab_index: int)
signal help_requested

@onready var avatar_rect: TextureRect = $HBox/LeftBadge/AvatarFrame/AvatarRect
@onready var op_label: Label = $HBox/LeftBadge/MetaVBox/OpLabel
@onready var status_sub: Label = $HBox/LeftBadge/MetaVBox/StatusSub
@onready var token_label: Label = $HBox/RightCluster/TokenBadge/TokenVal

# Legacy/fallback nodes if referenced

var active_tab_index: int = 0

func _ready() -> void:
	if Global.font_tech:
		if op_label: op_label.add_theme_font_override("font", Global.font_tech)
		if status_sub: status_sub.add_theme_font_override("font", Global.font_tech)
	if Global.font_mono:
		if token_label: token_label.add_theme_font_override("font", Global.font_mono)
	
	Global.stats_changed.connect(_on_stats_changed)
	Global.compute_charge_changed.connect(_on_charges_changed)
	Global.pet_sync_changed.connect(_on_sync_changed)
	Global.theme_changed.connect(_apply_theme)
	
	_update_all_stats()
	_apply_theme(Global.theme_id)

func _apply_theme(_theme_id: String = "") -> void:
	var th: Dictionary = Global.get_current_theme()
	var pri: Color = th.get("primary", Color(0.2, 0.85, 1.0))
	var bg: Color = th.get("bg", Color(0.04, 0.05, 0.08))
	
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg.darkened(0.25)
	sb.border_width_bottom = 1
	sb.border_color = pri.lerp(Color.WHITE, 0.15)
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_size = 3
	add_theme_stylebox_override("panel", sb)
	
	if op_label:
		op_label.add_theme_color_override("font_color", Color.WHITE)
	if status_sub:
		status_sub.add_theme_color_override("font_color", pri)
	
	var avatar_frame = get_node_or_null("HBox/LeftBadge/AvatarFrame") as PanelContainer
	if avatar_frame:
		var af_sb := StyleBoxFlat.new()
		af_sb.bg_color = Color.BLACK
		af_sb.border_width_left = 1
		af_sb.border_width_top = 1
		af_sb.border_width_right = 1
		af_sb.border_width_bottom = 1
		af_sb.border_color = pri
		af_sb.set_corner_radius_all(4)
		avatar_frame.add_theme_stylebox_override("panel", af_sb)

func _update_all_stats() -> void:
	if avatar_rect:
		var _pt = AgentLookCompositor.compose_bust_portrait(Global.hero_look, "normal")
		if _pt:
			avatar_rect.texture = _pt
	var agent_txt = Global.shown_agent_name()
	if op_label:
		op_label.text = "%s // KERNEL v2.4" % agent_txt
	if status_sub:
		status_sub.text = "• LV %d  ·  ONLINE" % Global.level
	if token_label:
		token_label.text = "🪙 %d" % Global.tokens

func _on_stats_changed(_hp: int, _max_hp: int, tokens: int, _exp_pts: int) -> void:
	if status_sub:
		status_sub.text = "• LV %d  ·  ONLINE" % Global.level
	if token_label:
		token_label.text = "🪙 %d" % tokens

func _on_charges_changed(_charges: int) -> void:
	pass

func _on_sync_changed(sync_val: float) -> void:
	if status_sub:
		status_sub.text = "• LV %d  ·  ONLINE" % Global.level

func set_active_tab(idx: int) -> void:
	active_tab_index = idx
