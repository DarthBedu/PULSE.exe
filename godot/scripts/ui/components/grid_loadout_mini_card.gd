extends PanelContainer
class_name GridLoadoutMiniCard

@onready var _icon_rect: TextureRect = %IconRect
@onready var _name_lbl: Label = %NameLbl
@onready var _tag_lbl: Label = %TagLbl
@onready var _dmg_lbl: Label = %DmgLbl


func setup(pid: String, pinfo: Dictionary, chip_tex: Texture2D, p_color: Color) -> void:
	var base := ThemeKit.unwrap(get_theme_stylebox("panel"))
	var sb: StyleBoxFlat = base.duplicate() if base is StyleBoxFlat else StyleBoxFlat.new()
	sb.border_color = p_color
	add_theme_stylebox_override("panel", sb)

	if chip_tex:
		_icon_rect.texture = chip_tex
		_icon_rect.visible = true
	else:
		_icon_rect.visible = false

	_name_lbl.text = str(pinfo.get("name", pid))
	var p_tag := str(pinfo.get("tag", "Strike"))
	_tag_lbl.text = p_tag
	_tag_lbl.modulate = p_color

	var dmg := int(pinfo.get("dmg", pinfo.get("damage", 0)))
	var is_heal := (str(pinfo.get("kind", "")) == "Heal")
	if is_heal and dmg > 0:
		_dmg_lbl.text = "+%d HP" % dmg
	elif dmg > 0:
		_dmg_lbl.text = "%d DMG" % dmg
	else:
		_dmg_lbl.text = "UTIL"
