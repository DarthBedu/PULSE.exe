extends Button
class_name GridChapterBtn

signal chapter_selected(chapter_idx: int)

var _chapter_idx: int = 1


func _ready() -> void:
	set_meta("ui_floor_skip_size", true)
	pressed.connect(func(): chapter_selected.emit(_chapter_idx))


func setup(c_idx: int, is_unlocked: bool, is_sel: bool) -> void:
	_chapter_idx = c_idx
	text = ("CH %d" % c_idx) if is_unlocked else ("⊘%d" % c_idx)
	disabled = not is_unlocked

	var base := ThemeKit.unwrap(get_theme_stylebox("normal"))
	var sb: StyleBoxFlat = base.duplicate() if base is StyleBoxFlat else StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.24, 0.38, 0.96) if is_sel else (Color(0.05, 0.10, 0.18, 0.92) if is_unlocked else Color(0.04, 0.05, 0.08, 0.6))
	sb.border_color = Color(0.35, 0.95, 1.0) if is_sel else (Color(0.25, 0.65, 0.85, 0.7) if is_unlocked else Color(0.25, 0.30, 0.36, 0.5))
	add_theme_stylebox_override("normal", sb)
	add_theme_stylebox_override("disabled", sb)
	if is_inside_tree():
		ThemeKit.apply_node(self)
