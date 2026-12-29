extends Button
class_name ModalRosterButton

## Reusable agent selection button for CharacterCreation.

signal roster_selected(cid: String)

var _cid: String = ""


func _ready() -> void:
	pressed.connect(func(): roster_selected.emit(_cid))


func setup(cid: String, display_name: String, short_role: String) -> void:
	_cid = cid
	text = "%s\n%s" % [display_name.to_upper(), short_role]


func set_selected(is_sel: bool, accent: Color) -> void:
	var base := ThemeKit.unwrap(get_theme_stylebox("normal"))
	if base is StyleBoxFlat:
		var sb := base.duplicate() as StyleBoxFlat
		if is_sel:
			sb.bg_color = Color(accent.r, accent.g, accent.b, 0.24)
			sb.border_color = accent
			sb.set_border_width_all(2)
			add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
		else:
			sb.bg_color = Color(0.06, 0.09, 0.16, 0.88)
			sb.border_color = Color(0.24, 0.34, 0.48, 0.7)
			sb.set_border_width_all(1)
			add_theme_color_override("font_color", Color(0.82, 0.88, 0.95))
		for st in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(st, sb)
