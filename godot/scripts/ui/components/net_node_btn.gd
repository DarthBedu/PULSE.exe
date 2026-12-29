extends Button
class_name NetNodeBtn

const FONT_MONO: Font = preload("res://assets/fonts/JetBrainsMono-Bold.ttf")

const STATION_META: Dictionary = {
	"net_2_0_home": {
		"code": "N-01",
		"sector": "NET 2.0",
		"lock_hint": ""
	},
	"quarantine_firewall": {
		"code": "Q-02",
		"sector": "FIREWALL",
		"lock_hint": "Clear Gateway (1.6)"
	},
	"net_dmz": {
		"code": "D-01",
		"sector": "DMZ",
		"lock_hint": "Talk to Sentinel (2.2)"
	},
	"old_net_archive": {
		"code": "A-01",
		"sector": "OLD NET",
		"lock_hint": "Breach Firewall (2.6)"
	},
	"old_net_fringe": {
		"code": "U-03",
		"sector": "OLD NET",
		"lock_hint": "Sealed • Ch 3"
	}
}

@export var node_id: String = "net_2_0_home"
@export var node_title: String = "NET 2.0\nHOME BASE"
@export var node_subtitle: String = "HUB • SHOP • TASKS"
@export var is_old_net: bool = false
@export_file("*.gd") var zone_script: String = "res://scripts/net/zones/net_2_0_home.gd"
@export var connected_to: Array[NodePath] = []
@export var required_flag: String = ""

@onready var _title_lbl: Label = %TitleLbl
@onready var _sub_lbl: Label = %SubLbl
@onready var _badge_lbl: Label = %BadgeLbl

func _ready() -> void:
	clip_contents = false
	refresh_node_visual()

func is_unlocked() -> bool:
	if required_flag == "":
		return true
	match required_flag:
		"net_online":
			return Global.is_net_shop_online()
		"dmz_open":
			return bool(Global.p2.get("ch2_2_sentinel_briefed", false)) or int(StoryManager.get_subchapter_progress(2).get("cleared", 0)) >= 2 or StoryManager.get_chapter() >= 3
		"archive_01_open":
			return int(StoryManager.get_subchapter_progress(2).get("cleared", 0)) >= 6 or StoryManager.get_chapter() >= 3
		"ch2_cleared":
			return StoryManager.get_chapter() >= 2
		"ch3_cleared":
			return StoryManager.get_chapter() >= 3
	return bool(Global.p2.get(required_flag, false))

func set_activity_badge(badge_text: String, badge_color: Color = Color(0.25, 0.95, 0.6)) -> void:
	var pill := get_node_or_null("ActivityPill") as Label
	if pill == null:
		pill = Label.new()
		pill.name = "ActivityPill"
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		pill.add_theme_font_override("font", FONT_MONO)
		pill.add_theme_font_size_override("font_size", 11)
		pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		pill.offset_left = -82.0
		pill.offset_top = -18.0
		pill.offset_right = -2.0
		pill.offset_bottom = -2.0
		add_child(pill)
	pill.text = badge_text
	pill.visible = badge_text != ""
	pill.add_theme_color_override("font_color", badge_color)

func set_current_location(is_current: bool) -> void:
	var pill := get_node_or_null("CurrentPill") as Label
	if pill == null:
		if not is_current:
			return
		pill = Label.new()
		pill.name = "CurrentPill"
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		pill.add_theme_font_override("font", FONT_MONO)
		pill.add_theme_font_size_override("font_size", 11)
		pill.add_theme_color_override("font_color", Color(1.0, 0.84, 0.36))
		pill.set_anchors_preset(Control.PRESET_TOP_LEFT)
		pill.offset_left = 2.0
		pill.offset_top = -18.0
		pill.offset_right = 70.0
		pill.offset_bottom = -2.0
		add_child(pill)
	pill.text = "● HERE"
	pill.visible = is_current

func refresh_node_visual() -> void:
	var unlocked := is_unlocked()
	disabled = not unlocked
	var meta: Dictionary = STATION_META.get(node_id, {}) as Dictionary
	var code: String = str(meta.get("code", "S-00"))
	var sector: String = str(meta.get("sector", "OLD NET" if is_old_net else "NET 2.0"))
	var lock_hint: String = str(meta.get("lock_hint", "Unavailable"))

	var border_col: Color
	var badge_col: Color
	if not unlocked:
		border_col = Color(0.36, 0.36, 0.46, 0.82)
		badge_col = Color(0.56, 0.56, 0.66)
	elif is_old_net:
		border_col = Color("#9E66E8")
		badge_col = Color("#D8A6FF")
	elif node_id == "net_dmz":
		border_col = Color("#D94A4A")
		badge_col = Color("#FF8866")
	elif node_id == "quarantine_firewall":
		border_col = Color("#C96544")
		badge_col = Color("#FFA07A")
	else:
		border_col = NetPalette.GOLD_MID
		badge_col = NetPalette.GOLD_LIGHT

	if _badge_lbl:
		_badge_lbl.text = "%s // %s" % [code, sector]
		_badge_lbl.add_theme_font_size_override("font_size", 11)
		_badge_lbl.add_theme_color_override("font_color", badge_col)
	if _title_lbl:
		_title_lbl.text = node_title
		_title_lbl.add_theme_color_override("font_color", Color(0.95, 0.94, 0.96) if unlocked else Color(0.62, 0.62, 0.70))
	if _sub_lbl:
		_sub_lbl.text = node_subtitle if unlocked else ("⊘ " + lock_hint)
		_sub_lbl.add_theme_font_size_override("font_size", 11 if not unlocked else 12)
		_sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.74, 0.82) if unlocked else Color(0.56, 0.54, 0.64))

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.085, 0.088, 0.128, 0.96) if unlocked else Color(0.072, 0.074, 0.105, 0.88)
	sb.border_color = border_col
	sb.border_width_left = 5
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(6)
	sb.shadow_color = Color(0.04, 0.03, 0.07, 0.45)
	sb.shadow_size = 6

	var hover_sb := sb.duplicate() as StyleBoxFlat
	hover_sb.bg_color = Color(0.13, 0.135, 0.19, 0.98)
	hover_sb.border_color = border_col.lightened(0.18)

	add_theme_stylebox_override("normal", sb)
	add_theme_stylebox_override("hover", hover_sb)
	add_theme_stylebox_override("pressed", hover_sb)
	add_theme_stylebox_override("focus", sb)
	add_theme_stylebox_override("disabled", sb)
