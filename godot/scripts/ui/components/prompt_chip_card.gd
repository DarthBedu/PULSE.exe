extends PanelContainer
class_name PromptChipCard

## Reusable Prompt / Chip Card widget for BattleHUD, ShopTab, OrderDrawer, and Loadouts.
## Uses cached BnAtlas icons and PromptData tag colors.

signal card_pressed(prompt_id: String)

@onready var _tag_lbl: Label = $VBox/TagLbl
@onready var _icon_rect: TextureRect = $VBox/IconRect
@onready var _name_lbl: Label = $VBox/NameLbl
@onready var _dmg_lbl: Label = $VBox/DmgLbl
@onready var _hit_btn: Button = $HitBtn


func _ready() -> void:
	if _hit_btn:
		_hit_btn.pressed.connect(func(): card_pressed.emit(str(get_meta("prompt_id", ""))))


func set_prompt(prompt_id: String, count_badge: String = "") -> void:
	set_meta("prompt_id", prompt_id)
	var info := PromptData.get_prompt(prompt_id)
	var p_name := str(info.get("name", prompt_id))
	var p_tag := str(info.get("tag", "Strike"))
	var p_dmg := int(info.get("dmg", info.get("damage", 0)))
	var tag_col: Color = PromptData.TAG_COLORS.get(p_tag, Color(0.2, 0.85, 1.0))

	if _tag_lbl:
		_tag_lbl.text = p_tag.to_upper()
		_tag_lbl.add_theme_color_override("font_color", tag_col)
	if _icon_rect:
		_icon_rect.texture = BnAtlas.get_chip_texture(prompt_id)
	if _name_lbl:
		_name_lbl.text = p_name
	if _dmg_lbl:
		if count_badge != "":
			_dmg_lbl.text = count_badge
		elif p_dmg > 0:
			_dmg_lbl.text = "%d DMG" % p_dmg
		else:
			_dmg_lbl.text = str(info.get("effect", "")).to_upper()

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.07, 0.14, 0.94)
	sb.border_color = tag_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	add_theme_stylebox_override("panel", sb)
