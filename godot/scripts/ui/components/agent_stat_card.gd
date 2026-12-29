extends PanelContainer
class_name AgentStatCard

signal minus_pressed(stat_key: String)
signal plus_pressed(stat_key: String)

@export var stat_key: String = ""

@onready var _name_lbl: Label = %NameLbl
@onready var _val_lbl: Label = %ValLbl
@onready var _bar_commit: ColorRect = %BarCommit
@onready var _bar_draft: ColorRect = %BarDraft
@onready var _desc_lbl: Label = %DescLbl
@onready var _minus_btn: Button = %MinusBtn
@onready var _plus_btn: Button = %PlusBtn

var max_value: int = 30


func _ready() -> void:
	if _minus_btn:
		_minus_btn.pressed.connect(func(): minus_pressed.emit(stat_key))
	if _plus_btn:
		_plus_btn.pressed.connect(func(): plus_pressed.emit(stat_key))


func setup_def(d: Dictionary) -> void:
	stat_key = str(d.get("key", stat_key))
	max_value = int(d.get("max", 30))
	if _name_lbl:
		_name_lbl.text = "%s %s" % [str(d.get("icon", "")), str(d.get("name", ""))]
	if _desc_lbl:
		_desc_lbl.text = str(d.get("desc", ""))


func update_values(cur: int, draft: int, rem: int, accent: Color) -> void:
	if _val_lbl:
		_val_lbl.text = ("%d (+%d) / %d" % [cur, draft, max_value]) if draft > 0 else ("%d / %d" % [cur, max_value])
		_val_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.25) if draft > 0 else (accent if cur > 0 else Color(0.7, 0.78, 0.9)))
	var c_frac := clampf(float(cur) / float(maxi(1, max_value)), 0.0, 1.0)
	var t_frac := clampf(float(cur + draft) / float(maxi(1, max_value)), 0.0, 1.0)
	if _bar_commit:
		_bar_commit.anchor_left = 0.0
		_bar_commit.anchor_right = c_frac
	if _bar_draft:
		_bar_draft.anchor_left = c_frac
		_bar_draft.anchor_right = t_frac
	if _minus_btn:
		_minus_btn.disabled = (draft <= 0)
	if _plus_btn:
		_plus_btn.disabled = (rem <= 0 or (cur + draft) >= max_value)
