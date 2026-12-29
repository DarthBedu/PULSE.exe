extends PanelContainer
class_name ModalStagingChipBadge

## Reusable prompt preview pill for ReadyStagingModal.

@onready var _name_lbl: Label = %NameLabel
@onready var _tag_lbl: Label = %TagLabel


func setup(display_name: String, tag: String, tag_color: Color) -> void:
	if _name_lbl:
		_name_lbl.text = display_name
	if _tag_lbl:
		_tag_lbl.text = "[%s]" % tag.to_upper()
		_tag_lbl.add_theme_color_override("font_color", tag_color)
	var base := ThemeKit.unwrap(get_theme_stylebox("panel"))
	if base is StyleBoxFlat:
		var sb := base.duplicate() as StyleBoxFlat
		sb.border_color = tag_color
		add_theme_stylebox_override("panel", sb)
