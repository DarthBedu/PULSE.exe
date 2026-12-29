extends Button
class_name DeskThemeCard

## Reusable theme selection card for ThemeDrawer.

signal pressed_theme(theme_id: String)

@onready var _vbox: VBoxContainer = $VBox
@onready var _tag_lbl: Label = %Tag
@onready var _name_lbl: Label = %Name
@onready var _desc_lbl: Label = %Desc

var theme_id: String = ""

func _ready() -> void:
	if Global.font_mono and _tag_lbl:
		_tag_lbl.add_theme_font_override("font", Global.font_mono)
	if Global.font_display and _name_lbl:
		_name_lbl.add_theme_font_override("font", Global.font_display)
	if Global.font_tech and _desc_lbl:
		_desc_lbl.add_theme_font_override("font", Global.font_tech)
	if _vbox:
		_vbox.minimum_size_changed.connect(func():
			if is_instance_valid(_vbox):
				custom_minimum_size.y = maxf(76.0, _vbox.get_combined_minimum_size().y + 16.0)
		)
	pressed.connect(func(): pressed_theme.emit(theme_id))

func setup(def: Dictionary) -> void:
	theme_id = str(def.get("id", ""))
	if _tag_lbl:
		_tag_lbl.text = str(def.get("tag", ""))
	if _name_lbl:
		_name_lbl.text = str(def.get("name", ""))
	if _desc_lbl:
		_desc_lbl.text = str(def.get("desc", ""))

func set_active(is_active: bool, th: Dictionary) -> void:
	var pri: Color = th.get("primary", Color(0.2, 0.85, 1.0))
	var acc: Color = th.get("accent", Color(1.0, 0.0, 0.33))
	var bg: Color = th.get("bg", Color(0.04, 0.05, 0.08))
	var rad: int = int(th.get("corner_radius", 6))
	var bw: int = int(th.get("border_width", 2))

	var base := ThemeKit.unwrap(get_theme_stylebox("normal"))
	var sb: StyleBoxFlat = (base.duplicate() as StyleBoxFlat) if base is StyleBoxFlat else StyleBoxFlat.new()
	sb.set_corner_radius_all(rad)
	sb.set_border_width_all(bw)

	if is_active:
		sb.bg_color = bg.lerp(acc, 0.18)
		sb.border_color = pri
		sb.shadow_color = pri.lerp(Color.BLACK, 0.4)
		sb.shadow_size = 6
	else:
		sb.bg_color = bg.darkened(0.2)
		sb.border_color = Color(1, 1, 1, 0.12)
		sb.shadow_size = 0

	add_theme_stylebox_override("normal", sb)
	add_theme_stylebox_override("hover", sb)
	add_theme_stylebox_override("pressed", sb)
	add_theme_stylebox_override("focus", sb)

	if _tag_lbl:
		_tag_lbl.add_theme_color_override("font_color", pri if is_active else Color(0.5, 0.6, 0.7))
