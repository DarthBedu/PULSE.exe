extends Button
class_name StoryScrapItem

signal pressed_item(scrap_id: String)

var _scrap_id: String = ""

func _ready() -> void:
	pressed.connect(func(): pressed_item.emit(_scrap_id))

func setup(scrap: Dictionary, is_unlocked: bool, is_selected: bool) -> void:
	_scrap_id = str(scrap.get("id", ""))
	var ch: int = int(scrap.get("ch", 1))
	if is_unlocked:
		disabled = false
		text = " [CH.%d] ≡ %s" % [ch, str(scrap.get("title", ""))]
		var base_sb := ThemeKit.unwrap(get_theme_stylebox("normal")) as StyleBoxFlat
		if base_sb:
			var sb := base_sb.duplicate() as StyleBoxFlat
			if is_selected:
				sb.bg_color = Color(0.1, 0.24, 0.22, 0.95)
				sb.border_color = Color(1.5, 1.2, 0.3)
			else:
				sb.bg_color = Color(0.05, 0.1, 0.12, 0.9)
				sb.border_color = Color(0.3, 0.9, 0.7)
			add_theme_stylebox_override("normal", sb)
		add_theme_color_override("font_color", Color(1.5, 1.3, 0.4) if is_selected else Color(0.4, 1.2, 0.9))
	else:
		disabled = true
		text = " [CH.%d] ⊘ ENCRYPTED MEMORY FRAGMENT" % ch
