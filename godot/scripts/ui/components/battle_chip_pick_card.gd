extends Button
class_name BattleChipPickCard

## Reusable tap-to-pick chip card used inside ChipPickGrid.

signal card_pressed(idx: int)

@onready var _icon_rect: TextureRect = %IconRect
@onready var _name_lbl: Label = %NameLbl
@onready var _eff_lbl: Label = %EffLbl
@onready var _badge: Label = %Badge

var _idx: int = -1
var _chip_color: Color = Color(0.3, 0.85, 1.0)


func _ready() -> void:
	pressed.connect(func():
		if _idx >= 0:
			card_pressed.emit(_idx)
	)


func setup(idx: int, pid: String) -> void:
	_idx = idx
	name = "Card%d" % idx
	var pinfo: Dictionary = PromptData.get_effective_prompt(pid)
	var g_num: int = int(pinfo.get("grade", 1))
	var g_tag: String = (" %s" % PromptUpgradeService.grade_roman(g_num).substr(3)) if g_num > 1 else ""
	var cost: int = int(round(float(pinfo.get("compute_cost", 70.0))))
	_chip_color = ChipPickGrid.chip_color(pid)
	set_meta("chip_color", _chip_color)

	var tex := BnAtlas.get_chip_texture(pid)
	if _icon_rect:
		_icon_rect.visible = (tex != null)
		_icon_rect.texture = tex

	if _name_lbl:
		_name_lbl.text = PromptData.short_name(pid) + g_tag
		_name_lbl.add_theme_color_override("font_color", _chip_color.lerp(Color.WHITE, 0.3))

	if _eff_lbl:
		var dmg_v: int = int(pinfo.get("dmg", pinfo.get("damage", 0)))
		if str(pinfo.get("kind", "")) == "Heal" and dmg_v > 0:
			_eff_lbl.text = "+%d HP · ⚡%d%%" % [dmg_v, cost]
		elif dmg_v > 0:
			_eff_lbl.text = "%d DMG · ⚡%d%%" % [dmg_v, cost]
		else:
			_eff_lbl.text = "%s · ⚡%d%%" % [str(pinfo.get("tag", "")).to_upper(), cost]
		_eff_lbl.add_theme_color_override("font_color", Color(0.84, 0.82, 0.86))


func set_pick_state(picked_pos: int, dimmed: bool) -> void:
	var picked := picked_pos >= 0
	var base := get_theme_stylebox("normal") as StyleBoxFlat
	var sb := base.duplicate() as StyleBoxFlat if base else StyleBoxFlat.new()
	sb.set_corner_radius_all(6)
	if picked:
		sb.bg_color = Color(0.176, 0.188, 0.275, 0.98).lerp(_chip_color, 0.22)
		sb.set_border_width_all(2)
		sb.border_width_left = 5
		sb.border_color = _chip_color.lerp(Color(0.95, 0.92, 0.86), 0.22)
	else:
		sb.bg_color = Color(0.137, 0.145, 0.212, 0.97)
		sb.set_border_width_all(1)
		sb.border_width_left = 5
		sb.border_color = Color(_chip_color.r, _chip_color.g, _chip_color.b, 0.78)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(st, sb)
	modulate = Color(1, 1, 1, 0.65) if (dimmed and not picked) else Color.WHITE

	if _badge:
		var b_base := _badge.get_theme_stylebox("normal") as StyleBoxFlat
		var bsb := b_base.duplicate() as StyleBoxFlat if b_base else StyleBoxFlat.new()
		bsb.set_corner_radius_all(15)
		if picked:
			_badge.text = str(picked_pos + 1)
			bsb.bg_color = Color(0.941, 0.678, 0.302)
			bsb.set_border_width_all(0)
			_badge.add_theme_color_override("font_color", Color(0.106, 0.118, 0.212))
		else:
			_badge.text = ""
			bsb.bg_color = Color(0, 0, 0, 0)
			bsb.border_color = Color(0.55, 0.56, 0.68, 0.72)
			bsb.set_border_width_all(2)
		_badge.add_theme_stylebox_override("normal", bsb)
