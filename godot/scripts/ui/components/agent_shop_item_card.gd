extends PanelContainer
class_name AgentShopItemCard

signal tapped(item_id: String, is_upgrade: bool)

@onready var _accent_bar: ColorRect = %AccentBar
@onready var _icon_rect: TextureRect = %IconRect
@onready var _icon_glyph: Label = %IconGlyph
@onready var _name_lbl: Label = %NameLbl
@onready var _tag_lbl: Label = %TagLbl
@onready var _owned_pill: PanelContainer = %OwnedPill
@onready var _owned_lbl: Label = %OwnedLbl
@onready var _desc_lbl: Label = %DescLbl
@onready var _price_pill: PanelContainer = %PricePill
@onready var _sub_lbl: Label = %SubLbl

var _item_id: String = ""
var _is_upgrade: bool = false
var _pending_setup: Dictionary = {}
var _tap_active: bool = false
var _tap_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	gui_input.connect(_on_gui_input)
	if not _pending_setup.is_empty():
		_apply_setup(_pending_setup)
		_pending_setup.clear()


func setup(
	id: String,
	item_name: String,
	tag: String,
	bottom_text: String,
	bottom_color: Color,
	is_upgrade: bool,
	desc_text: String = "",
	owned_text: String = ""
) -> void:
	_item_id = id
	_is_upgrade = is_upgrade
	var data := {
		"id": id,
		"item_name": item_name,
		"tag": tag,
		"bottom_text": bottom_text,
		"bottom_color": bottom_color,
		"is_upgrade": is_upgrade,
		"desc_text": desc_text,
		"owned_text": owned_text
	}
	if is_node_ready():
		_apply_setup(data)
	else:
		_pending_setup = data


func _apply_setup(d: Dictionary) -> void:
	var id := str(d.get("id", ""))
	var item_name := str(d.get("item_name", id))
	var tag := str(d.get("tag", "Strike"))
	var bottom_text := str(d.get("bottom_text", ""))
	var bottom_color: Color = d.get("bottom_color", Color(1.0, 0.84, 0.38))
	var is_upgrade := bool(d.get("is_upgrade", false))
	var desc_text := str(d.get("desc_text", ""))
	var owned_text := str(d.get("owned_text", ""))

	var p_color: Color = Color(0.45, 0.74, 1.0) if is_upgrade else PromptData.TAG_COLORS.get(tag, Color.WHITE)

	if _accent_bar:
		_accent_bar.color = p_color

	var base_sb := get_theme_stylebox("panel")
	var style: StyleBoxFlat = base_sb.duplicate() as StyleBoxFlat if base_sb is StyleBoxFlat else StyleBoxFlat.new()
	style.border_color = Color(p_color.r * 0.50 + 0.16, p_color.g * 0.50 + 0.16, p_color.b * 0.50 + 0.20, 0.85)
	add_theme_stylebox_override("panel", style)

	var chip_tex: Texture2D = null if is_upgrade else BnAtlas.get_chip_texture(id)
	if _icon_rect:
		_icon_rect.texture = chip_tex
		_icon_rect.visible = (chip_tex != null)
	if _icon_glyph:
		_icon_glyph.visible = (chip_tex == null)
		if chip_tex == null:
			if id == "hp_memory":
				_icon_glyph.text = "⊕"
				_icon_glyph.add_theme_color_override("font_color", Color(0.95, 0.45, 0.52))
			elif id == "buster_up":
				_icon_glyph.text = "⚡"
				_icon_glyph.add_theme_color_override("font_color", Color(1.0, 0.82, 0.35))
			elif id == "charge_up":
				_icon_glyph.text = "◈"
				_icon_glyph.add_theme_color_override("font_color", Color(0.45, 0.88, 1.0))
			else:
				_icon_glyph.text = "⌘"
				_icon_glyph.add_theme_color_override("font_color", p_color)
	if _name_lbl:
		_name_lbl.text = item_name
	if _tag_lbl:
		_tag_lbl.text = "HARDWARE MOD" if is_upgrade else tag.to_upper()
		_tag_lbl.modulate = p_color
	if _owned_pill and _owned_lbl:
		_owned_pill.visible = owned_text != ""
		_owned_lbl.text = "OWN" if owned_text == "UNLOCKED" else owned_text
	if _desc_lbl:
		_desc_lbl.text = desc_text if desc_text != "" else ("Permanent Agent hardware mod." if is_upgrade else "Tap to inspect battle prompt.")
	if _sub_lbl:
		_sub_lbl.text = bottom_text
		_sub_lbl.modulate = bottom_color
	if _price_pill:
		var psb := _price_pill.get_theme_stylebox("panel")
		if psb is StyleBoxFlat:
			var dup := (psb as StyleBoxFlat).duplicate() as StyleBoxFlat
			dup.border_color = Color(bottom_color.r, bottom_color.g, bottom_color.b, 0.65)
			_price_pill.add_theme_stylebox_override("panel", dup)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if (event is InputEventScreenTouch) or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		if event.pressed:
			_tap_active = true
			_tap_pos = event.position
		elif _tap_active:
			_tap_active = false
			if (event.position - _tap_pos).length() < 16.0:
				tapped.emit(_item_id, _is_upgrade)
