extends PanelContainer
class_name GridTileCard

const GridTilePreviewScript = preload("res://scripts/ui/components/grid_tile_preview.gd")

@onready var _preview: GridTilePreviewScript = %TilePreview
@onready var _name_lbl: Label = %NameLbl
@onready var _effect_lbl: Label = %EffectLbl
@onready var _tip_lbl: Label = %TipLbl


func setup(tile_def: Dictionary) -> void:
	var col: Color = tile_def.get("color", Color.CYAN)
	var base := ThemeKit.unwrap(get_theme_stylebox("panel"))
	var sb: StyleBoxFlat = base.duplicate() if base is StyleBoxFlat else StyleBoxFlat.new()
	sb.border_color = col
	add_theme_stylebox_override("panel", sb)

	_preview.setup(tile_def, Vector2(68, 56))
	_name_lbl.text = str(tile_def.get("name", ""))
	_name_lbl.add_theme_color_override("font_color", col)
	_effect_lbl.text = str(tile_def.get("effect", ""))
	_tip_lbl.text = "TIP: " + str(tile_def.get("tip", ""))
