extends Button
class_name AgentLoadoutSlotBtn

signal slot_pressed(slot_idx: int)

@onready var _num_lbl: Label = %NumLbl
@onready var _icon_rect: TextureRect = %IconRect
@onready var _name_lbl: Label = %NameLbl
@onready var _stock_lbl: Label = %StockLbl

var _slot_idx: int = 0


func _ready() -> void:
	pressed.connect(func(): slot_pressed.emit(_slot_idx))


func setup(slot_idx: int, prompt_id: String, copy_rank: int = 1) -> void:
	_slot_idx = slot_idx
	var pinfo: Dictionary = PromptData.get_effective_prompt(prompt_id)
	var tag: String = str(pinfo.get("tag", "Strike"))
	var tag_col: Color = PromptData.TAG_COLORS.get(tag, Color.WHITE)
	var stock: int = Global.get_prompt_stock(prompt_id)
	var has_copy: bool = (copy_rank <= stock)
	var g_num: int = int(pinfo.get("grade", 1))
	var g_tag: String = (" %s" % PromptUpgradeService.grade_roman(g_num).substr(3)) if g_num > 1 else ""
	var cost: int = int(round(float(pinfo.get("compute_cost", 70.0))))

	var base_sb := get_theme_stylebox("normal")
	var sb: StyleBoxFlat = base_sb.duplicate() as StyleBoxFlat if base_sb is StyleBoxFlat else StyleBoxFlat.new()
	sb.border_color = tag_col if has_copy else Color(1.0, 0.45, 0.25)
	for st in ["normal", "hover", "pressed", "focus"]:
		add_theme_stylebox_override(st, sb)

	if _num_lbl:
		_num_lbl.text = "#%d" % (slot_idx + 1)
	var tex := BnAtlas.get_chip_texture(prompt_id)
	if _icon_rect:
		_icon_rect.texture = tex
		_icon_rect.visible = (tex != null)
	if _name_lbl:
		_name_lbl.text = str(pinfo.get("name", prompt_id)) + g_tag
	if _stock_lbl:
		if has_copy:
			_stock_lbl.text = "x%d · %d%%" % [stock, cost]
			_stock_lbl.add_theme_color_override("font_color", Color(0.35, 0.95, 0.55))
		else:
			_stock_lbl.text = "NO STOCK"
			_stock_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.28))
